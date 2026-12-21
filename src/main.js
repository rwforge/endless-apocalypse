// ---- start, live loop, and the hooks the capture tool drives
const T0 = +(Q.get('t') || 0), DRIVEN = Q.has('driven');
let drawn_n = 0; window.__drawn = () => [drawn_n, performance.now()];
const nextFrame = () => new Promise((r) => requestAnimationFrame(r));
async function start() {
  canvas = document.getElementById('c'); ctx = canvas.getContext('webgpu');
  tierName = Q.get('tier') || settings.quality; tier = TIERS[tierName] || TIERS.high;
  if (Q.get('div')) tier = { ...tier, div: +Q.get('div') };
  if (Q.get('clouds') === '0') tier = { ...tier, steps: 0 };
  await initDevice(); await bake(); await buildPasses(); resize(innerWidth, innerHeight);
  if (DRIVEN) { window.__ready = true; return; }
  // the page clock jumps after a pause: the step is clamped, and the limiter keeps its remainder
  let last = performance.now(), acc = 0, t = T0, drawn = last;
  const tick = (now) => {
    requestAnimationFrame(tick);
    const dt = min(now - last, 250); last = now; const iv = 1000 / settings.fps; acc += dt;
    if (settings.paused || acc < iv - 0.05) return;
    acc = acc > 3 * iv ? 0 : acc - iv;
    t += min(now - drawn, 250) / 1000; drawn = now;
    if (innerWidth !== W || innerHeight !== H) resize(innerWidth, innerHeight);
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
window.__fps = (f) => { settings.fps = f; };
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
