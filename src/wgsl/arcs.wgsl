// What a strike throws out: burning pieces and dark rocks on ballistic arcs, thick and thin, each a curved ribbon along its path; the rocks have a body as well.
// All of it hangs on the strike's own seed and never on its place in the list: that changes whenever any other strike comes or goes, and every piece would turn into another.
const SEG = 12u; const PER = 38u; // as in render.js: 30 ribbons, then the bodies of the eight among them that are rocks
struct V { @builtin(position) pos: vec4f, @location(0) q: vec2f, @location(1) g: vec4f, @location(2) z: f32, @location(3) @interpolate(flat) f: vec4f } // g: strength, seconds since it landed; f: chance, 0 fire 1 smoke 2 rock, turn, how strongly the fire lights it
fn at(P: Plume, d: vec2f, v: vec2f, t: f32) -> vec3f { return P.a.xyz + vec3f(d.x * (v.x * t + 0.55 * P.a.w * fract(v.y * 91.0)), 0.35 + 0.5 * P.a.w * fract(v.x * 57.0) + v.y * t - 0.5 * 0.115 * sqrt(P.a.w) * t * t, d.y * (v.x * t + 0.55 * P.a.w * fract(v.y * 91.0))); }
fn scr(p: vec3f) -> vec3f { let d = p - camPos(); let w = max(dot(d, u.cF.xyz), 0.05); return vec3f(dot(d, u.cR.xyz) / (u.cU.w * w), dot(d, u.cU.xyz) / (u.cU.w * w), w); }
fn over(p: vec3f) -> f32 { return altitude(p) - textureSampleLevel(tLand, sRep, landUV(p.xz), 1.0).x; }
@vertex fn vs(@builtin(vertex_index) vi: u32, @builtin(instance_index) ii: u32) -> V {
  let P = plumes[ii / PER]; let n = ii % PER; let body = n >= 30u; let jj = select(n, (n - 30u) * 4u, body); let j = f32(jj); var o: V; o.pos = vec4f(2.0, 2.0, 0.0, 1.0);
  let age = P.b.x; if (P.b.z < 0.0 || age > 13.0 || age < 0.05) { return o; }
  let R = P.a.w; let rock = jj % 4u == 0u && R > 0.5 && P.a.z + 0.4 * age < 75.0; if (body && !rock) { return o; } let block = select(0.0, 1.0, rock);
  let s = P.b.y * 57.0; let h1 = hash21(vec2f(j, s)); let h2 = hash21(vec2f(j + 40.0, s)); let h3 = hash21(vec2f(j + 80.0, s));
  let an = h1 * 6.2831853; let d = vec2f(cos(an), sin(an)); let el = mix(0.35 + 1.00 * h2, 0.65 + 0.70 * h2, block); let sp = sqrt(R) * mix(0.28 + 0.72 * h3, 0.62 + 0.60 * h3, block);
  let v = vec2f(cos(el), sin(el)) * sp; let born = 1.6 * hash21(vec2f(j + 120.0, s)); let t1 = age - born; if (t1 <= 0.0) { return o; }
  // when it comes down on the land that is there; until then it flies, after that it lies
  var tl = 30.0; var lo = 0.0; for (var i = 1; i <= 16; i++) { let t = f32(i) * 0.8; if (over(at(P, d, v, t)) < 0.0) { var hi = t; for (var b = 0; b < 5; b++) { let c = 0.5 * (lo + hi); if (over(at(P, d, v, c)) < 0.0) { hi = c; } else { lo = c; } } tl = lo; break; } lo = t; }
  if (tl < 0.5) { return o; } let since = max(t1 - tl, 0.0); let px = 2.0 * u.res.w;
  if (body) {
    let c = scr(at(P, d, v, min(t1, tl))); let r = R * (0.070 + 0.085 * h2 * h2) / (u.cU.w * c.z); let big = max(r, px * 0.8); let k = vec2f(f32(min(vi, 3u) & 1u), f32(min(vi, 3u) >> 1u)) * 2.0 - 1.0; let wide = 1.7 + 3.4 * smoothstep(0.0, 0.3, since);
    o.pos = vec4f((c.x + k.x * big * wide) * u.cU.w / u.cR.w, c.y + k.y * big * wide, 0.5, 1.0); o.q = k * wide; o.z = c.z; o.f = vec4f(h2, 2.0, h3 * 6.0 + min(t1, tl) * (1.0 + 2.6 * h1) * select(-1.0, 1.0, h3 > 0.5), exp(-age / 4.5));
    o.g = vec4f(smoothstep(0.05, 0.45, t1) * min(r / (px * 0.8), 1.0) * (1.0 - smoothstep(10.5, 13.0, age)), since, 0.0, 0.0); return o;
  }
  let L = min(mix(0.45 + 1.5 * h2, 3.4, block), t1 * mix(0.55, 0.92, block)); if (since > L + 0.1) { return o; }
  let k = pow(f32(vi >> 1u) / f32(SEG), mix(1.0, 2.0, block)); let t = min(t1 - k * L, tl); // the tail follows its head into the ground
  let a = scr(at(P, d, v, t)); let b = scr(at(P, d, v, t + 0.05)); var dir = b.xy - a.xy; dir /= max(length(dir), 1e-6);
  let w0 = R * mix(0.005 + 0.016 * h3 * h3, 0.050 + 0.075 * h2 * h2, block) / (u.cU.w * a.z); let w = max(w0 * mix((1.0 - 0.85 * k) * smoothstep(-0.06, 0.10, k), 0.42 + 1.7 * pow(k, 0.7), block), px * 0.8) * 2.2; let side = f32(vi & 1u) * 2.0 - 1.0;
  let q = a.xy + vec2f(-dir.y, dir.x) * w * side; o.pos = vec4f(q.x * u.cU.w / u.cR.w, q.y, 0.5, 1.0);
  let life = mix(exp(-age / 3.6) * exp(-since / 0.5), 1.0, block) * (1.0 - smoothstep(8.5, 12.5, age));
  o.q = vec2f(k, side * 2.2); o.g = vec4f(smoothstep(0.05, 0.45, t1) * life * min(w0 / (px * 0.8), 1.0), since, 0.0, 0.0); o.f = vec4f(h2, block, 0.0, 0.0); o.z = a.z; return o;
}
@fragment fn fs(v: V) -> @location(0) vec4f {
  let qp = fwidth(v.q.x);
  let gd = textureLoad(tDist, vec2i(v.pos.xy), 0).x; let clear = select(smoothstep(v.z * 0.965, v.z * 0.985, gd), 1.0, gd <= 0.0); if (clear <= 0.0) { discard; }
  let uv = v.pos.xy * u.res.zw; let c = textureSampleLevel(tCl, sCl, uv, 0.0).a; let d = textureSampleLevel(tCDist, sCl, uv, 0.0).x;
  let hz = textureSampleLevel(tHaze, sCl, vec3f(uv, volW(v.z)), 0.0); let vis = clear * mix(1.0, c, smoothstep(0.90, 1.05, v.z / d));
  if (v.f.y > 1.5) { // a rock: broken faces, turning, its near side lit by the fire it came from; where it lands it throws up a little dust and lies there
    let q = v.q; let r = length(q); let cs = cos(v.f.z); let sn = sin(v.f.z); var e = 9.0; var face = 0.0; var dir = vec2f(0.0, 1.0);
    let own = vec2f(q.x * cs + q.y * sn, q.y * cs - q.x * sn); let long = 0.60 + 0.35 * fract(v.f.x * 13.0); // longer than it is wide, and none like another
    for (var i = 0; i < 7; i++) { let h = hash21(vec2f(f32(i) + 3.0, v.f.x * 71.0)); let a = (f32(i) + 0.9 * h) * 0.8976; let m = vec2f(cos(a), sin(a)); let x = (0.62 + 0.38 * fract(h * 7.0)) * mix(1.0, long, abs(m.y)) - dot(own, m); if (x < e) { e = x; face = fract(h * 3.7); dir = vec2f(m.x * cs - m.y * sn, m.x * sn + m.y * cs); } }
    { let g = textureSampleLevel(tNoise, sRep, vec3f(own * 0.11, v.f.x * 5.0), 0.0); e += (g.x - 0.5) * 0.30; face = sat(face + (g.w - 0.5) * 0.9); }
    let edge = qp + 0.02; let solid = smoothstep(0.0, edge, e) * exp(-max(v.g.y - 0.8, 0.0) / 1.1); let low = sat(0.5 - 0.6 * dir.y); // the fire is below it
    var s = (vec3f(0.030, 0.015, 0.012) + u.glow.rgb * 0.05) * (0.35 + 0.9 * face) + vec3f(1.0, 0.25, 0.05) * (0.40 * low * (0.3 + face) + 0.55 * exp(-e * 9.0) * low) * v.f.w;
    var al = solid; if (v.g.y > 0.0) { let n = textureSampleLevel(tNoise, sRep, vec3f(q * 0.16 / (1.0 + 0.5 * v.g.y), v.f.x * 9.0 + v.g.y * 0.05), 0.0); let grown = 1.1 + 3.3 * (1.0 - exp(-v.g.y / 0.7)); let dust = smoothstep(1.0, 0.25, r / grown + (n.x - 0.45) * 0.9) * smoothstep(0.0, 0.12, v.g.y) * exp(-v.g.y / 0.9) * 0.75;
      s = mix(vec3f(0.060, 0.030, 0.022) + u.glow.rgb * 0.10 + vec3f(1.0, 0.27, 0.06) * 0.22 * v.f.w, s, solid); al = max(solid, dust); }
    al *= v.g.x * vis; return vec4f((s * hz.a + hz.rgb) * al, al);
  }
  if (v.f.y > 0.5) { // the smoke behind it: it widens, tears and thins
    let n = textureSampleLevel(tNoise, sRep, vec3f(v.q.x * 1.5 - u.tim.w * 0.05, v.q.y * 0.20, v.f.x), 0.0); let y = abs(v.q.y) + (n.x - 0.5) * 1.3 * smoothstep(0.02, 0.2, v.q.x);
    let al = exp(-y * y * 1.1) * pow(1.0 - v.q.x, 1.5) * smoothstep(0.0, 0.015, v.q.x) * (0.30 + 0.70 * smoothstep(0.35, 0.62, n.w)) * 0.92 * v.g.x * vis; let hot = exp(-v.q.x * 34.0) * exp(-y * y * 0.8);
    return vec4f(((vec3f(0.020, 0.011, 0.010) + u.glow.rgb * 0.035) * hz.a + hz.rgb) * al + vec3f(1.0, 0.20, 0.03) * hot * 0.42 * v.g.x * vis * hz.a, al);
  }
  let h = exp(-v.q.y * v.q.y * 1.3) * pow(1.0 - v.q.x, 1.4) * v.g.x;
  return vec4f(fireColour(0.25 + 0.75 * (1.0 - v.q.x)) * h * 11.0 * vis * hz.a, 0.0);
}
