// ---- start, live loop, and the hooks the capture tool drives
const T0 = +(Q.get('t') || 0), DRIVEN = Q.has('driven');
const OPEN = 76; // s where a browser tab starts: the horizon burns and the first near meteor falls 8 s later; a wallpaper starts at 0, in the dark
let drawn_n = 0; const gaps = window.__gaps = []; // ms between frames, for tools/live.mjs
 window.__drawn = () => [drawn_n, performance.now()];
const nextFrame = () => new Promise((r) => requestAnimationFrame(r));
// ---- which tier, and what changes of it at a high frame rate
let tierKey = '';
function pickTier() {
  const name = TIERS[Q.get('tier')] ? Q.get('tier') : TIERS[settings.quality] ? settings.quality : 'high', fast = settings.fps > 36 && TIERS[name].fast, key = name + (fast ? ' fast' : '');
  if (key === tierKey) return false; tierKey = key; tierName = name; tier = fast ? { ...TIERS[name], ...fast } : TIERS[name];
  if (Q.get('div')) tier = { ...tier, div: +Q.get('div') }; if (Q.get('steps')) tier = { ...tier, steps: min(+Q.get('steps'), 600) }; if (Q.get('clouds') === '0') tier = { ...tier, steps: 0 }; return true;
}
let busy = true; // while pipelines are built nothing is drawn, and the last picture stays
async function rebuild() { busy = true; await buildPasses(); pageW = 0; resize(innerWidth, innerHeight); busy = false; }
// the graphics device can be lost: a driver reset, an update, another program. Everything on it is made anew, and the scene goes on where it was
let losses = 0;
window.__lost = async () => {
  busy = true; losses++; vram = 0; yard = null;
  for (let wait = 500; ; wait = min(wait * 2, 15000)) { await new Promise((r) => setTimeout(r, wait)); try { G = {}; await initDevice(); await bake(); await rebuild(); say(''); return; } catch (e) { console.error(e); } }
};
window.__lose = () => { device.destroy(); return losses; }; window.__state = () => [tierKey, W, H, CW, CH, losses, busy];
// ---- the view leans a little after the mouse, if that is switched on; captures never do
const LEAN = { x: 0, y: 0, tx: 0, ty: 0 };
addEventListener('mousemove', (e) => { LEAN.tx = e.clientX / innerWidth * 2 - 1; LEAN.ty = e.clientY / innerHeight * 2 - 1; }); document.addEventListener('mouseleave', () => { LEAN.tx = LEAN.ty = 0; });
function lean(dt) { const on = settings.parallax ? 1 : 0, k = 1 - exp(-dt / 0.45); LEAN.x += (LEAN.tx * on - LEAN.x) * k; LEAN.y += (LEAN.ty * on - LEAN.y) * k; S.leanX = LEAN.x; S.leanY = LEAN.y; }
async function start() {
  canvas = document.getElementById('c'); ctx = canvas.getContext('webgpu');
  pickTier(); await initDevice(); await bake();
  let seen = settings.dirty; pickTier(); await rebuild(); // the host's settings arrive while this loads: what came by now is built at once, what comes later by the first tick
  if (DRIVEN) { window.__ready = true; return; }
  // the page clock jumps after a pause: the step is clamped, and the limiter keeps its remainder
  let last = performance.now(), acc = 0, t = Q.has('t') || settings.hosted ? T0 : OPEN, drawn = last;
  const tick = (now) => {
    requestAnimationFrame(tick);
    const dt = min(now - last, 250); last = now; const iv = 1000 / settings.fps; acc += dt;
    if (settings.paused || busy || acc < iv - 0.05) return;
    acc = acc > 3 * iv ? 0 : acc - iv;
    if (seen !== settings.dirty) { seen = settings.dirty; if (pickTier()) { rebuild(); return; } }
    if (gaps.length < 8000) gaps.push(now - drawn); const step = min(now - drawn, 250) / 1000; t += step; drawn = now; lean(step);
    if (innerWidth !== pageW || innerHeight !== pageH) resize(innerWidth, innerHeight);
    draw(t); drawn_n++;
  };
  requestAnimationFrame(tick);
}
// steps scene time by exactly 1/fps up to t, so a capture never depends on speed
window.__shot = async (t, warm = 12, fps = 24) => {
  await nextFrame(); resize(innerWidth, innerHeight); histReset = true; frameNo = 0;
  for (let i = warm; i >= 0; i--) { draw(t - i / fps); await queue.onSubmittedWorkDone(); await nextFrame(); }
  return { w: W, h: H, vram: round(vram / 1048576), errors: window.__errors || [] };
};
window.__fps = (f) => { settings.fps = f; settings.dirty++; }; window.__set = (p) => window.wallpaperPropertyListener.applyUserProperties(p);
window.__next = async (t) => { draw(t); await queue.onSubmittedWorkDone(); await nextFrame(); };
// tenth percentile of a fixed shader: compare with its record to see whether the GPU was free and at full clock
let yard;
window.__yard = async (n = 40) => {
  if (!yard) { texture('tYard', 1024, 1024, HDR); yard = makePass({ name: 'yard', compute: true, binds: { tNoise: T3, oYard: O2 }, code: WGSL.yard }); await yard.ready; }
  const v = [];
  for (let k = 0; k < n; k++) {
    const e = device.createCommandEncoder(); timing = true; compute(e, 0, yard, 'a', null, 128, 128); timing = false;
    e.resolveQuerySet(qset, 0, 2, qbuf, 0); e.copyBufferToBuffer(qbuf, 0, qread, 0, NPASS * 16); queue.submit([e.finish()]);
    await qread.mapAsync(GPUMapMode.READ); const q = new BigInt64Array(qread.getMappedRange().slice(0, 16)); qread.unmap(); v.push(Number(q[1] - q[0]) / 1e6);
  }
  v.sort((a, b) => a - b); return { p10: +v[floor(n / 10)].toFixed(3), best: +v[0].toFixed(3), p90: +v[floor(n * 0.9)].toFixed(3) };
};
// n frames back to back at one scene time; tenth percentile per pass in ms
window.__bench = async (t, n = 40) => {
  await window.__shot(t, 8); timing = true; const rows = [];
  for (let k = 0; k < n; k++) {
    draw(t); await qread.mapAsync(GPUMapMode.READ); const q = new BigInt64Array(qread.getMappedRange().slice(0)); qread.unmap();
    const row = TNAMES.map((_, i) => Number(q[i * 2 + 1] - q[i * 2]) / 1e6); row.push(Number(q[15] - q[0]) / 1e6); rows.push(row);
  }
  timing = false; const p10 = (i) => rows.map((r) => r[i]).sort((a, b) => a - b)[floor(n / 10)];
  const o = {}; [...TNAMES, 'total'].forEach((k, i) => { o[k] = +p10(i).toFixed(3); }); return o;
};
// strikes nearer than 60 km between two times, for choosing what to look at
window.__near = (a, b) => { const r = []; for (let t = a; t < b; t += 0.5) { scene(t); for (let i = 0; i < S.nP; i++) { const o = i * 12; if (S.P[o + 6] > 0 && S.P[o + 4] < 0.5 && S.P[o + 2] < 60) r.push([+(t - S.P[o + 4]).toFixed(1), +S.P[o].toFixed(1), +S.P[o + 2].toFixed(1), +S.P[o + 3].toFixed(2)]); } } return r; };
if (DRIVEN) window.__in = (s) => eval(s); // anything asked from inside the page's own scope: node tools/eval.mjs x "__in('S.nP')"
// where meteors touch the ground in view between two times: time, place at 3440 x 1440, km off, size of the flash in km
window.__flashes = (a, b) => { const r = [], seen = new Set(); for (let t = a; t < b; t += 1 / 24) { scene(t); uniforms(t); for (let i = 0; i < S.nM; i++) { const o = i * 12; if (S.M[o + 7] >= 0 || S.M[o + 9] > 0.2 || seen.has(S.M[o + 7])) continue;
  const d = [S.M[o] - UD[UO.cam], S.M[o + 1] - UD[UO.cam + 1], S.M[o + 2] - UD[UO.cam + 2]], k = (n) => d[0] * UD[UO[n]] + d[1] * UD[UO[n] + 1] + d[2] * UD[UO[n] + 2], w = k('cF'), x = k('cR') / (w * UD[UO.cR + 3]), y = k('cU') / (w * UD[UO.cU + 3]);
  if (w > 1 && abs(x) < 1 && abs(y) < 1) { seen.add(S.M[o + 7]); r.push([t.toFixed(2), round((x * 0.5 + 0.5) * 3440), round((0.5 - y * 0.5) * 1440), round(S.M[o + 2]), S.M[o + 3].toFixed(3)].join(' ')); } } } return r.join(' | '); };
