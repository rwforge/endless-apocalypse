// The overcast: roughly the distance in km into the nearest cloud (negative outside), pushed out by round lobes at every scale.
struct Wx { a: vec4f, b: vec4f }
const AMP1 = 3.0; const AMP2 = 0.66; const AMP3 = 0.20;
fn wxAt(q: vec3f) -> Wx { return wxBlur(q, 0.0); }
fn wxBlur(q: vec3f, blur: f32) -> Wx {
  // wind shear, and a slow winding with height, so the flat map never stands up as curtains
  let h = clamp(q.y, -4.0, 24.0); let z = 6.2831853 * (q.z * u.n0.x + u.n0.y);
  let p = q + vec3f(0.30, 0.0, 0.16) * (h - 16.0) + vec3f(sin(h * 0.75 + z * 5.0), 0.0, cos(h * 0.62 + q.x * 0.35)) * 0.30;
  return Wx(textureSampleLevel(tWx, sRep, vec2f(p.x * u.n0.x, p.z * u.n0.x + u.n0.y), log2(max(blur * 10.7, 1.0))),
            textureSampleLevel(tWx, sRep, vec2f(p.z * u.n1.x + u.n1.y, p.x * u.n1.x + 0.37), log2(max(blur * 14.0, 1.0))));
}
fn shapeAt(w: Wx, alt: f32) -> f32 { // sheets that thin out towards their edges, so a hole never has walls
  let th = clamp(u.cl.w + 0.70 * w.b.z - 0.60 * w.a.x, -1.2, 1.0);
  let low = 19.2 - th * (3.0 - 1.7 * w.a.z - 0.9 * w.b.x); let top = 19.2 + th * 2.6;
  return min(alt - low, top - alt) * 0.75;
}
var<private> veil: f32 = 0.0; // 1 next to an opening: cloud there is thin and torn
// what cuts into the sheet at a place: wells, pressure waves, openings. Found once by cuts(); samples close by use the same again, which saves half the march
var<private> cutW: f32 = 1e3; var<private> cutS: f32 = 0.0; var<private> cutO: f32 = 1e3; var<private> cutE: array<f32, 3>;
fn cuts(p: vec3f, fine: bool) {
  cutW = 1e3; cutS = 0.0; cutO = 1e3; veil = 0.0;
  for (var i = 0u; i < u32(u.num.y) && i < 8u; i++) {
    let a = u.holeA[i]; let b = u.holeB[i];
    let ab = b.xyz - a.xyz; let k = clamp(dot(p - a.xyz, ab) / max(dot(ab, ab), 1e-4), 0.0, 1.0);
    cutW = min(cutW, distance(p, a.xyz + ab * k) - mix(a.w, b.w, k));
  }
  // pressure waves running outwards from the strikes: the sheet is thinned where one passes and piled up ahead of it
  for (var i = 0; i < 3; i++) { let s = u.shock[i]; if (s.w > 0.0) { let w = 1.3 + 0.10 * s.z; let r = (distance(p.xz, s.xy) - s.z) / w; cutS += s.w * (0.7 * exp(-(r - 1.9) * (r - 1.9)) - exp(-r * r)); } }
  // openings along our line of sight: round the moon, and where a volley burns through. Ragged, and cloud keeps drifting across them
  for (var i = 0; i < 3; i++) {
    let a = u.openA[i]; let b = u.openB[i]; if (b.z <= 0.0) { continue; }
    let v = p - camPos(); let l = length(v); let o = vec2f((v.x * a.x - v.z * a.y) / l, v.y / l - a.z); let low = select(1.0, 0.80, o.y < 0.0); let q = length(o / vec2f(b.x, b.y * low));
    cutE[i] = 1e3; if (q > b.z * 3.6) { continue; } // too far off for any rag to reach
    var rag = 0.0; let n = textureSampleLevel(tNoise, sRep, vec3f(o.x * 0.9, o.y * 1.5 + a.w, u.n0.y * 2.0 + b.w), 1.0); var e = 0.60 + 0.75 * n.z + 0.35 * (n.w - 0.5);
    if (fine) {
      let n2 = textureSampleLevel(tNoise, sRep, vec3f(o.x * 3.6, o.y * 7.0 + a.w, u.n2.y + b.w), 0.0); e += 0.50 * (n2.w - 0.5);
      // while it is still narrow it is a tear, not a lens: rags much finer than itself
      let slit = smoothstep(0.165, 0.075, b.y); if (slit > 0.0) { let n3 = textureSampleLevel(tNoise, sRep, vec3f(o.x * 5.5, o.y * 15.0 + a.w, u.n0.y * 2.0 + 0.4), 0.0); rag = slit * (2.6 * (n3.z - 0.5) + 1.2 * (n3.w - 0.5)); }
    }
    cutE[i] = b.z * (e + rag); let od = (q - cutE[i]) * min(b.x, b.y) * l * 0.42; cutO = min(cutO, od); veil = max(veil, b.z * smoothstep(3.4, 0.4, od));
  }
}
fn openAgain(p: vec3f) { // the openings at a place close by: their rags as found last, their shape anew, or their glowing rims go dull
  cutO = 1e3; for (var i = 0; i < 3; i++) {
    let a = u.openA[i]; let b = u.openB[i]; if (b.z <= 0.0 || cutE[i] > 1e2) { continue; }
    let v = p - camPos(); let l = length(v); let o = vec2f((v.x * a.x - v.z * a.y) / l, v.y / l - a.z); let low = select(1.0, 0.80, o.y < 0.0); cutO = min(cutO, (length(o / vec2f(b.x, b.y * low)) - cutE[i]) * min(b.x, b.y) * l * 0.42);
  }
}
fn carved(d0: f32) -> f32 { return min(min(d0, cutW) + cutS, cutO); }
fn lobeAt(p: vec3f, alt: f32, foot: f32) -> vec4f {
  return textureSampleLevel(tNoise, sRep, vec3f(p.x, alt * 1.2, p.z) * u.n2.x + vec3f(0.0, u.n2.z, u.n2.y), log2(max(foot * u.n2.x * 128.0, 1.0)));
}
fn amp1(w: Wx, n: vec4f, d: f32) -> f32 { return smoothstep(-2.1, -0.9, d) * (n.x * 0.70 + n.z * 0.40 + n.w * 0.40 - 0.59) * AMP1 * clamp(0.95 + 0.8 * w.b.z, 0.62, 1.5); }
const BASE = 12.9; const CROWN = 23.4;
// the lowest a cloud may hang: lobed like its sides, and always above BASE, where the search ends and would cut it off flat
fn floorAt(alt: f32, n: vec4f) -> f32 { return (alt - BASE) * 0.9 - 0.95 + (n.x - 0.5) * 1.1; }
fn fieldCoarse(p: vec3f, blur: f32) -> f32 { // what light sees: weather and the largest lobes
  let alt = altitude(p);
  if (alt > CROWN || alt < BASE) { return -2.0; }
  let w = wxBlur(p, blur); let d1 = shapeAt(w, alt); if (d1 < -3.0) { return d1 + 1.6; } cuts(p, false); let d = carved(d1);
  if (d < -1.8) { return d + 1.6; }
  let n = lobeAt(p, alt, max(blur, 0.3)); return min(d + amp1(w, n, d), floorAt(alt, n));
}
// what the eye sees; foot is the smallest size worth resolving here
// x: depth into the cloud, y: how wispy this place is, z: 0 where x is only a bound, w: 0 in a crease, 1 on a lobe
fn fieldFine(p: vec3f, w: Wx, foot: f32) -> vec4f {
  let alt = altitude(p); if (alt < BASE || alt > CROWN) { return vec4f(-max(BASE - alt, alt - CROWN) - 0.15, 0.0, 0.0, 1.0); }
  cuts(p, true); return fieldNear(p, w, foot);
}
fn fieldNear(p: vec3f, w: Wx, foot: f32) -> vec4f { // the same with the cuts found last
  let alt = altitude(p); if (alt < BASE || alt > CROWN) { return vec4f(-max(BASE - alt, alt - CROWN) - 0.15, 0.0, 0.0, 1.0); }
  let d = carved(shapeAt(w, alt));
  // lobes fade out from 0.9 to 2.1 km off a cloud body, so nothing can start further out than about 1.7
  if (d < -1.8) { return vec4f(d + 1.6, 0.0, 0.0, 1.0); }
  let n = lobeAt(p, alt, foot);
  var e = min(d + amp1(w, n, d), floorAt(alt, n));
  if (e < -AMP2 * 0.6 - 0.1) { return vec4f(e + AMP2 * 0.6, 0.0, 0.0, 1.0); }
  let wisp = mix(0.34 + 0.62 * smoothstep(0.42, 0.62, n.w), 1.35, veil * (0.35 + 0.65 * smoothstep(0.35, 0.65, n.w)));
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
  return vec4f(e, wisp, 1.0, mix(cav, 0.8, 0.30 + 0.45 * min(wisp, 1.0)));
}
fn fieldBy(p: vec3f, w: Wx, foot: f32) -> vec4f { openAgain(p); return fieldNear(p, w, foot); } // for light samples round a place where fieldFine was just asked
