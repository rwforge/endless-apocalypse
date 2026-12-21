// Tileable noise, made once at start.
fn pcg(a: vec3u) -> vec3u {
  var v = a * 1664525u + 1013904223u;
  v.x += v.y * v.z; v.y += v.z * v.x; v.z += v.x * v.y; v ^= v >> vec3u(16u);
  v.x += v.y * v.z; v.y += v.z * v.x; v.z += v.x * v.y; return v;
}
fn rnd(c: vec3i, n: i32, seed: i32) -> vec3f { return vec3f(pcg(vec3u(((c % n) + n) % n) + vec3u(u32(seed) * 71u, u32(seed) * 13u, u32(seed)))) / 4294967296.0; }
// round lobes with sharp creases between them: 1 at a cell's centre
fn dome(p: vec3f, n: i32, seed: i32) -> f32 {
  let q = p * f32(n); let c = vec3i(floor(q)); let f = q - floor(q); var m = 4.0;
  for (var z = -1; z <= 1; z++) { for (var y = -1; y <= 1; y++) { for (var x = -1; x <= 1; x++) {
    let o = vec3i(x, y, z); let r = vec3f(o) + rnd(c + o, n, seed) - f; m = min(m, dot(r, r));
  } } }
  return sat(1.0 - m * 1.1);
}
fn grad(c: vec3i, n: i32, seed: i32, f: vec3f) -> f32 { return dot(rnd(c, n, seed) * 2.0 - 1.0, f); }
fn perlin(p: vec3f, n: i32, seed: i32) -> f32 {
  let q = p * f32(n); let c = vec3i(floor(q)); let f = q - floor(q); let w = f * f * f * (f * (f * 6.0 - 15.0) + 10.0);
  let a = mix(grad(c, n, seed, f), grad(c + vec3i(1, 0, 0), n, seed, f - vec3f(1, 0, 0)), w.x);
  let b = mix(grad(c + vec3i(0, 1, 0), n, seed, f - vec3f(0, 1, 0)), grad(c + vec3i(1, 1, 0), n, seed, f - vec3f(1, 1, 0)), w.x);
  let d = mix(grad(c + vec3i(0, 0, 1), n, seed, f - vec3f(0, 0, 1)), grad(c + vec3i(1, 0, 1), n, seed, f - vec3f(1, 0, 1)), w.x);
  let e = mix(grad(c + vec3i(0, 1, 1), n, seed, f - vec3f(0, 1, 1)), grad(c + vec3i(1, 1, 1), n, seed, f - vec3f(1, 1, 1)), w.x);
  return mix(mix(a, b, w.y), mix(d, e, w.y), w.z);
}
fn pfbm(p: vec3f, n0: i32, oct: i32, seed: i32) -> f32 {
  var a = 1.0; var s = 0.0; var n = n0;
  for (var i = 0; i < oct; i++) { s += a * perlin(p, n, seed + i); a *= 0.5; n *= 2; }
  return s;
}
