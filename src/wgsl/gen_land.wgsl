// Height of the land over one 96 km tile, in km.
@compute @workgroup_size(8, 8)
fn main(@builtin(global_invocation_id) id: vec3u) {
  let uv = (vec2f(id.xy) + 0.5) / 2048.0;
  let p0 = vec3f(uv, 0.61);
  let warp = vec2f(pfbm(p0, 6, 4, 71), pfbm(p0, 6, 4, 77));
  let p = vec3f(uv + warp * 0.035, 0.61);
  let range = smoothstep(-0.10, 0.42, pfbm(p, 4, 3, 81));
  var a = 0.5; var s = 0.0; var n = 9; var w = 1.0;
  for (var i = 0; i < 7; i++) {
    var r = 1.0 - abs(perlin(p, n, 191 + i) * 1.75); r = r * r;
    s += a * r * w; w = sat(r * 1.6); a *= 0.52; n *= 2;
  }
  let roll = pfbm(p, 12, 6, 111);
  let h = 0.55 + 0.22 * roll + 4.5 * range * pow(s, 1.75) + 0.25 * (1.0 - range) * s * s;
  textureStore(oLand, id.xy, vec4f(h, 0.0, 0.0, range));
}
