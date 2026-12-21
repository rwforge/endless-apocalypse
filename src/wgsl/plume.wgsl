// Impacts as volumes: fireball, fire column, then dust that wraps it, rises, spreads and thins out.
// plumes: x, y of the ground, z, size R in km; age s, seed, height reached in km, drift; direction of flight, speed
// a smoke trail is the same record with a negative height: its point is the head, or where it struck
struct Plume { a: vec4f, b: vec4f, c: vec4f }
fn smax(a: f32, b: f32, k: f32) -> f32 { let h = max(k - abs(a - b), 0.0) / k; return max(a, b) + h * h * k * 0.25; }
// x depth into it (km, negative outside), y heat, z 0 in creases to 1 on lobes, w height above ground in sizes
fn plumeAt(p: vec3f, pl: Plume, foot: f32, detail: bool) -> vec4f {
  let R = pl.a.w; let age = pl.b.x; let sd = pl.b.y;
  let h = max(altitude(p) - pl.c.x, 0.0); let lean = vec2f(pl.b.w, 0.35 * pl.b.w) * 0.010 * age * h; let q3 = vec3f(p.x - pl.a.x - lean.x, h, p.z - pl.a.z - lean.y) / R;
  let out = 1.0 - exp(-age / 8.0); let up = 1.0 - exp(-age / 10.0); let gone = smoothstep(20.0, 46.0, age);
  let rho = length(q3.xz);
  // a heap of rolling masses round the strike, each with its own height and reach
  var e0 = 0.55 + 0.75 * out - length(q3 * vec3f(1.0, 0.85, 1.0) - vec3f(0.0, 0.4 + 2.3 * up, 0.0) * 0.85);
  for (var i = 0; i < 5; i++) {
    let f = f32(i); let a = f * 1.2566 + sd * 6.28 + 0.6 * sin(sd * 40.0 + f * 3.0); let s1 = fract(sd * 13.7 + f * 0.381); let s2 = fract(sd * 7.3 + f * 0.617);
    let c = vec3f(cos(a), 0.0, sin(a)) * (0.5 + (0.9 + 1.3 * s1) * out) + vec3f(0.0, 0.25 + (0.35 + 1.9 * s2 * (1.2 - s1)) * up, 0.0);
    e0 = smax(e0, 0.38 + (0.42 + 0.50 * s2) * out - length((q3 - c) * vec3f(1.0, 1.0, 1.0)), 0.55);
  }
  let rb = 0.8 + 3.6 * (1.0 - exp(-age / 11.0)); // the surge along the ground
  e0 = smax(e0, (0.34 + 0.16 * out) - length(vec2f(max(rho - rb * 0.72, 0.0) * 0.55, max(h / R, 0.0))), 0.4);
  if (e0 < -1.0) { return vec4f((e0 + 0.85) * R, 0.0, 1.0, h / R); }
  // the lobes climb with the dust and turn over
  let l = q3 * (1.0 - 0.28 * out) - vec3f(0.0, 1.9 * up + age * 0.012, 0.0);
  let n = textureSampleLevel(tNoise, sRep, l * 0.17 + vec3f(sd, sd * 7.0, sd * 3.0), log2(max(foot / R * 0.17 * 128.0, 1.0)));
  var e = e0 + (n.x - 0.52) * 1.05 + (n.w - 0.5) * 0.7; var cav = 0.28 + 0.72 * smoothstep(0.20, 0.80, n.x);
  if (e < -0.40) { return vec4f((e + 0.28) * R, 0.0, 1.0, h / R); }
  let m = textureSampleLevel(tNoise, sRep, (l + (n.zwy - 0.5) * 0.25) * 0.56 + sd, log2(max(foot / R * 0.56 * 128.0, 1.0)));
  e += (m.x - 0.45) * 0.44; cav *= 0.38 + 0.62 * smoothstep(0.18, 0.78, m.x);
  if (detail && foot < 0.10 * R) {
    let o = textureSampleLevel(tNoise, sRep, (l + (m.zwy - 0.5) * 0.08) * 1.9 + sd * 2.0, log2(max(foot / R * 1.9 * 128.0, 1.0)));
    e += (o.x - 0.45) * 0.15; cav *= 0.45 + 0.55 * smoothstep(0.18, 0.78, o.x);
  }
  e -= gone * (0.55 + 0.9 * (1.0 - m.w));
  // fire: a ball at first, then a column that stands in the dust and burns out; after that a glow deep in the creases
  let y = max(h / R, 0.0); let Hf = (pl.b.z / R) * (1.0 - exp(-age / 2.2)) * exp(-age / 11.0);
  let rf = (0.30 + 0.80 * exp(-y * 1.4) * (1.0 - exp(-age / 0.7))) * (1.0 + 0.4 * exp(-age / 2.0));
  let core = min(rf - rho + (n.x - 0.5) * 0.9 + (m.x - 0.5) * 0.55, (Hf - y) * 0.5 + (n.w - 0.5));
  var heat = smoothstep(-0.05, 0.50, core) * exp(-age / 6.5) * 1.7; e = max(e, core - 0.05 - age * 0.05);
  heat += (1.0 - cav) * exp(-y * 1.1) * exp(-age / 10.0) * 0.50 * smoothstep(2.4, 0.6, rho);
  return vec4f(e * R, heat, cav, y);
}
fn fireColour(h: f32) -> vec3f { let k = sat(h); return vec3f(1.0, 0.13 + 0.42 * k, 0.020 + 0.17 * k * k); }
// smoke left along a meteor's path: thin and hot behind the head, wide, torn and dark later
const TRAIL = 26.0; // km of path that keeps smoke
fn trailAt(p: vec3f, pl: Plume, foot: f32) -> vec4f {
  let v = p - pl.a.xyz; let s = clamp(-dot(v, pl.c.xyz), 0.0, TRAIL); let tau = max(pl.b.x, 0.0) + s / pl.c.w;
  let ax = -pl.c.xyz * s; let r = v - ax; let R = pl.a.w; let sd = pl.b.y;
  let w = R * (0.05 + 0.42 * (1.0 - exp(-tau / 7.0))); let d = length(r);
  if (d > w * 3.2 + 0.1) { return vec4f(w * 2.2 - d, 0.0, 1.0, 0.0); }
  // measured from the point of impact, so the smoke stays where it was left while the head flies on
  let q = p - pl.a.xyz - pl.c.xyz * pl.b.w; let f = 1.0 / max(R * 3.4, 0.6);
  let n = textureSampleLevel(tNoise, sRep, q * f + vec3f(sd, tau * 0.006, 0.0), log2(max(foot * f * 128.0, 1.0)));
  let m = textureSampleLevel(tNoise, sRep, q * f * 3.7 + sd, log2(max(foot * f * 3.7 * 128.0, 1.0)));
  let e = w * (0.85 + (n.x - 0.5) * 1.7 + (m.x - 0.5) * 1.0) - length(r + (n.zwy - 0.5) * w * 1.6) - w * 1.3 * smoothstep(9.0, 24.0, tau) - w * smoothstep(TRAIL - 7.0, TRAIL, s);
  return vec4f(e, exp(-tau / 0.55) * 1.1, 0.25 + 0.75 * smoothstep(0.2, 0.8, m.x), 0.0);
}
