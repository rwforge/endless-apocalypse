// Cloud weather over one 96 km tile: x and z two broad fields that open and thicken the overcast
@compute @workgroup_size(8, 8)
fn main(@builtin(global_invocation_id) id: vec3u) {
  let uv = (vec2f(id.xy) + 0.5) / 1024.0;
  let p = vec3f(uv, 0.37);
  let q = vec3f(uv + 0.02 * vec2f(pfbm(p, 9, 3, 51), pfbm(p, 9, 3, 57)), 0.37);
  textureStore(oWx, id.xy, vec4f(pfbm(q, 5, 4, 31) * 1.75, pfbm(q, 7, 3, 61) * 1.7, pfbm(q + vec3f(0.0, 0.0, 0.2), 5, 4, 41) * 1.75, 0.0));
}
