// Burning land. Every place knows how long ago the belt's centre passed it: it lights up as the belt goes over and cools behind it.
fn burnAge(z: f32) -> f32 { let a = (z - u.belt.x) / 1.1; return select(a, a + 327.3, a < -55.0); }
fn burnAt(z: f32) -> f32 { let a = burnAge(z); return smoothstep(-34.0, 12.0, a) * exp(-max(a, 0.0) / 78.0) * smoothstep(225.0, 140.0, a); }
fn groundGlow(p: vec3f, alt: f32) -> vec3f { // light rising from it
  let h = burnAt(p.z) * smoothstep(-15.0, 5.0, p.z); if (h < 0.004) { return vec3f(0.0); }
  let w = textureSampleLevel(tWx, sRep, vec2f(p.x, p.z) * u.n0.x * 2.0 + vec2f(0.1, u.n0.y * 2.0), 3.0);
  return u.glow.rgb * h * (0.25 + 1.2 * smoothstep(-0.2, 0.6, w.x)) * exp(-alt * 0.085);
}
