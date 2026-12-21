// ---- renderer: textures, passes, one frame
const UF = ['cam', 'cR', 'cU', 'cF', 'pcam', 'pR', 'pU', 'pF', 'res', 'cres', 'jit', 'num', 'n0', 'n1', 'n2', 'n3', 'n4', 'cl', 'key', 'keyC', 'moon', 'moonC', 'amb', 'bou', 'haz', 'hazC', 'skyC', 'glow', 'belt', 'film', 'lift', 'veil', 'lay', 'gjit', 'lit', 'tim', ['openA', 3], ['openB', 3], 'mstat', 'drag', 'flare', 'flareB', ['tear', 3], ['shock', 3],
  ['holeA', 8], ['holeB', 8]];
const UO = {}; let USIZE = 0;
for (const f of UF) { const [n, k] = Array.isArray(f) ? f : [f, 1]; UO[n] = USIZE; USIZE += 4 * k; }
const COMMON_HEAD = 'struct U {\n' + UF.map((f) => Array.isArray(f) ? f[0] + ': array<vec4f, ' + f[1] + '>' : f + ': vec4f').join(',\n') + '\n}\n'
  + '@group(0) @binding(0) var<uniform> u: U;\n@group(0) @binding(1) var sCl: sampler;\n@group(0) @binding(2) var sRep: sampler;\n@group(0) @binding(3) var sAni: sampler;\n' + WGSL.common;
const UD = new Float32Array(USIZE);
const set4 = (n, x, y, z, w) => { const o = UO[n]; UD[o] = x; UD[o + 1] = y; UD[o + 2] = z; UD[o + 3] = w; };
const copy = (n, a, w) => { const o = UO[n]; UD[o] = a[0]; UD[o + 1] = a[1]; UD[o + 2] = a[2]; UD[o + 3] = w === undefined ? (a.length > 3 ? a[3] : 0) : w; };
// noise tiles: [period km in the loop, period km live, drift upwards in periods a cycle]. In the loop every period divides one lap.
const TILES = { n0: [96, 97.7, 0], n1: [48, 71.3, 0], n2: [16, 17.3, 0], n3: [4, 4.27, 0], n4: [96 / 104, 0.913, 0] };
let tier, tierName, canvas, ctx, FMT, ubo, lbo, mbo, cbo, pbo, dbo, dib, W = 0, H = 0, CW = 0, CH = 0, frameNo = 0, histReset = true, lastFlown = 0;
const P = {}, HDR = 'rgba16float';
const GJ = [[0, -0.167], [-0.25, 0.167], [0.25, -0.389], [-0.375, -0.056], [0.125, 0.278], [-0.125, -0.278], [0.375, 0.056], [-0.438, 0.389]]; // Halton
const JIT = [[-0.25, -0.25], [0.25, 0.25], [0.25, -0.25], [-0.25, 0.25]];
let hasTS = false, qset, qbuf, qread, NPASS = 12, timing = false;

