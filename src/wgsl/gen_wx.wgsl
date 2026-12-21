// Cloud weather over one 96 km tile: x lower deck cover, y distance into the nearest tower in km, z second field, w that tower's top in km
@compute @workgroup_size(8, 8)
fn main(@builtin(global_invocation_id) id: vec3u) {
  let uv = (vec2f(id.xy) + 0.5) / 1024.0;
  let p = vec3f(uv, 0.37);
  let q = vec3f(uv + 0.02 * vec2f(pfbm(p, 9, 3, 51), pfbm(p, 9, 3, 57)), 0.37);
  let cov = pfbm(q, 5, 4, 31) * 1.75;
  let two = pfbm(q + vec3f(0, 0, 0.2), 5, 4, 41) * 1.75;
  var best = -8.0; var hgt = 0.0; var hw = 1e-4;
  let n = 4; let s = uv * f32(n); let c = vec2i(floor(s));
  for (var y = -1; y <= 1; y++) { for (var x = -1; x <= 1; x++) {
    let o = c + vec2i(x, y);
    let r = rnd(vec3i(o, 5), n, 61); let r2 = rnd(vec3i(o, 9), n, 67);
    var ctr = (vec2f(o) + 0.15 + 0.7 * r.xy) * 96.0 / f32(n);
    let rad = 1.8 + 4.2 * r.z * r.z;
    // the flight runs along x = 0: nothing tall within 5 km of it
    let off = ctr.x - 96.0 * round(ctr.x / 96.0);
    if (r2.x < 0.25 || abs(off) < rad + 5.0) { continue; }
    let d = rad - distance(uv * 96.0, ctr);
    best = max(best, d);
    let k = exp(d * 1.6); hgt += k * (4.6 + rad * (1.25 + 0.95 * r2.y)); hw += k; // no taller than wide; blended where two towers meet
  } }
  textureStore(oWx, id.xy, vec4f(cov, best, two, hgt / hw));
}
