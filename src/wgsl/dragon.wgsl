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
  var n = normalize(cross(dpdx(v.p), dpdy(v.p))); if (dot(n, rd) > 0.0) { n = -n; } if (dot(v.n.xyz, v.n.xyz) > 0.3) { n = normalize(v.n.xyz); }
  // rows of scales along the body
  let row = v.n.w * 85.0; let sc = abs(fract(row + 0.5 * floor(fract(n.y * 3.0) * 2.0)) - 0.5) * 2.0; let scale = mix(1.0, 0.45 + 0.75 * sc, 1.0 - smoothstep(0.4, 0.9, v.k));
  let q = vec3f(uv, volW(t)); let a0 = textureSampleLevel(tA0, sCl, q, 0.0); let a1 = textureSampleLevel(tA1, sCl, q, 0.0); var b0 = textureSampleLevel(tB0, sCl, q, 0.0); b0 = vec4f(b0.rgb / (1.0 + 3.0 * dot(b0.rgb, LUM)), b0.w); // fire close by must not wash it out
  let b1 = textureSampleLevel(tB1, sCl, q, 0.0);
  let da = a1.xyz / max(length(a1.xyz), 1e-3); let db = b1.xyz / max(length(b1.xyz), 1e-3); let skin = smoothstep(0.4, 0.9, v.k) * smoothstep(1.7, 1.1, v.k);
  let edge = pow(1.0 - sat(dot(n, -rd)), 4.5);
  // light from in front falls on dark scales; light from behind burns along the outline and through the skin
  var c = 0.030 * scale * (a0.rgb * (0.15 + 1.6 * sat(dot(n, da)) * a0.w) + b0.rgb * (0.08 + 0.7 * sat(dot(n, db)) * b0.w) + u.amb.rgb * 1.5);
  let back = a0.rgb * a0.w * pow(sat(dot(rd, da)), 3.0) + b0.rgb * b0.w * pow(sat(dot(rd, db)), 2.0) + u.moonC.rgb * 0.5 * pow(sat(dot(rd, u.moon.xyz)), 24.0);
  c += back * edge * mix(2.4, 0.7, skin) + back * skin * vec3f(0.30, 0.10, 0.035) * 0.26;
  // the air before it is taken from half its distance: a shape this large has to stay dark against the light
  let h = textureSampleLevel(tHaze, sCl, vec3f(uv, volW(t * 0.38)), 0.0); let al = mix(1.0, 0.93, skin);
  var o: O; o.c = vec4f((c * h.a + h.rgb) * al, al); o.m = 1u << v.s; return o;
}
