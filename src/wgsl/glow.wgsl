// Light rising from burning ground, before the clouds in between dim it.
fn groundGlow(p: vec3f, alt: f32) -> vec3f {
  if (u.glow.w <= 0.0) { return vec3f(0.0); }
  let w = textureSampleLevel(tWx, sRep, vec2f(p.x, p.z) * u.n0.x * 2.0 + vec2f(0.1, u.n0.y * 2.0), 3.0);
  let z = smoothstep(u.belt.x, u.belt.x + 25.0, p.z) * (1.0 - smoothstep(u.belt.y - 40.0, u.belt.y, p.z));
  return u.glow.rgb * z * (0.35 + 1.1 * smoothstep(-0.2, 0.6, w.x)) * exp(-alt * 0.085);
}
