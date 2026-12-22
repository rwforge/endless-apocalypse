// ---- the dragon in the moon, as the film has it at 4:48: shut in behind its own wings. Modelled in that one pose, in radii of the moon's disc:
// x right, y up, z towards us. It never gets out, so there is no skeleton for flight (commit b193f7d has one). Nothing here allocates once posed.
// a vertex: x, y, z, what it is (0 hide and bone, 1 wing skin, 2 horn and claw), then its normal, or for skin its place on it (across, along)
const DV = 3400, dragonV = new Float32Array(DV * 8), dragonI = []; let dn = 0, dBuild = true;
const quads = (first, across, along, closed) => { // triangles for a grid of rows; only while building, the order of vertices never changes
  if (!dBuild) return; for (let i = 0; i < along - 1; i++) for (let j = 0; j < (closed ? across : across - 1); j++) { const a = first + i * across + j, b = first + i * across + (j + 1) % across; dragonI.push(a, b, a + across, b, b + across, a + across); }
};
const put8 = (x, y, z, k, a, b, c) => { const o = dn++ * 8; dragonV[o] = x; dragonV[o + 1] = y; dragonV[o + 2] = z; dragonV[o + 3] = k; dragonV[o + 4] = a; dragonV[o + 5] = b; dragonV[o + 6] = c; };
// curves with four points, kept as 12 numbers in a row of CP; at() leaves a place on one in qx, qy, qz
const CP = new Float32Array(12 * 40); let qx = 0, qy = 0, qz = 0;
const curve = (c, ...p) => { for (let i = 0; i < 12; i++) CP[c * 12 + i] = p[i]; };
function at(c, s) { const r = 1 - s, a = r * r * r, b = 3 * r * r * s, d = 3 * r * s * s, e = s * s * s, o = c * 12; qx = a * CP[o] + b * CP[o + 3] + d * CP[o + 6] + e * CP[o + 9]; qy = a * CP[o + 1] + b * CP[o + 4] + d * CP[o + 7] + e * CP[o + 10]; qz = a * CP[o + 2] + b * CP[o + 5] + d * CP[o + 8] + e * CP[o + 11]; }
function tube(c, n, sides, r0, r1, k, lump = 0, belly = 0) { // lump: joints along a finger; belly: thicker in the middle
  const f = dn; for (let i = 0; i < n; i++) {
    const s = i / (n - 1), e = 0.02; at(c, min(s + e, 1)); let tx = qx, ty = qy, tz = qz; at(c, max(s - e, 0)); tx -= qx; ty -= qy; tz -= qz; const l = sqrt(tx * tx + ty * ty + tz * tz) || 1; tx /= l; ty /= l; tz /= l; at(c, s);
    let ax = ty, ay = -tx, m = sqrt(ax * ax + ay * ay); if (m < 0.05) { ax = 1; ay = 0; m = 1; } ax /= m; ay /= m; const bx = -tz * ay, by = tz * ax, bz = tx * ay - ty * ax;
    const r = mix(r0, r1, s) * (1 + belly * sin(s * PI)) * (1 + lump * (exp(-((s - 0.40) ** 2) * 700) + exp(-((s - 0.72) ** 2) * 900) + 1.2 * exp(-s * s * 300)));
    for (let j = 0; j < sides; j++) { const a = j / sides * TAU, u = cos(a), v = sin(a), nx = ax * u + bx * v, ny = ay * u + by * v, nz = bz * v; put8(qx + nx * r, qy + ny * r, qz + nz * r, k, nx, ny, nz); }
  }
  quads(f, sides, n, true);
}
const spike = (x, y, z, dx, dy, dz, bx, by, len, r) => { curve(39, x, y, z, x + dx * len * 0.33, y + dy * len * 0.33, z + dz * len * 0.33, x + (dx * 0.66 + bx * 0.4) * len, y + (dy * 0.66 + by * 0.4) * len, z + dz * len * 0.66, x + (dx + bx) * len, y + (dy + by) * len, z + dz * len); tube(39, 5, 5, r, 0.0012, 2); };
function skin(c0, c1, na, nb, id, belly) { // between two bones: hollow at the edge, worn and torn there, and sagging
  const f = dn; for (let a = 0; a < na; a++) { const k = a / (na - 1), h = 4 * k * (1 - k), tear = (0.09 * max(0, sin(k * 19 + id * 2.6)) ** 3 + 0.06 * max(0, sin(k * 43 + id * 5.1)) ** 2) * h, end = 1 - 0.24 * Math.pow(h, 0.7) - tear;
    for (let b = 0; b < nb; b++) { const s = b / (nb - 1) * end; at(c0, s); const x = qx, y = qy, z = qz; at(c1, s); put8(mix(x, qx, k), mix(y, qy, k) - 0.03 * h * s, mix(z, qz, k) - belly * h * sin(min(s * 1.2, 1) * PI), 1, k + id, s, h); } }
  quads(f, nb, na, false);
}
// wrist, then bend and tip of each of four fingers from the outside in; the left wing hangs lower, as in the film
const WING = [[-0.61, 0.42, -0.98, 0.10, -0.68, -0.58, -0.78, 0.00, -0.42, -0.78, -0.48, 0.06, -0.13, -0.66, -0.20, 0.10, 0.12, -0.44], [0.42, 0.66, 0.98, 0.34, 0.80, -0.40, 0.80, 0.14, 0.58, -0.68, 0.46, 0.12, 0.27, -0.72, 0.16, 0.14, -0.03, -0.54]];
// t: seconds, for what moves slowly; L, R: how far each wing is forced open, 0 to 1; sh: how hard it trembles; low: how far the body sinks
function dragonPose(t, L, R, sh, low) {
  dn = 0; const br = 0.010 * sin(t * 1.1), by = br - 0.05 * low;
  const T = (i, a) => sh * (0.62 * sin(t * 43 + i * 2.1 + a) + 0.38 * sin(t * 29 + i * 4.7 + a * 2)); // it shakes with the effort, every joint a little differently
  // trunk, bowed neck, tail pressed round the shell
  curve(0, 0.03, -0.42 + by, -0.14, 0.00, -0.18 + by, -0.10, -0.03, 0.12 + by, -0.10, 0.00, 0.36 + by, -0.12); tube(0, 9, 9, 0.085, 0.085, 0, 0, 0.55);
  curve(1, -0.27, 0.24 + by, -0.10, -0.12, 0.37 + by + T(1, 0) * 0.5, -0.12, 0.10, 0.42 + by, -0.12, 0.27, 0.36 + by, -0.10); tube(1, 8, 8, 0.050, 0.050, 0, 0, 0.5); // shoulders and the back of the bowed neck; the head is down behind the wings
  const lash = 0.05 * sin(t * 0.7) + 0.06 * max(L, R); curve(2, 0.03, -0.36 + by, -0.16, 0.12, -0.98, -0.20, 0.86 + lash * 0.3, -0.94, -0.24, 0.84, -0.18 + lash, -0.20); tube(2, 18, 6, 0.072, 0.006, 0);
  for (let i = 0; i < 12; i++) { const s = 0.16 + i * 0.066; at(2, s + 0.01); const x = qx, y = qy; at(2, s); const tx = x - qx, ty = y - qy, l = sqrt(tx * tx + ty * ty), r = mix(0.072, 0.006, s); spike(qx + ty / l * r * 0.7, qy - tx / l * r * 0.7, qz, ty / l, -tx / l, 0, -tx / l * 0.5, -ty / l * 0.5, 0.050 * (1 - 0.6 * s), 0.011); }
  { at(2, 1); const x = qx, y = qy; spike(x, y, qz, 0.25, 0.97, 0, 0.2, 0, 0.13, 0.016); spike(x, y - 0.01, qz, -0.55, 0.60, 0, 0, 0.3, 0.08, 0.012); spike(x, y - 0.01, qz, 0.75, 0.45, 0, 0, 0.3, 0.07, 0.012); }
  for (let i = 0; i < 8; i++) { const s = 0.08 + i * 0.12; at(1, s); spike(qx, qy + 0.03, qz, -0.34 + 0.07 * i, 0.93, 0, -0.34 + 0.06 * i, 0, (0.110 + 0.075 * sin(s * PI)) * (i % 2 ? 0.72 : 1), 0.019); } // a ridge of spines
  // legs drawn up, claws spread against the shell
  for (let m = -1; m < 2; m += 2) { const e = m < 0 ? L : R, fx = 0.05 + m * (0.13 + 0.05 * e) + T(5 + m, 1), fy = (m < 0 ? -0.80 : -0.70) - 0.03 * e + T(6 + m, 2);
    curve(3, 0.02 + m * 0.06, -0.32 + by, -0.02, 0.04 + m * 0.17, -0.38 + by, 0.10, 0.05 + m * 0.21, -0.58, 0.12, fx, fy, 0.04); tube(3, 8, 7, 0.072, 0.026, 0, 0, 0.25);
    for (let i = 0; i < 4; i++) { const a = (i - 1.5) * 0.52 + m * 0.18; spike(fx, fy + 0.01, 0.05, sin(a), -cos(a) * 0.8, 0.1, sin(a) * 0.1, -0.35, i === 3 && m > 0 || i === 0 && m < 0 ? 0.095 : 0.135, 0.019); } }
  for (let w = 0; w < 2; w++) {
    const q = WING[w], m = w ? 1 : -1, e = w ? R : L, b = 4 + w * 10, l = sqrt(q[0] * q[0] + q[1] * q[1]), wx = q[0] * (1 + 0.10 * e / l) + T(w, 0), wy = q[1] * (1 + 0.10 * e / l) + 0.02 * e + by * 0.4 + T(w, 1), wz = 0.10;
    const ex = m * (0.20 + 0.06 * e), ey = 0.20 + by - 0.03 * e, sx = m * 0.08, sy = 0.30 + by;
    // arm: shoulder, elbow, wrist; and the line the skin ends on, back along the arm and down the flank
    curve(b, sx, sy, -0.06, m * 0.16, sy - 0.10, 0.02, ex, ey, 0.06, ex, ey, 0.06); tube(b, 6, 6, 0.048, 0.034, 0, 0, 0.2); curve(b + 1, ex, ey, 0.06, ex + m * 0.04, ey + 0.10, 0.12, wx - m * 0.10, wy - 0.12, 0.14, wx, wy, wz); tube(b + 1, 8, 6, 0.036, 0.026, 0);
    curve(b + 2, wx, wy, wz, ex, ey + 0.16, 0.10, m * 0.06, sy - 0.10, 0.06, -m * 0.06, -0.16 + by, 0.06);
    curve(b + 3, wx, wy, wz, mix(wx, 0, 0.35), mix(wy, 0.45, 0.35) - 0.05 + 0.03 * e, 0.10, mix(wx, 0, 0.7), mix(wy, 0.45, 0.7) - 0.05, 0.06, -m * 0.05, 0.43 + by, 0.02); // the upper edge of the skin before the arm
    for (let i = 0; i < 4; i++) { const cx = q[2 + i * 4], cy = q[3 + i * 4], tx = q[4 + i * 4], ty = q[5 + i * 4], o = m * e * (0.07 + 0.045 * i), sh1 = T(w * 5 + i, 2), sh2 = T(w * 5 + i, 3);
      curve(b + 4 + i, wx, wy, wz, mix(wx, cx + o, 0.75), mix(wy, cy, 0.62) + 0.05 * e, 0.24, cx * 0.55 + tx * 0.45 + o + sh1, mix(cy, ty, 0.5), 0.26, tx + o * 1.25 + sh1, ty + 0.05 * e + sh2, 0.12); }
    for (let i = 0; i < 4; i++) { tube(b + 4 + i, 13, 5, 0.021 - 0.002 * i, 0.0065, 0, 0.55); at(b + 4 + i, 1); spike(qx, qy, qz, -m * 0.10, -1, 0, -m * 0.25, 0, 0.075, 0.009); }
    for (let i = 0; i < 3; i++) skin(b + 4 + i, b + 5 + i, 11, 9, i + w * 4, 0.05 - 0.03 * e); skin(b + 7, b + 2, 11, 9, 3 + w * 4, 0.05); skin(b + 3, b + 2, 7, 7, 8 + w, 0.02);
    // the knuckle, with its hooks
    curve(38, wx - m * 0.03, wy - 0.035, wz, wx - m * 0.01, wy - 0.01, wz, wx + m * 0.005, wy + 0.01, wz, wx + m * 0.012, wy + 0.028, wz); tube(38, 5, 6, 0.024, 0.016, 0, 0, 0.7);
    spike(wx, wy + 0.01, wz, m * 0.40, 0.85, 0.1, m * 0.55, -0.20, 0.105, 0.017); spike(wx - m * 0.02, wy, wz, m * 0.05, 0.98, 0, -m * 0.15, 0, 0.060, 0.013); spike(wx + m * 0.02, wy - 0.02, wz, m * 0.95, 0.10, 0.1, 0, -0.3, 0.060, 0.012);
  }
  dBuild = false; return dn;
}
