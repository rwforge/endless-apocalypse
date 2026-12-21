// Fixed work for judging the GPU's clock and load. Never change it: its record would lose its meaning.
@compute @workgroup_size(8, 8)
fn main(@builtin(global_invocation_id) id: vec3u) {
  var a = vec4f(vec2f(id.xy) * 0.001, 0.3, 0.7);
  for (var i = 0; i < 64; i++) { a = textureSampleLevel(tNoise, sRep, a.xyz * 1.3 + 0.01 * f32(i), 0.0) + a.wxyz * 0.5; }
  textureStore(oYard, id.xy, a);
}
