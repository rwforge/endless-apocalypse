// The dragon: always against the light. A dark body with a thin burning outline, and wing skin that lets some of the light through.
// Drawn into its own square of the screen; each of a pixel's four samples shows another moment inside half a frame.
struct V { @builtin(position) pos: vec4f, @location(0) p: vec3f, @location(1) k: f32, @location(2) @interpolate(flat) s: u32, @location(3) n: vec4f }
@vertex fn vs(@builtin(vertex_index) vi: u32, @builtin(instance_index) ii: u32) -> V {
  let g = drg[vi * 2u]; let d = g.xyz - camPos(); let w = max(dot(d, u.cF.xyz), 0.1); let a = vec2f(dot(d, u.cR.xyz), dot(d, u.cU.xyz)) / (u.cU.w * w);
  var o: V; o.pos = vec4f((a - u.drag.xy) / u.drag.z * w, 0.5, w); o.p = g.xyz; o.k = g.w; o.s = ii; o.n = drg[vi * 2u + 1u]; return o;
}
struct O { @location(0) c: vec4f, @builtin(sample_mask) m: u32 }
@fragment fn fs(v: V) -> O {
  let rel = v.p - camPos(); let t = length(rel); let rd = rel / t; let w = dot(rel, u.cF.xyz); let uv = vec2f(dot(rel, u.cR.xyz) / (u.cR.w * w) * 0.5 + 0.5, 0.5 - dot(rel, u.cU.xyz) / (u.cU.w * w) * 0.5);
  let skin = smoothstep(0.4, 0.9, v.k) * smoothstep(1.7, 1.1, v.k); let flat_ = normalize(cross(dpdx(v.p), dpdy(v.p))); let face = select(flat_, -flat_, dot(flat_, rd) > 0.0);
  let round_ = skin < 0.5 && dot(v.n.xyz, v.n.xyz) > 0.3; var n = select(face, normalize(v.n.xyz + 1e-6), round_); let edge = pow(1.0 - abs(dot(n, rd)), select(5.0, 7.0, round_));
  // charred hide: plates and folds, with the fire it was sealed in still showing in the cracks; on the wings veins, thin places and holes
  let at = select(vec3f(v.n.w * 2.6, n.x * 0.34 + 0.2, n.y * 0.34), vec3f(v.n.x * 1.7, v.n.y * 1.7, 0.37), skin > 0.5);
  let n1 = textureSampleLevel(tNoise, sRep, at, 0.0); let n2 = textureSampleLevel(tNoise, sRep, at * 3.7 + n1.zwz * 0.10, 0.0);
  if (skin < 0.5) { n = normalize(n + (n1.zwx - 0.5) * 0.9 + (n2.zwx - 0.5) * 0.8); }
  let scale = (0.35 + 0.9 * n2.x) * (0.45 + 0.9 * n1.x); let turn_ = 1.0 - abs(dot(n, rd)); let crack = (pow(sat(1.0 - abs(n1.z - 0.5) * 22.0), 2.0) * smoothstep(0.42, 0.66, n2.w) + 0.5 * pow(sat(1.0 - abs(n2.z - 0.5) * 17.0), 2.0) * smoothstep(0.54, 0.72, n1.w)) * (0.20 + 1.1 * smoothstep(0.35, 0.95, turn_));
  if (skin > 0.5 && n2.x * 0.6 + n1.w * 0.6 < 0.33 && v.n.x > 0.35) { discard; }
  let q = vec3f(uv, volW(t)); let a0 = textureSampleLevel(tA0, sCl, q, 0.0); let a1 = textureSampleLevel(tA1, sCl, q, 0.0); var b0 = textureSampleLevel(tB0, sCl, q, 0.0); b0 = vec4f(b0.rgb / (1.0 + 3.0 * dot(b0.rgb, LUM)), b0.w); // fire close by must not wash it out
  let b1 = textureSampleLevel(tB1, sCl, q, 0.0);
  let da = a1.xyz / max(length(a1.xyz), 1e-3); let db = b1.xyz / max(length(b1.xyz), 1e-3);
  // light from in front falls on dark scales; light from behind burns along the outline and through the skin
  var c = 0.016 * scale * (a0.rgb * (0.15 + 1.6 * sat(dot(n, da)) * a0.w) + b0.rgb * (0.08 + 0.7 * sat(dot(n, db)) * b0.w) + u.amb.rgb * 1.5);
  let back = a0.rgb * a0.w * pow(sat(dot(rd, da)), 3.0) + b0.rgb * b0.w * pow(sat(dot(rd, db)), 2.0) + u.moonC.rgb * 0.5 * pow(sat(dot(rd, u.moon.xyz)), 24.0);
  // the outline burns, it does not whiten
  c += back / (1.0 + 1.2 * dot(back, LUM)) * vec3f(1.0, 0.72, 0.50) * edge * mix(1.9, 0.5, skin) + back / (1.0 + dot(back, LUM)) * skin * vec3f(0.36, 0.055, 0.016) * (0.16 + 1.0 * n1.x * n1.x) * (0.55 + 0.75 * n2.x);
  c += vec3f(1.0, 0.17, 0.028) * crack * (1.0 - 0.75 * skin) * (0.60 + 1.7 * u.flare.w);
  // the air before it is taken from half its distance: a shape this large has to stay dark against the light
  let h = textureSampleLevel(tHaze, sCl, vec3f(uv, volW(t * 0.13)), 0.0); let al = mix(1.0, 0.985, skin);
  var o: O; o.c = vec4f((c * h.a + h.rgb) * al, al); o.m = 1u << v.s; return o;
}
