// ---- the scene: everything on screen from scene time and seed. Writes into fixed arrays, allocates nothing.
const LOOP = Q.get('loop') === '1', SEED = +(Q.get('seed') || 7) | 0;
const CYCLE = 240, SPEED = 0.4, LAP = CYCLE * SPEED; // s, km/s, km flown in a cycle
const MAXL = 48, MAXM = 512, MAXH = 8, MAXC = 160, MAXP = 24;
const S = {
  flown: 0, cx: 0, ch: 12, yaw: 0, pitch: 0, roll: 0, hfov: 75, tc: 0, belt: 0,
  nL: 0, nM: 0, nH: 0, nC: 0, nP: 0,
  L: new Float32Array(MAXL * 8), M: new Float32Array(MAXM * 12), HA: new Float32Array(MAXH * 4), HB: new Float32Array(MAXH * 4),
  C: new Float32Array(MAXC * 8), P: new Float32Array(MAXP * 8),
  key: new Float32Array(3), keyC: new Float32Array(3), moon: new Float32Array(3), moonR: 7.5 * DEG, moonC: new Float32Array(4),
  amb: new Float32Array(3), bou: new Float32Array(3), hazC: new Float32Array(3), haz: new Float32Array(4), sky: new Float32Array(3), glow: new Float32Array(4),
  cl: new Float32Array([15, 0.06, 0, 0.30]), lift: new Float32Array([0.0040, 0.0042, 0.0062]), exposure: 1, bloom: 0.10, veil: 0.05, lit: new Float32Array([1, 1, 1]),
};
const put = (a, x, y, z, w) => { a[0] = x; a[1] = y; a[2] = z; if (w !== undefined) a[3] = w; };
const lerp3 = (a, k, x, y, z) => { a[0] = mix(a[0], x, k); a[1] = mix(a[1], y, k); a[2] = mix(a[2], z, k); };
const aim = (a, azDeg, elDeg) => { const c = cos(elDeg * DEG); put(a, sin(azDeg * DEG) * c, sin(elDeg * DEG), cos(azDeg * DEG) * c); };
// altitude above the curved ground to y in the camera's frame
const yAt = (alt, x, z) => alt - ((x - S.cx) * (x - S.cx) + z * z) / (2 * (1500 + alt));
function light(x, y, z, r0, r, g, b, range) {
  if (S.nL >= MAXL) return; const o = S.nL++ * 8, a = S.L;
  a[o] = x; a[o + 1] = y; a[o + 2] = z; a[o + 3] = r0; a[o + 4] = r; a[o + 5] = g; a[o + 6] = b; a[o + 7] = range;
}
function meteor(x, y, z, rad, dx, dy, dz, len, bright, tm, seed, path) { // d: unit direction of flight
  if (S.nM >= MAXM) return; const o = S.nM++ * 12, a = S.M;
  a[o] = x; a[o + 1] = y; a[o + 2] = z; a[o + 3] = rad; a[o + 4] = x - dx * len; a[o + 5] = y - dy * len; a[o + 6] = z - dz * len; a[o + 7] = seed;
  a[o + 8] = bright; a[o + 9] = tm; a[o + 10] = path; a[o + 11] = 0;
}
function well(x, z, r, lean) { // an opening through the overcast, leaning along x
  if (S.nH >= MAXH) return; const o = S.nH++ * 4, a = S.HA, b = S.HB;
  a[o] = x - lean * 2; a[o + 1] = yAt(12, x, z); a[o + 2] = z; a[o + 3] = r * 1.1; b[o] = x + lean * 10; b[o + 1] = yAt(25, x, z); b[o + 2] = z + lean * 3; b[o + 3] = r;
}
function crater(x, z, R, age, seed) { if (S.nC >= MAXC) return; const o = S.nC++ * 8, a = S.C; a[o] = x; a[o + 1] = z; a[o + 2] = R; a[o + 3] = age; a[o + 4] = seed; a[o + 5] = 0; }
function plume(x, z, R, age, seed) { if (S.nP >= MAXP) return; const o = S.nP++ * 8, a = S.P; a[o] = x; a[o + 1] = yAt(0.4, x, z); a[o + 2] = z; a[o + 3] = R; a[o + 4] = age; a[o + 5] = seed; a[o + 6] = 2.5 + 8.8 * R; a[o + 7] = seed * 2 - 0.7; }

// ---- where in the cycle: the belt's centre starts 230 km ahead and comes 1.5 km closer every second
const HOLD = { dark: 34, approach: 108, rain: 152, burnt: 208 };
const beltAt = (tc) => 230 - 1.5 * tc;
const cycleTime = (t) => { const h = HOLD[Q.get('phase') || settings.phase]; return h === undefined ? mod(t, CYCLE) : h; };
// repeats with the cycle in the loop, never in the live scene
const slotId = (k, perCycle) => LOOP ? mod(k, perCycle) : k;

