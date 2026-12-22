// Land: a fan of strips from 9 to 320 km, denser near the camera, lifted by the height tile.
struct V { @builtin(position) pos: vec4f, @location(0) p: vec3f, @location(1) c: vec3f }
struct Light { p: vec4f, c: vec4f }
// NX, NZ: how fine the fan is, from tiers.js
fn unlay(g: vec2f) -> vec2f { return vec2f(g.x * u.lay.x - g.y * u.lay.y, g.x * u.lay.y + g.y * u.lay.x); }
fn heightAt(x: vec2f, lod: f32) -> f32 { return textureSampleLevel(tLand, sRep, landUV(x), lod).x; }
// small fires, as points: never thinner than a pixel, only dimmer
fn fires(p: vec2f, foot: vec2f, cells: f32, chance: f32, seed: f32) -> f32 {
  let s = (vec2f(p.x * u.n2.x, p.y * u.n2.x + u.n2.y)) * cells; let c = floor(s); let km = 1.0 / (u.n2.x * cells); var sum = 0.0;
  for (var y = -1.0; y <= 1.0; y += 1.0) { for (var x = -1.0; x <= 1.0; x += 1.0) {
    let o = c + vec2f(x, y); let id = o - floor(o / vec2f(4096.0, cells)) * vec2f(4096.0, cells); let h = hash21(id + seed); let h2 = hash21(id + seed + 17.0); let h3 = hash21(id + seed + 31.0);
    if (h > chance) { continue; }
    let r = 0.004 + 0.036 * pow(h2, 9.0); let d = (s - o - vec2f(hash21(id + seed + 43.0), h3)) * km; let rr = max(vec2f(r), foot);
    let fl = 0.72 + 0.28 * sin(u.tim.x * floor(120.0 + 260.0 * h3) + h2 * 40.0);
    sum += exp(-dot(d / rr, d / rr) * 1.6) * (r * r) / (rr.x * rr.y) * fl * (0.25 + 1.6 * h2 * h2);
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
// The mesh stays with the view while the land slides through below it, and near the camera it is coarser than the land: by itself it would give the rim of a crater
// another shape in every frame. So each pixel looks for the true surface along its own ray, from a little before the mesh to a little behind it. Returns the distance
fn surface(rd: vec3f, t0: f32, rr: f32) -> f32 {
  let lod = log2(max(rr * 0.0033 / 0.047, 1.0)); let D = rr * log(RF / RN) / NZ * 2.0; let o = camPos(); var a = t0 - D;
  let s0 = textureSampleLevel(tScar, sCl, scarUV((o + rd * a).xz), 0.0).x; let s1 = textureSampleLevel(tScar, sCl, scarUV((o + rd * (t0 + D)).xz), 0.0).x;
  var p = o + rd * a; var fa = altitude(p) - heightAt(p.xz, lod) - s0; if (fa <= 0.0) { a -= 2.5 * D; p = o + rd * a; fa = altitude(p) - heightAt(p.xz, lod) - s0; if (fa <= 0.0) { return t0; } } // behind a rim the mesh has cut off: from further back
  var st = D * 0.4;
  for (var i = 0; i < 14; i++) {
    let b = a + st; p = o + rd * b; let fb = altitude(p) - heightAt(p.xz, lod) - mix(s0, s1, sat((b - t0 + D) / (2.0 * D)));
    if (fb <= 0.0) {
      let c = a + st * fa / (fa - fb); p = o + rd * c; let fc = altitude(p) - heightAt(p.xz, lod) - mix(s0, s1, sat((c - t0 + D) / (2.0 * D)));
      return select(a + (c - a) * fa / max(fa - fc, 1e-6), c + (b - c) * fc / max(fc - fb, 1e-6), fc > 0.0);
    }
    a = b; fa = fb; if (b > t0 + D) { st *= 1.5; }
  }
  return t0;
}
struct O { @location(0) c: vec4f, @location(1) d: vec4f }
@fragment fn fs(v: V) -> O {
  let ray = v.p - camPos(); let tm = length(ray); let rd = ray / tm; let t = surface(rd, tm, length(v.p.xz - vec2f(u.cam.x, 0.0))); let vp = camPos() + rd * t;
  let uv = v.pos.xy * u.res.zw; let luv = landUV(vp.xz); let mx = landUV(v.p.xz); let ux = dpdx(mx); let uy = dpdy(mx);
  let l = textureSampleGrad(tLand, sAni, luv, ux, uy); let m = textureSampleGrad(tMat, sAni, luv, ux, uy); let k0 = textureSampleGrad(tRock, sAni, luv * 12.0, ux * 12.0, uy * 12.0); let k1 = textureSampleGrad(tRock, sAni, luv.yx * 53.0 + 0.3, ux.yx * 53.0, uy.yx * 53.0); let k = vec4f(mix(k0.x, k1.x, 0.45), k0.yz + k1.zy * 0.45, k0.w);
  let fw = abs(dpdx(v.p.xz)) + abs(dpdy(v.p.xz));
  let near = 1.0 - smoothstep(30.0, 110.0, t);
  let g0 = unlay(l.yz); let steep = length(g0);
  let rocky = smoothstep(0.08, 0.46, steep * (0.45 + 0.55 * smoothstep(0.7, 1.5, l.x)) + (k.x - 0.45) * 0.42 + 0.12 * m.x);
  // new craters: height differences in the map give their slopes
  let sc = scarUV(vp.xz); let sz = 1.0 / vec2f(textureDimensions(tScar)); let scar = textureSampleLevel(tScar, sCl, sc, 0.0);
  let rr = length(vp.xz - vec2f(u.cam.x, 0.0)); let er = (vp.xz - vec2f(u.cam.x, 0.0)) / rr; let ea = vec2f(er.y, -er.x);
  let ga = (textureSampleLevel(tScar, sCl, sc + vec2f(sz.x, 0.0), 0.0).x - textureSampleLevel(tScar, sCl, sc - vec2f(sz.x, 0.0), 0.0).x) / (4.0 * sz.x * azSpan() * rr);
  let gr = (textureSampleLevel(tScar, sCl, sc + vec2f(0.0, sz.y), 0.0).x - textureSampleLevel(tScar, sCl, sc - vec2f(0.0, sz.y), 0.0).x) / (2.0 * sz.y * log(RF / RN) * rr);
  // layers in the rock: shelves and small cliffs, bent and broken, so slopes are not smooth folds
  let bed = l.x * 3.1 + (k0.x - 0.45) * 2.6 + m.x * 1.7 + k0.w * 1.6 + m.w; let layer = fract(sin(floor(bed) * 12.99) * 437.6); let ledge = mix(0.5, abs(fract(bed) - 0.5) * 2.0, smoothstep(0.35, 0.8, layer)); // only some layers stand out
  let g = g0 * mix(1.0, 0.62 + 0.76 * smoothstep(0.15, 0.85, ledge), rocky * near) + unlay(k.yz) * near * (0.022 + 0.20 * rocky) + er * gr + ea * ga;
  let up = upAt(vp); let n = normalize(vec3f(-g.x, 1.0, -g.y) + vec3f(up.x, 0.0, up.z));
  let alt = l.x;
  // dark red-brown rock; pale dust and salt in the flats, drifted, thinning where the ground rises
  let drift = k.w + 0.30 * m.y + (k1.w - 0.5) * 0.5 + (k0.x - 0.45) * 0.9;
  let flat_ = (1.0 - rocky) * smoothstep(1.35, 0.55, alt + k.w * 0.35);
  var alb = mix(vec3f(0.135, 0.092, 0.098), vec3f(0.088, 0.046, 0.045), rocky);
  alb *= mix(1.0, 0.70 + 0.65 * layer, rocky * near);
  alb = mix(alb, vec3f(0.60, 0.59, 0.70), flat_ * smoothstep(-0.25, 0.60, drift + (k1.x - 0.45) * 0.9) * (0.80 + 0.40 * k1.x));
  alb = mix(alb, vec3f(0.40, 0.40, 0.42), 0.65 * sat(m.w));
  let burnt = burnAt(vp.z);
  alb = mix(alb, vec3f(0.050, 0.042, 0.042), max(sat(scar.z), 0.80 * smoothstep(0.02, 0.35, burnt))); alb = mix(alb, vec3f(0.20, 0.185, 0.185), 0.55 * sat(scar.w));
  alb *= 0.50 + 0.95 * k.x;
  let q = vec3f(uv, volW(t) - 0.004);
  let a0 = textureSampleLevel(tA0, sCl, q, 0.0);
  let sun = smoothstep(-0.10, 0.16, u.key.y / max(length(u.key.xz), 1e-3) - l.w) * max(dot(n, u.key.xyz), 0.0);
  let ao = mix(1.0, m.z, 0.85);
  var c = alb * ((u.keyC.rgb * sun * u.lit.x * (0.35 + 0.65 * sat(a0.w)) + a0.rgb * 0.30 * ao) + u.amb.rgb * u.lit.y * ao * (0.55 + 0.45 * n.y));
  // the dusty flats shine a little where they face the horizon
  let fr = pow(1.0 - sat(dot(-rd, n)), 3.0) * flat_ * (0.55 + 0.6 * k1.x) * ao;
  c += (u.hazC.rgb * 0.45 + u.skyC.rgb * 0.75) * fr * u.lit.z;
  for (var i = 0u; i < u32(u.num.x) && i < 96u; i++) {
    let L = lights[i]; let w = L.p.xyz - vp; let r2 = dot(w, w);
    if (r2 > L.c.w * L.c.w) { continue; }
    let r = sqrt(r2); let wd = w / r; let edge = 1.0 - r / L.c.w; let I = L.c.rgb * edge * edge / (r2 + L.p.w * L.p.w);
    if (dot(I, LUM) < 0.006) { continue; }
    let nl = sat((dot(n, wd) + 0.30 * flat_) / (1.0 + 0.30 * flat_)); let hv = normalize(wd - rd); let nh = max(dot(n, hv), 0.0); if (nl <= 0.0) { continue; }
    // ridges in between hide the light
    var sh = 1.0; let st = min(r, 12.0) / 5.0; let many = select(5, select(3, 1, L.p.w < 0.0), L.p.w < 0.0 || dot(I, LUM) * nl < 0.020); // faint light needs no sharp shadow, and what the clouds throw back has none
    for (var j = 1; j < many; j++) { let s = vp + wd * (st * f32(j)); sh = min(sh, sat(0.5 + (altitude(s) - heightAt(s.xz, 2.0) + 0.03) * 3.0 / (st * f32(j) * 0.12 + 0.25))); if (sh < 0.01) { break; } }
    let a = 0.10; let dd = nh * nh * (a - 1.0) + 1.0;
    let spec = a / (3.1416 * dd * dd) * 0.05 * (0.2 + 0.8 * pow(1.0 - sat(dot(hv, wd)), 3.0)) * flat_ * 6.0;
    c += I * sh * (alb * nl + spec * nl);
  }
  // heat: crater floors, ember rivers in the valleys, scattered fires
  let lie = length(g0 + er * gr + ea * ga); let pool = scar.y * (1.0 - smoothstep(0.16, 0.42, lie)); // it lies on the floor and runs off walls and mountainsides
  c += vec3f(1.0, 0.27, 0.050) * pool * pool * 7.0 + vec3f(1.0, 0.11, 0.016) * pool * 0.8;
  if (burnt > 0.003) {
    let cl1 = textureSampleLevel(tNoise, sRep, vec3f(vp.xz * u.n2.x + vec2f(0.0, u.n2.y), 0.21), 0.0); let cl2 = textureSampleLevel(tNoise, sRep, vec3f(vp.xz * u.n3.x + vec2f(0.0, u.n3.y), 0.77), 0.0);
    let foot = max(fw * 0.65, vec2f(0.004));
    // most of the plain is dark; fire holds on in a few places, densest in their middle
    let cc = cl1.z * 0.55 + cl2.w * 0.30 + cl2.x * 0.18; let cluster = smoothstep(0.60, 0.80, cc); let level = 1.0 - smoothstep(0.10, 0.34, lie);
    let f = (fires(vp.xz, foot, 120.0, cluster * cluster, 1.0) + fires(vp.xz, foot, 31.0, 0.35 * cluster + 0.003, 5.0) * 5.0) * level;
    // ember rivers wind over the plains: contours of a slow noise, with side arms, crusted over in places; never thinner than a pixel, only dimmer
    let v1 = cl2.z + (k0.x - 0.45) * 0.030 + (cl1.x - 0.5) * 0.10; let v2 = cl1.w + (k0.w) * 0.020 + (cl2.x - 0.5) * 0.12; let px = max(fw.x, fw.y); let f1 = px * u.n3.x * 5.0; let f2 = px * u.n2.x * 5.0; let d1 = abs(v1 - 0.5); let d2 = abs(v2 - 0.5);
    let w1 = max(0.0075, f1 * 0.8); let w2 = max(0.0035, f2 * 0.8); let main_ = exp(-d1 * d1 / (w1 * w1)) * 0.0075 / w1; let arm = exp(-d2 * d2 / (w2 * w2)) * 0.0035 / w2 * smoothstep(0.10, 0.02, d1);
    let river = (main_ + 0.45 * arm) * smoothstep(1.7, 1.0, alt) * smoothstep(0.50, 0.66, cl1.z * 0.6 + cl1.x * 0.4) * (0.12 + 1.5 * smoothstep(0.30, 0.70, k1.x)) + 0.05 * exp(-d1 * d1 * 900.0) * smoothstep(1.7, 1.0, alt) * smoothstep(0.50, 0.66, cl1.z * 0.6 + cl1.x * 0.4);
    c += vec3f(1.0, 0.27, 0.050) * f * 120.0 * pow(burnt, 1.15) + vec3f(1.0, 0.17, 0.028) * cluster * 0.45 * level * pow(burnt, 1.2) + vec3f(1.0, 0.24, 0.042) * river * level * 15.0 * pow(burnt, 1.1);
  }
  let hz = textureSampleLevel(tHaze, sCl, vec3f(uv, volW(t)), 0.0); c = c * hz.a + hz.rgb;
  var o: O; o.c = vec4f(c, 1.0); o.d = vec4f(t, 0.0, 0.0, 0.0);
  return o;
}
