// Light volume: a grid along the view rays. Two sets, so light from above and light from fires never average into one direction.
// A: cool key light, moon, rings. B: meteors, impacts, burning ground.
// v0 = rgb of the spread light, w = how much of it is direct; v1 = direction towards the light, w unused
struct Light { p: vec4f, c: vec4f } // xyz km, w source radius; rgb, w range
fn extC(p: vec3f, blur: f32) -> f32 { return u.cl.x * 0.62 * smoothstep(-0.05 - blur * 0.3, 0.75 + blur * 0.3, fieldCoarse(p, blur)); }
// wide: tangent of half the light's angle; the farther the blocker, the softer its shadow
fn tauTo(p: vec3f, d: vec3f, dist: f32, wide: f32) -> f32 {
  if (max(altitude(p), altitude(p + d * dist)) < BASE) { return 0.0; }
  var tau = 0.0; var a = 0.12;
  for (var i = 0; i < 8; i++) {
    let b = min(a * 1.7 + 0.12, dist);
    if (b <= a) { break; }
    tau += extC(p + d * mix(a, b, 0.5), mix(a, b, 0.5) * wide) * (b - a); a = b;
    if (tau > 14.0) { break; }
  }
  return tau;
}
// for light from beyond the overcast: the near path, then the overcast itself
fn tauSky(p: vec3f, d: vec3f, over: f32) -> f32 {
  var tau = tauTo(p, d, 9.0, 0.13);
  let t0 = select(max(toShell(p, d, 15.5), 9.0), 9.0, altitude(p) > 15.5); /* from inside the overcast the sum starts here: towards a low moon the way may dip below it or just not, and patches of light would switch */ let t1 = min(toShell(p, d, 22.3), 260.0);
  if (t1 > t0) { for (var i = 0; i < 5; i++) { let s = mix(t0, t1, (f32(i) + 0.5) / 5.0); tau += over * extC(p + d * s, min(s * 0.13, 6.0)) * (t1 - t0) / 5.0; } }
  return tau;
}
struct Acc { f: vec3f, m: vec3f, v: vec3f }
fn add(a: ptr<function, Acc>, c: vec3f, d: vec3f, tau: f32) {
  // what comes through thick cloud and smoke is redder
  let s = exp(-tau * vec3f(0.90, 1.05, 1.15)); let m = 0.42 * exp(-tau * vec3f(0.24, 0.38, 0.44)) + 0.20 * exp(-tau * vec3f(0.060, 0.105, 0.13));
  (*a).f += c * s; (*a).m += c * m; (*a).v += d * dot(c * (s + 0.4 * m), LUM);
}
fn pack0(a: Acc) -> vec4f { return vec4f(a.m, dot(a.f, LUM) / max(dot(a.m, LUM), 1e-7)); }
fn pack1(a: Acc) -> vec4f { let l = dot(a.f + 0.4 * a.m, LUM); return vec4f(a.v / max(l, 1e-7), 0.0); }
@compute @workgroup_size(4, 4, 4)
fn main(@builtin(global_invocation_id) id: vec3u) {
  let dim = vec3f(textureDimensions(oA0));
  if (any(vec3f(id) >= dim)) { return; }
  let g = (vec3f(id) + 0.5) / dim;
  let t = VT0 * pow(VT1 / VT0, g.z);
  let p = camPos() + rayDir(g.xy) * t;
  let up = upAt(p);
  let alt = altitude(p);
  var A: Acc; var B: Acc;
  if (alt > -0.5) {
    add(&A, u.keyC.rgb, u.key.xyz, tauSky(p, u.key.xyz, 0.05));
    if (dot(u.moonC.rgb, vec3f(1.0)) > 1e-4) { add(&A, u.moonC.rgb, u.moon.xyz, tauSky(p, u.moon.xyz, mix(0.0, 1.0, smoothstep(-0.09, 0.0, u.moon.y)))); } // low down it burns along under the clouds
    for (var i = 0u; i < u32(u.num.x) && i < 96u; i++) {
      let L = lights[i]; let v = L.p.xyz - p; let r2 = dot(v, v);
      if (r2 > L.c.w * L.c.w || L.p.w < 0.0) { continue; } // below 0: for the land alone
      let r = sqrt(r2); let edge = 1.0 - r / L.c.w;
      let c = L.c.rgb * edge * edge / (r2 + L.p.w * L.p.w);
      if (dot(c, LUM) < 4e-4) { continue; }
      add(&B, c, v / max(r, 1e-3), tauTo(p, v / max(r, 1e-3), max(r - L.p.w * 0.5, 0.1), 0.04));
    }
    let gl = groundGlow(p, alt);
    if (dot(gl, LUM) > 1e-5) { add(&B, gl, -up, tauTo(p, -up, max(alt - 1.0, 0.1), 0.5)); }
  }
  textureStore(oA0, id, pack0(A)); textureStore(oA1, id, pack1(A));
  textureStore(oB0, id, pack0(B)); textureStore(oB1, id, pack1(B));
}
