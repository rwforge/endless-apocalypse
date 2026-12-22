// Brings the clouds to full resolution: this frame's samples near each pixel, plus a short history that is clipped to them.
fn toY(c: vec3f) -> vec3f { return vec3f(dot(c, vec3f(0.25, 0.5, 0.25)), 0.5 * (c.r - c.b), dot(c, vec3f(-0.25, 0.5, -0.25))); }
fn fromY(c: vec3f) -> vec3f { return vec3f(c.x + c.y - c.z, c.x + c.z, c.x - c.y - c.z); }
fn squash(c: vec4f) -> vec4f { return vec4f(toY(c.rgb / (1.0 + dot(c.rgb, LUM))), c.a); }
fn unsquash(c: vec4f) -> vec4f { let k = fromY(c.xyz); return vec4f(max(k / max(1.0 - dot(k, LUM), 0.02), vec3f(0.0)), c.a); }
@compute @workgroup_size(8, 8)
fn main(@builtin(global_invocation_id) id: vec3u) {
  if (any(vec2f(id.xy) >= u.res.xy)) { return; }
  let uv = (vec2f(id.xy) + 0.5) * u.res.zw;
  // next to the sky, take what stands behind the ridge; how much of the pixel the ridge covers is known more finely elsewhere
  var gd = 0.0; for (var y = -1; y <= 1; y++) { for (var x = -1; x <= 1; x++) { let g0 = textureLoad(tDist, clamp(vec2i(id.xy) + vec2i(x, y), vec2i(0), vec2i(u.res.xy) - 1), 0).x; if (g0 <= 0.0) { gd = 400.0; } else if ((x == 0 && y == 0) && gd < 400.0) { gd = g0; } } }
  let cp = uv * u.cres.xy - 0.5 - u.jit.xy; let base = vec2i(floor(cp + 0.5));
  let lim = vec2i(u.cres.xy) - 1;
  var acc = vec4f(0.0); var wa = 0.0; var m1 = vec4f(0.0); var m2 = vec4f(0.0); var wm = 0.0; var near = 0.0; var dist = 0.0;
  for (var y = -1; y <= 1; y++) { for (var x = -1; x <= 1; x++) {
    let c = clamp(base + vec2i(x, y), vec2i(0), lim);
    let s = squash(textureLoad(tCloud, c, 0)); let d = textureLoad(tCDist, c, 0).xy;
    let o = cp - vec2f(base + vec2i(x, y));
    let g = exp(-9.0 * abs(log(max(d.y, 0.1) / gd)));
    let w = exp(-mix(2.0, 1.0, smoothstep(40.0, 140.0, d.x)) * dot(o, o)) * (g + 1e-3);
    acc += s * w; wa += w; dist += d.x * w; near = max(near, w);
    let v = (g + 0.02) * exp(-dot(o, o)); // soft, or one stray sample shifts the bounds of a whole square of pixels, and edges turn into steps
    m1 += s * v; m2 += s * s * v; wm += v;
  } }
  let cur = acc / wa; dist /= wa; m1 /= wm; m2 /= wm;
  var outc = cur;
  if (u.num.w < 0.5) {
    let p = camPos() + rayDir(uv) * dist;
    let q = p - vec3f(u.pcam.x, u.pcam.y, u.pcam.z);
    let f = dot(q, u.pF.xyz);
    let n = vec2f(dot(q, u.pR.xyz) / (f * u.pR.w), dot(q, u.pU.xyz) / (f * u.pU.w));
    let puv = vec2f(n.x * 0.5 + 0.5, 0.5 - n.y * 0.5);
    if (all(puv > vec2f(0.0)) && all(puv < vec2f(1.0))) {
      // sharper than bilinear: five taps of a Catmull-Rom
      let sp = puv * u.res.xy; let tc = floor(sp - 0.5) + 0.5; let f1 = sp - tc;
      let w0 = f1 * (-0.5 + f1 * (1.0 - 0.5 * f1)); let w1 = 1.0 + f1 * f1 * (-2.5 + 1.5 * f1);
      let w2 = f1 * (0.5 + f1 * (2.0 - 1.5 * f1)); let w3 = f1 * f1 * (-0.5 + 0.5 * f1);
      let w12 = w1 + w2; let o12 = w2 / w12;
      let t0 = (tc - 1.0) * u.res.zw; let t3 = (tc + 2.0) * u.res.zw; let t12 = (tc + o12) * u.res.zw;
      var h = textureSampleLevel(tHist, sCl, vec2f(t12.x, t0.y), 0.0) * (w12.x * w0.y) + textureSampleLevel(tHist, sCl, vec2f(t0.x, t12.y), 0.0) * (w0.x * w12.y)
        + textureSampleLevel(tHist, sCl, t12, 0.0) * (w12.x * w12.y) + textureSampleLevel(tHist, sCl, vec2f(t3.x, t12.y), 0.0) * (w3.x * w12.y)
        + textureSampleLevel(tHist, sCl, vec2f(t12.x, t3.y), 0.0) * (w12.x * w3.y);
      h /= w12.x * w0.y + w0.x * w12.y + w12.x * w12.y + w3.x * w12.y + w12.x * w3.y;
      let hs = squash(max(h, vec4f(0.0)));
      let sd = sqrt(max(m2 - m1 * m1, vec4f(0.0))) * 1.6 + 0.0015;
      let dv = hs - m1; let r = max(max(abs(dv.x) / sd.x, abs(dv.y) / sd.y), max(abs(dv.z) / sd.z, abs(dv.w) / sd.w));
      let hc = m1 + dv / max(r, 1.0);
      // on an edge each frame's sample falls on one side or the other: there the average of many frames is the right answer
      let edge = smoothstep(0.06, 0.30, sqrt(max(m2.w - m1.w * m1.w, 0.0)));
      outc = mix(hc, cur, mix(0.08, 0.28, sat(near * 1.3)) * mix(1.0, 0.28, edge));
    }
  }
  textureStore(oHist, id.xy, unsquash(outc));
}
