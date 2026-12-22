// Clouds: marched along the view rays, light taken from the light volume and shadowed again nearby at full detail.
// a thin shell that light gets through, around a dense core
fn extF(e: f32, soft: f32) -> f32 { return u.cl.x * smoothstep(0.0, soft, e) * (0.22 + 0.78 * smoothstep(0.03, 0.40, e)); }
fn lit(m: vec4f, v: vec4f, tau: f32, rd: vec3f, g: f32, cav: f32) -> vec3f {
  let c = dot(rd, v.xyz);
  let ph = 0.62 * hg(c, g) + 0.38 * hg(c, -0.18);
  return m.rgb * (m.w * ph * exp(-tau) * 0.95 * mix(1.0, cav, 0.45) + (0.90 * exp(-0.34 * tau) + 0.25 * exp(-0.07 * tau)) * cav);
}
// the same by the light of a fire, most often from within or from one side: less of it strays round to the dark side
fn litFire(m: vec4f, v: vec4f, tau: f32, rd: vec3f, cav: f32, calm: f32) -> vec3f { // calm: 0 in the flash, which may burn out, 1 after it
  let c = dot(rd, v.xyz); let ph = 0.62 * hg(c, 0.5) + 0.38 * hg(c, -0.18);
  let near_ = 1.0 / (1.0 + 0.55 * calm * dot(m.rgb, LUM)); // close to a fire the light is so strong that lit and dark side would both run into white
  return m.rgb * near_ * (m.w * ph * exp(-(1.0 + 0.7 * calm) * tau) * 2.1 * mix(1.0, cav, 0.60) + (0.21 * exp(-0.85 * tau) + 0.028 * exp(-0.08 * tau)) * cav * (0.25 + 0.75 * min(cav, 1.3)));
}
// dust is denser than cloud: what faces the light burns, what turns away goes dark
fn litDust(m: vec4f, v: vec4f, tau: f32, rd: vec3f, cav: f32) -> vec3f {
  let c = dot(rd, v.xyz); let ph = 0.62 * hg(c, 0.5) + 0.38 * hg(c, -0.18);
  return m.rgb * (m.w * ph * exp(-tau) * 1.7 * mix(1.0, cav, 0.35) + (0.40 * exp(-0.75 * tau) + 0.055 * exp(-0.08 * tau)) * cav);
}
// the plumes a ray can meet, with where it enters and leaves their surroundings. Too few and dust, fire or smoke is missing in a box-shaped piece:
// over twelve seeds none met more than 34
const MEET = 40;
var<private> pn: i32 = 0; var<private> pid: array<u32, MEET>; var<private> p0: array<f32, MEET>; var<private> p1: array<f32, MEET>;
// first, once for a block of 8 x 8 rays: which plumes come near any of them. Each of the block's rays looks at its share
var<workgroup> wn: atomic<u32>; var<workgroup> wid: array<u32, 96>;
fn sieve(li: u32, ro: vec3f, rc: vec3f, spread: f32) {
  for (var i = li; i < u32(u.veil.z) && i < 176u; i += 64u) {
    let P = plumes[i]; var c: vec3f; var r: f32;
    if (P.b.z < 0.0) { let bl = 0.5 * (max(P.b.x, 0.0) + 12.0 / P.c.w); let ax = P.a.xyz + vec3f(WIND.x, 0.0, WIND.y) * bl; let w0 = ax - ro; let b = -dot(rc, P.c.xyz); let den = max(1.0 - b * b, 1e-3); let s = clamp((b * dot(rc, w0) + dot(P.c.xyz, w0)) / den, 0.0, TRAIL); c = ax - P.c.xyz * s; r = P.a.w * 2.0 + 0.05 + 0.090 * bl; }
    else { let h = 0.5 * (P.c.y - P.c.x); c = P.a.xyz + vec3f(0.0, h, 0.0); r = sqrt(P.c.z * P.c.z + h * h) + 0.3; }
    let v = c - ro; let tc = dot(v, rc); if (tc < -r) { continue; } let d = length(v - rc * max(tc, 0.0)); if (d > r + (max(tc, 0.0) + r) * spread) { continue; }
    let k = atomicAdd(&wn, 1u); if (k < 96u) { wid[k] = i; }
  }
}
fn gather(ro: vec3f, rd: vec3f, tEnd: f32) {
  let hd = length(rd.xz); let d = rd.xz / max(hd, 1e-4);
  let many = min(atomicLoad(&wn), 96u);
  for (var l = 0u; l < many; l++) {
    let i = wid[l]; let P = plumes[i]; let R = P.a.w;
    if (P.b.z < 0.0) { // trail: nearest points of the ray and its line
      let bl = 0.5 * (max(P.b.x, 0.0) + 12.0 / P.c.w); let ax = P.a.xyz + vec3f(WIND.x, 0.0, WIND.y) * bl; // the middle of what the wind may have made of it (trailAt)
      let w0 = ax - ro; let b = -dot(rd, P.c.xyz); let den = max(1.0 - b * b, 1e-3); let dq = dot(rd, w0); let e = -dot(P.c.xyz, w0);
      let s = clamp((b * dq - e) / den, 0.0, TRAIL); let c = ax - P.c.xyz * s; let tc = dot(rd, c - ro); let wmax = R * 2.0 + 0.05 + 0.090 * bl;
      if (tc < 0.5 || distance(ro + rd * tc, c) > wmax) { continue; }
      let hl = wmax / sqrt(den) * 1.2; let t1 = min(tc + hl, tEnd); if (tc - hl >= t1) { continue; }
      if (pn < MEET) { pid[pn] = i; p0[pn] = max(tc - hl, 0.1); p1[pn] = t1; pn++; } continue;
    }
    let B = P.c.z; let o = P.a.xz - ro.xz;
    let m = dot(o, d); let k = B * B - (dot(o, o) - m * m); if (k <= 0.0) { continue; }
    let s = sqrt(k); let t0 = max(m - s, 0.1) / hd; var t1 = min((m + s) / hd, tEnd); if (t1 <= t0) { continue; }
    // above the cap or under the ground all the way: not met
    let a0 = altitude(ro + rd * t0); let a1 = altitude(ro + rd * t1); let top = P.c.y;
    if (min(a0, a1) > top) { continue; }
    if (pn < MEET) { pid[pn] = i; p0[pn] = t0; p1[pn] = t1; pn++; }
  }
}
struct Near { v: vec4f, i: i32, c: f32 }
var<private> pnext: f32; // where along the ray the next plume may begin
var<private> psize: f32; // and how long a stride may be there, so that none steps over a flame
fn plumesAt(p: vec3f, t: f32, foot: f32) -> Near {
  var r: Near; r.v = vec4f(-1e3, 0.0, 1.0, 0.0); r.i = -1; pnext = 1e6; psize = 1e6;
  for (var j = 0; j < pn; j++) {
    if (t > p1[j]) { continue; }
    if (t < p0[j]) { pnext = min(pnext, p0[j]); continue; }
    var v: vec4f; var c = 0.0; if (plumes[pid[j]].b.z < 0.0) { v = trailAt(p, plumes[pid[j]], foot); c = cloudy; } else { v = plumeAt(p, plumes[pid[j]], pid[j], foot, 2); } psize = min(psize, 0.30 * plumes[pid[j]].a.w); if (v.x < 0.0) { p0[j] = t - v.x * 0.80; pnext = min(pnext, p0[j]); } // nothing of it before that: it need not be asked again until then
    if (v.x > r.v.x) { r.v = v; r.i = j; r.c = c; }
  }
  return r;
}
@compute @workgroup_size(8, 8)
fn main(@builtin(global_invocation_id) id: vec3u, @builtin(local_invocation_index) li: u32, @builtin(workgroup_id) wg: vec3u) {
  let dim = vec2u(u.cres.xy);
  let mid = (vec2f(wg.xy * 8u) + 4.0 + u.jit.xy) * u.cres.zw; let rc = rayDir(mid); sieve(li, camPos(), rc, length(rayDir(mid + 4.5 * u.cres.zw) - rc) * 1.05); workgroupBarrier();
  if (any(id.xy >= dim)) { return; }
  let uv = (vec2f(id.xy) + 0.5 + u.jit.xy) * u.cres.zw;
  let rd = rayDir(uv); let ro = camPos();
  let gp = vec2i(clamp(uv * u.res.xy, vec2f(0.0), u.res.xy - 1.0));
  let gd = textureLoad(tDist, gp, 0).x;
  let tBase = toShell(ro, rd, BASE); // under the clouds there is nothing of them: the ray goes straight to where the layer begins
  let tFull = select(400.0, min(gd, 400.0), gd > 0.0); // resolve.wgsl and compose.wgsl go by this one
  var tEnd = min(tFull, max(toShell(ro, rd, CROWN), 1.0)); // and nothing above it
  let bn = textureLoad(tBlue, vec2i(id.xy) & vec2i(63), 0).xy; let rnd = fract(bn.x + bn.y / 256.0 + u.jit.z);
  var T = 1.0; var L = vec3f(0.0); var ds = 0.0; var ws = 0.0;
  gather(ro, rd, tEnd);
  var t = 0.6 + rnd * 0.25; var pe = -1.0; var pt = 0.0; var fine = 1.0;
  for (var i = 0; i < CLOUD_STEPS; i++) {
    if (t >= tEnd || T < 0.045) { break; }
    let p = ro + rd * t; let under = t < tBase;
    var w: Wx; if (!under) { w = wxAt(p); }
    let fi = f32(i); let left = f32(CLOUD_STEPS) - fi;
    // steps grow with distance; from a third of the way on they also grow enough to reach the end with the steps that are left
    let need = t * max(log(min(tEnd, 330.0) / t), 0.0) / left * 1.35 * smoothstep(0.25, 0.60, fi / f32(CLOUD_STEPS));
    let st0 = max(max(0.035, t * STEP_K) * (1.0 + 0.004 * fi), need);
    // short strides near a plume, but never so short that the ray would end before the clouds behind it
    let foot = max(t * u.jit.w, st0 * 0.10);
    var fe = vec4f((t - tBase) / 0.85, 0.0, 0.0, 1.0); if (!under) { fe = fieldFine(p, w, foot); } let wide = max(st0 - 0.12, 0.0) * 0.25; var e = fe.x + wide * fe.z; // far off, edges are widened to the step so thin cloud is never skipped
    var pl: Near; pl.i = -1; pnext = 1e6; psize = 1e6; if (pn > 0) { pl = plumesAt(p, t, foot); if (pl.v.x > e) { e = pl.v.x; } else { pl.i = -1; } }
    if (e <= 0.0) { pe = e; pt = t; fine = 0.3; let jit = 0.80 + 0.40 * fract(rnd + fi * 0.618034); let toNext = max(pnext - t, min(st0 * 0.40, max(psize, need * 0.8)) * jit) + 0.002; t += min(select(max(st0 * 0.62, -e * 0.85) * jit, tBase - t + 0.002 + 0.3 * st0 * rnd, under), toNext); continue; }
    let sq = min(st0, max(psize, need * 0.8)); // the stride here, or a flame thinner than it would be passed over, or fade
    if (pe < 0.0) { // just went in: go back to the surface, so every ray starts its light at the same depth
      t = mix(pt, t, sat(pe / (pe - e))) + select(st0, sq, pl.i >= 0) * 0.12 * rnd; pe = 1.0; continue;
    }
    let st = st0 * fine; fine = min(fine * 1.35, 1.0);
    let soft = max(u.cl.y * (1.0 + 9.0 * fe.y), st0 * 0.8); let sl = max(soft, 0.05);
    if (pl.i >= 0) {
      // dust: thick, brown, lit by the volume from outside and by its own fire from within
      let P = plumes[pid[pl.i]]; let R = P.a.w; let sp = max(min(st, sq), select(0.075 * R, R * (0.012 + 0.0095 * min(pl.v.w, 9.0)), P.b.z < 0.0)); let heat = pl.v.y; let trail = P.b.z < 0.0; let thin = select(mix(1.0, 0.50, smoothstep(12.0, 40.0, P.b.x)), max(mix(0.80, 0.15, smoothstep(0.5, 13.0, pl.v.w)), 0.46 * pl.c), trail);
      let ex = u.cl.x * 0.75 * smoothstep(0.0, max(select(mix(0.10, 0.34, smoothstep(14.0, 36.0, P.b.x)), mix(0.28, 0.95, pl.c), trail) * R, sq * 0.7), e) * (0.015 + 0.985 * thin * thin) * min(1.0, 0.7 / sq);
      let a = 1.0 - exp(-ex * sp);
      if (a > 0.002) {
        let q = vec3f(uv, volW(t)); let a0 = textureSampleLevel(tA0, sCl, q, 0.0); let a1 = textureSampleLevel(tA1, sCl, q, 0.0); let b0 = textureSampleLevel(tB0, sCl, q, 0.0); let b1 = textureSampleLevel(tB1, sCl, q, 0.0);
        let k = R * 0.35; let da = a1.xyz / max(length(a1.xyz), 1e-3); let db = b1.xyz / max(length(b1.xyz), 1e-3);
        var ta = 2.0; var tb = 2.0;
        if (trail) { ta = (max(trailAt(p + da * R * 0.15, P, 0.05).x, 0.0) + 1.6 * max(trailAt(p + da * R * 0.55, P, 0.1).x, 0.0)) * 14.0 / R; // before the moon it must stand dark, so its whole depth counts
          tb = max(trailAt(p + db * R * 0.15, P, 0.05).x, 0.0) * 14.0 / R; }
        else if (T > 0.12) { // the first sample sees the lobes next to it, the second only the mass
          let lv = select(0, 1, T > 0.55);
          ta = max(plumeAt(p + da * k * 0.5, P, pid[pl.i], 0.2 * R, lv).x, 0.0) * 9.0 / R + max(plumeAt(p + da * k * 1.6, P, pid[pl.i], 0.3 * R, 0).x, 0.0) * 6.0 / R + (max(plumeAt(p + da * k * 3.4, P, pid[pl.i], R, -1).x, 0.0) + max(plumeAt(p + da * k * 6.2, P, pid[pl.i], R, -1).x, 0.0)) * 4.5 / R; // the last two: is its own mass in the way?
          tb = max(plumeAt(p + db * k * 0.5, P, pid[pl.i], 0.2 * R, lv).x, 0.0) * 9.0 / R + max(plumeAt(p + db * k * 1.6, P, pid[pl.i], 0.3 * R, 0).x, 0.0) * 6.0 / R + max(plumeAt(p + db * k * 3.6, P, pid[pl.i], R, -1).x, 0.0) * 7.0 / R; }
        let cav = 0.03 + 1.30 * pl.v.z * pl.v.z * pl.v.z; let dust = select(mix(vec3f(0.56, 0.38, 0.28), vec3f(0.21, 0.195, 0.205), smoothstep(8.0, 32.0, P.b.x)), mix(vec3f(0.15, 0.125, 0.13), vec3f(0.27, 0.23, 0.245), pl.c), trail);
        var S = dust * (mix(litDust(a0, a1, ta, rd, cav), lit(a0, a1, ta * 0.4, rd, 0.6, 0.35 + 0.65 * cav), pl.c) + mix(litFire(b0, b1, tb, rd, cav * 0.85, smoothstep(1.0, 5.5, P.b.x)), lit(b0, b1, tb * 0.4, rd, 0.6, 0.35 + 0.65 * cav), pl.c) + ((u.amb.rgb + u.bou.rgb + u.skyC.rgb * 0.60) * cav + (u.moonC.rgb * 0.16 + u.glow.rgb * 0.020) * cav * cav) * exp(-1.5 * max(e / R, 0.0)));
        S += fireColour(heat * 0.95) * heat * heat * 26.0 * mix(1.0, 0.22 + 1.5 * pl.v.z * pl.v.z, 0.75 * smoothstep(3.0, 0.8, pl.v.w)) + fireColour(0.1) * heat * 0.9;
        let hz = textureSampleLevel(tHaze, sCl, q, 0.0);
        L += T * a * (S * hz.a + hz.rgb); ds += T * a * t; ws += T * a; T *= 1.0 - a;
      }
      t += sp; continue;
    }
    let a = 1.0 - exp(-extF(e, soft) * min(1.0, 0.55 / st0) * (1.0 - 0.6 * fe.y) * st); // far edges thin out over a step
    if (a > 0.002) {
      let q = vec3f(uv, volW(t));
      let up = upAt(p);
      let a0 = textureSampleLevel(tA0, sCl, q, 0.0); let a1 = textureSampleLevel(tA1, sCl, q, 0.0);
      let b0 = textureSampleLevel(tB0, sCl, q, 0.0); let b1 = textureSampleLevel(tB1, sCl, q, 0.0);
      let k = max(1.0, foot * 22.0); let f2 = foot * 1.3 + 0.004;
      var S = vec3f(0.0); let cav = 0.10 + 1.15 * fe.w * fe.w + 0.06 * fe.w; // spread light dies in the creases
      let la = dot(a0.rgb, LUM); let lb = dot(b0.rgb, LUM);
      if (la > 2e-5) {
        let da = a1.xyz / max(length(a1.xyz), 1e-3); var tau = 0.0; var s0 = 0.0;
        for (var j = 0; j < 3; j++) { let s1 = LT[j] * k; tau += extF(fieldBy(p + da * (s0 + s1) * 0.5, w, select(max(f2, LF[j]), 0.4, T < 0.3)).x, sl) * (s1 - s0); s0 = s1; }
        S += lit(a0, a1, tau, rd, 0.70, cav);
      }
      if (lb > 2e-5) {
        let db = b1.xyz / max(length(b1.xyz), 1e-3); var tau = 0.0; var s0 = 0.0;
        for (var j = 0; j < 3; j++) { let s1 = LT[j] * k; tau += extF(fieldBy(p + db * (s0 + s1) * 0.5, w, select(max(f2, LF[j]), 0.4, T < 0.3)).x, sl) * (s1 - s0); s0 = s1; }
        S += lit(b0, b1, tau, rd, 0.62, cav);
      }
      let eu = fieldBy(p + up * 0.45 * k, w, 0.4).x;
      let ed = fieldBy(p - up * 0.40 * k, w, 0.4).x;
      let ao = 0.15 + 0.85 * exp(-2.2 * max(fe.x, 0.0));
      S += (u.amb.rgb * exp(-2.4 * max(eu, 0.0)) + u.bou.rgb * exp(-3.2 * max(ed, 0.0))) * ao * cav * 1.25;
      // cold light leaking down where the sheet is thin; under its thick parts it stays black
      let thick = u.cl.w + 0.70 * w.b.z - 0.60 * w.a.x; S = S * mix(0.55, 1.0, smoothstep(0.75, 0.05, thick)) + u.skyC.rgb * exp(-3.4 * max(thick + 0.25, 0.0)) * (0.35 + 0.65 * cav) * exp(-1.2 * max(ed, 0.0));
      let hz = textureSampleLevel(tHaze, sCl, q, 0.0);
      L += T * a * (S * hz.a + hz.rgb); ds += T * a * t; ws += T * a; T *= 1.0 - a;
    }
    t += st;
  }
  if (T < 0.045) { L /= 1.0 - T; T = 0.0; }
  if (!(dot(L, L) < 1e8)) { L = vec3f(0.0); }
  textureStore(oCloud, id.xy, vec4f(L, T));
  textureStore(oCDist, id.xy, vec4f(select(tFull, ds / max(ws, 1e-4), ws > 0.01), tFull, 0.0, 0.0));
}
