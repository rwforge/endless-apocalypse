// What is held inside the moon: a dark hide, embers along the edges of its scales, and its eyes.
// Drawn into its own square of the screen; each of a pixel's four samples shows another moment inside half a frame.
struct V { @builtin(position) pos: vec4f, @location(0) p: vec3f, @location(1) k: f32, @location(2) @interpolate(flat) s: u32, @location(3) n: vec4f }
@vertex fn vs(@builtin(vertex_index) vi: u32, @builtin(instance_index) ii: u32) -> V {
  let g = drg[vi * 2u]; let d = g.xyz - camPos(); let w = max(dot(d, u.cF.xyz), 0.1); let a = vec2f(dot(d, u.cR.xyz), dot(d, u.cU.xyz)) / (u.cU.w * w);
  var o: V; o.pos = vec4f((a - u.drag.xy) / u.drag.z * w, 0.5, w); o.p = g.xyz; o.k = g.w; o.s = ii; o.n = drg[vi * 2u + 1u]; return o;
}
struct O { @location(0) c: vec4f, @builtin(sample_mask) m: u32 }
@fragment fn fs(v: V) -> O {
  let rel = v.p - camPos(); let t = length(rel); let rd = rel / t; let w = dot(rel, u.cF.xyz); let uv = vec2f(dot(rel, u.cR.xyz) / (u.cR.w * w) * 0.5 + 0.5, 0.5 - dot(rel, u.cU.xyz) / (u.cU.w * w) * 0.5);
  let eye = v.k > 2.5; let skin = smoothstep(0.55, 0.9, v.k) * smoothstep(1.7, 1.1, v.k); let flat_ = normalize(cross(dpdx(v.p), dpdy(v.p))); let face = select(flat_, -flat_, dot(flat_, rd) > 0.0);
  let round_ = v.k < 0.5 && dot(v.n.xyz, v.n.xyz) > 0.3; let n = select(face, normalize(v.n.xyz + 1e-6), round_); let edge = pow(1.0 - abs(dot(n, rd)), 3.0);
  let at = select(vec3f(v.n.w * 2.6, v.k * 1.9, 0.2), vec3f(v.n.x * 1.7, v.n.y * 1.7, 0.37), skin > 0.5); let n1 = textureSampleLevel(tNoise, sRep, at, 0.0);
  let breath = 0.55 + 0.45 * sin(v.n.w * 5.0 - u.tim.w * 0.9); // a slow wave of heat along the body
  var c = vec3f(0.0040, 0.0011, 0.0009) * (0.4 + 1.2 * n1.x) + vec3f(1.0, 0.115, 0.014) * edge * edge * mix(0.34, 0.12, skin) * (0.3 + 1.2 * n1.w);
  if (round_) { // armour in overlapping bands, wavy along their edge; only that edge glows
    let wave = 0.30 * abs(sin(v.k / 0.44 * 3.14159 * 9.0)) + 0.35 * (n1.z - 0.5); let y = fract(v.n.w * 27.0 + wave); let line = smoothstep(0.80, 0.965, y) * smoothstep(1.0, 0.975, y);
    c += vec3f(1.0, 0.125, 0.015) * line * breath * (0.05 + 2.4 * pow(n1.w, 2.4)) * 0.62; c *= 0.55 + 0.6 * y;
  }
  c += vec3f(1.0, 0.075, 0.008) * skin * (0.012 + 0.070 * n1.x * n1.x);
  if (eye) { let r = length(v.n.xy); c = vec3f(1.0, 0.035, 0.012) * 11.0 * smoothstep(1.0, 0.25, r) + vec3f(1.0, 0.25, 0.06) * 9.0 * smoothstep(0.40, 0.0, r); }
  let h = textureSampleLevel(tHaze, sCl, vec3f(uv, volW(GAP_AIR)), 0.0); // the same air as before the moon
  var o: O; o.c = vec4f(c * h.a + h.rgb, 1.0); o.m = 1u << v.s; return o;
}
