// Close detail over 8 km: ledges, rubble and pock marks. x height, yz slope, w tone
fn R(uv: vec2f) -> f32 {
  let p = vec3f(uv, 0.27); let q = vec3f(uv + 0.03 * vec2f(pfbm(p, 7, 3, 501), pfbm(p, 7, 3, 507)), 0.27);
  var a = 0.5; var s = 0.0; var n = 8; var w = 1.0;
  for (var i = 0; i < 6; i++) { var r = 1.0 - abs(perlin(q, n, 511 + i) * 1.8); r *= r; s += a * r * w; w = sat(r * 1.7); a *= 0.55; n *= 2; }
  var pit = 0.0;
  for (var l = 0; l < 2; l++) { let m = 18 * (1 + l * 2); let z = uv * f32(m); let c = vec2i(floor(z));
    for (var y = -1; y <= 1; y++) { for (var x = -1; x <= 1; x++) { let o = c + vec2i(x, y); let t = rnd(vec3i(o, l), m, 541); if (t.z > 0.4) { continue; }
      let d = distance(z, vec2f(o) + 0.2 + 0.6 * t.xy) / (0.10 + 0.55 * t.z); if (d < 2.0) { pit += (select(0.25 * exp(-(d - 1.0) * 4.0), d * d * 1.25 - 1.0, d < 1.0)) * (0.10 + 0.55 * t.z) / f32(1 + l * 2); } } } }
  return s * 0.75 + pit * 0.55;
}
@compute @workgroup_size(8, 8)
fn main(@builtin(global_invocation_id) id: vec3u) {
  let n = 1024.0; let uv = (vec2f(id.xy) + 0.5) / n; let e = 1.0 / n; let h = R(uv);
  textureStore(oOut, id.xy, vec4f(h, (R(uv + vec2f(e, 0.0)) - R(uv - vec2f(e, 0.0))) * n * 0.5 / 8.0, (R(uv + vec2f(0.0, e)) - R(uv - vec2f(0.0, e))) * n * 0.5 / 8.0, pfbm(vec3f(uv, 0.7), 5, 6, 571)));
}
