// ---- the scene: everything on screen from scene time and seed. Writes into fixed arrays, allocates nothing.
const LOOP = Q.get('loop') === '1', SEED = +(Q.get('seed') || 7) | 0;
const CYCLE = 240, SPEED = 0.4, LAP = CYCLE * SPEED; // s, km/s, km flown in a cycle
const MAXL = 96, MAXM = 512, MAXH = 8, MAXC = 256, MAXP = 80; // cloud.wgsl, light.wgsl and ground.wgsl loop to the same limits
const DROP = [0, 0, 0, 0, 0]; // what found its list full: anything above 0 shows as things popping in and out (tools/set.mjs prints it)
const S = {
  flown: 0, cx: 0, ch: 12, yaw: 0, pitch: 0, roll: 0, hfov: 75, tc: 0, belt: 0,
  nL: 0, nM: 0, nH: 0, nC: 0, nP: 0,
  L: new Float32Array(MAXL * 8), M: new Float32Array(MAXM * 12), HA: new Float32Array(MAXH * 4), HB: new Float32Array(MAXH * 4),
  C: new Float32Array(MAXC * 8), P: new Float32Array(MAXP * 12),
  key: new Float32Array(3), keyC: new Float32Array(3), moon: new Float32Array(3), moonR: 7.5 * DEG, moonC: new Float32Array(4),
  amb: new Float32Array(3), bou: new Float32Array(3), hazC: new Float32Array(3), haz: new Float32Array(4), sky: new Float32Array(3), glow: new Float32Array(4),
  cl: new Float32Array([15, 0.06, 0, 0.30]), lift: new Float32Array([0.0040, 0.0042, 0.0062]), exposure: 1, bloom: 0.10, veil: 0.05, lit: new Float32Array([1, 1, 1]), openA: new Float32Array(12), openB: new Float32Array(12), crack: 0, spark: 0, ring: new Float32Array(12), ringB: new Float32Array(12),
};
const put = (a, x, y, z, w) => { a[0] = x; a[1] = y; a[2] = z; if (w !== undefined) a[3] = w; };
const lerp3 = (a, k, x, y, z) => { a[0] = mix(a[0], x, k); a[1] = mix(a[1], y, k); a[2] = mix(a[2], z, k); };
const aim = (a, azDeg, elDeg) => { const c = cos(elDeg * DEG); put(a, sin(azDeg * DEG) * c, sin(elDeg * DEG), cos(azDeg * DEG) * c); };
// altitude above the curved ground to y in the camera's frame
const yAt = (alt, x, z) => alt - ((x - S.cx) * (x - S.cx) + z * z) / (2 * (1500 + alt));
function light(x, y, z, r0, r, g, b, range) {
  if (S.nL >= MAXL) { DROP[0]++; return; } const o = S.nL++ * 8, a = S.L;
  a[o] = x; a[o + 1] = y; a[o + 2] = z; a[o + 3] = r0; a[o + 4] = r; a[o + 5] = g; a[o + 6] = b; a[o + 7] = range;
}
function meteor(x, y, z, rad, dx, dy, dz, len, bright, tm, seed, path, speed) { // d: unit direction of flight
  if (S.nM >= MAXM) { DROP[1]++; return; } const o = S.nM++ * 12, a = S.M;
  a[o] = x; a[o + 1] = y; a[o + 2] = z; a[o + 3] = rad; a[o + 4] = x - dx * len; a[o + 5] = y - dy * len; a[o + 6] = z - dz * len; a[o + 7] = seed;
  a[o + 8] = bright; a[o + 9] = tm; a[o + 10] = path; a[o + 11] = 0.5 * speed / settings.fps;
}
function well(x, z, r, lean) { // an opening through the overcast, leaning along x
  if (S.nH >= MAXH) { DROP[2]++; return; } const o = S.nH++ * 4, a = S.HA, b = S.HB;
  a[o] = x - lean * 2; a[o + 1] = yAt(12, x, z); a[o + 2] = z; a[o + 3] = r * 1.1; b[o] = x + lean * 10; b[o + 1] = yAt(25, x, z); b[o + 2] = z + lean * 3; b[o + 3] = r;
}
function crater(x, z, R, age, seed) { if (S.nC >= MAXC) { DROP[3]++; return; } const o = S.nC++ * 8, a = S.C; a[o] = x; a[o + 1] = z; a[o + 2] = R; a[o + 3] = age; a[o + 4] = seed; a[o + 5] = 0; }
function smoke(x, y, z, R, age, seed, dx, dy, dz, speed, left) { // left: km still to go to the ground
  if (S.nP >= MAXP) { DROP[4]++; return; } const o = S.nP++ * 12, a = S.P; a[o] = x; a[o + 1] = y; a[o + 2] = z; a[o + 3] = R; a[o + 4] = age; a[o + 5] = seed; a[o + 6] = -1; a[o + 7] = left; a[o + 8] = dx; a[o + 9] = dy; a[o + 10] = dz; a[o + 11] = speed; }