// ---- strikes. Each stream cuts time into slots; a slot's hash says whether something falls in it, where and how large.
// All positions are taken at the moment of impact and drift towards us with the flight after it.
function strike(x, z, R, age, seed, dx, dy, dz, speed) {
  const zNow = z - SPEED * age, d2 = x * x + zNow * zNow;
  if (zNow < -20) return;
  if (age < 0) { // falling
    const s = -age * speed, px = x - dx * s, py = yAt(0.5, x, zNow) - dy * s, pz = zNow - dz * s, alt = py + (px * px + pz * pz) / 3024;
    if (alt > 46) return;
    const rad = 0.075 * R + 0.02, fade = smooth(46, 34, alt), len = 3.2 + 4.5 * R;
    meteor(px, py, pz, rad, dx, dy, dz, len, 30 * fade, age + 1000, seed, -s);
    const I = 46 * R * R * fade;
    light(px, py, pz, 0.7 + 0.5 * R, I, I * 0.25, I * 0.072, 16 + 16 * R);
    return;
  }
  // the flash builds, spreads and dies down over about ten seconds
  const rise = 1 - exp(-Math.pow(age / (0.35 + 0.0085 * z), 1.6)), fall = exp(-age / (4.2 + 1.6 * R)), I = (z > 95 ? 520 : 760) * (1 - 0.6 * HOT) * Math.pow(R, 1.6) * rise * fall;
  if (I > 0.5) { const h = 0.8 + 5.5 * R * (1 - exp(-age / 5)); light(x, yAt(h, x, zNow), zNow, 1.2 + 2.2 * R, I, I * (0.37 - 0.13 * min(age / 9, 1)), I * (0.105 - 0.055 * min(age / 9, 1)), (34 + 24 * R) * (z > 95 ? 0.80 : 1)); }
  if (age < 58 && zNow > 5) plume(x, zNow, R, age, seed);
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
    strike(u * z * 0.78, z, R, age, hash(id, SEED, 19), az * n1, -n1, -0.2 * n1, 9 + 4 * hash(id, SEED, 20));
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
      strike(u * z * 0.72, z, R, t - ts, hash(id, i, 38 + SEED), -0.28, -0.95, -0.1, 12);
    }
  }
}
// ---- wells in the overcast, fixed over the ground; near meteors come down through them
const WELL_EVERY = 24, WELLS = 4; // km between them along the flight, wells a lap
const wellX = (i) => (hash(slotId(i, WELLS), SEED, 51) * 1.5 - 0.55) * 13, wellR = (i) => 2.6 + 2.2 * hash(slotId(i, WELLS), SEED, 52), wellZ = (i) => (i + 0.2 + 0.6 * hash(slotId(i, WELLS), SEED, 53)) * WELL_EVERY;
const wellLean = (i) => 0.25 * (hash(slotId(i, WELLS), SEED, 54) - 0.3);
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
    strike(wellX(w) + dx * down + (hash(id, SEED, 65) - 0.5) * 2, z + dz * down, R, t - ts, hash(id, SEED, 66), dx, dy, dz, 5.2);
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
    meteor(x + az * v * age, yAt(alt, x, z), z - SPEED * age, r, az * n1, -n1, 0, r * 13, 16 * k2, age, hash(id, SEED, 77), 0);
  }
}
let HOLD_ON = false, HOT = 0; const S0 = +(Q.get('at') || 0);
function scene(t) {
  HOLD_ON = HOLD[Q.get('phase') || settings.phase] !== undefined;
  const tc = cycleTime(t), b = beltAt(tc), w = TAU / CYCLE; S.tc = tc; S.belt = b; S.nL = S.nM = S.nH = S.nC = S.nP = 0;
  S.flown = S0 + SPEED * t;
  // ---- camera: level flight, a slow drift, the horizon 30% down over dark and burnt land and 60% down under the rain
  S.cx = 2.2 * sin(w * t) + 0.7 * sin(3 * w * t + 1); S.ch = 11.6 + 0.35 * sin(2 * w * t + 2); S.yaw = (1.6 * sin(w * t + 4) + 0.6 * sin(4 * w * t)) * DEG; S.roll = (1.5 * sin(2 * w * t + 0.5) + 0.7 * sin(5 * w * t)) * DEG;
  const up = smooth(74, 132, tc) * (1 - smooth(172, 222, tc)), line = 0.30 + 0.30 * up, ty = tan(37.5 * DEG) * 1440 / 3440;
  S.pitch = -Math.acos(1500 / (1500 + S.ch)) - Math.atan((1 - 2 * line) * ty); if (Q.get('pitch')) S.pitch = +Q.get('pitch') * DEG;
  // ---- cold light from above, the same through the whole cycle; the belt adds the warm
  const hot = smooth(100, 25, b) * smooth(-62, -22, b), after = b < 0 ? smooth(0, -45, b) : 0;
  aim(S.key, -62, 27); put(S.keyC, 0.034, 0.056, 0.104);
  put(S.amb, 0.0082, 0.0108, 0.0210); put(S.bou, 0.0046, 0.0058, 0.0108); put(S.sky, 0.034, 0.058, 0.112);
  put(S.haz, 0.030, 1.5, 0, 0.0056); put(S.hazC, 0.0215, 0.0222, 0.0430); S.veil = 0.012; put(S.lit, 3.9, 3.3, 1.6);
  aim(S.moon, 6, 40); put(S.moonC, 0, 0, 0, 0);
  lerp3(S.amb, hot * 0.8, 0.020, 0.0088, 0.0088); lerp3(S.bou, hot * 0.8, 0.030, 0.0095, 0.0050); lerp3(S.hazC, hot * 0.7, 0.030, 0.0100, 0.0065); lerp3(S.sky, hot, 0.12, 0.034, 0.015);
  const gl = hot * 1.15 + after * 0.45 * smooth(-130, -60, b); put(S.glow, 1.0 * gl, 0.21 * gl, 0.034 * gl, gl);
  HOT = hot; wells(); near(t, tc); rain(t, tc); barrage(t, tc); embers(t, tc);
}
