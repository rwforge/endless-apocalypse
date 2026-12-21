@compute @workgroup_size(8, 8)
fn main(@builtin(global_invocation_id) id: vec3u) {
  let d = textureDimensions(oOut); if (any(id.xy >= d)) { return; }
  textureStore(oOut, id.xy, textureSampleLevel(tIn, sCl, (vec2f(id.xy) + 0.5) / vec2f(d), 0.0));
}