function plume(x, z, R, age, seed, h0, pil) { if (S.nP >= MAXP) { DROP[4]++; return; } const o = S.nP++ * 12, a = S.P; a[o] = x; a[o + 1] = yAt(h0, x, z); a[o + 2] = z; a[o + 3] = R; a[o + 4] = age; a[o + 5] = seed; a[o + 6] = mix(1.5 * R, 6.5 + 7 * R, pil); a[o + 7] = seed * 2 - 0.7; a[o + 8] = h0; a[o + 11] = pil;
  // the box the march looks in, from the same towers plume.wgsl builds: highest point over the sea, reach along the ground
  const quick = 1 + 0.9 * pil, out = 1 - exp(-age * quick / 9), up = (1 - exp(-age * quick / 7)) * (1 + age * 0.010); let top = 0;
  for (let i = 0; i < 6; i++) { const s1 = mod(seed * 13.7 + i * 0.381, 1), s2 = mod(seed * 7.3 + i * 0.617, 1); top = max(top, (0.9 + 1.7 * s2 * s2) * (1.25 - 0.55 * s1) * up + 1.18 * (0.34 + (0.46 + 0.50 * s2) * out)); }
  top = max((top + 1.15) * R, a[o + 6] * 1.32 + 0.5 * R); a[o + 9] = h0 + top; a[o + 10] = R * (2.4 + 3.9 * out) + Math.abs(a[o + 7]) * 0.0064 * age * top; }

// the land tile lies at a slant in the live scene, so every lap crosses new ground; straight in the loop
const LAY = LOOP ? [1, 0] : [0.97547, 0.22014], LAND = new Float32Array(256 * 256);
function landAt(x, z) { // height at a place given in the camera's frame of this moment
  const w = z + S.flown, a = mod((x * LAY[0] + w * LAY[1]) / 96, 1) * 256 - 0.5, b = mod((-x * LAY[1] + w * LAY[0]) / 96, 1) * 256 - 0.5, i = floor(a), j = floor(b), f = a - i, g = b - j;
  const p = LAND[(j & 255) * 256 + (i & 255)], q = LAND[(j & 255) * 256 + ((i + 1) & 255)], r = LAND[((j + 1) & 255) * 256 + (i & 255)], s = LAND[((j + 1) & 255) * 256 + ((i + 1) & 255)];
  return mix(mix(p, q, f), mix(r, s, f), g);
}
// ---- where in the cycle: the belt's centre starts 230 km ahead and comes 1.5 km closer every second
const HOLD = { dark: 34, approach: 108, rain: 152, burnt: 208 };
const beltAt = (tc) => 230 - 1.5 * tc;
const hotAt = (b) => smooth(100, 25, b) * smooth(-62, -22, b);
const cycleTime = (t) => { const h = HOLD[Q.get('phase') || settings.phase]; return h === undefined ? mod(t, CYCLE) : h; };
// repeats with the cycle in the loop, never in the live scene
const slotId = (k, perCycle) => LOOP ? mod(k, perCycle) : k;

