// ---- 64 x 64 blue noise: each next point goes into the largest gap left by the ones before it
function blueNoise() {
  const N = 64, M = N * N, e = new Float32Array(M), k = new Float32Array(M), out = new Uint8Array(M * 4);
  for (let y = 0; y < N; y++) for (let x = 0; x < N; x++) { const a = min(x, N - x), b = min(y, N - y); k[y * N + x] = exp(-(a * a + b * b) / (2 * 1.9 * 1.9)); }
  for (let i = 0; i < M; i++) e[i] = hash(i, 5) * 1e-3;
  for (let r = 0; r < M; r++) {
    let b = 0, v = 1e9; for (let i = 0; i < M; i++) if (e[i] < v) { v = e[i]; b = i; }
    e[b] = 1e8; const bx = b & 63, by = b >> 6; out[b * 4] = r >> 4; out[b * 4 + 1] = (r & 15) << 4;
    for (let y = 0; y < N; y++) { const o = ((y - by) & 63) * N, q = y * N; for (let x = 0; x < N; x++) e[q + x] += k[o + ((x - bx) & 63)]; }
  }
  return out;
}
