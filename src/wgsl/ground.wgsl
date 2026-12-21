// Land: a fan of strips from 9 to 320 km, denser near the camera, lifted by the height tile.
struct V { @builtin(position) pos: vec4f, @location(0) p: vec3f, @location(1) c: vec3f }
struct Light { p: vec4f, c: vec4f }
const NX = 1300.0; const NZ = 1100.0;
fn landUV(x: vec2f) -> vec2f { return vec2f(x.x * u.lay.x + x.y * u.lay.y, -x.x * u.lay.y + x.y * u.lay.x) / 96.0 + u.lay.zw; }
fn unlay(g: vec2f) -> vec2f { return vec2f(g.x * u.lay.x - g.y * u.lay.y, g.x * u.lay.y + g.y * u.lay.x); }
fn heightAt(x: vec2f, lod: f32) -> f32 { return textureSampleLevel(tLand, sRep, landUV(x), lod).x; }
// small fires, as points: never thinner than a pixel, only dimmer
fn fires(p: vec2f, foot: vec2f, cells: f32, chance: f32, seed: f32) -> f32 {
  let s = (vec2f(p.x * u.n2.x, p.y * u.n2.x + u.n2.y)) * cells; let c = floor(s); let km = 1.0 / (u.n2.x * cells); var sum = 0.0;
  for (var y = -1.0; y <= 1.0; y += 1.0) { for (var x = -1.0; x <= 1.0; x += 1.0) {
    let o = c + vec2f(x, y); let id = o - floor(o / vec2f(4096.0, cells)) * vec2f(4096.0, cells); let h = hash21(id + seed); let h2 = hash21(id + seed + 17.0); let h3 = hash21(id + seed + 31.0);
    if (h > chance) { continue; }
    let r = 0.005 + 0.020 * h2 * h2 * h2 * h2; let d = (s - o - vec2f(hash21(id + seed + 43.0), h3)) * km; let rr = max(vec2f(r), foot);
    let fl = 0.72 + 0.28 * sin(u.tim.x * floor(120.0 + 260.0 * h3) + h2 * 40.0);
    sum += exp(-dot(d / rr, d / rr) * 1.6) * (r * r) / (rr.x * rr.y) * fl * (0.3 + 2.4 * h2 * h2);
  } }
  return sum;
}
fn onGlobe(x: vec2f, h: f32) -> vec3f {
  let rh = R0 + h; let q = x - vec2f(u.cam.x, 0.0);
  return vec3f(x.x, (h * (2.0 * R0 + h) - dot(q, q)) / (sqrt(max(rh * rh - dot(q, q), 1.0)) + R0), x.y);
}
@vertex fn vs(@builtin(vertex_index) vi: u32, @builtin(instance_index) ii: u32) -> V {
  let g = vec2f(f32(vi >> 1u) / NX, (f32(ii) + f32(vi & 1u)) / NZ); let x = scarXZ(g); let r = RN * pow(RF / RN, g.y);
  let lod = log2(max(r * 0.0033 / 0.047, 1.0));
  var o: V; o.p = onGlobe(x, heightAt(x, lod) + textureSampleLevel(tScar, sCl, g, 0.0).x); o.c = o.p;
  let d = o.p - camPos(); let w = dot(d, u.cF.xyz);
  o.pos = vec4f(dot(d, u.cR.xyz) / u.cR.w - u.gjit.x * w, dot(d, u.cU.xyz) / u.cU.w - u.gjit.y * w, 0.5, w);
  return o;
}
struct O { @location(0) c: vec4f, @location(1) d: vec4f }
@fragment fn fs(v: V) -> O {
  let rel = v.p - camPos(); let t = length(rel); let rd = rel / t;
  let uv = v.pos.xy * u.res.zw; let luv = landUV(v.p.xz);
  let l = textureSample(tLand, sAni, luv); let m = textureSample(tMat, sAni, luv); let k0 = textureSample(tRock, sAni, luv * 12.0); let k1 = textureSample(tRock, sAni, luv.yx * 53.0 + 0.3); let k = vec4f(mix(k0.x, k1.x, 0.45), k0.yz + k1.zy * 0.45, k0.w);
  let fw = abs(dpdx(v.p.xz)) + abs(dpdy(v.p.xz));
  let near = 1.0 - smoothstep(30.0, 110.0, t);
  let g0 = unlay(l.yz); let steep = length(g0);
  let rocky = smoothstep(0.08, 0.46, steep + (k.x - 0.45) * 0.42 + 0.12 * m.x);
  // new craters: height differences in the map give their slopes
  let sc = scarUV(v.p.xz); let sz = 1.0 / vec2f(textureDimensions(tScar)); let scar = textureSampleLevel(tScar, sCl, sc, 0.0);
  let rr = length(v.p.xz - vec2f(u.cam.x, 0.0)); let er = (v.p.xz - vec2f(u.cam.x, 0.0)) / rr; let ea = vec2f(er.y, -er.x);
  let ga = (textureSampleLevel(tScar, sCl, sc + vec2f(sz.x, 0.0), 0.0).x - textureSampleLevel(tScar, sCl, sc - vec2f(sz.x, 0.0), 0.0).x) / (4.0 * sz.x * azSpan() * rr);
  let gr = (textureSampleLevel(tScar, sCl, sc + vec2f(0.0, sz.y), 0.0).x - textureSampleLevel(tScar, sCl, sc - vec2f(0.0, sz.y), 0.0).x) / (2.0 * sz.y * log(RF / RN) * rr);
  let g = g0 + unlay(k.yz) * 0.10 * near * (0.22 + rocky) + er * gr + ea * ga;
  let up = upAt(v.p); let n = normalize(vec3f(-g.x, 1.0, -g.y) + vec3f(up.x, 0.0, up.z));
  let alt = l.x;
  // dark red-brown rock; pale dust and salt in the flats, drifted, thinning where the ground rises
  let drift = k.w + 0.30 * m.y + (k1.w - 0.5) * 0.5 + (k0.x - 0.45) * 0.9;
  let flat_ = (1.0 - rocky) * smoothstep(1.35, 0.55, alt + k.w * 0.35);
  var alb = mix(vec3f(0.150, 0.112, 0.120), vec3f(0.098, 0.052, 0.050), rocky);
  alb = mix(alb, vec3f(0.34, 0.345, 0.40), flat_ * smoothstep(-0.45, 0.65, drift));
  alb = mix(alb, vec3f(0.40, 0.40, 0.42), 0.65 * sat(m.w));
  let burnt = burnAt(v.p.z);
  alb = mix(alb, vec3f(0.050, 0.042, 0.042), max(sat(scar.z), 0.62 * smoothstep(0.02, 0.35, burnt))); alb = mix(alb, vec3f(0.20, 0.185, 0.185), 0.55 * sat(scar.w));
  alb *= 0.50 + 0.95 * k.x;
  let q = vec3f(uv, volW(t) - 0.004);
  let a0 = textureSampleLevel(tA0, sCl, q, 0.0);
  let sun = smoothstep(-0.10, 0.16, u.key.y / max(length(u.key.xz), 1e-3) - l.w) * max(dot(n, u.key.xyz), 0.0);
  let ao = mix(1.0, m.z, 0.85);
  var c = alb * ((u.keyC.rgb * sun * u.lit.x * (0.35 + 0.65 * sat(a0.w)) + a0.rgb * 0.30 * ao) + u.amb.rgb * u.lit.y * ao * (0.55 + 0.45 * n.y));
  // the dusty flats shine a little where they face the horizon
  let fr = pow(1.0 - max(dot(-rd, n), 0.0), 4.0) * flat_;
  c += (u.hazC.rgb * 0.5 + u.amb.rgb * 0.5) * fr * u.lit.z;
  for (var i = 0u; i < u32(u.num.x) && i < 48u; i++) {
    let L = lights[i]; let w = L.p.xyz - v.p; let r2 = dot(w, w);
    if (r2 > L.c.w * L.c.w) { continue; }
    let r = sqrt(r2); let wd = w / r; let edge = 1.0 - r / L.c.w; let I = L.c.rgb * edge * edge / (r2 + L.p.w * L.p.w);
    if (dot(I, LUM) < 0.006) { continue; }
    let nl = max(dot(n, wd), 0.0); let hv = normalize(wd - rd); let nh = max(dot(n, hv), 0.0); if (nl <= 0.0) { continue; }
    // ridges in between hide the light
    var sh = 1.0; let st = min(r, 12.0) / 5.0;
    for (var j = 1; j < 5; j++) { let s = v.p + wd * (st * f32(j)); sh = min(sh, sat(0.5 + (altitude(s) - heightAt(s.xz, 2.0) + 0.03) * 3.0 / (st * f32(j) * 0.12 + 0.25))); if (sh < 0.01) { break; } }
    let a = 0.10; let dd = nh * nh * (a - 1.0) + 1.0;
    let spec = a / (3.1416 * dd * dd) * 0.05 * (0.2 + 0.8 * pow(1.0 - max(dot(hv, wd), 0.0), 3.0)) * flat_ * 6.0;
    c += I * sh * (alb * nl + spec * nl);
  }
  // heat: crater floors, ember rivers in the valleys, scattered fires
  c += vec3f(1.0, 0.27, 0.050) * scar.y * scar.y * 7.0 + vec3f(1.0, 0.11, 0.016) * scar.y * 0.8;
  if (burnt > 0.003) {
    let cl1 = textureSampleLevel(tNoise, sRep, vec3f(v.p.xz * u.n2.x + vec2f(0.0, u.n2.y), 0.21), 0.0); let cl2 = textureSampleLevel(tNoise, sRep, vec3f(v.p.xz * u.n3.x + vec2f(0.0, u.n3.y), 0.77), 0.0);
    let foot = max(fw * 0.65, vec2f(0.004));
    let cluster = pow(smoothstep(0.46, 0.80, cl1.z * 0.62 + cl2.w * 0.46), 2.0);
    let f = fires(v.p.xz, foot, 110.0, sat(cluster * 1.6), 1.0) + fires(v.p.xz, foot, 27.0, 0.10 + 0.25 * cluster, 5.0) * 3.0;
    let river = smoothstep(0.52, 0.95, m.y) * smoothstep(1.7, 0.7, alt) * pow(sat(1.0 - abs(cl2.z - 0.5) * 3.2), 2.0) * smoothstep(0.42, 0.60, cl1.w);
    c += vec3f(1.0, 0.27, 0.050) * f * 78.0 * pow(burnt, 1.6) * (1.0 - 0.82 * smoothstep(0.25, 0.7, steep)) + vec3f(1.0, 0.17, 0.028) * (river * 2.0 + cluster * 0.08) * burnt * burnt * 3.6;
  }
  let hz = textureSampleLevel(tHaze, sCl, vec3f(uv, volW(t)), 0.0); c = c * hz.a + hz.rgb;
  var o: O; o.c = vec4f(c, 1.0); o.d = vec4f(t, 0.0, 0.0, 0.0);
  return o;
}
