@compute @workgroup_size(4, 4, 4)
fn main(@builtin(global_invocation_id) id: vec3u) {
  let d = textureDimensions(oOut); if (any(id >= d)) { return; }
  textureStore(oOut, id, textureSampleLevel(tIn, sRep, (vec3f(id) + 0.5) / vec3f(d), 0.0));
}
