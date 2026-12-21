// The cloud field: roughly the distance in km into the nearest cloud (negative outside), pushed out by round lobes at every scale.
struct Wx { a: vec4f, b: vec4f }
const AMP1 = 3.1; const AMP2 = 0.90; const AMP3 = 0.27;
fn wxAt(q: vec3f) -> Wx { return wxBlur(q, 0.0); }
fn wxBlur(q: vec3f, blur: f32) -> Wx {
  // wind shear leans the towers; the winding with height keeps the flat map from standing up as curtains
  let h = clamp(q.y, -4.0, 24.0); let z = 6.2831853 * (q.z * u.n0.x + u.n0.y);
  let p = q + vec3f(0.16, 0.0, 0.09) * (h - 7.0)
      + vec3f(sin(h * 0.75 + z * 5.0) + 0.22 * sin(h * 2.3 - z * 11.0 + q.x * 0.5), 0.0, cos(h * 0.62 + q.x * 0.35) + 0.22 * sin(h * 2.0 + q.x * 0.8 + z * 7.0)) * (0.45 - 0.36 * smoothstep(11.5, 14.5, h));
  return Wx(textureSampleLevel(tWx, sRep, vec2f(p.x * u.n0.x, p.z * u.n0.x + u.n0.y), log2(max(blur * 10.7, 1.0))),
            textureSampleLevel(tWx, sRep, vec2f(p.z * u.n1.x + u.n1.y, p.x * u.n1.x + 0.37), log2(max(blur * 14.0, 1.0))));
}
fn shapeAt(w: Wx, alt: f32) -> f32 {
  // lower deck: flat base, domed top, open where the cover runs out
  let cov = w.a.x * 0.62 + w.b.x * 0.55 + u.cl.z;
  let zb = 2.9 + 0.5 * w.b.z;
  var d = min((alt - zb) * 0.9, (2.9 * cov + zb - alt) * 0.6);
  // towers out of the lower deck
  let hz = max(alt - zb, 0.0);
  let ht = min(w.a.w, 12.2) + 0.9 * clamp(w.a.y, -1.0, 2.0);
  let rt = w.a.y + 1.5 * exp(-0.8 * hz) - 0.13 * hz + 1.3 * w.b.x + 0.7 * w.b.z;
  d = max(d, min(min(rt * 0.8, (ht - alt) * 0.6), (alt - zb) * 0.9));
  // upper overcast: sheets that thin out towards their edges, so a hole never has walls
  let th = clamp((u.cl.w + 0.9 * w.b.z - 0.8 * w.a.x) * 0.95 + 0.38, -1.2, 1.0);
  let low = 19.2 - th * (2.9 - 1.5 * w.a.z - 0.8 * w.b.x); let top = 19.2 + th * 2.6;
  d = max(d, min(alt - low, top - alt) * 0.75);
  return d;
}
fn carve(p: vec3f, d0: f32) -> f32 {
  var d = d0;
  for (var i = 0u; i < u32(u.num.y) && i < 8u; i++) {
    let a = u.holeA[i]; let b = u.holeB[i];
    let ab = b.xyz - a.xyz; let k = clamp(dot(p - a.xyz, ab) / max(dot(ab, ab), 1e-4), 0.0, 1.0);
    d = min(d, distance(p, a.xyz + ab * k) - mix(a.w, b.w, k));
  }
  return d;
}
fn lobeAt(p: vec3f, alt: f32, foot: f32) -> vec4f {
  return textureSampleLevel(tNoise, sRep, vec3f(p.x, alt * 1.2, p.z) * u.n2.x + vec3f(0.0, u.n2.z, u.n2.y), log2(max(foot * u.n2.x * 128.0, 1.0)));
}
// size of the largest lobes: heaps in one place, a flatter sea in the next
fn amp1(w: Wx, n: vec4f, d: f32, alt: f32) -> f32 {
  let tower = smoothstep(5.8, 8.0, alt) * (1.0 - smoothstep(12.0, 14.0, alt)); // towers are the most broken up
  return smoothstep(-2.1, -0.9, d) * (1.0 + 0.45 * tower) * (n.x * 0.70 + n.z * 0.40 + n.w * 0.40 - 0.59) * AMP1 * clamp(0.95 + 0.8 * w.b.z, 0.62, 1.5);
}
// what light sees: weather and the largest lobes
fn fieldCoarse(p: vec3f, blur: f32) -> f32 {
  let alt = altitude(p);
  if (alt > 24.3 || alt < 1.0) { return -2.0; }
  let w = wxBlur(p, blur);
  let d = carve(p, shapeAt(w, alt));
  if (d < -1.8) { return d + 1.6; }
  return d + amp1(w, lobeAt(p, alt, max(blur, 0.3)), d, alt);
}
// what the eye sees; foot is the smallest size worth resolving here. x: depth into the cloud, y: how wispy this place is, z: 0 where x is only a bound, w: 0 in a crease, 1 on a lobe
fn fieldFine(p: vec3f, w: Wx, foot: f32) -> vec4f {
  let alt = altitude(p);
  let d = carve(p, shapeAt(w, alt));
  // lobes fade out from 0.9 to 2.1 km off a cloud body, so nothing can start further out than about 1.7
  if (d < -1.8) { return vec4f(d + 1.6, 0.0, 0.0, 1.0); }
  let n = lobeAt(p, alt, foot);
  var e = d + amp1(w, n, d, alt);
  if (e < -AMP2 * 0.6 - 0.1) { return vec4f(e + AMP2 * 0.6, 0.0, 0.0, 1.0); }
  let hi = smoothstep(12.5, 15.0, alt);                 // the overcast is softer and more torn than the clouds below
  let wisp = max(smoothstep(0.47, 0.66, n.w + 0.10 * smoothstep(6.5, 9.0, alt)), hi * (0.22 + 0.70 * smoothstep(0.44, 0.64, n.w)));
  let q = vec3f(p.x, alt, p.z) + (n.zwy - 0.5) * vec3f(0.6, 0.35, 0.6); var cav = 0.35 + 0.65 * smoothstep(0.20, 0.80, n.x);
  if (foot < 0.35) {
    let m = textureSampleLevel(tNoise, sRep, q * u.n3.x + vec3f(0.0, u.n3.z, u.n3.y), log2(max(foot * u.n3.x * 128.0, 1.0)));
    e += (mix(m.x, m.z * 0.6 + m.x * 0.4, wisp) - 0.30) * AMP2;
    cav *= 0.45 + 0.55 * smoothstep(0.18, 0.78, m.x);
    if (foot < 0.05 && e > -0.25) {
      let o = textureSampleLevel(tNoise, sRep, (q + (m.zwy - 0.5) * 0.25) * u.n4.x + vec3f(0.0, u.n4.z, u.n4.y), log2(max(foot * u.n4.x * 128.0, 1.0)));
      e += (o.x - 0.45) * AMP3 * (1.0 + 0.6 * wisp) * sat(2.0 - foot / 0.025);
      cav *= mix(1.0, 0.45 + 0.55 * smoothstep(0.18, 0.78, o.x), sat(2.0 - foot / 0.025));
    }
  }
  return vec4f(e, wisp, 1.0, mix(cav, 0.8, 0.55 * wisp));
}
