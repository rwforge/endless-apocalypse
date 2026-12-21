// Land: a fan of strips from 9 to 320 km, denser near the camera, lifted by the height tile.
struct V { @builtin(position) pos: vec4f, @location(0) p: vec3f }
const NX = 1100.0; const NZ = 900.0;
fn landUV(x: vec2f) -> vec2f { return x * u.n0.x + vec2f(0.0, u.n0.y); }
@vertex fn vs(@builtin(vertex_index) vi: u32, @builtin(instance_index) ii: u32) -> V {
  let gx = f32(vi >> 1u) / NX; let gz = (f32(ii) + f32(vi & 1u)) / NZ;
  let r = 9.0 * pow(320.0 / 9.0, gz);
  let az = (gx * 2.0 - 1.0) * atan(u.cR.w * 1.22) + atan2(u.cF.x, u.cF.z);
  let x = vec2f(u.cam.x + r * sin(az), r * cos(az));
  let lod = log2(max(r * 0.004 / 0.047, 1.0));
  let h = textureSampleLevel(tLand, sRep, landUV(x), lod).x;
  let rh = R0 + h; let q = x - vec2f(u.cam.x, 0.0);
  let y = (h * (2.0 * R0 + h) - dot(q, q)) / (sqrt(max(rh * rh - dot(q, q), 1.0)) + R0);
  var o: V; o.p = vec3f(x.x, y, x.y);
  let d = o.p - camPos(); let w = dot(d, u.cF.xyz);
  o.pos = vec4f(dot(d, u.cR.xyz) / u.cR.w, dot(d, u.cU.xyz) / u.cU.w, 0.5, w);
  return o;
}
struct O { @location(0) c: vec4f, @location(1) d: vec4f }
@fragment fn fs(v: V) -> O {
  let t = distance(v.p, camPos());
  let uv = v.pos.xy * u.res.zw;
  let l = textureSample(tLand, sAni, landUV(v.p.xz));
  let l2 = textureSample(tLand, sAni, landUV(v.p.xz) * 7.0 + 0.31);
  let n = normalize(vec3f(-l.y - 0.22 * l2.y, 1.0, -l.z - 0.22 * l2.z));
  let q = vec3f(uv, volW(t) - 0.004);
  let a0 = textureSampleLevel(tA0, sCl, q, 0.0); let a1 = textureSampleLevel(tA1, sCl, q, 0.0);
  let b0 = textureSampleLevel(tB0, sCl, q, 0.0); let b1 = textureSampleLevel(tB1, sCl, q, 0.0);
  let slope = 1.0 - n.y;
  let alb = mix(vec3f(0.34, 0.36, 0.40), vec3f(0.10, 0.092, 0.095), sat(slope * 3.4 + (l2.x - 0.9) * 0.6));
  var c = alb * (a0.rgb * (a0.w * max(dot(n, a1.xyz), 0.0) + 0.35 * n.y) + b0.rgb * (b0.w * max(dot(n, b1.xyz), 0.0) + 0.10) + u.amb.rgb * (0.5 + 0.5 * n.y));
  if (u.glow.w > 0.0) { // embers in the low ground, brightest along cracks
    let f = textureSampleLevel(tNoise, sRep, vec3f(v.p.xz * u.n2.x * 1.7 + vec2f(0.0, u.n2.y * 1.7), 0.31), 0.0); let g = textureSampleLevel(tNoise, sRep, vec3f(v.p.xz * u.n3.x + vec2f(0.0, u.n3.y), 0.63), 0.0);
    let vein = pow(sat(1.0 - abs(f.z - 0.5) * 7.0), 4.0) + pow(sat(1.0 - abs(g.z - 0.5) * 6.0), 5.0) * 0.8;
    let low = 1.0 - smoothstep(0.7, 1.9, altitude(v.p));
    c += vec3f(1.0, 0.24, 0.035) * u.glow.w * low * (vein * 1.1 * smoothstep(0.50, 0.66, f.w) * smoothstep(0.35, 0.65, g.x) + 0.16 * smoothstep(0.35, 0.7, f.w) * (0.4 + g.x));
  }
  var o: O; o.c = vec4f(c, 1.0); o.d = vec4f(t, 0.0, 0.0, 0.0);
  return o;
}
