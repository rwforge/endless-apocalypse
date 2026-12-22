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
  let breath = 0.62 + 0.38 * sin(v.n.w * 7.0 - u.tim.w * 1.5); // a slow wave of heat along the body
  var c = vec3f(0.012, 0.0028, 0.0018) * (0.4 + 1.2 * n1.x) + vec3f(1.0, 0.17, 0.026) * edge * mix(0.30, 0.10, skin);
  if (round_) { // rows of overlapping scales, glowing only along their free edges
    let r = v.n.w * 62.0; let row = floor(r); var best = 0.0;
    for (var i = 0; i < 2; i++) { let y = r - row + f32(i); let x = fract(v.k / 0.44 * 34.0 + 0.5 * fract((row - f32(i)) * 0.5) * 2.0) - 0.5; let d = length(vec2f(x * 1.15, (y - 0.15) * 0.62)); if (d < 0.60) { best = smoothstep(0.38, 0.57, d) * smoothstep(0.62, 0.585, d); break; } }
    c += vec3f(1.0, 0.20, 0.030) * best * breath * (0.04 + 2.2 * pow(n1.w, 2.5)) * 0.95;
  }
  c += vec3f(1.0, 0.13, 0.020) * skin * (0.05 + 0.22 * n1.x * n1.x); // wing skin lets a little of the fire through
  if (eye) { // a slit pupil in a burning iris; it wanders a little, narrows and widens
    let look = vec2f(0.20 * sin(u.tim.w * 0.43) + 0.08 * sin(u.tim.w * 1.1), 0.0); let q = v.n.xy * vec2f(1.0, 0.62) - look; let r = length(q); let a = atan2(q.y, q.x);
    let slit = smoothstep(0.0, 0.050, abs(q.x) - (0.085 + 0.030 * sin(u.tim.w * 0.7)) * sqrt(max(1.0 - q.y * q.y * 2.4, 0.0))); let grain = textureSampleLevel(tNoise, sRep, vec3f(cos(a) * 0.5, sin(a) * 0.5, r * 0.25), 0.0).x;
    let iris = smoothstep(0.70, 0.60, r); let fire_ = mix(vec3f(1.0, 0.50, 0.075) * 6.5, vec3f(1.0, 0.15, 0.012) * 2.6, smoothstep(0.08, 0.60, r)) * (0.45 + 1.0 * grain);
    let lid = smoothstep(1.0, 0.70, abs(v.n.y)) * smoothstep(1.0, 0.86, abs(v.n.x)); c = mix(vec3f(0.55, 0.060, 0.008), fire_, iris) * mix(0.02, 1.0, slit) * mix(0.10, 1.0, lid) * (0.92 + 0.08 * sin(u.tim.w * 2.1));
  }
  let h = textureSampleLevel(tHaze, sCl, vec3f(uv, volW(GAP_AIR)), 0.0); // the same air as before the moon
  var o: O; o.c = vec4f(c * h.a + h.rgb, 1.0); o.m = 1u << v.s; return o;
}