// ---- strikes. Each stream cuts time into slots; a slot's hash says whether something falls in it, where and how large.
// All positions are taken at the moment of impact and drift towards us with the flight after it.
function strike(x, z, R, age, seed, dx, dy, dz, speed) {
  let zNow = z - SPEED * age;
  if (zNow < -20 || zNow > 260) return;
  // of three places close together the lowest: strikes land in valleys and on plains, not inside a mountain
  const x1 = x + 2.6 * R + 1.5, z1 = zNow + 2.2, x2 = x - 2.6 * R - 1.5, h = landAt(x, zNow), h1 = landAt(x1, z1), h2 = landAt(x2, z1); let h0 = h;
  if (h1 < h0 - 0.15) { h0 = h1; x = x1; zNow = z1; } if (h2 < h0 - 0.15) { h0 = h2; x = x2; zNow = z1; }
  if (age < 0) { // falling
    const s = -age * speed, px = x - dx * s, py = yAt(h0 + 0.1, x, zNow) - dy * s, pz = zNow - dz * s, alt = py + (px * px + pz * pz) / 3024;
    if (alt > 46) return;
    const rad = (z < 62 ? 0.17 : 0.075) * R + 0.02, fade = smooth(46, 34, alt), len = z < 62 ? 3 + 5.5 * R : 3.2 + 4.5 * R;
    meteor(px, py, pz, rad, dx, dy, dz, len, 30 * fade, age + 60, seed, -s, speed);
    if (z < 62 && R > 0.6) smoke(px, py, pz, R, 0, seed, dx, dy, dz, speed, s);
    const I = 38 * R * R * fade;
    if (z < 70 || R > 0.8) light(px, py, pz, 0.7 + 0.5 * R, I, I * 0.42, I * 0.15, 16 + 16 * R);
    return;
  }
  // under the rain some of the larger ones raise a column of fire that stands for a quarter of a minute
  const pil = z > 42 && x > -0.36 * z && R > 0.60 && mod(seed * 5.3, 1) < 0.8 ? smooth(0.25, 0.7, HOLD_ON ? HOT : hotAt(beltAt(mod(S.tc - age, CYCLE)))) : 0;
  // the flash builds, spreads and dies down over about ten seconds
  const rise = 1 - exp(-Math.pow(age / (0.35 + 0.0085 * z), 1.6)), fall = mix(exp(-age / (4.2 + 1.6 * R)), 0.75 * smooth(18, 7, age), pil) + (z < 70 ? 1.3 * exp(-age / 0.7) : 0), I = mix(210, 520, smooth(28, 100, z)) * (1 - 0.35 * HOT) * Math.pow(R, 1.6) * rise * fall;
  const last = z < 70 || R > 0.8 ? 38 * R * R * exp(-age / 0.45) : 0, sum = I + last; // the meteor's own light fades while the flash builds, so there is no dark frame between
  if (sum > 0.5) { const hl = h0 + 0.5 + ((z > 95 ? 1.3 : 3.2) + 4.5 * pil) * R * (1 - exp(-age / mix(5, 2, pil))), k = 1 - exp(-age / 0.45);
    light(x, yAt(hl, x, zNow), zNow, mix(0.7 + 0.5 * R, 1.2 + 2.2 * R, k), sum, I * (0.37 - 0.18 * min(age / 5, 1)) + last * 0.42, I * (0.095 - 0.062 * min(age / 5, 1)) + last * 0.15, mix(16 + 16 * R, (34 + 24 * R) * (z > 95 ? 0.80 : 1), k)); }
  if (age < 44 && zNow > 5) plume(x, zNow, R, age, seed, h0, pil);
  if (age < 20 && z < 62 && R > 0.6) smoke(x, yAt(h0 + 0.1, x, zNow), zNow, R, age, seed, dx, dy, dz, speed, 0);
  if (zNow > 6 && zNow < 200) crater(x, zNow, R * 0.62, age, seed);
}
function rain(t, tc0) { // the belt's steady rain: a slot a second
  const n = floor(t);
  for (let k = n + 12; k > n - 230; k--) {
    const id = slotId(k, 240), ts = k + hash(id, SEED, 11), tc = HOLD_ON ? tc0 : mod(ts, CYCLE), b = beltAt(tc), age = t - ts;
    const want = 0.85 * settings.activity * smooth(118, 40, b) * smooth(-52, -20, b);
    if (hash(id, SEED, 12) > want) continue;
    const z = clamp(b + (hash(id, SEED, 13) - 0.5) * 80, 34, 125) + 6 * hash(id, SEED, 14), u = hash(id, SEED, 15) * 1.9 - 0.82; // fewer on the left, where icons sit
    if (u < -0.4 && hash(id, SEED, 16) < 0.6) continue;
    const sz = hash(id, SEED, 17), R = 0.45 + 1.15 * sz * sz * sz, az = -0.5 + 0.5 * hash(id, SEED, 18), n1 = 1 / sqrt(az * az + 1 + 0.04);
    strike(u * z * 0.78, z, R, age, hash(id, SEED, 19), az * n1, -n1, -0.2 * n1, z * (0.122 + 0.045 * hash(id, SEED, 20))); // the pace on screen is what is held: 0.10 to 0.15 of a 16:9 frame a second
  }
}
function barrage(t, tc0) { // far off, in groups along one stretch of the horizon, with silence between
  const D = 24, n = floor(t / D);
  for (let k = n + 1; k > n - 5; k--) {
    const id = slotId(k, 10), tg = k * D + 1.5 + 4 * hash(id, SEED, 31), tcg = HOLD_ON ? tc0 : mod(tg, CYCLE), b = beltAt(tcg);
    if (b < 96 && b > -128) continue;
    const m = 3 + floor(3.99 * hash(id, SEED, 32)), side = hash(id, SEED, 33) * 1.5 - 0.62; let ts = tg;
    for (let i = 0; i < m; i++) {
      ts += i ? 2 + 4 * hash(id, i, 34 + SEED) : 0;
      const z = clamp(b > 0 ? b - 30 + 34 * hash(id, i, 35 + SEED) : 205, 118, 208), u = side + 0.34 * (hash(id, i, 36 + SEED) - 0.5), R = 1.3 + 1.0 * hash(id, i, 37 + SEED);
      strike(u * z * 0.72, z, R, t - ts, hash(id, i, 38 + SEED), -0.28, -0.95, -0.1, z * 0.12);
    }
  }
}
// ---- wells in the overcast, fixed over the ground; near meteors come down through them
const WELL_EVERY = 24, WELLS = 4; // km between them along the flight, wells a lap
const wellX = (i) => (hash(slotId(i, WELLS), SEED, 51) * 1.5 - 0.55) * 13, wellR = (i) => 2.6 + 2.2 * hash(slotId(i, WELLS), SEED, 52), wellZ = (i) => (i + 0.2 + 0.6 * hash(slotId(i, WELLS), SEED, 53)) * WELL_EVERY;
const wellLean = (i) => (hash(slotId(i, WELLS), SEED, 54) < 0.6 ? 1 : -1) * (0.22 + 0.30 * hash(slotId(i, WELLS), SEED, 55));
function wells() { const i0 = floor(S.flown / WELL_EVERY); for (let i = i0; i < i0 + 7; i++) { const z = wellZ(i) - S.flown; if (z > -8) well(wellX(i), z, wellR(i) * (1 + max(z, 0) * 0.006), wellLean(i)); } }
function near(t, tc0) { // large ones close by, each through a well
  const D = 10, n = floor(t / D);
  for (let k = n + 1; k > n - 12; k--) {
    const id = slotId(k, 24), ts = k * D + 2 + 6 * hash(id, SEED, 61), tc = HOLD_ON ? tc0 : mod(ts, CYCLE), b = beltAt(tc);
    const want = settings.activity * (b > 110 ? 0.30 : b > 45 ? 0.45 : b > -45 ? 1 : 0.12);
    if (hash(id, SEED, 62) > want) continue;
    // the well that will be 16 to 40 km ahead at that moment
    const at = SPEED * ts + S0, i = floor((at + 16 + 10 * hash(id, SEED, 63)) / WELL_EVERY), zw = wellZ(i) - at, w = zw > 13 ? i : i + 1, z = wellZ(w) - at, lean = wellLean(w);
    const R = 0.75 + 0.55 * hash(id, SEED, 64), n1 = 1 / sqrt(1 + lean * lean * 1.1), dx = -lean * n1, dy = -n1, dz = -0.3 * lean * n1, down = 18 / n1;
    strike(wellX(w) + dx * down + (hash(id, SEED, 65) - 0.5) * 2, z + dz * down, R, t - ts, hash(id, SEED, 66), dx, dy, dz, 7.4);
  }
}
function embers(t, tc0) { // tiny ones, far away, always falling into the belt
  const D = 0.2, n = floor(t / D);
  for (let k = n; k > n - 60; k--) {
    const id = slotId(k, 1200), ts = k * D, tc = HOLD_ON ? tc0 : mod(ts, CYCLE), b = beltAt(tc), age = t - ts;
    const z = b > 60 ? clamp(b - 40 + 60 * hash(id, SEED, 71), 105, 190) : b > -60 ? 60 + 120 * hash(id, SEED, 71) : 185;
    if (hash(id, SEED, 72) > settings.activity * (b > 60 ? mix(0.22, 0.8, smooth(200, 90, b)) : b > -60 ? 1 : 0.25)) continue;
    const u = (hash(id, SEED, 73) * 2 - 1) * (0.55 + 0.45 * hash(id, SEED, 74)), x = u * z * 0.85 + 6, v = 1.5 + 1.4 * hash(id, SEED, 75), alt = 15 - v * age;
    if (alt < 0.2) continue;
    const az = -0.32, n1 = 1 / sqrt(1 + az * az), k2 = smooth(0, 1.2, age) * smooth(0.2, 1.5, alt), r = z * (0.00045 + 0.00055 * hash(id, SEED, 76));
    meteor(x + az * v * age, yAt(alt, x, z), z - SPEED * age, r, az * n1, -n1, 0, r * 13, 16 * k2, age, hash(id, SEED, 77), 0, v);
  }
}
// an opening through the overcast as seen from here: direction, half width and height in degrees, how far open
function opening(i, az, el, w, h, on, seed) { const o = i * 4, a = S.openA, b = S.openB; a[o] = cos(az * DEG); a[o + 1] = sin(az * DEG); a[o + 2] = sin(el * DEG); a[o + 3] = seed; b[o] = w * DEG; b[o + 1] = h * DEG; b[o + 2] = on; b[o + 3] = seed * 3.1; }
// ---- rings: broken circles of cold light above the overcast. Each charges, burns a hole through it, pours meteors and gutters out
const RINGS = [[86, -25, 104], [104, 32, 98], [121, -14, 92], [143, 38, 88], [160, -22, 84]]; // s into the cycle, km across, km ahead
const RING_ALT = 29;
function ring(t, t0, id, slot, x0, z0) { // slot: its place in the lists, fixed for its whole life
  const a = t - t0, life = 24; if (a < 0 || a > 270) return;
  const x = x0 + 14 * (hash(id, SEED, 82) - 0.5), z = z0 - SPEED * a;
  if (a < life) {
    const on = smooth(0, 4.5, a) * (1 - smooth(19, life, a)) * mix(1, 0.72, smooth(4, 7, a)), o = slot * 4, I = 260 * on;
    S.ring[o] = x; S.ring[o + 1] = z; S.ring[o + 2] = 12; S.ring[o + 3] = on; S.ringB[o] = hash(id, SEED, 83) * 60;
    light(x, yAt(25, x, z), z, 9, I * 0.30, I * 0.32, I, 44);
    opening(slot + 1, atan2(x - S.cx, z) / DEG, 180 / PI * ((RING_ALT - S.ch) / z - z / 3000), 15.0, 11.5, smooth(2.5, 8, a) * (1 - smooth(20.5, 24, a)), S.ringB[o] * 0.1);
  }
  for (let k = 0; k < 9; k++) { // what pours out of it lives on after the ring has gone out
    const ts = 4.5 + 1.6 * k + hash(id * 16 + k, SEED, 84), age = a - ts; if (age < -4 || age > 230) continue;
    const u = hash(id * 16 + k, SEED, 85) * TAU, r = 7 * sqrt(hash(id * 16 + k, SEED, 86));
    strike(x + r * cos(u) - 4, z + SPEED * age + r * sin(u), 0.6 + 0.8 * hash(id * 16 + k, SEED, 87), age, hash(id * 16 + k, SEED, 88), -0.22, -0.97, -0.08, 12);
  }
}
function rings(t, tc) {
  S.ring.fill(0); S.openB.fill(0);
  if (HOLD_ON) { // held on one phase: a ring every 24 s while that phase has rings
    if (tc > 84 && tc < 178) for (let k = floor(t / 24), j = k; j > k - 12; j--) { const q = RINGS[mod(j, 5)]; ring(t, j * 24, j * 8, mod(j, 2), q[1], q[2]); }
    return;
  }
  for (let c = floor(t / CYCLE), j = c; j > c - 2; j--) for (let i = 0; i < RINGS.length; i++) { const q = RINGS[i], id = slotId(j, 1) * 8 + i; ring(t, j * CYCLE + q[0] + 3 * hash(id, SEED, 81), id, i & 1, q[1], q[2]); }
}
let HOLD_ON = false, HOT = 0; const S0 = +(Q.get('at') || 0);
function scene(t) {
  HOLD_ON = HOLD[Q.get('phase') || settings.phase] !== undefined;
  const tc = cycleTime(t), b = beltAt(tc), w = TAU / CYCLE; S.tc = tc; S.belt = b; S.nL = S.nM = S.nH = S.nC = S.nP = 0;
  S.flown = S0 + SPEED * t; S.exposure = 1.18 + 0.60 * smooth(110, 40, b) * smooth(-75, -35, b);
  // ---- camera: level flight, a slow drift, the horizon 30% down over dark and burnt land and 60% down under the rain
  S.cx = 2.2 * sin(w * t) + 0.7 * sin(3 * w * t + 1); S.ch = 11.6 + 0.35 * sin(2 * w * t + 2); S.yaw = (1.6 * sin(w * t + 4) + 0.6 * sin(4 * w * t)) * DEG; S.roll = (1.5 * sin(2 * w * t + 0.5) + 0.7 * sin(5 * w * t)) * DEG;
  const up = smooth(74, 132, tc) * (1 - smooth(172, 222, tc)), line = 0.30 + 0.30 * up, ty = tan(37.5 * DEG) * 1440 / 3440;
  S.pitch = -Math.acos(1500 / (1500 + S.ch)) - Math.atan((1 - 2 * line) * ty); if (Q.get('pitch')) S.pitch = +Q.get('pitch') * DEG;
  // ---- cold light from above, the same through the whole cycle; the belt adds the warm
  const hot = hotAt(b), after = b < 0 ? smooth(0, -45, b) : 0; HOT = hot;
  aim(S.key, -62, 27); put(S.keyC, 0.037, 0.061, 0.113);
  put(S.amb, 0.0088, 0.0116, 0.0226); put(S.bou, 0.0046, 0.0058, 0.0108); put(S.sky, 0.034, 0.058, 0.112);
  put(S.haz, 0.030, 1.5, 0, 0.0056); put(S.hazC, 0.0215, 0.0222, 0.0430); S.veil = 0.012; put(S.lit, 4.3, 3.4, 0.6);
  // ---- the moon: a glow in the overcast, its lower edge, then all of it; the shell cracks, and it leaves upwards, still burning
  const rise = smooth(80, 104, tc) * (1 - smooth(184, 202, tc)), full = smooth(98, 124, tc), away = 17 * smooth(166, 214, tc); S.crack = 0.92 * smooth(114, 164, tc); S.spark = rise * (0.5 + 0.5 * sin(5 * TAU * t / 20) * sin(3 * TAU * t / 16));
  aim(S.moon, 7.5, 4.6 + away); const mb = rise * (1.25 + 0.45 * S.crack), wr = mix(0.80, 0.72, S.crack); put(S.moonC, wr * mb, mix(0.070, 0.125, S.crack) * mb, mix(0.062, 0.032, S.crack) * mb, smooth(80, 84, tc) * (1 - smooth(204, 214, tc)));

  lerp3(S.amb, hot * 0.8, 0.0105, 0.0062, 0.0100); lerp3(S.bou, hot * 0.8, 0.0150, 0.0052, 0.0050); lerp3(S.hazC, hot * 0.7, 0.030, 0.0100, 0.0065); lerp3(S.sky, hot, 0.050, 0.017, 0.016);
  const gl = hot * 0.55 + after * 0.62 * smooth(-150, -60, b); put(S.glow, 1.0 * gl, 0.140 * gl, 0.020 * gl, gl);
  rings(t, tc); opening(0, 7.5, mix(-3.6, 4.4, full) + away, mix(8.5, 10.4, full), mix(3.0, 10.0, full), smooth(0.02, 0.6, rise), 0.4); wells(); near(t, tc); rain(t, tc); barrage(t, tc); embers(t, tc);
}
