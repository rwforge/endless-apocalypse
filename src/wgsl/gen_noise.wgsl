@compute @workgroup_size(4, 4, 4)
fn main(@builtin(global_invocation_id) id: vec3u) {
  let p = (vec3f(id) + 0.5) / 128.0;
  let r = dome(p, 4, 1) + 0.5 * dome(p, 8, 2) + 0.25 * dome(p, 16, 3) + 0.14 * dome(p, 32, 4);
  let g = dome(p, 6, 5) + 0.5 * dome(p, 12, 6) + 0.25 * dome(p, 24, 7);
  let b = pfbm(p, 4, 4, 11) * 0.75 + 0.5;
  let a = pfbm(p, 5, 4, 23) * 0.75 + 0.5;
  // measured range of the sums: 0.30 to 0.92. Clipping it flattens the lobes and leaves only the creases.
  textureStore(oNoise, id, vec4f(sat((r / 1.89 - 0.30) / 0.62), sat((g / 1.75 - 0.28) / 0.65), sat(b), sat(a)));
}
