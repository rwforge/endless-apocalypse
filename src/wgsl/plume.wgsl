// Impacts as volumes: fireball, fire column, then dust that wraps it, rises, spreads and thins out.
// plumes: x, y of the ground, z, size R in km; age s, seed, height reached in km, drift; direction of flight, speed
// a smoke trail is the same record with a negative height: its point is the head, or where it struck
struct Plume { a: vec4f, b: vec4f, c: vec4f }
// one steady wind for smoke, dust, fire and sparks: km a second ten kilometres up, across and ahead. It is weaker near the ground
const WIND = vec2f(0.085, 0.024);
fn windy(h: f32) -> f32 { return h / (1.0 + h / 12.0) * 0.1835; } // 0 on the ground, 1 at ten kilometres
fn smax(a: f32, b: f32, k: f32) -> f32 { let h = max(k - abs(a - b), 0.0) / k; return max(a, b) + h * h * k * 0.25; }
// x depth into it (km, negative outside), y heat, z 0 in creases to 1 on lobes, w height above ground in sizes
// level: -1 the bulk without lobes; 0 the large lobes only, both for shadows; 1 the next size; 2 everything
fn plumeAt(p: vec3f, pl: Plume, foot: f32, level: i32) -> vec4f {
  let R = pl.a.w; let age = pl.b.x; let sd = pl.b.y;
  let hr = altitude(p) - pl.c.x; let h = max(hr, 0.0); let lean = WIND * (0.5 * pl.b.w * age * windy(h)); let q3 = vec3f(p.x - pl.a.x - lean.x, h, p.z - pl.a.z - lean.y) / R;
  let quick = 1.0 + 0.9 * pl.c.w; let out = 1.0 - exp(-age * quick / 9.0); let up = (1.0 - exp(-age * quick / 7.0)) * (1.0 + age * 0.010); let gone = smoothstep(18.0, 40.0, age);
  let rho = length(q3.xz);
  let lim = max(rho - pl.c.z / R, (hr - pl.c.y + pl.c.x) / R); if (lim > 0.3) { return vec4f(-lim * R, 0.0, 1.0, h / R); } // well outside its box
  // separate towers of rolling dust round the strike, unequal in height, with gaps between them
  var e0 = -9.0;
  for (var i = 0; i < 6; i++) {
    let f = f32(i); let a = f * 2.4 + sd * 6.28; let s1 = fract(sd * 13.7 + f * 0.381); let s2 = fract(sd * 7.3 + f * 0.617); let far = 0.25 + (0.45 + 2.0 * s1) * out; let tall = (0.9 + 1.7 * s2 * s2) * (1.25 - 0.55 * s1) * up;
    let dir = vec3f(cos(a), 0.0, sin(a)); let r = (0.34 + (0.46 + 0.50 * s2) * out);
    // a stalk leaning outwards, a head on top of it
    let base = dir * far * 0.62; let head = dir * far + vec3f(0.0, tall, 0.0); let ab = head - base; let k = clamp(dot(q3 - base, ab) / max(dot(ab, ab), 1e-3), 0.0, 1.0);
    e0 = smax(e0, r * mix(0.80, 1.18, k * k) - length(q3 - base - ab * k), 0.24);
  }
  let rb = 0.8 + 3.6 * (1.0 - exp(-age / 11.0)); // the surge along the ground
  e0 = smax(e0, (0.34 + 0.16 * out) - length(vec2f(max(rho - rb * 0.72, 0.0) * 0.55, max(h / R, 0.0))), 0.4) - 1.2 * exp(-age / 0.22); // it bursts out of the point of contact
  if (level < 0) { return vec4f((e0 - 0.12 - 3.2 * smoothstep(30.0, 43.5, age) - gone * 0.5) * R, 0.0, 1.0, 0.0); } // the bulk alone, for shadows it throws on itself
  // the standing column of fire, where there is one: how far it is, so the march looks for it above the dust as well
  let pil = pl.c.w; let Hf = (pl.b.z / R) * (1.0 - exp(-age / 1.6)) * mix(exp(-age / 4.2), 1.0 - 0.86 * smoothstep(5.0, 12.5, age), pil); // it sinks back as it burns out
  let dc = select(9.0, max(rho - 1.9, h / R - Hf * 1.30), pil > 0.0 && age < 19.0);
  if (e0 < -1.0 && dc > 0.12) { return vec4f(max(e0 + 0.85, -dc) * R, 0.0, 1.0, h / R); }
  // the lobes climb with the dust and turn over
  let l = vec3f(q3.x, hr / R, q3.z) * (1.0 - 0.28 * out) - vec3f(0.0, 1.9 * up + age * 0.012, 0.0);
  let n = textureSampleLevel(tNoise, sRep, l * 0.17 + vec3f(sd, sd * 7.0, sd * 3.0), log2(max(foot / R * 0.17 * 128.0, 1.0)));
  var e = e0 + (n.x - 0.52) * 1.05 + (n.w - 0.5) * 0.7; var cav = 0.28 + 0.72 * smoothstep(0.20, 0.80, n.x);
  if (e < -0.40 && dc > 0.12) { return vec4f(max(e + 0.28, -dc) * R, 0.0, 1.0, h / R); }
  if (level == 0) { return vec4f((e - 0.02 - 3.2 * smoothstep(30.0, 43.5, age) - gone * (0.45 + 2.2 * (1.0 - smoothstep(0.25, 0.75, n.w * 0.6 + 0.2)))) * R, 0.0, 1.0, 0.0); }
  let m = textureSampleLevel(tNoise, sRep, (l + (n.zwy - 0.5) * 0.25) * 0.56 + sd, log2(max(foot / R * 0.56 * 128.0, 1.0)));
  e += (m.x - 0.45) * 0.44; cav *= 0.38 + 0.62 * smoothstep(0.18, 0.78, m.x);
  if (level == 2 && foot < 0.10 * R) {
    let o = textureSampleLevel(tNoise, sRep, (l + (m.zwy - 0.5) * 0.08) * 1.9 + sd * 2.0, log2(max(foot / R * 1.9 * 128.0, 1.0)));
    e += (o.x - 0.45) * 0.15; cav *= 0.45 + 0.55 * smoothstep(0.18, 0.78, o.x);
  }
  e -= 3.2 * smoothstep(30.0, 43.5, age); // nothing is left when scene.js drops it at 44 s
  e -= gone * (0.45 + 2.2 * (1.0 - smoothstep(0.25, 0.75, n.w * 0.6 + m.w * 0.4)));
  // fire: a ball at first, then a column that stands in the dust and burns out; after that a glow deep in the creases
  let y = max(h / R, 0.0); let burst = exp(-age / 0.9); let rf = (1.0 - exp(-age / 0.10)) * (0.30 + 0.80 * exp(-y * 1.4) * (1.0 - exp(-age / 0.22))) * (1.0 + 0.4 * exp(-age / 2.0) + 0.7 * burst);
  let core = min(rf - rho + (n.x - 0.5) * 0.9 + (m.x - 0.5) * 0.55, (Hf - y) * 0.5 + (n.w - 0.5));
  var heat = smoothstep(-0.05, 0.50, core) * exp(-age / 5.0) * (1.5 + 1.0 * burst); e = max(e, core - 0.05 - age * 0.09);
  if (dc <= 0.12) { // the standing column: torn edges that race upwards, wider towards the top
    let fq = vec3f(q3.x, hr / R - age * 1.15, q3.z); let c1 = textureSampleLevel(tNoise, sRep, fq * vec3f(0.30, 0.13, 0.30) + sd * 3.0, log2(max(foot / R * 0.30 * 128.0, 1.0))); let c2 = textureSampleLevel(tNoise, sRep, fq * vec3f(1.25, 0.55, 1.25) + sd, log2(max(foot / R * 1.25 * 128.0, 1.0)));
    let yh = y / max(Hf, 0.1); let live = pil * (1.0 - smoothstep(11.0, 18.0, age)); let wide = (0.46 + 0.75 * yh + 0.95 * exp(-y * 1.5)) * (1.0 - 0.95 * smoothstep(0.45, 1.20, yh)) * 0.78 * mix(0.35, 1.0, live);
    let co = min(wide - length(q3.xz + (c1.zw - 0.5) * 1.7 * smoothstep(0.0, 4.0, y)) + (c1.x - 0.5) * 0.65 + (c2.x - 0.5) * (0.65 + 0.7 * yh), (1.10 - yh) * 1.3 + (c1.w - 0.5) * 1.1 + (c2.w - 0.5) * 0.9) - (1.0 - live) * 0.7;
    if (co > -0.1) { heat = max(heat, (0.30 * smoothstep(-0.04, 0.12, co) + 0.80 * smoothstep(0.10, 0.75, co + (c2.x - 0.5) * 0.5)) * (1.12 - 0.60 * yh * yh) * sqrt(live)); e = max(e, co); }
  }
  heat += (1.0 - cav) * exp(-y * 0.8) * exp(-age / 10.0) * 1.15 * smoothstep(2.6, 0.4, rho) + pil * (1.0 - smoothstep(10.0, 18.0, age)) * 0.50 * exp(-y * 0.45) * smoothstep(3.6, 0.9, rho) * (0.35 + 0.85 * cav);
  return vec4f(e * R, heat, cav, y);
}
fn fireColour(h: f32) -> vec3f { let k = sat(h); return vec3f(1.0, 0.13 + 0.42 * k, 0.020 + 0.17 * k * k); }
// smoke left along a meteor's path: thin and hot behind the head, wide, torn and dark later
const TRAIL = 26.0; // km of path that keeps smoke
var<private> cloudy: f32 = 0.0; // 1 where trailAt found cloud and not smoke
fn trailAt(p0: vec3f, pl: Plume, foot: f32) -> vec4f {
  // the wind carries it off, most halfway up: on the ground it is weak, and above the smoke hangs from the cloud
  let alt = altitude(p0); let blown = (max(pl.b.x, 0.0) + clamp(-dot(p0 - pl.a.xyz, pl.c.xyz), 0.0, TRAIL) / pl.c.w) * (0.10 + 0.90 * windy(max(alt, 0.0))) * (1.0 - 0.85 * smoothstep(11.0, 16.0, alt)); let p = p0 - vec3f(WIND.x, 0.0, WIND.y) * blown;
  let v = p - pl.a.xyz; let s = clamp(-dot(v, pl.c.xyz), 0.0, TRAIL); let tau = max(pl.b.x, 0.0) + s / pl.c.w;
  let ax = -pl.c.xyz * s; let r = v - ax; let R = pl.a.w; let sd = pl.b.y;
  let w = R * (0.09 + 0.105 * tau * exp(-tau * 0.055)); let d = length(r);
  cloudy = 0.0;
  // it tears cloud out of the overcast and drags it down behind it: a funnel that shoots downwards, hangs there and dissolves
  let below = 17.0 - alt; let since = max(pl.b.x, 0.0) + max((15.5 - altitude(pl.a.xyz)) / max(-pl.c.y, 0.2), 0.0) / pl.c.w; // from inside the overcast, so it hangs from it
  let reach = 3.2 + 4.6 * min(R, 2.0) * (1.0 - exp(-since / 1.1)); let torn = below > -1.0 && below < reach && since < 17.0 && since > 0.02 && pl.b.z > -1.5;
  let wb = max(w * 3.2, select(0.0, R * 2.1, torn)) + 0.1; if (d > wb) { return vec4f(wb * 0.7 - d, 0.0, 1.0, 0.0); }
  // measured from the point of impact, so the smoke stays where it was left while the head flies on
  let q = p - pl.a.xyz - pl.c.xyz * pl.b.w; let f = 1.0 / max(R * 3.4, 0.6);
  let n = textureSampleLevel(tNoise, sRep, q * f + vec3f(sd, tau * 0.006, 0.0), log2(max(foot * f * 128.0, 1.0)));
  let m = mix(textureSampleLevel(tNoise, sRep, q * f * 9.7 + sd, log2(max(foot * f * 9.7 * 128.0, 1.0))), textureSampleLevel(tNoise, sRep, q * f * 4.3 + sd, log2(max(foot * f * 4.3 * 128.0, 1.0))), smoothstep(1.0, 7.0, tau)); // the grain grows with the smoke
  let puff = textureSampleLevel(tNoise, sRep, q * f * 0.31 + sd * 2.0, 0.0); let e = w * (0.42 + 0.75 * puff.z + (n.x - 0.5) * 1.5 * smoothstep(0.4, 3.0, tau) + (m.x - 0.5) * 1.1) - length(r + (n.zwy - 0.5) * R * mix(0.05, 1.1, smoothstep(0.5, 11.0, tau))) - w * 1.5 * smoothstep(5.0, 20.0, tau) - w * smoothstep(TRAIL - 7.0, TRAIL, s) - w * 2.0 * smoothstep(13.0, 16.0, altitude(p));
  if (torn) {
    let k = pow(sat(1.0 - below / reach), 1.35); let wc = R * smoothstep(0.0, 0.8, since) * (0.08 + 1.15 * k) * (1.0 + 0.03 * since); let qs = q - pl.c.xyz * dot(q, pl.c.xyz) * 0.40; // its strands run along the path
    let c1 = textureSampleLevel(tNoise, sRep, qs * f * 1.5 + sd * 3.0, log2(max(foot * f * 1.5 * 128.0, 1.0))); let c2 = textureSampleLevel(tNoise, sRep, qs * f * 5.2 + sd * 5.0, log2(max(foot * f * 5.2 * 128.0, 1.0)));
    let ec = wc * (0.62 + (c1.x - 0.5) * 1.15 + (c2.x - 0.5) * 0.55) - length(r + (c1.zwy - 0.5) * wc * 0.9) - wc * 1.9 * smoothstep(3.0, 16.0, since + 5.0 * (1.0 - k)) - wc * smoothstep(-0.2, -1.0, below);
    if (ec > e) { cloudy = 1.0; return vec4f(ec, 0.0, 0.25 + 0.75 * smoothstep(0.2, 0.8, c2.x), tau); }
  }
  return vec4f(e, exp(-tau / 0.40) * 0.75, 0.25 + 0.75 * smoothstep(0.2, 0.8, m.x), tau);
}
