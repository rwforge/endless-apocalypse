// Units are kilometres and seconds. x right, y up from the ground under the camera, z along the flight.
// z is relative to the distance flown, so positions stay small however long the scene has run.
const R0 = 1500.0;            // planet radius
const PI = 3.14159265;
const VT0 = 1.0;              // light volume: first and last slice distance
const VT1 = 420.0;
const LUM = vec3f(0.2126, 0.7152, 0.0722);
fn sat(x: f32) -> f32 { return clamp(x, 0.0, 1.0); }
fn altitude(p: vec3f) -> f32 {
  let x = p.x - u.cam.x;
  let q = 2.0 * R0 * p.y + p.y * p.y + x * x + p.z * p.z;
  return q / (R0 + sqrt(R0 * R0 + q));
}
fn upAt(p: vec3f) -> vec3f { return normalize(vec3f(p.x - u.cam.x, p.y + R0, p.z)); }
fn camPos() -> vec3f { return vec3f(u.cam.x, u.cam.y, 0.0); }
fn rayDir(uv: vec2f) -> vec3f {
  let n = vec2f(uv.x * 2.0 - 1.0, 1.0 - uv.y * 2.0);
  return normalize(u.cF.xyz + u.cR.xyz * (n.x * u.cR.w) + u.cU.xyz * (n.y * u.cU.w));
}
// distance along the ray to altitude H, seen from inside that shell
fn toShell(p: vec3f, d: vec3f, H: f32) -> f32 {
  let c = vec3f(p.x - u.cam.x, p.y + R0, p.z);
  let b = dot(c, d);
  let k = b * b - dot(c, c) + (R0 + H) * (R0 + H);
  return select(-1.0, -b + sqrt(max(k, 0.0)), k > 0.0);
}
// distance to the ground sphere, or -1
fn toGround(p: vec3f, d: vec3f, H: f32) -> f32 {
  let c = vec3f(p.x - u.cam.x, p.y + R0, p.z);
  let b = dot(c, d);
  let k = b * b - dot(c, c) + (R0 + H) * (R0 + H);
  if (k < 0.0 || b > 0.0) { return -1.0; }
  return -b - sqrt(k);
}
fn volW(t: f32) -> f32 { return log(max(t, VT0) / VT0) / log(VT1 / VT0); }
fn hg(c: f32, g: f32) -> f32 { let k = 1.0 + g * g - 2.0 * g * c; return (1.0 - g * g) / (k * sqrt(k)); } // isotropic = 1
fn ign(p: vec2f) -> f32 { return fract(52.9829189 * fract(dot(p, vec2f(0.06711056, 0.00583715)))); }
fn hash21(p: vec2f) -> f32 { var q = fract(vec3f(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
fn landUV(x: vec2f) -> vec2f { return vec2f(x.x * u.lay.x + x.y * u.lay.y, -x.x * u.lay.y + x.y * u.lay.x) / 96.0 + u.lay.zw; } // the land tile
