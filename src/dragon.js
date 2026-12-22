// ---- the dragon: a skeleton posed from time, skinned into triangles. Nothing here allocates after the first pose.
// Lengths in half wingspans; x to its left, y up, z forward. Every vertex is x, y, z and what it is: 0 body, 1 wing skin, 2 horn and claw
const DV = 5200, dragonV = new Float32Array(DV * 4), dragonN = new Float32Array(DV * 4), dragonI = []; let dn = 0, dBuild = true;
const dv = (x, y, z, k) => { const o = dn * 4; dragonV[o] = x; dragonV[o + 1] = y; dragonV[o + 2] = z; dragonV[o + 3] = k; dragonN[o] = dragonN[o + 1] = dragonN[o + 2] = 0; dragonN[o + 3] = z; return dn++; };
const dvn = (x, y, z, k, nx, ny, nz) => { const o = dn * 4; dv(x, y, z, k); dragonN[o] = nx; dragonN[o + 1] = ny; dragonN[o + 2] = nz; }; // with a normal; without one the shader takes the triangle's own
const quads = (first, across, along, closed) => { // triangles for a grid of rows; only while building, the order of vertices never changes
  if (!dBuild) return; for (let i = 0; i < along - 1; i++) for (let j = 0; j < (closed ? across : across - 1); j++) { const a = first + i * across + j, b = first + i * across + (j + 1) % across; dragonI.push(a, b, a + across, b, b + across, a + across); }
};
// one ring of a tube: centre, direction (unit), radius sideways and upwards. up is the world's y unless the tube stands
function ring(cx, cy, cz, tx, ty, tz, ra, rb, sides, k) {
  let sx = tz, sy = 0, sz = -tx, l = sqrt(sx * sx + sz * sz); if (l < 0.05) { sx = 1; sz = 0; l = 1; } sx /= l; sz /= l; // sideways
  const ux = ty * sz - tz * sy, uy = tz * sx - tx * sz, uz = tx * sy - ty * sx;
  for (let j = 0; j < sides; j++) { const a = j / sides * TAU + PI / 2, c = cos(a) * ra, s = sin(a) * rb; const e = cos(a), f = sin(a); dvn(cx + sx * c + ux * s, cy + sy * c + uy * s, cz + sz * c + uz * s, k === 0 ? 0.02 + 0.44 * j / sides : k, sx * e + ux * f, sy * e + uy * f, sz * e + uz * f); }
}
// a cone bent like a horn: from a point, along d, curling by b
function horn(x, y, z, dx, dy, dz, bx, by, bz, len, r, k) {
  const f = dn, n = 5; for (let i = 0; i < n; i++) { const s = i / (n - 1), q = s * s; let tx = dx + 2 * bx * s, ty = dy + 2 * by * s, tz = dz + 2 * bz * s; const l = sqrt(tx * tx + ty * ty + tz * tz); ring(x + (dx * s + bx * q) * len, y + (dy * s + by * q) * len, z + (dz * s + bz * q) * len, tx / l, ty / l, tz / l, r * (1 - s) + 0.0008, r * (1 - s) + 0.0008, 5, k); }
  quads(f, 5, n, true);
}
function limb(ax, ay, az, bx, by, bz, r0, r1, k) { const f = dn; let tx = bx - ax, ty = by - ay, tz = bz - az; const l = sqrt(tx * tx + ty * ty + tz * tz); tx /= l; ty /= l; tz /= l; for (let i = 0; i < 4; i++) { const s = i / 3, r = mix(r0, r1, s) * (1 + 0.25 * sin(s * PI)); ring(mix(ax, bx, s), mix(ay, by, s), mix(az, bz, s), tx, ty, tz, r, r, 6, k); } quads(f, 6, 4, true); }
// the spine from the tail's tip to the top of the neck
const SPN = 44, SZ0 = -1.34, SZ1 = 0.53, SPX = new Float32Array(SPN), SPY = new Float32Array(SPN), SPZ = new Float32Array(SPN);
const BODY = [[-1.34, 0.004, 0], [-1.05, 0.013, 0], [-0.75, 0.024, 0.01], [-0.50, 0.038, 0.01], [-0.30, 0.064, 0], [-0.19, 0.092, 0], [-0.06, 0.074, 0], [0.09, 0.104, 0], [0.21, 0.122, 0], [0.30, 0.078, 0.025], [0.38, 0.058, 0.070], [0.46, 0.048, 0.115], [0.53, 0.044, 0.140]];
const bodyAt = (z, c) => { let i = 0; while (i < BODY.length - 2 && BODY[i + 1][0] < z) i++; const a = BODY[i], b = BODY[i + 1], k = clamp((z - a[0]) / (b[0] - a[0]), 0, 1); return mix(a[c], b[c], k * k * (3 - 2 * k) * 0.5 + k * 0.5); };
// wings: joints laid flat (out from the body, forward), then bent as one sheet
const WS = [0.07, 0.20], WE = [0.25, 0.09], WW = [0.47, 0.33], WF = [[1.02, 0.13], [0.95, -0.24], [0.71, -0.45], [0.45, -0.47]], WB = [-0.02, -0.30]; // shoulder, elbow, wrist, finger tips, where the skin meets the hip
const BN = 40, BX = new Float32Array(BN + 1), BY = new Float32Array(BN + 1), FX = new Float32Array(4), FZ = new Float32Array(4); let wSide = 1, wY = 0, wTw = 0, wBil = 0;
let wIn = 1, wOff = 0; // how far the wing is drawn together, how far it stands off the body
function wv(u, c, lift, k) { // a place on the flat wing, lift above its skin, to where the bent wing has it
  u *= wIn;
  const q = clamp(u, 0, 1.2) / 1.2 * BN, i = min(floor(q), BN - 1), f = q - i + min(u, 0) / 1.2 * BN, X = mix(BX[i], BX[i + 1], f), Y = mix(BY[i], BY[i + 1], f), nx = -(BY[i + 1] - BY[i]) * BN / 1.2, ny = (BX[i + 1] - BX[i]) * BN / 1.2;
  const id = dv(wSide * (X + wOff + nx * lift), wY + Y + ny * lift + (c - 0.1) * wTw * u, c, k); if (k === 1) { dragonN[id * 4] = u / wIn; dragonN[id * 4 + 1] = c; dragonN[id * 4 + 2] = 0; } return id;
}
function bone(n, r0, r1, fu, fc) { // a tube along a curve on the wing
  const f = dn; for (let i = 0; i < n; i++) { const s = i / (n - 1), u = fu(s), c = fc(s), r = mix(r0, r1, s) * (1 + 0.5 * Math.exp(-s * s * 90)), e = 0.02, du = fu(min(s + e, 1)) - fu(max(s - e, 0)), dc = fc(min(s + e, 1)) - fc(max(s - e, 0)), l = sqrt(du * du + dc * dc) || 1; for (let j = 0; j < 5; j++) { const a = j / 5 * TAU; wv(u + dc / l * cos(a) * r, c - du / l * cos(a) * r, sin(a) * r, 0); } }
  quads(f, 5, n, true);
}
let bi = 0; const armU = (s) => mix(WS[0], WE[0], s), armC = (s) => mix(WS[1], WE[1], s), foreU = (s) => mix(WE[0], WW[0], s), foreC = (s) => mix(WE[1], WW[1], s) + 0.02 * sin(s * PI);
const BOW = [0.085, 0.055, 0.030, 0.012]; // how much a finger is arched
const fingU = (s) => mix(WW[0], FX[bi], s) + BOW[bi] * sin(s * PI) * 0.45, fingC = (s) => mix(WW[1], FZ[bi], s) + BOW[bi] * sin(s * PI);
function skin(i, na, nb) { // between two fingers: hollow at the edge, and torn
  const f = dn; for (let a = 0; a < na; a++) { const k = a / (na - 1), h = 4 * k * (1 - k), tear = 0.10 * max(0, sin(k * 21 + i * 2.6)) ** 3 * h + 0.07 * max(0, sin(k * 47 + i * 5.1)) ** 2 * h, end = 1 - (0.30 - 0.02 * i) * Math.pow(h, 0.75) - tear;
    for (let b = 0; b < nb; b++) { const s = b / (nb - 1) * end; bi = i; const u0 = fingU(s), c0 = fingC(s); bi = i + 1; const u1 = fingU(s), c1 = fingC(s); wv(mix(u0, u1, k), mix(c0, c1, k), wBil * h * sin(min(s * 1.2, 1) * PI) - 0.004, 1); } }
  quads(f, nb, na, false);
}
// p: phase of the beat, 0 wings level going up; amp: 0 gliding, 1 a full beat; t: seconds, for the slow curl of neck and tail
function dragonPose(p, amp, t, look, open = 1, rear = 0, eyes = 1, coil = 0, push = 0) { // coil: 1 curled up; push: 1 straining against what holds it, wings drawn round it as a shield // open: 0 wings furled above it, 1 spread. rear: 1 upright, neck arched, looking down over its chest
  dn = 0; const heave = -0.045 * amp * sin(p - 0.5);
  // spine: the body answers the wings, the tail follows late
  for (let i = 0; i < SPN; i++) { const z = mix(SZ0, SZ1, i / (SPN - 1)), back = max(-0.15 - z, 0), fore = max(z - 0.28, 0); SPZ[i] = z - fore * (0.10 + 1.5 * fore) * rear; SPX[i] = back * 0.24 * sin(t * 0.62 + z * 2.9) + fore * 0.30 * look; SPY[i] = bodyAt(z, 2) + heave * (1 - 1.1 * fore) + back * (0.10 * amp * sin(p - 0.9 + z * 1.9) - 0.05 + 0.10 * sin(t * 0.5 + z * 2.6)) - 0.05 * back * back + 0.25 * fore * amp * 0.12 * sin(p + 0.6) + rear * fore * (0.95 - 3.4 * fore); }
  let f = dn; for (let i = 0; i < SPN; i++) { const a = max(i - 1, 0), b = min(i + 1, SPN - 1); let tx = SPX[b] - SPX[a], ty = SPY[b] - SPY[a], tz = SPZ[b] - SPZ[a]; const l = sqrt(tx * tx + ty * ty + tz * tz), r = bodyAt(SPZ[i], 1); ring(SPX[i], SPY[i], SPZ[i], tx / l, ty / l, tz / l, r * 0.92, r * 1.08, 9, 0); } quads(f, 9, SPN, true);
  // spines along the back
  for (let i = 1; i < SPN - 1; i += 1) { const r = bodyAt(SPZ[i], 1), z = SPZ[i], h = (0.026 + 0.030 * smooth(-0.9, 0.2, z) + 0.012 * smooth(0.25, 0.5, z)) * (i % 2 ? 1 : 0.72), y = SPY[i] + r * 0.95; const a = dv(SPX[i], y - 0.01, z + 0.019, 2); dv(SPX[i], y - 0.01, z - 0.019, 2); dv(SPX[i], y + h, z - 0.034, 2); if (dBuild) dragonI.push(a, a + 1, a + 2); }
  { // a blade at the end of the tail, along its direction
    const x = SPX[0], y = SPY[0]; let tx = SPX[0] - SPX[2], ty = SPY[0] - SPY[2], tz = SPZ[0] - SPZ[2]; const l = sqrt(tx * tx + ty * ty + tz * tz); tx /= l; ty /= l; tz /= l; const n = sqrt(tx * tx + tz * tz), sx = -tz / n, sz = tx / n;
    const a = dn; for (let i = 0; i < 8; i++) { const b = BLADE[i]; dv(x + tx * b[0] + sx * b[1], y + ty * b[0] + b[2], SZ0 + tz * b[0] + sz * b[1], 2); }
    if (dBuild) dragonI.push(a, a + 1, a + 2, a, a + 2, a + 3, a, a + 3, a + 4, a, a + 4, a + 5, a, a + 6, a + 3, a, a + 3, a + 7); }
  // head: skull, open jaw, a crown of horns swept back
  hX = SPX[SPN - 1]; hY = SPY[SPN - 1]; hCy = cos(look * 0.45); hSy = sin(look * 0.45); const dip = mix(-0.20, -1.35, rear) + 0.05 * sin(t * 0.4); hCd = cos(dip); hSd = sin(dip); hZ = SPZ[SPN - 1];
  const HEAD = dragonHead; f = dn; for (let i = 0; i < HEAD.length; i++) { const h = HEAD[i]; for (let j = 0; j < 8; j++) { const a = j / 8 * TAU + PI / 2; hpn(cos(a) * h[1], h[3] + sin(a) * h[2], h[0], 0.02 + 0.44 * j / 8, cos(a), sin(a)); } } quads(f, 8, HEAD.length, true);
  const gape = coil ? 0.13 : 0.10 + 0.34 * smooth(-0.2, 0.9, sin(t * 0.45 + 1)); f = dn; for (let i = 0; i < 7; i++) { const s = i / 6, z = 0.030 + 0.158 * s * cos(gape), r = 0.034 * (1 - s) + 0.011 * s * (1.4 - s); for (let j = 0; j < 6; j++) { const a = j / 6 * TAU; hpn(cos(a) * r, -0.024 - 0.158 * s * sin(gape) - 0.010 * sin(s * PI) + sin(a) * r * 0.62, z, 0, cos(a), sin(a)); } } quads(f, 6, 7, true);
  for (let m = -1; m < 2; m += 2) {
    hornAt(m * 0.026, 0.034, 0.020, m * 0.16, 0.30, -0.98, 0, 0.16, 0, 0.200, 0.0170); hornAt(m * 0.040, 0.024, 0.012, m * 0.38, 0.22, -0.92, 0, 0.10, 0, 0.165, 0.0140); hornAt(m * 0.046, 0.004, 0.010, m * 0.48, 0.02, -0.90, 0, 0.08, 0, 0.140, 0.0125);
    hornAt(m * 0.044, -0.016, 0.014, m * 0.50, -0.20, -0.86, 0, 0.06, 0, 0.110, 0.0110); hornAt(m * 0.034, -0.032, 0.020, m * 0.36, -0.42, -0.80, 0, 0.05, 0, 0.085, 0.0095); hornAt(m * 0.014, 0.044, 0.030, m * 0.08, 0.55, -0.85, 0, 0.10, 0, 0.115, 0.0110);
    hornAt(m * 0.024, 0.040, 0.058, m * 0.16, 0.42, -0.90, 0, 0, 0, 0.075, 0.0100); hornAt(m * 0.043, 0.030, 0.092, m * 0.24, 0.14, -0.96, 0, 0.05, 0, 0.085, 0.0135); // the brow, over the eye
    for (let i = 0; i < 5; i++) { hornAt(m * (0.024 - 0.0022 * i), -0.012 - 0.001 * i, 0.120 + 0.018 * i, 0, -1, 0.18, 0, 0, -0.2, 0.020 + 0.008 * (i % 2) + (i === 4 ? 0.010 : 0), 0.0045); const js = 0.28 + 0.15 * i, jr = 0.034 * (1 - js) + 0.011 * js * (1.4 - js); /* spikes under the jaw, wherever it is */ hornAt(m * jr * 0.75, -0.024 - 0.158 * js * sin(gape) - 0.010 * sin(js * PI) - jr * 0.30, 0.030 + 0.158 * js * cos(gape), m * 0.35, -0.75, -0.45, 0, 0, 0, 0.026 - 0.002 * i, 0.0055); }
  }
  hornAt(0, 0.006, 0.170, 0, 0.60, -0.75, 0, 0, 0, 0.045, 0.0080); hornAt(0, 0.046, 0.050, 0, 0.62, -0.78, 0, 0.05, 0, 0.190, 0.0120);
  // eyes: almonds that open and close, drawn by the shader; a hard brow over each
  dEye = dn; for (let m = -1; m < 2; m += 2) { f = dn; for (let i = 0; i < 7; i++) for (let j = 0; j < 4; j++) { const e = i / 3 - 1, v = j / 1.5 - 1, w = mix(0.049, 0.044, i / 6), id = hp(m * (w + 0.002 - 0.002 * v), 0.016 - 0.004 * e + 0.0062 * v * (1 - 0.92 * e * e) * eyes, 0.078 + 0.0125 * e, 3); dragonN[id * 4] = e; dragonN[id * 4 + 1] = v; dragonN[id * 4 + 2] = 0; } quads(f, 4, 7, false); }
  // legs trail, claws open
  const hipI = floor((-0.22 - SZ0) / (SZ1 - SZ0) * (SPN - 1)), armI = floor((0.20 - SZ0) / (SZ1 - SZ0) * (SPN - 1)), sw = 0.03 * amp * sin(p - 1.4);
  for (let m = -1; m < 2; m += 2) {
    const x = SPX[hipI], y = SPY[hipI], st = 0.5 + 0.5 * sin(p - 1.2 + m * 0.35) * amp, kx = x + m * 0.100, ky = y - 0.085 - 0.030 * st, kz = -0.285 - 0.030 * st, ax = x + m * 0.080, ay = y - 0.110 + 0.050 * (1 - st), az = -0.470 - 0.045 * st;
    limb(x + m * 0.048, y - 0.018, -0.17, kx, ky, kz, 0.066, 0.034, 0); limb(kx, ky, kz, ax, ay, az, 0.034, 0.016, 0); for (let c = -1; c < 2; c++) horn(ax, ay, az, c * 0.28 + m * 0.1, -0.30, -0.90, 0, -0.35, 0.25, 0.120, 0.0140, 2);
    const X = SPX[armI], Y = SPY[armI], ex = X + m * 0.108, ey = Y - 0.125 - 0.015 * st, ez = 0.115, wx = X + m * 0.088, wy = Y - 0.158 - 0.028 * st, wz = 0.030 + 0.045 * st;
    limb(X + m * 0.060, Y - 0.050, 0.21, ex, ey, ez, 0.050, 0.026, 0); limb(ex, ey, ez, wx, wy, wz, 0.025, 0.013, 0); for (let c = -1; c < 2; c++) horn(wx, wy, wz, c * 0.35, -0.55, -0.60, 0, -0.1, 0.45, 0.095, 0.0110, 2);
  }
  // all of this is body: it is small against its wings
  for (let i = 0; i < dn; i++) { const o = i * 4; dragonV[o] *= BODY_K; dragonV[o + 1] *= BODY_K; dragonV[o + 2] = 0.20 + (dragonV[o + 2] - 0.20) * BODY_K; }
  // wings: the angle grows outwards and the tips follow late; on the way up the hand folds back
  const fold = amp * 0.85 * max(0, cos(p - 0.35)) ** 1.5; wY = SPY[armI] * BODY_K + 0.034; wTw = 0.22 * amp * cos(p - 0.4) - 0.05; wBil = -0.050 * (0.35 + amp * max(0, -cos(p - 0.2))) + 0.045 * amp * max(0, cos(p)); BX[0] = 0; BY[0] = 0;
  for (let i = 0; i < BN; i++) { const u = (i + 0.5) / BN * 1.2, a = mix(1.30 - 0.15 * u, mix(0.20 - 0.38 * u, 0.28 + 0.86 * sin(p - 1.25 * u) * (0.72 + 0.45 * u) - 0.10 * u, amp), open) - coil * (2.48 - 0.34 * push + 0.25 * u); BX[i + 1] = BX[i] + cos(a) * 1.2 / BN; BY[i + 1] = BY[i] + sin(a) * 1.2 / BN; }
  for (let i = 0; i < 4; i++) { const a = fold * (0.78 - 0.17 * i) + (1 - open) * (1.65 - 0.42 * i) - coil * (0.02 - 0.13 * i), c = cos(a), s = sin(a), x = WF[i][0] - WW[0], z = WF[i][1] - WW[1]; FX[i] = WW[0] + x * c + z * s; FZ[i] = WW[1] + z * c - x * s; }
  wIn = 1 - (0.40 - 0.15 * push) * coil; wOff = (0.045 + 0.05 * push) * coil; wY += (0.055 + 0.03 * push) * coil;
  for (wSide = -1; wSide < 2; wSide += 2) {
    bone(6, 0.030, 0.022, armU, armC); bone(8, 0.022, 0.017, foreU, foreC); for (let i = 0; i < 4; i++) { bi = i; bone(12, 0.0125, 0.0022, fingU, fingC); }
    for (let i = 0; i < 3; i++) skin(i, 17, 12);
    f = dn; for (let a = 0; a < 11; a++) { const k = a / 10, h = 4 * k * (1 - k), end = 1 - 0.26 * Math.pow(h, 0.8) - 0.09 * max(0, sin(k * 19)) ** 3 * h; for (let b = 0; b < 11; b++) { const s = b / 10 * end; bi = 3; wv(mix(fingU(s), mix(WE[0], WB[0], s), k), mix(fingC(s), mix(WE[1], WB[1], s), k), wBil * h * sin(s * PI) - 0.004, 1); } } quads(f, 11, 11, false);
    f = dn; for (let a = 0; a < 5; a++) { const k = a / 4; for (let b = 0; b < 7; b++) { const s = b / 6; wv(mix(mix(WE[0], WB[0], s), mix(WS[0] - 0.09, -0.03, s), k), mix(mix(WE[1], WB[1], s), mix(WS[1], WB[1], s), k), -0.004, 1); } } quads(f, 7, 5, false);
    f = dn; for (let a = 0; a < 5; a++) { const k = a / 4; for (let b = 0; b < 11; b++) { const s = b / 10, e = s < 0.5, u0 = e ? armU(s * 2) : foreU(s * 2 - 1), c0 = e ? armC(s * 2) : foreC(s * 2 - 1); wv(mix(u0, mix(WS[0], WW[0], s), k), mix(c0, mix(WS[1] + 0.03, WW[1], s) - 0.045 * sin(s * PI), k), -0.004, 1); } } quads(f, 11, 5, false);
    // a claw on the wrist and one on every finger's end
    f = dn; for (let i = 0; i < 4; i++) { const s = i / 3, r = 0.013 * (1 - s) + 0.001; for (let j = 0; j < 4; j++) { const a = j / 4 * TAU; wv(WW[0] + 0.010 + 0.030 * s * s + cos(a) * r, WW[1] + 0.085 * s, sin(a) * r + 0.030 * s, 2); } } quads(f, 4, 4, true);
  }
  if (coil) curl(coil, t, push);
  dBuild = false; return dn;
}
// asleep: the whole animal bent round into a coil, back outwards, head tucked in towards its tail. The spine's line is laid out first, then every
// vertex goes where its place along the straight spine went. Afterwards x is still sideways, y and z are the plane of the coil, its middle at 0
const CN = 72, CS0 = -1.06, CS1 = 0.66, CY = new Float32Array(CN + 1), CZ = new Float32Array(CN + 1), CA = new Float32Array(CN + 1);
function curl(k, t, push) {
  const ds = (CS1 - CS0) / CN; let a = 2.55, y = 0, z = 0, my = 0, mz = 0; // a: the direction the spine runs in
  for (let i = 0; i <= CN; i++) { const s = CS0 + i * ds, r = mix(0.33, 0.30, smooth(-1, 0, s)) - 0.155 * smooth(0.06, 0.30, s) + 0.05 * smooth(-0.6, -1.0, s) + 0.006 * sin(t * 0.8 + s * 2) + push * (0.030 + 0.045 * smooth(0.06, 0.30, s)); CY[i] = y; CZ[i] = z; CA[i] = a; my += y; mz += z; y += sin(a) * ds; z += cos(a) * ds; a -= k * ds / r; }
  my /= CN + 1; mz /= CN + 1;
  for (let i = 0; i < dn; i++) {
    const o = i * 4, q = clamp((dragonV[o + 2] - CS0) / ds, 0, CN - 0.001), j = floor(q), f = q - j, c = mix(CA[j], CA[j + 1], f), over = dragonV[o + 2] - clamp(dragonV[o + 2], CS0, CS1), sn = sin(c), cs = cos(c), h = dragonV[o + 1];
    dragonV[o + 1] = mix(CY[j], CY[j + 1], f) - my + cs * h + sn * over; dragonV[o + 2] = mix(CZ[j], CZ[j + 1], f) - mz - sn * h + cs * over;
    if (dragonV[o + 3] < 0.5 || dragonV[o + 3] === 2) { const n1 = dragonN[o + 1], n2 = dragonN[o + 2]; dragonN[o + 1] = cs * n1 + sn * n2; dragonN[o + 2] = cs * n2 - sn * n1; }
  }
}
let dEye = 0; // the first vertex of the eyes: two grids of 28
const BODY_K = 0.72;
const BLADE = [[-0.05, 0, 0], [0.030, 0.046, 0], [0.085, 0.020, 0], [0.175, 0, 0.006], [0.085, -0.020, 0], [0.030, -0.046, 0], [0.030, 0, 0.034], [0.030, 0, -0.026]];
const dragonHead = [[-0.02, 0.036, 0.038, 0], [0.02, 0.050, 0.047, 0.004], [0.055, 0.051, 0.045, 0.006], [0.090, 0.038, 0.033, 0.004], [0.125, 0.027, 0.022, -0.002], [0.165, 0.023, 0.018, -0.004], [0.200, 0.017, 0.013, -0.008], [0.214, 0.004, 0.004, -0.012]];
let hX = 0, hY = 0, hZ = 0, hCy = 1, hSy = 0, hCd = 1, hSd = 0; // where the head is and where it looks
function hp(sx, up, fw, k) { const a = up * hCd + fw * hSd, b = fw * hCd - up * hSd; return dv(hX + sx * hCy + b * hSy, hY + a, hZ + b * hCy - sx * hSy, k); }
function hpn(sx, up, fw, k, nx, ny) { const i = hp(sx, up, fw, k), o = i * 4; const b = -ny * hSd; dragonN[o] = nx * hCy + b * hSy; dragonN[o + 1] = ny * hCd; dragonN[o + 2] = b * hCy - nx * hSy; return i; }
function hornAt(x, y, z, dx, dy, dz, bx, by, bz, len, r) { const f = dn; for (let i = 0; i < 6; i++) { const s = i / 5, q = s * s, w = r * (1 - s) + 0.0008; for (let j = 0; j < 5; j++) { const a = j / 5 * TAU; hp(x + (dx * s + bx * q) * len + cos(a) * w, y + (dy * s + by * q) * len + sin(a) * w, z + (dz * s + bz * q) * len, 2); } } quads(f, 5, 6, true); }