// the most of everything at once over a cycle, and what found its list full
window.__count = () => { DROP.fill(0); const m = [0, 0, 0, 0, 0]; for (let t = 0; t < 240; t += 0.25) { scene(t); [S.nL, S.nM, S.nH, S.nC, S.nP].forEach((v, i) => { m[i] = max(m[i], v); }); }
  return 'most at once (turned away): ' + ['lights', 'meteors', 'wells', 'craters', 'dust and trails'].map((n, i) => n + ' ' + m[i] + ' of ' + [MAXL, MAXM, MAXH, MAXC, MAXP][i] + ' (' + DROP[i] + ')').join(', '); };
// what the scene code costs on the processor, in ms a frame, with and without the dragon in view
window.__cpu = () => [40, 115, 150, 165, 215].map((t) => { for (let i = 0; i < 60; i++) scene(t + i / 24); const a = performance.now(); for (let i = 0; i < 200; i++) scene(t + i / 200); return t + ' s ' + ((performance.now() - a) / 200).toFixed(2); }).join('   ');
// how fast meteors cross the screen: medium ones in 16:9 frame widths a second, near ones in frame heights a second, first and last sight
window.__speeds = () => {
  const at = (t) => { scene(t); uniforms(t); const m = new Map(), c = UO.cam, dt = (v, k) => v[0] * UD[UO[k]] + v[1] * UD[UO[k] + 1] + v[2] * UD[UO[k] + 2];
    for (let i = 0; i < S.nM; i++) { const o = i * 12, d = [S.M[o] - UD[c], S.M[o + 1] - UD[c + 1], S.M[o + 2] - UD[c + 2]], w = dt(d, 'cF'), x = dt(d, 'cR') / (w * UD[UO.cR + 3]), y = dt(d, 'cU') / (w * UD[UO.cU + 3]);
      if (S.M[o + 10] < 0 && w > 1 && abs(x) < 1 && abs(y) < 1) m.set(S.M[o + 7], [x * W / 2, y * H / 2, S.M[o + 2]]); } return m; };
  const med = [], near = new Map();
  for (let t = 0; t < 240; t += 0.5) { const a = at(t), b = at(t + 1 / 24); for (const [k, p] of a) { const q = b.get(k); if (!q) continue; const v = sqrt((q[0] - p[0]) ** 2 + (q[1] - p[1]) ** 2) * 24; if (p[2] < 34) { const e = near.get(k) || [v / H, 0]; e[1] = v / H; near.set(k, e); } else med.push(v / (H * 16 / 9)); } }
  const p = (v, f) => { v.sort((a, b) => a - b); return v.length ? v[floor(f * (v.length - 1))].toFixed(2) : '-'; }, n = [...near.values()];
  return 'medium meteors ' + p(med, 0.1) + ' / ' + p(med, 0.5) + ' / ' + p(med, 0.9) + ' widths a second (target 0.10 - 0.15); near ones ' + n.length + ' a cycle, first seen at ' + p(n.map((e) => e[0]), 0.5) + ', striking at ' + p(n.map((e) => e[1]), 0.5) + ', fastest ' + p(n.map((e) => e[1]), 1) + ' heights a second (target 0.3 rising to 0.7)';
};
// a level cut through the cloud field, for finding faults in it: n x n values of the chosen part, x across, z down
window.__slice = async (t, alt, x0, z0, size, part, n = 256) => {
  scene(t); uniforms(t);
  const out = device.createBuffer({ size: n * n * 16, usage: GPUBufferUsage.STORAGE | GPUBufferUsage.COPY_SRC }), rd = device.createBuffer({ size: n * n * 16, usage: GPUBufferUsage.MAP_READ | GPUBufferUsage.COPY_DST });
  G.oSlice = out;
  const p = makePass({ name: 'slice', compute: true, binds: { tNoise: T3, tWx: T2, oSlice: 'storage_rw:array<vec4f>' }, code: WGSL.field + `@compute @workgroup_size(8, 8) fn main(@builtin(global_invocation_id) id: vec3u) {
    let q = vec2f(id.xy) / ${n}.0 * ${size}.0 + vec2f(${x0}, ${z0}); let r2 = q.x * q.x + q.y * q.y; let p = vec3f(q.x, ${alt} - r2 / (2.0 * (R0 + ${alt})), q.y);
    let w = wxAt(p); let a = altitude(p); oSlice[id.y * ${n}u + id.x] = ${part}; }` });
  await p.ready; const e = device.createCommandEncoder(), c = e.beginComputePass(); c.setPipeline(p.pipe); c.setBindGroup(0, commonBG); c.setBindGroup(1, bindGroup(p, 's')); c.dispatchWorkgroups(n / 8, n / 8); c.end();
  e.copyBufferToBuffer(out, 0, rd, 0, n * n * 16); queue.submit([e.finish()]); await rd.mapAsync(GPUMapMode.READ); return Array.from(new Float32Array(rd.getMappedRange()), (v) => +v.toFixed(4));
};
start().catch((e) => { console.error(e); window.__failed = String(e && e.message || e); say('Could not start: ' + (e && e.message || e)); });
