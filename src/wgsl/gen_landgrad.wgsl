@compute @workgroup_size(8, 8)
fn main(@builtin(global_invocation_id) id: vec3u) {
  let n = 2047; let c = vec2i(id.xy); let k = 2048.0 / 96.0 * 0.5;
  let h = textureLoad(tIn, c, 0);
  let l = textureLoad(tIn, (c + vec2i(-1, 0)) & vec2i(n), 0).x; let r = textureLoad(tIn, (c + vec2i(1, 0)) & vec2i(n), 0).x;
  let d = textureLoad(tIn, (c + vec2i(0, -1)) & vec2i(n), 0).x; let u1 = textureLoad(tIn, (c + vec2i(0, 1)) & vec2i(n), 0).x;
  textureStore(oOut, id.xy, vec4f(h.x, (r - l) * k, (u1 - d) * k, h.w));
}
