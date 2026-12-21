// Behind the overcast: thin cold air and the moon.
fn moonDisc(rd: vec3f) -> vec4f { // rgb, coverage
  let r = u.moon.w; let c = dot(rd, u.moon.xyz);
  if (c < cos(r * 1.02)) { return vec4f(0.0); }
  let e1 = normalize(cross(vec3f(0.0, 1.0, 0.0), u.moon.xyz)); let e2 = cross(u.moon.xyz, e1);
  let k = vec2f(dot(rd, e1), dot(rd, e2)) / sin(r); let m = length(k);
  let cov = 1.0 - smoothstep(0.990, 1.004, m);
  let z = sqrt(max(1.0 - m * m, 0.0));
  let s = vec3f(k, z) * 0.17 + vec3f(0.31, 0.17, 0.5);
  let n = textureSampleLevel(tNoise, sRep, s, 0.0); let n2 = textureSampleLevel(tNoise, sRep, s * 3.1 + n.zwz * 0.05, 0.0); let n3 = textureSampleLevel(tNoise, sRep, s * 8.7, 0.0);
  let crust = 0.35 + 0.9 * n2.z * n.w + 0.35 * (n3.x - 0.4);
  let vein = pow(sat(1.0 - abs(n2.z - 0.5) * 9.0), 3.0) * smoothstep(0.45, 0.7, n.w) + pow(sat(n3.y * 1.5 - 0.72), 3.0) * 2.0;
  let limb = pow(1.0 - z, 3.0) * (0.45 + 0.9 * sat(dot(normalize(k + 1e-4), normalize(vec2f(0.75, -0.65))) * 0.8 + 0.35));
  return vec4f((vec3f(1.0, 0.16, 0.075) * crust * 0.55 + vec3f(1.0, 0.42, 0.13) * (vein * 2.2 + limb * 9.0)) * u.moonC.w, cov);
}
fn sky(rd: vec3f) -> vec3f {
  let el = rd.y;
  var c = u.skyC.rgb * (0.55 + 0.45 * smoothstep(-0.12, 0.35, el));
  let m = moonDisc(rd);
  c = mix(c, m.rgb, m.a);
  let g = acos(clamp(dot(rd, u.moon.xyz), -1.0, 1.0)) - u.moon.w;
  c += u.moonC.rgb * (0.10 * exp(-max(g, 0.0) * 14.0) + 0.03 * exp(-max(g, 0.0) * 4.0)) * (1.0 - m.a);
  return c;
}
