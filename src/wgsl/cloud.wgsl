// Clouds: marched along the view rays, light taken from the light volume and shadowed again nearby at full detail.
// a thin shell that light gets through, around a dense core
fn extF(e: f32, soft: f32) -> f32 { return u.cl.x * smoothstep(0.0, soft, e) * (0.22 + 0.78 * smoothstep(0.03, 0.40, e)); }
fn lit(m: vec4f, v: vec4f, tau: f32, rd: vec3f, g: f32, cav: f32) -> vec3f {
  let c = dot(rd, v.xyz);
  let ph = 0.62 * hg(c, g) + 0.38 * hg(c, -0.18);
  return m.rgb * (m.w * ph * exp(-tau) * 0.95 * mix(1.0, cav, 0.45) + (0.90 * exp(-0.34 * tau) + 0.25 * exp(-0.07 * tau)) * cav);
}
@compute @workgroup_size(8, 8)
fn main(@builtin(global_invocation_id) id: vec3u) {
  let dim = vec2u(u.cres.xy);
  if (any(id.xy >= dim)) { return; }
  let uv = (vec2f(id.xy) + 0.5 + u.jit.xy) * u.cres.zw;
  let rd = rayDir(uv); let ro = camPos();
  let gp = vec2i(clamp(uv * u.res.xy, vec2f(0.0), u.res.xy - 1.0));
  let gd = textureLoad(tDist, gp, 0).x;
  var tEnd = select(400.0, min(gd, 400.0), gd > 0.0);
  let bn = textureLoad(tBlue, vec2i(id.xy) & vec2i(63), 0).xy; let rnd = fract(bn.x + bn.y / 256.0 + u.jit.z);
  var T = 1.0; var L = vec3f(0.0); var ds = 0.0; var ws = 0.0;
  var t = 0.6 + rnd * 0.25; var pe = -1.0; var pt = 0.0; var fine = 1.0;
  for (var i = 0; i < CLOUD_STEPS; i++) {
    if (t >= tEnd || T < 0.02) { break; }
    let p = ro + rd * t;
    let w = wxAt(p);
    let fi = f32(i); let left = f32(CLOUD_STEPS) - fi;
    // steps grow with distance; from a third of the way on they also grow enough to reach the end with the steps that are left
    let need = t * max(log(min(tEnd, 330.0) / t), 0.0) / left * 1.35 * smoothstep(0.25, 0.60, fi / f32(CLOUD_STEPS));
    let st0 = max(max(0.035, t * STEP_K) * (1.0 + 0.004 * fi), need);
    let foot = max(t * u.jit.w, st0 * 0.10);
    let fe = fieldFine(p, w, foot); let wide = max(st0 - 0.12, 0.0) * 0.25; let e = fe.x + wide * fe.z; // far off, edges are widened to the step so thin cloud is never skipped
    if (e <= 0.0) { pe = e; pt = t; fine = 0.3; t += max(st0 * 0.62, -e * 0.85) * (0.80 + 0.40 * fract(rnd + fi * 0.618034)); continue; }
    if (pe < 0.0) { // just went in: go back to the surface, so every ray starts its light at the same depth
      t = mix(pt, t, sat(pe / (pe - e))) + st0 * 0.12 * rnd; pe = 1.0; continue;
    }
    let st = st0 * fine; fine = min(fine * 1.35, 1.0);
    let soft = max(u.cl.y * (1.0 + 9.0 * fe.y), st0 * 0.8); let sl = max(soft, 0.05);
    let a = 1.0 - exp(-extF(e, soft) * min(1.0, 0.55 / st0) * (1.0 - 0.6 * fe.y) * st); // far edges thin out over a step
    if (a > 0.002) {
      let q = vec3f(uv, volW(t));
      let up = upAt(p);
      let a0 = textureSampleLevel(tA0, sCl, q, 0.0); let a1 = textureSampleLevel(tA1, sCl, q, 0.0);
      let b0 = textureSampleLevel(tB0, sCl, q, 0.0); let b1 = textureSampleLevel(tB1, sCl, q, 0.0);
      let k = max(1.0, foot * 22.0); let f2 = foot * 1.3 + 0.004;
      var S = vec3f(0.0); let cav = 0.22 + 1.05 * fe.w * fe.w + 0.10 * fe.w; // spread light dies in the creases
      let la = dot(a0.rgb, LUM); let lb = dot(b0.rgb, LUM);
      if (la > 2e-5) {
        let da = a1.xyz / max(length(a1.xyz), 1e-3); var tau = 0.0; var s0 = 0.0;
        for (var j = 0; j < 3; j++) { let s1 = LT[j] * k; tau += extF(fieldFine(p + da * (s0 + s1) * 0.5, w, select(max(f2, LF[j]), 0.4, T < 0.3)).x, sl) * (s1 - s0); s0 = s1; }
        S += lit(a0, a1, tau, rd, 0.70, cav);
      }
      if (lb > 2e-5) {
        let db = b1.xyz / max(length(b1.xyz), 1e-3); var tau = 0.0; var s0 = 0.0;
        for (var j = 0; j < 3; j++) { let s1 = LT[j] * k; tau += extF(fieldFine(p + db * (s0 + s1) * 0.5, w, select(max(f2, LF[j]), 0.4, T < 0.3)).x, sl) * (s1 - s0); s0 = s1; }
        S += lit(b0, b1, tau, rd, 0.62, cav);
      }
      let eu = fieldFine(p + up * 0.45 * k, w, 0.4).x;
      let ed = fieldFine(p - up * 0.40 * k, w, 0.4).x;
      let ao = 0.15 + 0.85 * exp(-2.2 * max(fe.x, 0.0));
      S += (u.amb.rgb * exp(-2.4 * max(eu, 0.0)) + u.bou.rgb * exp(-3.2 * max(ed, 0.0))) * ao * cav * 1.25;
      let hz = textureSampleLevel(tHaze, sCl, q, 0.0);
      L += T * a * (S * hz.a + hz.rgb); ds += T * a * t; ws += T * a; T *= 1.0 - a;
    }
    t += st;
  }
  if (T < 0.02) { L /= 1.0 - T; T = 0.0; }
  textureStore(oCloud, id.xy, vec4f(L, T));
  textureStore(oCDist, id.xy, vec4f(select(tEnd, ds / max(ws, 1e-4), ws > 0.01), tEnd, 0.0, 0.0));
}