async function initDevice() {
  if (!navigator.gpu) throw new Error('This scene needs WebGPU.');
  const ad = await navigator.gpu.requestAdapter({ powerPreference: 'high-performance' });
  if (!ad) throw new Error('No WebGPU adapter found.');
  hasTS = ad.features.has('timestamp-query');
  device = await ad.requestDevice({ requiredFeatures: hasTS ? ['timestamp-query'] : [], requiredLimits: { maxSampledTexturesPerShaderStage: 16 } });
  queue = device.queue;
  device.addEventListener('uncapturederror', (e) => { console.error('GPU: ' + e.error.message); (window.__errors ||= []).push(e.error.message); });
  FMT = navigator.gpu.getPreferredCanvasFormat();
  const BU = GPUBufferUsage;
  ubo = device.createBuffer({ size: USIZE * 4, usage: BU.UNIFORM | BU.COPY_DST });
  G.lights = lbo = device.createBuffer({ size: S.L.byteLength, usage: BU.STORAGE | BU.COPY_DST });
  G.mets = mbo = device.createBuffer({ size: S.M.byteLength, usage: BU.STORAGE | BU.COPY_DST });
  G.craters = cbo = device.createBuffer({ size: S.C.byteLength, usage: BU.STORAGE | BU.COPY_DST });
  G.plumes = pbo = device.createBuffer({ size: S.P.byteLength, usage: BU.STORAGE | BU.COPY_DST });
  G.drg = dbo = device.createBuffer({ size: DG.byteLength, usage: BU.STORAGE | BU.COPY_DST });
  dragonPose(0, 1, 0, 0); { const ix = new Uint16Array(dragonI.length + (dragonI.length & 1)); ix.set(dragonI); dib = device.createBuffer({ size: ix.byteLength, usage: BU.INDEX | BU.COPY_DST }); queue.writeBuffer(dib, 0, ix); }
  G.sCl = device.createSampler({ magFilter: 'linear', minFilter: 'linear', mipmapFilter: 'linear' });
  G.sRep = device.createSampler({ magFilter: 'linear', minFilter: 'linear', mipmapFilter: 'linear', addressModeU: 'repeat', addressModeV: 'repeat', addressModeW: 'repeat' });
  G.sAni = device.createSampler({ magFilter: 'linear', minFilter: 'linear', mipmapFilter: 'linear', addressModeU: 'repeat', addressModeV: 'repeat', maxAnisotropy: 8 });
  const vis = GPUShaderStage.COMPUTE | GPUShaderStage.FRAGMENT | GPUShaderStage.VERTEX;
  commonBGL = device.createBindGroupLayout({ entries: [{ binding: 0, visibility: vis, buffer: {} }, { binding: 1, visibility: vis, sampler: {} }, { binding: 2, visibility: vis, sampler: {} }, { binding: 3, visibility: vis, sampler: {} }] });
  commonBG = device.createBindGroup({ layout: commonBGL, entries: [{ binding: 0, resource: { buffer: ubo } }, { binding: 1, resource: G.sCl }, { binding: 2, resource: G.sRep }, { binding: 3, resource: G.sAni }] });
  if (hasTS) {
    qset = device.createQuerySet({ type: 'timestamp', count: NPASS * 2 });
    qbuf = device.createBuffer({ size: NPASS * 16, usage: BU.QUERY_RESOLVE | BU.COPY_SRC });
    qread = device.createBuffer({ size: NPASS * 16, usage: BU.MAP_READ | BU.COPY_DST });
  }
}
const T2 = 'texture_2d<f32>', T3 = 'texture_3d<f32>', T2U = 'texture_2d<f32>!', O2 = 'texture_storage_2d<rgba16float,write>', O3 = 'texture_storage_3d<rgba16float,write>';
async function buildPasses() {
  passes.length = 0; const V = WGSL, F = V.full;
  const K = { CLOUD_STEPS: tier.steps, STEP_K: tier.stepK };
  const VOL = { tA0: T3, tA1: T3, tB0: T3, tB1: T3 };
  P.light = makePass({ name: 'light', compute: true, binds: { tNoise: T3, tWx: T2, lights: 'storage:array<Light>', oA0: O3, oA1: O3, oB0: O3, oB1: O3 }, code: V.field + V.glow + V.light });
  P.scar = makePass({ name: 'scar', topology: 'triangle-strip', binds: { craters: 'storage:array<Crater>', tNoise: T3 }, code: V.scarmap + V.scar, targets: [{ format: HDR, blend: { color: { srcFactor: 'one', dstFactor: 'one' }, alpha: { srcFactor: 'one', dstFactor: 'one' } } }] });
  P.gtaa = makePass({ name: 'gtaa', compute: true, binds: { tGround: T2, tDist: T2U, tHist: T2, oOut: O2 }, code: V.gtaa });
  P.haze = makePass({ name: 'haze', compute: true, binds: { tNoise: T3, ...VOL, oHaze: O3 }, code: V.haze });
  P.ground = makePass({ name: 'ground', topology: 'triangle-strip', binds: { tLand: T2, tMat: T2, tRock: T2, tScar: T2, tNoise: T3, tWx: T2, tHaze: T3, lights: 'storage:array<Light>', tA0: T3 }, code: V.scarmap + V.glow + V.ground, targets: [{ format: HDR }, { format: 'r32float' }], depth: { format: 'depth32float', depthWriteEnabled: true, depthCompare: 'greater' } });
  P.cloud = makePass({ name: 'cloud', compute: true, consts: K, binds: { tNoise: T3, tWx: T2, tBlue: T2, tDist: T2U, ...VOL, tHaze: T3, plumes: 'storage:array<Plume>', oCloud: O2, oCDist: O2 }, code: 'const LT = array<f32, 3>(0.03, 0.12, 0.40);\nconst LF = array<f32, 3>(0.0, 0.06, 0.10);\n' + V.field + V.plume + V.cloud });
  P.resolve = makePass({ name: 'resolve', compute: true, binds: { tCloud: T2, tCDist: T2, tDist: T2U, tHist: T2, oHist: O2 }, code: V.resolve });
  P.compose = makePass({ name: 'compose', binds: { tNoise: T3, tCl: T2, tCDist: T2, tLandC: T2, tDist: T2U, tHaze: T3 }, code: F + V.sky + V.compose, targets: [{ format: HDR }] });
  P.meteor = makePass({ name: 'meteor', topology: 'triangle-strip', binds: { mets: 'storage:array<Met>', tNoise: T3, tCl: T2, tCDist: T2, tDist: T2U, tHaze: T3 }, code: V.meteor, targets: [{ format: HDR, blend: { color: { srcFactor: 'one', dstFactor: 'one' }, alpha: { srcFactor: 'zero', dstFactor: 'one' } } }] });
  P.arcs = makePass({ name: 'arcs', topology: 'triangle-strip', binds: { plumes: 'storage:array<Plume>', tLand: T2, tNoise: T3, tCl: T2, tCDist: T2, tDist: T2U, tHaze: T3 }, code: V.plume + V.arcs, targets: [{ format: HDR, blend: { color: { srcFactor: 'one', dstFactor: 'one' }, alpha: { srcFactor: 'zero', dstFactor: 'one' } } }] });
  P.sparks = makePass({ name: 'sparks', topology: 'triangle-strip', binds: { plumes: 'storage:array<Plume>', tNoise: T3, tCl: T2, tCDist: T2, tDist: T2U, tHaze: T3 }, code: V.plume + V.sparks, targets: [{ format: HDR, blend: { color: { srcFactor: 'one', dstFactor: 'one' }, alpha: { srcFactor: 'zero', dstFactor: 'one' } } }] });
  P.dragon = makePass({ name: 'dragon', samples: 4, binds: { drg: 'storage:array<vec4f>', tNoise: T3, ...VOL, tHaze: T3 }, code: V.dragon, targets: [{ format: HDR }], depth: { format: 'depth32float', depthWriteEnabled: true, depthCompare: 'greater' } });
  P.dragonput = makePass({ name: 'dragonput', topology: 'triangle-strip', binds: { tDrag: T2, tCl: T2, tCDist: T2, tDist: T2U }, code: V.dragonput, targets: [{ format: HDR, blend: { color: { srcFactor: 'one', dstFactor: 'one-minus-src-alpha' }, alpha: { srcFactor: 'zero', dstFactor: 'one' } } }] });
  P.down = makePass({ name: 'down', fs: 'down', binds: { tIn: T2 }, code: F + V.bloom, targets: [{ format: HDR }] });
  P.up = makePass({ name: 'up', fs: 'up', binds: { tIn: T2 }, code: F + V.bloom, targets: [{ format: HDR, blend: { color: { srcFactor: 'src-alpha', dstFactor: 'one-minus-src-alpha' }, alpha: { srcFactor: 'zero', dstFactor: 'one' } } }] });
  P.post = makePass({ name: 'post', binds: { tHdr: T2, tBloom: T2 }, code: F + V.post, targets: [{ format: FMT }] });
  await Promise.all(passes.map((p) => p.ready));
}
// noise, weather and land: made on the GPU once
async function bake() {
  const g = {}, N = WGSL.noisegen;
  texture('tNoise', 128, 128, 'rgba8unorm', { d: 128, mips: 6 }); texture('tWx', 1024, 1024, HDR, { mips: 8 });
  texture('tBlue', 64, 64, 'rgba8unorm'); queue.writeTexture({ texture: G['tBlue#'] }, blueNoise(), { bytesPerRow: 256 }, [64, 64]);
  texture('tLand0', 2048, 2048, HDR); texture('tLand1', 2048, 2048, HDR); texture('tLand', 2048, 2048, HDR, { mips: 11 }); texture('tMat', 2048, 2048, 'rgba8unorm', { mips: 11 }); texture('tRock', 1024, 1024, HDR, { mips: 10 }); texture('tScar', 2048, 1024, HDR, { rt: 1 });
  resizeless(); scene(0); uniforms(0);
  g.noise = makePass({ name: 'gen noise', compute: true, binds: { oNoise: 'texture_storage_3d<rgba8unorm,write>' }, code: N + WGSL.gen_noise });
  g.wx = makePass({ name: 'gen wx', compute: true, binds: { oWx: O2 }, code: N + WGSL.gen_wx });
  g.land = makePass({ name: 'gen land', compute: true, binds: { oLand: O2 }, code: N + WGSL.gen_land });
  g.gully = makePass({ name: 'gen gully', compute: true, binds: { tIn: T2, oOut: O2 }, code: N + WGSL.gen_gully });
  g.grad = makePass({ name: 'gen landgrad', compute: true, binds: { tIn: T2, oOut: O2, oMat: 'texture_storage_2d<rgba8unorm,write>' }, code: WGSL.gen_landgrad });
  g.rock = makePass({ name: 'gen rock', compute: true, binds: { oOut: O2 }, code: N + WGSL.gen_rock });
  g.mip8 = makePass({ name: 'mip8', compute: true, binds: { tIn: T2, oOut: 'texture_storage_2d<rgba8unorm,write>' }, code: WGSL.mip });
  g.mip = makePass({ name: 'mip', compute: true, binds: { tIn: T2, oOut: O2 }, code: WGSL.mip });
  g.mip3 = makePass({ name: 'mip3', compute: true, binds: { tIn: T3, oOut: 'texture_storage_3d<rgba8unorm,write>' }, code: WGSL.mip3 });
  await Promise.all(passes.map((p) => p.ready));
  const run = async (p, map, x, y, z) => { const e = device.createCommandEncoder(), c = e.beginComputePass(); c.setPipeline(p.pipe); c.setBindGroup(0, commonBG); c.setBindGroup(1, bindGroup(p, JSON.stringify(map), map)); c.dispatchWorkgroups(x, y, z || 1); c.end(); queue.submit([e.finish()]); await queue.onSubmittedWorkDone(); };
  await run(g.noise, { oNoise: 'tNoise@0' }, 32, 32, 32);
  for (let i = 1; i < 6; i++) { const n = max(1, 32 >> i); await run(g.mip3, { tIn: 'tNoise@' + (i - 1), oOut: 'tNoise@' + i }, n, n, n); }
  await run(g.wx, { oWx: 'tWx@0' }, 128, 128);
  await run(g.land, { oLand: 'tLand0' }, 256, 256);
  await run(g.gully, { tIn: 'tLand0', oOut: 'tLand1' }, 256, 256);
  await run(g.grad, { tIn: 'tLand1', oOut: 'tLand@0', oMat: 'tMat@0' }, 256, 256);
  await run(g.rock, { oOut: 'tRock@0' }, 128, 128);
  for (const n of ['tLand0', 'tLand1']) { vram -= G[n + '#'].bytes; G[n + '#'].destroy(); delete G[n + '#']; delete G[n]; }
  for (const [n, s, m, p] of [['tWx', 1024, 8, g.mip], ['tLand', 2048, 11, g.mip], ['tRock', 1024, 10, g.mip], ['tMat', 2048, 11, g.mip8]]) for (let i = 1; i < m; i++) await run(p, { tIn: n + '@' + (i - 1), oOut: n + '@' + i }, max(1, s >> (i + 3)), max(1, s >> (i + 3)));
  await readLand();
}
const resizeless = () => { if (!W) { W = 16; H = 7; CW = 8; CH = 4; } }; // uniforms are needed once before the first size is known
// a small copy of the land's heights for the scene code: strikes have to know where the ground is
async function readLand() {
  const n = 256, row = n * 8, b = device.createBuffer({ size: row * n, usage: GPUBufferUsage.COPY_DST | GPUBufferUsage.MAP_READ }), e = device.createCommandEncoder();
  e.copyTextureToBuffer({ texture: G['tLand#'], mipLevel: 3 }, { buffer: b, bytesPerRow: row }, [n, n]); queue.submit([e.finish()]); await b.mapAsync(GPUMapMode.READ);
  const h = new Uint16Array(b.getMappedRange()), half = (v) => { const s = v >> 15 ? -1 : 1, x = (v >> 10) & 31, m = v & 1023; return x ? s * Math.pow(2, x - 15) * (1 + m / 1024) : s * m * Math.pow(2, -24); };
  for (let i = 0; i < n * n; i++) LAND[i] = half(h[i * 4]); b.unmap(); b.destroy();
}
function resize(w, h) {
  if (w === W && h === H) return;
  W = max(16, w); H = max(16, h); CW = round(W / tier.div); CH = round(H / tier.div);
  canvas.width = W; canvas.height = H; ctx.configure({ device, format: FMT, alphaMode: 'opaque' });
  texture('tGround', W, H, HDR, { rt: 1 }); texture('tDist', W, H, 'r32float', { rt: 1 }); texture('depth', W, H, 'depth32float');
  texture('tCloud', CW, CH, HDR); texture('tCDist', CW, CH, HDR); texture('land0', W, H, HDR); texture('land1', W, H, HDR); texture('hist0', W, H, HDR); texture('hist1', W, H, HDR); texture('hdr', W, H, HDR, { rt: 1 });
  if (!G.tDrag) { texture('tDrag', 1536, 1536, HDR, { rt: 1 }); texture('dragMS', 1536, 1536, HDR, { samples: 4 }); texture('dragZ', 1536, 1536, 'depth32float', { samples: 4 }); }
  const [vx, vy, vz] = tier.vol; for (const n of ['tA0', 'tA1', 'tB0', 'tB1', 'tHaze']) texture(n, vx, vy, HDR, { d: vz });
  for (let i = 0; i < tier.bloom; i++) texture('bl' + i, max(1, W >> (i + 1)), max(1, H >> (i + 1)), HDR, { rt: 1 });
  dropBindGroups(); histReset = true;
}
function basis(prev) {
  const cy = cos(S.yaw), sy = sin(S.yaw), cp = cos(S.pitch), sp = sin(S.pitch), cr = cos(S.roll), sr = sin(S.roll);
  const fx = sy * cp, fy = sp, fz = cy * cp, rx = cy, rz = -sy;
  const ux = fy * rz, uy = fz * rx - fx * rz, uz = -fy * rx; // forward x right
  const tx = tan(S.hfov * 0.5 * DEG) * min(1, (W / H) / (3440 / 1440)), ty = tx * H / W; S.tx = tx;
  set4('cF', fx, fy, fz, 0); set4('cR', rx * cr + ux * sr, uy * sr, rz * cr + uz * sr, tx); set4('cU', ux * cr - rx * sr, uy * cr, uz * cr - rz * sr, ty);
  set4('cam', S.cx, S.ch, 0, 0);
}
function uniforms(t) {
  for (let i = 0; i < 16; i++) UD[UO.pcam + i] = UD[UO.cam + i]; // last frame's camera
  basis();
  if (histReset) for (let i = 0; i < 16; i++) UD[UO.pcam + i] = UD[UO.cam + i];
  UD[UO.pcam + 2] = histReset ? 0 : lastFlown - S.flown; lastFlown = S.flown;
  // field order of pcam.. follows cam, cR, cU, cF
  set4('res', W, H, 1 / W, 1 / H); set4('cres', CW, CH, 1 / CW, 1 / CH);
  const j = JIT[frameNo & 3]; set4('jit', j[0], j[1], fract(frameNo * 0.61803398875), 2 * UD[UO.cU + 3] / H * 1.5);
  set4('num', S.nL, S.nH, S.nM, histReset ? 1 : 0);
  for (const n in TILES) { const q = TILES[n], p = LOOP ? q[0] : q[1]; set4(n, 1 / p, fract(S.flown / p), fract(t / CYCLE * q[2]), p); }
  copy('cl', S.cl); copy('key', S.key); copy('keyC', S.keyC); copy('moon', S.moon, S.moonR); copy('moonC', S.moonC); copy('amb', S.amb); copy('bou', S.bou); copy('haz', S.haz); copy('hazC', S.hazC);
  copy('skyC', S.sky); copy('glow', S.glow); set4('belt', S.belt, 0, 0, 0); { const p = 2 * (LOOP ? TILES.n2[0] : TILES.n2[1]); set4('veil', S.veil, fract(S.flown / p), S.nP, 0); } set4('film', S.exposure * settings.brightness, S.bloom, 0, 0); copy('lift', S.lift);
  const lu = S.flown * LAY[1] / 96, lv = S.flown * LAY[0] / 96; set4('lay', LAY[0], LAY[1], fract(lu), fract(lv));
  const gj = GJ[frameNo & 7]; set4('gjit', gj[0] * 2 / W, gj[1] * 2 / H, 2 * UD[UO.cU + 3] / H, 0); copy('lit', S.lit); set4('tim', TAU * fract(t / CYCLE), S.tc, 0, mod(t, CYCLE)); UD.set(S.openA, UO.openA); UD.set(S.openB, UO.openB); set4('mstat', S.crack, 0, 0.25 / settings.fps, 0); copy('flare', S.flare); set4('flareB', S.flareAge, D.on ? D.seen : 0, S.burst, S.flareSeed); UD.set(S.tear, UO.tear); UD.set(S.shock, UO.shock);
  if (D.on) { const o = UO.cF, r = UO.cR, q = UO.cU, dx = D.x - S.cx, dy = D.y - S.ch, w = max(dx * UD[o] + dy * UD[o + 1] + D.z * UD[o + 2], 0.1), ty = UD[q + 3]; // the square of the screen it is drawn in
    set4('drag', (dx * UD[r] + dy * UD[r + 1] + D.z * UD[r + 2]) / (w * ty), (dx * UD[q] + dy * UD[q + 1] + D.z * UD[q + 2]) / (w * ty), 1.62 * DRAGON / (w * ty), w); queue.writeBuffer(dbo, 0, DG); }
  UD.set(S.HA, UO.holeA); UD.set(S.HB, UO.holeB);
  queue.writeBuffer(ubo, 0, UD); if (S.nL) queue.writeBuffer(lbo, 0, S.L, 0, S.nL * 8); if (S.nM) queue.writeBuffer(mbo, 0, S.M, 0, S.nM * 12);
  if (S.nC) queue.writeBuffer(cbo, 0, S.C, 0, S.nC * 8); if (S.nP) queue.writeBuffer(pbo, 0, S.P, 0, S.nP * 12);
}
const TNAMES = ['light', 'haze', 'ground', 'cloud', 'resolve', 'compose', 'bloom', 'post', 'gtaa'];
const tsw = (i) => timing && hasTS ? { querySet: qset, beginningOfPassWriteIndex: i * 2, endOfPassWriteIndex: i * 2 + 1 } : undefined;
function compute(e, ti, p, key, map, x, y, z) {
  const c = e.beginComputePass({ timestampWrites: tsw(ti) }); c.setPipeline(p.pipe); c.setBindGroup(0, commonBG); c.setBindGroup(1, bindGroup(p, key, map)); c.dispatchWorkgroups(x, y, z || 1); c.end();
}
const att = (view, load) => ({ view, loadOp: load || 'clear', storeOp: 'store', clearValue: [0, 0, 0, 0] });
function draw(t) {
  scene(t); uniforms(t);
  const e = device.createCommandEncoder(), [vx, vy, vz] = tier.vol, a = frameNo & 1, cl = 'hist' + (1 - a);
  compute(e, 0, P.light, 'a', null, ceil(vx / 4), ceil(vy / 4), ceil(vz / 4));
  compute(e, 1, P.haze, 'a', null, ceil(vx / 8), ceil(vy / 8));
  let r = e.beginRenderPass({ colorAttachments: [att(G.tScar)] }); r.setBindGroup(0, commonBG);
  if (S.nC) { r.setPipeline(P.scar.pipe); r.setBindGroup(1, bindGroup(P.scar, 'a')); r.draw(4, S.nC); } r.end();
  r = e.beginRenderPass({ colorAttachments: [att(G.tGround), att(G.tDist)], depthStencilAttachment: { view: G.depth, depthClearValue: 0, depthLoadOp: 'clear', depthStoreOp: 'discard' }, timestampWrites: tsw(2) });
  r.setPipeline(P.ground.pipe); r.setBindGroup(0, commonBG); r.setBindGroup(1, bindGroup(P.ground, 'a')); r.draw(2602, 1100); r.end();
  const land = 'land' + (1 - a); compute(e, 8, P.gtaa, 'g' + a, { tHist: 'land' + a, oOut: land }, ceil(W / 8), ceil(H / 8));
  compute(e, 3, P.cloud, 'a', { oCloud: 'tCloud', oCDist: 'tCDist' }, ceil(CW / 8), ceil(CH / 8));
  compute(e, 4, P.resolve, 'r' + a, { tHist: 'hist' + a, oHist: cl }, ceil(W / 8), ceil(H / 8));
  if (D.on) {
    r = e.beginRenderPass({ colorAttachments: [{ view: G.dragMS, resolveTarget: G.tDrag, loadOp: 'clear', storeOp: 'discard', clearValue: [0, 0, 0, 0] }], depthStencilAttachment: { view: G.dragZ, depthClearValue: 0, depthLoadOp: 'clear', depthStoreOp: 'discard' } });
    r.setBindGroup(0, commonBG); r.setPipeline(P.dragon.pipe); r.setBindGroup(1, bindGroup(P.dragon, 'a')); r.setIndexBuffer(dib, 'uint16'); for (let q = 0; q < 4; q++) r.drawIndexed(dragonI.length, 1, 0, q * DV, q); r.end();
  }
  r = e.beginRenderPass({ colorAttachments: [att(G.hdr)], timestampWrites: tsw(5) });
  r.setBindGroup(0, commonBG); r.setPipeline(P.compose.pipe); r.setBindGroup(1, bindGroup(P.compose, 'c' + a, { tCl: cl, tLandC: land })); r.draw(3);
  if (D.on) { r.setPipeline(P.dragonput.pipe); r.setBindGroup(1, bindGroup(P.dragonput, 'd' + a, { tCl: cl })); r.draw(4); }
  if (S.nM) { r.setPipeline(P.meteor.pipe); r.setBindGroup(1, bindGroup(P.meteor, 'm' + a, { tCl: cl })); r.draw(4, S.nM); }
  if (S.nP) { r.setPipeline(P.arcs.pipe); r.setBindGroup(1, bindGroup(P.arcs, 'e' + a, { tCl: cl })); r.draw(26, S.nP * 30);
    r.setPipeline(P.sparks.pipe); r.setBindGroup(1, bindGroup(P.sparks, 's' + a, { tCl: cl })); for (let i = 0; i < S.nP; i++) if (S.P[i * 12 + 6] > 0 && S.P[i * 12 + 11] > 0.02) r.draw(4, 2600, 0, i * 2600); }
  r.end();
  const nb = tier.bloom;
  for (let i = 0; i < nb; i++) { r = e.beginRenderPass({ colorAttachments: [att(G['bl' + i])], timestampWrites: i ? undefined : tsw(6) }); r.setBindGroup(0, commonBG); r.setPipeline(P.down.pipe); r.setBindGroup(1, bindGroup(P.down, i, { tIn: i ? 'bl' + (i - 1) : 'hdr' })); r.draw(3); r.end(); }
  for (let i = nb - 1; i > 0; i--) { r = e.beginRenderPass({ colorAttachments: [att(G['bl' + (i - 1)], 'load')] }); r.setBindGroup(0, commonBG); r.setPipeline(P.up.pipe); r.setBindGroup(1, bindGroup(P.up, i, { tIn: 'bl' + i })); r.draw(3); r.end(); }
  r = e.beginRenderPass({ colorAttachments: [att(ctx.getCurrentTexture().createView())], timestampWrites: tsw(7) });
  r.setBindGroup(0, commonBG); r.setPipeline(P.post.pipe); r.setBindGroup(1, bindGroup(P.post, 'p', { tHdr: 'hdr', tBloom: 'bl0' })); r.draw(3); r.end();
  if (timing && hasTS) { e.resolveQuerySet(qset, 0, NPASS * 2, qbuf, 0); e.copyBufferToBuffer(qbuf, 0, qread, 0, NPASS * 16); }
  queue.submit([e.finish()]); frameNo++; histReset = false;
}
const ceil = Math.ceil;
