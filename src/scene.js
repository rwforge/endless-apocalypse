// ---- the scene: everything on screen from scene time and seed. Writes into fixed arrays, allocates nothing.
const LOOP = Q.get('loop') === '1', SEED = +(Q.get('seed') || 7) | 0;
const CYCLE = 240, SPEED = 0.4, LAP = CYCLE * SPEED; // s, km/s, km flown in a cycle
const MAXL = 96, MAXM = 512, MAXH = 8, MAXC = 256, MAXP = 176; // cloud.wgsl, light.wgsl and ground.wgsl loop to the same limits
const DROP = [0, 0, 0, 0, 0]; // what found its list full: anything above 0 shows as things popping in and out (tools/set.mjs prints it)
const LSH = SHARD.length;
const S = {
  flown: 0, cx: 0, ch: 12, yaw: 0, pitch: 0, roll: 0, hfov: 75, tx: 0.7674, tc: 0, belt: 0,
  nL: 0, nM: 0, nH: 0, nC: 0, nP: 0,
  L: new Float32Array(MAXL * 8), M: new Float32Array(MAXM * 12), HA: new Float32Array(MAXH * 4), HB: new Float32Array(MAXH * 4),
  C: new Float32Array(MAXC * 8), P: new Float32Array(MAXP * 12), T: new Float32Array(MAXP * 32),
  key: new Float32Array(3), keyC: new Float32Array(3), moon: new Float32Array(3), moonR: 7.5 * DEG, moonC: new Float32Array(4),
  amb: new Float32Array(3), bou: new Float32Array(3), hazC: new Float32Array(3), haz: new Float32Array(4), sky: new Float32Array(3), glow: new Float32Array(4),
  cl: new Float32Array([15, 0.06, 0, 0.30]), lift: new Float32Array([0.0030, 0.0018, 0.0046]), exposure: 1, bloom: 0.10, veil: 0.05, lit: new Float32Array([1, 1, 1]), openA: new Float32Array(12), openB: new Float32Array(12), crack: 0, shock: new Float32Array(12), shA: new Float32Array(LSH * 4), shB: new Float32Array(LSH * 4), shC: new Float32Array(LSH * 4), push: 0, flash: 0, gap: 0, leanX: 0, leanY: 0,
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
// is anything between two places, r km wide, inside the frame's width? S.tx is the tangent of half its angle. Dust outside lights and shadows nothing
function inFrame(x0, z0, x1, z1, r) {
  const k = S.tx * 1.04 + 0.05, n = 1 / sqrt(1 + k * k), c = cos(S.yaw), s = sin(S.yaw); // the two side planes, turned with the camera
  const a0 = (x0 - S.cx) * c - z0 * s, b0 = (x0 - S.cx) * s + z0 * c, a1 = (x1 - S.cx) * c - z1 * s, b1 = (x1 - S.cx) * s + z1 * c;
  return max(b0, b1) > -r && min(a0 - k * b0, a1 - k * b1) * n < r && min(-a0 - k * b0, -a1 - k * b1) * n < r;
}
function smoke(x, y, z, R, age, seed, dx, dy, dz, speed, left, bare) { // bare: drags no cloud along; left: km still to go to the ground
  if (!inFrame(x, z, x - dx * 26, z - dz * 26, R * 2.1 + 0.09 * age)) return;
  if (S.nP >= MAXP) { DROP[4]++; return; } const o = S.nP++ * 12, a = S.P; a[o] = x; a[o + 1] = y; a[o + 2] = z; a[o + 3] = R; a[o + 4] = age; a[o + 5] = seed; a[o + 6] = bare ? -2 : -1; a[o + 7] = left; a[o + 8] = dx; a[o + 9] = dy; a[o + 10] = dz; a[o + 11] = speed; }
function plume(x, z, R, age, seed, h0, pil) {
  if (!inFrame(x, z, x, z, max(R * 7, age < 13 ? sqrt(R) * age : 0))) return; // as far as its debris flies
  if (S.nP >= MAXP) { DROP[4]++; return; } const o = S.nP++ * 12, a = S.P; a[o] = x; a[o + 1] = yAt(h0, x, z); a[o + 2] = z; a[o + 3] = R; a[o + 4] = age; a[o + 5] = seed; a[o + 6] = mix(1.5 * R, min(6.5 + 7 * R, 26), pil); a[o + 7] = 0.75 + 0.5 * seed; a[o + 8] = h0; a[o + 11] = pil; // [7]: how much of the wind it takes
  // six towers of rolling dust, unequal, with gaps between them, and all else that depends on age alone: dust.wgsl reads it from here
  const w = (S.nP - 1) * 32, T = S.T, quick = 1 + 0.9 * pil, out = 1 - exp(-age * quick / 9), up = (1 - exp(-age * quick / 7)) * (1 + age * 0.010), low = pil * (1 - smooth(14, 24, age)); let top = 0; // low: while a column burns its dust stays a skirt round the foot, or it would hide it
  for (let i = 0; i < 6; i++) {
    const s1 = mod(seed * 13.7 + i * 0.381, 1), s2 = mod(seed * 7.3 + i * 0.617, 1), an = i * 2.4 + seed * 6.28, far = 0.25 + (0.45 + 2 * s1) * out, tall = (0.9 + 1.7 * s2 * s2) * (1.25 - 0.55 * s1) * up * (1 - 0.82 * low), r = (0.34 + (0.46 + 0.50 * s2) * out) * (1 - 0.45 * low);
    T[w + i * 4] = cos(an) * far; T[w + i * 4 + 1] = tall; T[w + i * 4 + 2] = sin(an) * far; T[w + i * 4 + 3] = r; top = max(top, tall + 1.18 * r);
  }
  T[w + 24] = out; T[w + 25] = up; T[w + 26] = smooth(18, 40, age); T[w + 27] = 0.8 + 3.6 * (1 - exp(-age / 11));
  T[w + 28] = a[o + 6] / R * (1 - exp(-age / 1.6)) * mix(exp(-age / 4.2), 1 - 0.86 * smooth(5, 12.5, age), pil); T[w + 29] = 1.2 * exp(-age / 0.22); T[w + 30] = 3.2 * smooth(30, 43.5, age); T[w + 31] = exp(-age / 0.9);
  // the box the march looks in: highest point over the sea, reach along the ground
  top = max((top + 1.15) * R, a[o + 6] * 1.32 + 0.5 * R); a[o + 9] = h0 + top; a[o + 10] = R * (2.4 + 3.9 * out) + a[o + 7] * 0.0082 * age * top / (1 + top / 12); }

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
function strike(x, z, R, age, seed, dx, dy, dz, speed, reach = 62) { // reach: how far off it still gets a trail of smoke
  let zNow = z - SPEED * age;
  if (zNow < -20 || zNow > 260) return;
  // of five places close together the lowest and flattest: strikes land in valleys and on plains, not on the edge of a mountain
  let h0 = 0, best = 1e9, bx = x, bz = zNow;
  for (let i = 0; i < 5; i++) { const px = x + (i % 3 - 1) * (i > 2 ? 4.6 : 2.4) * (0.6 + R), pz = zNow + (i === 1 ? 0 : i > 2 ? -2.6 : 2.4), h = landAt(px, pz), c = h + 0.7 * (abs(landAt(px + 1, pz) - landAt(px - 1, pz)) + abs(landAt(px, pz + 1) - landAt(px, pz - 1))) + (i === 1 ? -0.1 : 0); if (c < best) { best = c; h0 = h; bx = px; bz = pz; } }
  x = bx; zNow = bz;
  const far = mix(1, 1.8, smooth(85, 130, z)); // smoke of the far ones is drawn wider, or it is lost in the haze
  const rad = (z < 62 ? 0.17 : 0.075) * R + 0.02, len = z < 62 ? 3 + 5.5 * R : 3.2 + 4.5 * R;
  if (age < 0) { // falling
    const s = -age * speed, px = x - dx * s, py = yAt(h0 + 0.1, x, zNow) - dy * s, pz = zNow - dz * s, alt = py + (px * px + pz * pz) / 3024;
    if (alt > 46) return;
    const fade = smooth(46, 34, alt);
    meteor(px, py, pz, rad, dx, dy, dz, len, 30 * fade, age + 60, seed, -s, speed);
    if (z < reach && R > 0.6) smoke(px, py, pz, R * far, 0, seed, dx, dy, dz, speed, s);
    const I = 38 * R * R * fade;
    if (z < 70 || R > 0.8) light(px, py, pz, 0.7 + 0.5 * R, I, I * 0.33, I * 0.10, 16 + 16 * R);
    return;
  }
  landed(x, yAt(h0 + 0.1, x, zNow), zNow, rad, dx, dy, dz, len, 30, age, seed, speed, 60);
  if (age < 1.3) meteor(x, yAt(h0 + 0.1 + rad, x, zNow), zNow, rad * (1.4 + 3.0 * (1 - exp(-age / 0.14))), 0, -1, 0, 0.1 * rad, 28 * exp(-age / 0.26) * smooth(1.3, 0.8, age), age, -0.01 - seed, 0, 0); // the flash as it touches the ground, until the dust bursts out
  // under the rain some of the larger ones raise a column of fire that stands for a quarter of a minute
  const pil = z > 42 && x > -0.36 * z && R > 0.60 && mod(seed * 5.3, 1) < 0.8 ? smooth(0.25, 0.7, HOLD_ON ? HOT : hotAt(beltAt(mod(S.tc - age, CYCLE)))) : 0;
  // the flash builds, spreads and dies down over about ten seconds
  const rise = 1 - exp(-Math.pow(age / (0.35 + 0.0085 * z), 1.6)), fall = mix(exp(-age / (4.2 + 1.6 * R)), 0.75 * smooth(18, 7, age), pil) + (z < 70 ? 1.3 * exp(-age / 0.7) : 0), I = mix(210, 520, smooth(28, 100, z)) * (1 - 0.35 * HOT) * Math.pow(R, 1.6) * rise * fall;
  const last = z < 70 || R > 0.8 ? 38 * R * R * exp(-age / 0.45) : 0, sum = I + last; // the meteor's own light fades while the flash builds, so there is no dark frame between
  if (sum > 0.5) { const hl = h0 + 0.5 + ((z > 95 ? 1.3 : 3.2) + 4.5 * pil) * R * (1 - exp(-age / mix(5, 2, pil))), k = 1 - exp(-age / 0.45);
    light(x, yAt(hl, x, zNow), zNow, mix(0.7 + 0.5 * R, 1.2 + 2.2 * R, k), sum, I * (0.37 - 0.18 * min(age / 5, 1)) + last * 0.33, I * (0.095 - 0.062 * min(age / 5, 1)) + last * 0.10, mix(16 + 16 * R, (34 + 24 * R) * (z > 95 ? 0.80 : 1), k)); }
  // the lit overcast above a far strike shines back on the land for hundreds of kilometres round. Only the land takes it: the glow in the air is the strike's own
  if (z > 95 && R > 0.95 && I > 25 && HOT < 0.6) light(x, yAt(14, x, zNow), zNow, -9, I * 4.6 * (1 - HOT / 0.6), I * 1.25 * (1 - HOT / 0.6), I * 0.30 * (1 - HOT / 0.6), 340);
  if (age < 44 && zNow > 5) plume(x, zNow, R, age, seed, h0, pil);
  if (age < 20 && z < reach && R > 0.6) smoke(x, yAt(h0 + 0.1, x, zNow), zNow, R * far, age, seed, dx, dy, dz, speed, 0);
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
    strike(u * z * 0.78, z, R, age, hash(id, SEED, 19), az * n1, -n1, -0.2 * n1, z * (0.122 + 0.045 * hash(id, SEED, 20)), b > 30 ? 140 : 62); // the pace on screen is what is held: 0.10 to 0.15 of a 16:9 frame a second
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
      strike(u * z * 0.72, z, R, t - ts, hash(id, i, 38 + SEED), -0.28, -0.95, -0.1, z * 0.12, 230);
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
    const sx = wellX(w) + dx * down + (hash(id, SEED, 65) - 0.5) * 2, sz = z + dz * down, age = t - ts;
    strike(sx, sz, R, age, hash(id, SEED, 66), dx, dy, dz, 7.4);
    if (age > 1.2 && age < 11) shock(mod(k, 2), sx, sz - SPEED * age, 1.7 * (age - 1.2), 1.1 * R * smooth(1.2, 3, age) * (1 - smooth(6, 11, age)));
  }
}
function scattered(t, tc0) { // between the barrages single small ones raise dust along the horizon, long before the belt comes
  const D = 2.5, n = floor(t / D);
  for (let k = n + 2; k > n - 92; k--) {
    const id = slotId(k, 96), ts = k * D + D * hash(id, SEED, 101), b = beltAt(HOLD_ON ? tc0 : mod(ts, CYCLE)); if (b < 75 || hash(id, SEED, 102) > settings.activity * mix(0.30, 0.90, smooth(200, 90, b))) continue;
    const z = clamp(b - 40 + 60 * hash(id, SEED, 103), 105, 190), u = (hash(id, SEED, 104) * 2 - 1) * (0.55 + 0.45 * hash(id, SEED, 105)); strike(u * z * 0.85 + 6, z, 0.42 + 0.22 * hash(id, SEED, 106), t - ts, hash(id, SEED, 107), -0.305, -0.952, 0, z * 0.13, 0);
  }
}
// a meteor that has struck: its head flies on underground, where nobody sees it, until its trail and all that fell behind it have come down as well
function landed(x, y, z, rad, dx, dy, dz, len, bright, since, seed, speed, tm = 0) { const s = since * speed; if (s < len * 1.02) meteor(x + dx * s, y + dy * s, z + dz * s, rad, dx, dy, dz, len, bright, since + tm, seed, s + 1e-4, speed); }
function touch(x, h, z, r, since, seed, lights) { // a small one strikes: a spark on the ground that spreads and dies, and a little light round it
  const k = exp(-since / 0.42) * smooth(1.8, 1.2, since); meteor(x, yAt(h + 0.05, x, z), z, r * (1.5 + 2.2 * (1 - exp(-since / 0.25))), 0, -1, 0, r * 0.1, 20 * k, since, -0.01 - seed, 0, 0);
  const g = 15 * k * (1 - exp(-since / 0.16)); if (lights && g > 0.3) light(x, yAt(h + 0.9, x, z), z, 2.4, g, g * 0.33, g * 0.09, 22);
}
function embers(t, tc0) { // tiny ones, far away, always falling into the belt
  const D = 0.2, n = floor(t / D);
  for (let k = n; k > n - 60; k--) {
    const id = slotId(k, 1200), ts = k * D, tc = HOLD_ON ? tc0 : mod(ts, CYCLE), b = beltAt(tc), age = t - ts;
    const z = b > 60 ? clamp(b - 40 + 60 * hash(id, SEED, 71), 105, 190) : b > -60 ? 60 + 120 * hash(id, SEED, 71) : 185;
    if (hash(id, SEED, 72) > settings.activity * (b > 60 ? mix(0.22, 0.8, smooth(200, 90, b)) : b > -60 ? 1 : 0.25)) continue;
    const u = (hash(id, SEED, 73) * 2 - 1) * (0.55 + 0.45 * hash(id, SEED, 74)), x = u * z * 0.85 + 6, v = 1.5 + 1.4 * hash(id, SEED, 75), az = -0.32, n1 = 1 / sqrt(1 + az * az), r = z * (0.00045 + 0.00055 * hash(id, SEED, 76));
    const T = (15 - 0.8) / v, gx = x + az * v * T, h0 = landAt(gx, z - SPEED * age), alt = 15 - v * age + (h0 - 0.8) * min(age / T, 1), since = age - T;
    if (since >= 0) { if (since < 1.8) { touch(gx, h0, z - SPEED * age, r, since, hash(id, SEED, 77), b > 75 && hash(id, SEED, 79) < 0.5); landed(gx, yAt(h0, gx, z), z - SPEED * age, r, az * n1, -n1, 0, r * 13, 16, since, hash(id, SEED, 77), v / n1, T); } continue; }
    const k2 = smooth(0, 1.2, age);
    meteor(x + az * v * age, yAt(alt, x, z), z - SPEED * age, r, az * n1, -n1, 0, r * 13, 16 * k2, age, hash(id, SEED, 77), 0, v);
  }
}
// an opening through the overcast as seen from here: direction, half width and height in degrees, how far open
function opening(i, az, el, w, h, on, seed) { const o = i * 4, a = S.openA, b = S.openB; a[o] = cos(az * DEG); a[o + 1] = sin(az * DEG); a[o + 2] = sin(el * DEG); a[o + 3] = seed; b[o] = w * DEG; b[o + 1] = h * DEG; b[o + 2] = on; b[o + 3] = seed * 3.1; }
// ---- fire rains: a volley of a dozen out of the overcast itself, which glows from within where they come through
const RAINS = [[86, -25, 104, 8], [103, 32, 98, 13], [118, -18, 92, 11], [70, 20, 122, 6], [131, 38, 88, 12], [143, -34, 96, 10], [161, 30, 104, 9]]; // s into the cycle, km across, km ahead, how many
function fireRain(t, t0, id, x0, z0, count) {
  const a = t - t0; if (a < 0 || a > 270) return; const x = x0 + 14 * (hash(id, SEED, 82) - 0.5), z = z0 - SPEED * a;
  if (a < 24) {
    const heat = smooth(0, 6, a) * (1 - smooth(13, 24, a)), I = 150 * heat; light(x + 2, yAt(17, x, z), z, 5, I, I * 0.25, I * 0.05, 30);
    for (let k = 0; k < 26; k++) { // small ones among them
      const age = a - 4 - 0.55 * k; if (age < 0 || age > 8) continue;
      const h = hash(id * 64 + k, SEED, 89), v = 8 + 3 * h, alt = 44 - v * age, u = hash(id * 64 + k, SEED, 90) * TAU, r = 10 * sqrt(hash(id * 64 + k, SEED, 91)); const T = 43.2 / v, px = x + r * cos(u) - 0.24 * v * min(age, T) + 6, pz = z + r * sin(u); if (age > T) { if (age < T + 1.8) { const g = landAt(px, pz); touch(px, g, pz, z * (0.0005 + 0.0004 * h), age - T, h, false); landed(px, yAt(g, px, pz), pz, z * (0.0006 + 0.0005 * h), -0.233, -0.972, 0, 2.2, 18, age - T, h, v, T); } continue; }
      meteor(px, yAt(alt + (landAt(px, pz) - 0.8) * smooth(T - 0.8, T, age), x, z), z + r * sin(u), z * (0.0006 + 0.0005 * h), -0.233, -0.972, 0, 2.2, 18 * smooth(0, 0.6, age), age, h, 0, v);
    }
  }
  for (let k = 0; k < count; k++) {
    const ts = 6.2 + 1.05 * k + 0.9 * hash(id * 16 + k, SEED, 84), age = a - ts; if (age < -5 || age > 230) continue;
    const u = hash(id * 16 + k, SEED, 85) * TAU, r = 9 * sqrt(hash(id * 16 + k, SEED, 86)), big = hash(id * 16 + k, SEED, 87);
    strike(x + r * cos(u) - 5, z + SPEED * age + r * sin(u), 0.6 + 0.9 * big * big, age, hash(id * 16 + k, SEED, 88), -0.233, -0.968, -0.08, 12, 110);
  }
}
function fireRains(t, tc) {
  if (HOLD_ON) { if (tc > 84 && tc < 178) for (let k = floor(t / 16), j = k; j > k - 18; j--) { const q = RAINS[mod(j, 7)]; fireRain(t, j * 16, j * 8, q[1], q[2], q[3]); } return; }
  for (let c = floor(t / CYCLE), j = c; j > c - 2; j--) for (let i = 0; i < RAINS.length; i++) { const q = RAINS[i], id = slotId(j, 1) * 8 + i; fireRain(t, j * CYCLE + q[0] + 3 * hash(id, SEED, 81), id, q[1], q[2], q[3]); }
}
// ---- the massive strikes: everything about them is slow. age: s since the strike
function massive(x, z0, R, age, seed, tall = 1) { // tall: 1 with a full column of fire, after a stone that was seen to fall; less for shards
  const z = z0 - SPEED * age, slow = R > 4 ? 0.42 : 0.60, w = R / 4.6, h0 = landAt(x, z), A = age * slow; if (age < 0 || age > 150 || z < 5) return;
  const last = tall < 1 ? 0 : 620 * w * exp(-age / 1.2) /* what the falling stone gave, stones(): the glow builds from there */, I = (1200 + 1800 * tall) * Math.pow(w, 1.6) * (1 - exp(-Math.pow(age / (0.8 + 0.52 * R), 1.7))) * exp(-age / (4 + 3.4 * R));
  if (I + last > 2) light(x, yAt(h0 + 0.5 + 1.6 * R * (1 - exp(-age / 6)), x, z), z, R * mix(1.1, 2.3, smooth(0, 3, age)), I + last, I * (0.32 - 0.13 * smooth(0, 25, age)) + last * 0.34, I * (0.075 - 0.048 * smooth(0, 25, age)) + last * 0.10, mix(20 + 16 * R, 60 + 28 * R, smooth(0, 5, age)));
  if (A < 44) plume(x, z, R, A, seed, h0, tall); crater(x, z, R * 0.6, age * 0.5, seed);
}
// the belt's largest stones, along the whole horizon at its height: s into the cycle, km across, km ahead, size
const STONES = [[148, -74, 138, 1.9], [156, 88, 146, 2.3], [163, -52, 150, 2.6], [169, 66, 132, 2.0], [176, -96, 160, 2.8], [181, 104, 158, 2.4]];
function stones(t) {
  const per = HOLD_ON ? 60 : CYCLE, off = HOLD_ON ? 140 : 0; if (HOLD_ON && (S.tc < 130 || S.tc > 180)) return;
  for (let c = floor(t / per), j = c + 1; j > c - 4; j--) for (let i = 0; i < STONES.length; i++) {
    const q = STONES[i], id = slotId(j, 1) * 16 + i, age = t - (j * per + q[0] - off + 3 * hash(id, SEED, 121)), x = q[1] + 12 * (hash(id, SEED, 122) - 0.5), R = q[3], sd = hash(id, SEED, 123); if (age > 150 || age < -16) continue;
    const z = q[2] - SPEED * age, h0 = landAt(x, z), v = 1.7, dx = -0.28, dy = -0.96;
    if (age >= 0) { massive(x, q[2], R, age, sd); landed(x, yAt(h0 + 0.2, x, z), z, 0.26 * R, dx, dy, 0, 3.4 * R, 26, age, sd, v, 60 - age * 0.7); if (age < 20) smoke(x, yAt(h0 + 0.2, x, z), z, 0.62 * R, age, sd, dx, dy, 0, 1.9, 0, true); continue; }
    const s = -age * v, px = x - dx * s, py = yAt(h0 + 0.2, x, z) - dy * s, f = smooth(-16, -11, age), I = 620 * R / 4.6 * f;
    meteor(px, py, z, 0.26 * R, dx, dy, 0, 3.4 * R, 26 * f, age * 0.3 + 60, sd, 0, v); smoke(px, py, z, 0.62 * R, 0, sd, dx, dy, 0, 1.9, s, true); light(px, py, z, 1.1 * R, I, I * 0.33, I * 0.09, 20 + 14 * R);
  }
}
// ---- the seal. Once a cycle what is held in the moon tries to spread its wings and cannot: it strains against the shell, trembling, until plates snap off like the
// bars of a cage and fly outwards. Six times, each time somewhere else; then golden threads close each hole, and the moon sinks with its seams cooling.
// So it can rise whole again. SHARD, the plates that can go, is in seal.js
const LS = SHARD.length, GFALL = 0.150, SLOW = 0.55; // fall, radii a second squared; s in which a piece loses its first speed: thrown hard, then falling
const PUSH = [147.5, 151.6, 156.4, 159.6, 164.2, 168], SIDE = [-1, 1, -1, 1, 0, 0]; // s into the cycle, and with which wing: left, right or both
const looseAt = (i) => PUSH[SHARD[i][3]] + 0.22 * hash(i, 3, 140) ** 2, mendAt = (g) => PUSH[g] + 8.6 + 1.2 * hash(g, 4, 140), rank = (i) => { let r = 0; while (i - r > 0 && SHARD[i - r - 1][3] === SHARD[i][3]) r++; return r; };
const moonEl = (tc) => { const m = max(tc - 80, 0), late = max(tc - 175, 0); return 9.4 - 0.058 * m - 0.0037 * late * late; }; // degrees: a slow sinking all along, heavier once the seal has mended
const sealTime = (t, tc) => HOLD_ON ? tc > 130 && tc < 180 ? 140 + mod(t, 60) : tc : tc; // held under the rain, the seal lives through its minute again and again
// the effort at a moment: left wing, right wing, trembling, how low the body sinks, the light behind it, the burst as the shell gives
const STR = new Float32Array(6);
function strain(tc) {
  STR.fill(0); for (let g = 0; g < 6; g++) {
    const a = tc - PUSH[g]; if (a < -2.6 || a > 7) continue; const hold = smooth(-2.6, -0.5, a), jerk = a < 0 ? 0 : 1 - exp(-a / 0.045);
    const e = a < 0 ? 0.48 * hold : 0.48 * exp(-a / 1.3) + 0.62 * exp(-a / 0.75) * jerk * cos(a * 4.2); // held by the shell; then free for a hand's breadth; then it sags
    STR[0] += e * (SIDE[g] > 0 ? 0.5 : 1); STR[1] += e * (SIDE[g] < 0 ? 0.5 : 1); STR[2] += 0.012 * (a < 0 ? hold * hold : exp(-a / 0.35)); STR[3] += 0.6 * hold * (a < 0 ? 1 : exp(-a / 0.5) * cos(a * 4));
    STR[4] += a < 0 ? 0.62 * hold * hold : 0.62 * exp(-a / 1.1) + 0.5 * exp(-a / 0.45) * jerk; STR[5] += a < 0 ? 0 : exp(-a / 0.40) * jerk;
  }
}
const flown = (i, f) => (1.5 + 2.6 * hash(i, 5, 140)) * (1.25 - 4 * SHARD[i][2]) * SLOW * (1 - exp(-f / SLOW)) + 0.10 * f; // how far a piece has been thrown after f seconds
function seal(t, tc0) {
  const tc = sealTime(t, tc0), per = HOLD_ON ? 60 : CYCLE, off = HOLD_ON ? 140 : 0, held = HOLD_ON && (tc0 < 130 || tc0 > 180); strain(held ? 0 : tc); S.push = min(STR[4], 1.1); S.flash = min(STR[5], 1); S.crack += 0.12 * S.push; S.gap = smooth(147, 149, tc) * (1 - smooth(176, 184, tc));
  for (let c = 0; c < 3; c++) S.moonC[c] *= 1 + 0.14 * S.push + 0.95 * S.flash; // the cloud round the moon takes the burst
  for (let i = 0; i < LS; i++) {
    const k = SHARD[i], t0 = looseAt(i), m0 = mendAt(k[3]), a = tc - t0, o = i * 4, f = max(a, 0), r = smooth(-1.7, -0.1, a), l = sqrt(k[0] * k[0] + k[1] * k[1]) || 1, big = 1 / (1 + 12 * l * l);
    let dx = k[0] / l + (hash(i, 6, 140) - 0.5) * (0.9 + 3 * big), dy = k[1] / l + (hash(i, 7, 140) - 0.42) * (0.9 + 3 * big); const m = sqrt(dx * dx + dy * dy) || 1; dx /= m; dy /= m;
    const d = flown(i, f), v = (flown(i, f + 0.02) - d) / 0.02, sh = a < 0 ? 0.0016 * smooth(-0.45, 0, a) : 0, lift = r * r; // wedged in stone, it works loose by a hair, and trembles only in the last moment before it goes
    S.shA[o] = k[0] + dx * (d + 0.005 * lift) + sh * sin(tc * 47 + i * 1.7); S.shA[o + 1] = k[1] + dy * (d + 0.005 * lift) - 0.5 * GFALL * f * f + sh * sin(tc * 39 + i * 2.9);
    S.shA[o + 2] = (hash(i, 8, 140) - 0.5) * 0.045 * lift + sh * 2 * sin(tc * 33 + i) + (hash(i, 9, 140) < 0.5 ? -1 : 1) * (3 + 6 * hash(i, 10, 140)) * 1.3 * (1 - exp(-f / 1.3)); S.shA[o + 3] = smooth(-3.2, -0.3, a);
    S.shB[o] = a > -1.7 ? 1 : 0; S.shB[o + 1] = smooth(0, 1, (tc - m0) / 5.5); S.shB[o + 2] = f; S.shB[o + 3] = smooth(m0 + 0.5, m0 + 5.5, tc) * (1 - 0.65 * smooth(m0 + 7, m0 + 20, tc)) * (1 - smooth(196, 232, tc));
    S.shC[o] = dx * v; S.shC[o + 1] = dy * v - GFALL * f; S.shC[o + 2] = 1 + (0.10 + 0.45 * hash(i, 11, 140) ** 2) * (1 - exp(-f / 0.8)); S.shC[o + 3] = 0.74 + 0.26 * cos(f * (2.6 + 3 * hash(i, 12, 140))); // speed, how much nearer it came, how it tips
    if (held || rank(i)) continue; // one piece of each push is large enough to strike; the rest burn up
    let ft = 6; for (let j = 0; j < 6; j++) ft = sqrt(max(k[1] + dy * flown(i, ft) + (moonEl(t0 + ft) + 7) / 7.5, 0.2) / (0.5 * GFALL)); // when it goes behind the horizon
    const az = (7.5 + 7.5 * (k[0] + dx * flown(i, ft))) * DEG, z = 138 + 16 * hash(i, 7, 131), x = z * tan(az), R = k[3] === 2 ? 4.8 : 2.8 + 0.9 * hash(i, 5, 141);
    for (let c = floor(t / per), j = c; j > c - 4; j--) massive(x, z, R, t - (j * per + t0 + ft - off), hash(i, 9, 132), 0.6);
    if (R > 4) for (let c = floor(t / per), j = c; j > c - 2; j--) { const g = t - (j * per + t0 + ft - off); if (g > 2 && g < 46) shock(2, x, z - SPEED * g, 1.5 * (g - 2), 2.6 * smooth(2, 6, g) * (1 - smooth(24, 46, g))); }
  }
}
// ---- the dragon of dragon.js, in the shell from the first strain to the last mended hole
const DG = new Float32Array(DV * 32), D = { on: 0 };
function dragon(t, tc0) {
  const tc = sealTime(t, tc0); D.on = settings.dragon && tc > 143 && tc < 185 ? 1 : 0; if (!D.on) return;
  for (let q = 0; q < 4; q++) { const s = tc - q * 0.125 / settings.fps; strain(s); dragonPose(s, STR[0], STR[1], STR[2], STR[3]); DG.set(dragonV, q * DV * 8); } // four moments inside half a frame: motion blur
}
// a strike's pressure wave, seen as a ring running outwards through the overcast
function shock(slot, x, z, r, amp) { const o = slot * 4, a = S.shock; a[o] = x; a[o + 1] = z; a[o + 2] = r; a[o + 3] = amp; }
let HOLD_ON = false, HOT = 0; const S0 = +(Q.get('at') || 0);
function scene(t) {
  HOLD_ON = HOLD[Q.get('phase') || settings.phase] !== undefined;
  const tc = cycleTime(t), b = beltAt(tc), w = TAU / CYCLE; S.tc = tc; S.belt = b; S.nL = S.nM = S.nH = S.nC = S.nP = 0;
  S.flown = S0 + SPEED * t; S.exposure = 1.23 + 0.55 * smooth(110, 40, b) * smooth(-75, -35, b);
  // ---- camera: level flight, a slow drift, the horizon 30% down over dark and burnt land and 60% down under the rain
  S.cx = 2.2 * sin(w * t) + 0.7 * sin(3 * w * t + 1); S.ch = 11.6 + 0.35 * sin(2 * w * t + 2); S.yaw = (1.6 * sin(w * t + 4) + 0.6 * sin(4 * w * t)) * DEG; S.roll = (1.5 * sin(2 * w * t + 0.5) + 0.7 * sin(5 * w * t)) * DEG;
  const up = smooth(74, 132, tc) * (1 - smooth(172, 222, tc)), line = 0.30 + 0.30 * up, ty = tan(37.5 * DEG) * 1440 / 3440;
  S.pitch = -Math.acos(1500 / (1500 + S.ch)) - Math.atan((1 - 2 * line) * ty); if (Q.get('pitch')) S.pitch = +Q.get('pitch') * DEG;
  if (S.leanX || S.leanY) { S.yaw += S.leanX * 0.8 * DEG; S.pitch -= S.leanY * 0.4 * DEG; S.cx += S.leanX * 0.30; S.ch -= S.leanY * 0.12; } // mouse parallax: a turn of the head and a step aside
  // ---- cold light from above, the same through the whole cycle; the belt adds the warm
  const hot = hotAt(b), after = b < 0 ? smooth(0, -45, b) : 0; HOT = hot;
  aim(S.key, -62, 27); put(S.keyC, 0.037, 0.061, 0.113);
  put(S.amb, 0.0088, 0.0116, 0.0226); put(S.bou, 0.0046, 0.0058, 0.0108); put(S.sky, 0.034, 0.058, 0.112);
  put(S.haz, 0.026, 1.5, 0, 0.0050); put(S.hazC, 0.0205, 0.0186, 0.0425); S.veil = 0.012; put(S.lit, 5.4, 3.8, 0.75);
  // ---- the moon: a glow in the overcast, its lower edge, then all of it; all the while it sinks, until the horizon takes it
  const el = moonEl(HOLD_ON ? sealTime(t, tc) : tc), rise = smooth(80, 104, tc), full = smooth(98, 124, tc), low = smooth(-14, -5, el) * mix(1, 0.62, smooth(188, 206, tc)); S.crack = 0.66 * smooth(110, 147, tc) * (1 - smooth(180, 230, tc));
  aim(S.moon, 7.5, el); const mb = rise * low * (1.25 + 0.45 * S.crack), wr = mix(0.80, 0.72, S.crack); put(S.moonC, wr * mb, mix(0.078, 0.120, S.crack) * mb, mix(0.034, 0.024, S.crack) * mb, smooth(84, 91, tc) * (1 + 1.3 * smooth(0, -9, el)) * (1 - smooth(238, 240, tc)));

  { const k = smooth(178, 204, tc); S.moonC[1] = mix(S.moonC[1], S.moonC[0] * 0.20, k); S.moonC[2] = mix(S.moonC[2], S.moonC[0] * 0.095, k); } // setting, its light is paler than its fire: smoke and hills take it as rose, not as red paint
  lerp3(S.amb, hot * 0.8, 0.0105, 0.0062, 0.0100); lerp3(S.bou, hot * 0.8, 0.0150, 0.0052, 0.0050); lerp3(S.hazC, hot * 0.7, 0.030, 0.0100, 0.0065); lerp3(S.sky, hot, 0.050, 0.017, 0.016);
  const gl = hot * 0.55 + after * 0.62 * smooth(-150, -60, b); put(S.glow, 1.0 * gl, 0.140 * gl, 0.020 * gl, gl);
  S.shock.fill(0); S.openB.fill(0); fireRains(t, tc); stones(t); seal(t, tc); dragon(t, tc); opening(0, 7.5, max(el, -8) + mix(-6.2, -0.2, full), mix(7.6, 10.6, full) + 1.0 * smooth(138, 147, tc) * (1 - smooth(172, 184, tc)), mix(2.6, 10.4, full) + 1.2 * smooth(138, 147, tc) * (1 - smooth(172, 184, tc)), smooth(0.16, 0.7, rise) * (1 - smooth(226, 239, tc)), 0.4); wells(); near(t, tc); rain(t, tc); barrage(t, tc); scattered(t, tc); embers(t, tc);
}
