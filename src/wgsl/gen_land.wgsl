// The land over one 96 km tile. First pass: ranges, plains and old craters, height in km.
fn rnd2(c: vec2i, n: i32, seed: i32) -> vec4f { let a = rnd(vec3i(c, 3), n, seed); let b = rnd(vec3i(c, 7), n, seed + 9); return vec4f(a, b.x); }
// height of a crater of radius R at x radii from its middle: bowl when small; flat floor, terraces and a peak when large
fn craterShape(x: f32, R: f32, fresh: f32) -> f32 {
  if (x > 4.0) { return 0.0; }
  let big = smoothstep(2.2, 4.5, R); let depth = 0.38 * R / (1.0 + 0.32 * R);
  let rim = mix(0.52, 0.32, big) * depth * mix(0.7, 1.0, fresh); // raised, or a crater looks punched out
  var h = 0.0;
  if (x < 1.0) {
    let bowl = -depth * (1.0 - x * x) + rim * x * x;
    var wall = -depth + (depth + rim) * smoothstep(0.52, 1.0, x);
    let st = x * 9.0; wall = mix(wall, -depth + (depth + rim) * smoothstep(0.52, 1.0, (floor(st) + smoothstep(0.55, 1.0, fract(st))) / 9.0), 0.75); // slumped terraces
    wall += 0.42 * depth * exp(-x * x / 0.022);
    h = mix(bowl, wall, big);
  } else { h = rim * pow(x, -3.2); }
  return h * (1.0 - smoothstep(2.6, 4.0, x));
}
// x height, y pale ejecta round the younger ones
fn craters(uv: vec2f, n: i32, r0: f32, r1: f32, chance: f32, seed: i32) -> vec2f {
  let s = uv * f32(n); let c = vec2i(floor(s)); var h = 0.0; var e = 0.0; let cell = 96.0 / f32(n);
  for (var y = -1; y <= 1; y++) { for (var x = -1; x <= 1; x++) {
    let o = c + vec2i(x, y); let r = rnd2(o, n, seed); let q = rnd2(o, n, seed + 31);
    if (q.x > chance) { continue; }
    let R = mix(r0, r1, r.z * r.z * r.z); let v = (s - vec2f(o) - 0.2 - 0.6 * r.xy) * cell; let l = length(v);
    if (l > R * 4.0) { continue; }
    let a = v / max(l, 1e-4); let wob = 1.0 + 0.07 * sin(a.x * 5.0 + q.y * 6.0) + 0.06 * sin(a.y * 7.0 + q.z * 6.0);
    let x1 = l / (R * wob); let rag = 1.0 + 0.10 * perlin(vec3f(uv, 0.37), 160, seed + 3) * smoothstep(1.6, 0.8, x1); h += craterShape(x1 * rag, R, q.w) * mix(0.42, 1.0, q.w);
    let an = atan2(a.y, a.x); let ray = pow(0.5 + 0.5 * sin(an * 9.0 + sin(an * 4.0 + q.y * 6.0) * 2.0 + q.z * 6.0), 3.0);
    e = max(e, smoothstep(0.55, 0.95, q.w) * smoothstep(0.75, 1.0, x1) * (exp(-(x1 - 1.0) * 1.9) + 0.7 * ray * exp(-(x1 - 1.0) * 0.75)));
  } }
  return vec2f(h, e);
}
@compute @workgroup_size(8, 8)
fn main(@builtin(global_invocation_id) id: vec3u) {
  let uv = (vec2f(id.xy) + 0.5) / 2048.0; let p0 = vec3f(uv, 0.61);
  let warp = vec2f(pfbm(p0, 5, 4, 71), pfbm(p0, 5, 4, 77));
  let p = vec3f(uv + warp * 0.045, 0.61);
  let range = smoothstep(-0.06, 0.40, pfbm(p, 4, 3, 81) + 0.10);
  var a = 0.55; var s = 0.0; var n = 6; var w = 1.0;
  for (var i = 0; i < 4; i++) { var r = 1.0 - abs(perlin(p, n, 191 + i) * 1.7); r = r * r; s += a * r * w; w = sat(r * 1.5); a *= 0.5; n *= 2; }
  let roll = pfbm(p, 9, 5, 111);
  // on the plains: broken low outcrops with stepped edges, thick in some places and gone in others
  let oc = pfbm(p, 23, 5, 131); let crowd = smoothstep(-0.25, 0.35, pfbm(p, 6, 3, 151));
  let crop = (smoothstep(0.02, 0.10, oc) * 0.10 + smoothstep(0.17, 0.24, oc) * 0.12 + smoothstep(0.33, 0.40, oc) * 0.14) * crowd;
  let table = smoothstep(0.24, 0.34, pfbm(p, 9, 4, 161)) * 0.34;
  var h = 0.45 + 0.13 * roll + 4.3 * range * pow(s, 1.45) + (crop + table) * (1.0 - 0.7 * range);
  let c1 = craters(uv, 5, 3.0, 8.5, 0.40, 301); let c2 = craters(uv, 14, 0.9, 2.6, 0.42, 311); let c3 = craters(uv, 44, 0.22, 0.75, 0.40, 321);
  h += c1.x + c2.x + c3.x;
  textureStore(oLand, id.xy, vec4f(h, range, max(c1.y, max(c2.y, c3.y)), 0.0));
}
