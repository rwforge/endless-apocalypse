// Anti-aliasing for the land: each frame's samples sit elsewhere in the pixel, a clipped history adds them up. a is coverage, so ridges are smooth against the sky.
// squeezed by the brightness of the land itself, not of the part of the pixel it covers: see squash() in resolve.wgsl
fn sq(c: vec4f) -> vec4f { return vec4f(c.rgb / (1.0 + dot(c.rgb, LUM) / max(c.a, 1e-3)), c.a); }
fn usq(c: vec4f) -> vec4f { return vec4f(c.rgb / max(1.0 - dot(c.rgb, LUM) / max(c.a, 1e-3), 0.02), c.a); }
@compute @workgroup_size(8, 8)
fn main(@builtin(global_invocation_id) id: vec3u) {
  if (any(vec2f(id.xy) >= u.res.xy)) { return; }
  let c = vec2i(id.xy); let lim = vec2i(u.res.xy) - 1; var m1 = vec4f(0.0); var m2 = vec4f(0.0); var near = 0.0; var any1 = 0.0; var k1 = vec3f(0.0); var k2 = vec3f(0.0); // k: the land's own colour, where there is land
  for (var y = -1; y <= 1; y++) { for (var x = -1; x <= 1; x++) {
    let q = clamp(c + vec2i(x, y), vec2i(0), lim); let s = sq(textureLoad(tGround, q, 0)); m1 += s; m2 += s * s; any1 += s.a; k1 += s.rgb; k2 += s.rgb * s.rgb / max(s.a, 1e-3);
    let d = textureLoad(tDist, q, 0).x; if (d > 0.0 && (near == 0.0 || d < near)) { near = d; }
  } }
  if (any1 == 0.0) { textureStore(oOut, id.xy, vec4f(0.0)); return; }
  let cur = sq(textureLoad(tGround, c, 0)); m1 /= 9.0; m2 /= 9.0; var o = cur;
  if (u.num.w < 0.5) {
    let q = camPos() + rayDir((vec2f(id.xy) + 0.5) * u.res.zw) * near - u.pcam.xyz; let f = dot(q, u.pF.xyz);
    let puv = vec2f(dot(q, u.pR.xyz) / (f * u.pR.w) * 0.5 + 0.5, 0.5 - dot(q, u.pU.xyz) / (f * u.pU.w) * 0.5);
    if (all(puv > vec2f(0.0)) && all(puv < vec2f(1.0))) {
      let sp = puv * u.res.xy; let tc = floor(sp - 0.5) + 0.5; let f1 = sp - tc;
      let w0 = f1 * (-0.5 + f1 * (1.0 - 0.5 * f1)); let w1 = 1.0 + f1 * f1 * (-2.5 + 1.5 * f1); let w2 = f1 * (0.5 + f1 * (2.0 - 1.5 * f1)); let w3 = f1 * f1 * (-0.5 + 0.5 * f1);
      let w12 = w1 + w2; let t0 = (tc - 1.0) * u.res.zw; let t3 = (tc + 2.0) * u.res.zw; let t12 = (tc + w2 / w12) * u.res.zw;
      var h = textureSampleLevel(tHist, sCl, vec2f(t12.x, t0.y), 0.0) * (w12.x * w0.y) + textureSampleLevel(tHist, sCl, vec2f(t0.x, t12.y), 0.0) * (w0.x * w12.y) + textureSampleLevel(tHist, sCl, t12, 0.0) * (w12.x * w12.y)
        + textureSampleLevel(tHist, sCl, vec2f(t3.x, t12.y), 0.0) * (w3.x * w12.y) + textureSampleLevel(tHist, sCl, vec2f(t12.x, t3.y), 0.0) * (w12.x * w3.y);
      h /= w12.x * w0.y + w0.x * w12.y + w12.x * w12.y + w3.x * w12.y + w12.x * w3.y;
      // how much is covered and what colour it has are held to this frame separately: at a ridge the range from nothing to land is so wide that
      // light of long ago would pass, and draw thin dark lines there whenever the light grows
      let sd = sqrt(max(m2.a - m1.a * m1.a, 0.0)) * 1.4 + 0.001; k1 /= any1; k2 /= any1; let sk = sqrt(max(k2 - k1 * k1, vec3f(0.0))) * 1.4 + 0.001;
      let hs = sq(max(h, vec4f(0.0))); let ha = clamp(hs.a, m1.a - sd, m1.a + sd); var hk = k1; if (hs.a > 0.01) { hk = clamp(hs.rgb / hs.a, k1 - sk, k1 + sk); }
      let ck = select(k1, cur.rgb / max(cur.a, 1e-3), cur.a > 0.5); let oa = mix(ha, cur.a, 0.12); o = vec4f(mix(hk, ck, 0.12) * oa, oa);
    }
  }
  textureStore(oOut, id.xy, usq(o));
}
