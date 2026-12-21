// ---- the scene: everything on screen from scene time and seed. Writes into fixed arrays, allocates nothing.
const LOOP = Q.get('loop') === '1', SEED = +(Q.get('seed') || 7) | 0;
const CYCLE = 240, SPEED = 0.4, LAP = CYCLE * SPEED; // s, km/s, km flown in a cycle
const MAXL = 48, MAXM = 96, MAXH = 8;
const S = {
  flown: 0, cx: 0, ch: 12, yaw: 0, pitch: 0, roll: 0, hfov: 75,
  nL: 0, nM: 0, nH: 0,
  L: new Float32Array(MAXL * 8), M: new Float32Array(MAXM * 12), HA: new Float32Array(MAXH * 4), HB: new Float32Array(MAXH * 4),
  key: new Float32Array(3), keyC: new Float32Array(3), moon: new Float32Array(3), moonR: 7.5 * DEG, moonC: new Float32Array(4),
  amb: new Float32Array(3), bou: new Float32Array(3), hazC: new Float32Array(3), haz: new Float32Array(4), sky: new Float32Array(3), glow: new Float32Array(4), belt: new Float32Array(2),
  cl: new Float32Array([15, 0.06, -0.50, -0.06]), lift: new Float32Array([0.0040, 0.0042, 0.0062]), exposure: 1, bloom: 0.10, veil: 0.10,
};
const put = (a, x, y, z, w) => { a[0] = x; a[1] = y; a[2] = z; if (w !== undefined) a[3] = w; };
const aim = (a, azDeg, elDeg) => { const c = cos(elDeg * DEG); put(a, sin(azDeg * DEG) * c, sin(elDeg * DEG), cos(azDeg * DEG) * c); };
function light(x, y, z, r0, r, g, b, range) {
  if (S.nL >= MAXL) return; const o = S.nL++ * 8, a = S.L;
  a[o] = x; a[o + 1] = y; a[o + 2] = z; a[o + 3] = r0; a[o + 4] = r; a[o + 5] = g; a[o + 6] = b; a[o + 7] = range;
}
function meteor(x, y, z, rad, dx, dy, dz, len, bright, tm, seed, path = 0) { // d: unit direction of flight
  if (S.nM >= MAXM) return; const o = S.nM++ * 12, a = S.M;
  a[o] = x; a[o + 1] = y; a[o + 2] = z; a[o + 3] = rad; a[o + 4] = x - dx * len; a[o + 5] = y - dy * len; a[o + 6] = z - dz * len; a[o + 7] = seed;
  a[o + 8] = bright; a[o + 9] = tm; a[o + 10] = path; a[o + 11] = 0;
}
function hole(x0, y0, z0, r0, x1, y1, z1, r1) {
  if (S.nH >= MAXH) return; const o = S.nH++ * 4, a = S.HA, b = S.HB;
  a[o] = x0; a[o + 1] = y0; a[o + 2] = z0; a[o + 3] = r0; b[o] = x1; b[o + 1] = y1; b[o + 2] = z1; b[o + 3] = r1;
}
// altitude above the curved ground to y in the camera's frame
const yAt = (alt, x, z) => alt - ((x - S.cx) * (x - S.cx) + z * z) / (2 * (1500 + alt));
const STATE = Q.get('state') || '03';
function scene(t) {
  S.veil = 0.07; S.cl[3] = +(Q.get('tear') || -0.30);
  S.flown = +(Q.get('at') || 66) + SPEED * t; S.nL = S.nM = S.nH = 0;
  S.cx = 0; S.ch = 12; S.yaw = 0; S.pitch = +(Q.get('pitch') || -3.5) * DEG; S.roll = 0;
  // the quiet state every other one is built on
  aim(S.key, -68, 34); put(S.keyC, 0.027, 0.046, 0.088);
  put(S.amb, 0.0048, 0.0090, 0.0155); put(S.bou, 0.0030, 0.0050, 0.0082); put(S.sky, 0.020, 0.030, 0.062);
  put(S.haz, 0.017, 3.2, 0, 0.0060); put(S.hazC, 0.0115, 0.0170, 0.0318);
  aim(S.moon, 6, 40); put(S.moonC, 0, 0, 0, 0); put(S.glow, 0, 0, 0, 0); put(S.belt, 60, 200);
  if (STATE === '02') { light(33, yAt(10, 33, 50), 50, 9, 46, 8.6, 1.5, 62); }
  if (STATE === '03') {
    const hx = 1.2 + 0.24 * (t - 10), hz = 22, hy = 14.2 - 1.5 * (t - 10);
    meteor(hx, hy, hz, 0.15, 0.158, -0.987, 0, 7.5, 34, t, 0.3, 1.52 * t);
    light(hx, hy, hz, 1.4, 62, 15.2, 4.2, 23); hole(hx - 1.6, hy + 10, hz, 1.1, hx, hy, hz, 0.9);
  }
  if (STATE === '04') {
    aim(S.moon, 1, 30); put(S.moonC, 1.35, 0.078, 0.093, 1); put(S.keyC, 0.016, 0.026, 0.056); hole(0.3, 15, 6, 2, 2, 28, 26, 9); put(S.amb, 0.0052, 0.0086, 0.0190); put(S.bou, 0.0070, 0.0042, 0.0090); 
    meteor(-1.6, 11.7, 12, 0.07, -0.14, -0.99, 0, 1.9, 30, t, 0.3, t); meteor(0.4, 14.6, 16, 0.05, -0.14, -0.99, 0, 1.0, 28, t, 0.6, t);
  }
  if (STATE === '13') {
    put(S.glow, 17.0, 2.5, 0.29, 1); S.veil = 0.04; put(S.bou, 0.05, 0.016, 0.008); put(S.belt, -30, 420); put(S.sky, 0.30, 0.070, 0.018);
    light(-20, 2.6, 62, 3.0, 2000, 590, 124, 90); light(26, 2.6, 48, 2.6, 1400, 410, 86, 70); light(4, 2.0, 105, 4.5, 4000, 1160, 245, 120);
    put(S.hazC, 0.012, 0.0032, 0.0014); put(S.amb, 0.018, 0.0064, 0.0060); put(S.keyC, 0.05, 0.035, 0.05);
  }
}
