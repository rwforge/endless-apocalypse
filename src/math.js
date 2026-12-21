// ---- math on plain numbers; nothing here allocates
const { PI, sin, cos, tan, sqrt, floor, abs, min, max, exp, log, atan2, round } = Math;
const TAU = PI * 2, DEG = PI / 180;
const clamp = (x, a, b) => x < a ? a : x > b ? b : x;
const mix = (a, b, k) => a + (b - a) * k;
const smooth = (a, b, x) => { const k = clamp((x - a) / (b - a), 0, 1); return k * k * (3 - 2 * k); };
const fract = (x) => x - floor(x);
const mod = (x, m) => x - floor(x / m) * m;
// integer hash to [0,1): the same event for the same seed and index, whatever ran before
const hash = (a, b = 0, c = 0) => {
  let h = Math.imul(a | 0, 0x9E3779B1) ^ Math.imul((b | 0) + 0x7F4A7C15, 0x85EBCA77) ^ Math.imul((c | 0) + 0x165667B1, 0xC2B2AE3D);
  h = Math.imul(h ^ (h >>> 15), 0x2C1B3C6D); h = Math.imul(h ^ (h >>> 12), 0x297A2D39); h ^= h >>> 15;
  return (h >>> 0) / 4294967296;
};
