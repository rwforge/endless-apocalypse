// Last pass: slopes, and how high the land stands towards the cold light, for long shadows.
fn H(c: vec2i) -> f32 { return textureLoad(tIn, c & vec2i(2047), 0).x; }
@compute @workgroup_size(8, 8)
fn main(@builtin(global_invocation_id) id: vec3u) {
  let c = vec2i(id.xy); let k = 2048.0 / 96.0 * 0.5; let h = textureLoad(tIn, c, 0);
  let d = normalize(u.key.xz); // the tile is baked for the angle it lies at
  let q = vec2f(d.x * u.lay.x + d.y * u.lay.y, -d.x * u.lay.y + d.y * u.lay.x); var hz = -1.0;
  for (var i = 1; i <= 40; i++) { let s = f32(i) * (1.0 + 0.10 * f32(i)); hz = max(hz, (H(c + vec2i(round(q * s))) - h.x) / (s * 96.0 / 2048.0)); }
  var ao = 0.0; for (var i = 0; i < 8; i++) { let a = f32(i) * 0.7853982; let o = vec2f(cos(a), sin(a)); ao += max((H(c + vec2i(round(o * 7.0))) - h.x) / 0.33, 0.0) + max((H(c + vec2i(round(o * 22.0))) - h.x) / 1.03, 0.0); }
  textureStore(oOut, id.xy, vec4f(h.x, (H(c + vec2i(1, 0)) - H(c - vec2i(1, 0))) * k, (H(c + vec2i(0, 1)) - H(c - vec2i(0, 1))) * k, hz));
  textureStore(oMat, id.xy, vec4f(h.y, h.z, exp(-ao * 0.13), h.w));
}
