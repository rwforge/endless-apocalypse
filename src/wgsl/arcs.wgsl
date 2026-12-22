// Burning debris thrown out by a strike: ballistic arcs, thick and thin, each drawn as a curved ribbon.
const SEG = 12u; const PER = 30u;
struct V { @builtin(position) pos: vec4f, @location(0) q: vec2f, @location(1) @interpolate(flat) g: vec4f, @location(2) @interpolate(flat) z: f32 }
fn at(P: Plume, d: vec2f, v: vec2f, t: f32) -> vec3f { return P.a.xyz + vec3f(d.x * (v.x * t + 0.55 * P.a.w * fract(v.y * 91.0)), 0.35 + 0.5 * P.a.w * fract(v.x * 57.0) + v.y * t - 0.5 * 0.115 * sqrt(P.a.w) * t * t, d.y * (v.x * t + 0.55 * P.a.w * fract(v.y * 91.0))); }
fn scr(p: vec3f) -> vec3f { let d = p - camPos(); let w = max(dot(d, u.cF.xyz), 0.05); return vec3f(dot(d, u.cR.xyz) / (u.cU.w * w), dot(d, u.cU.xyz) / (u.cU.w * w), w); }
@vertex fn vs(@builtin(vertex_index) vi: u32, @builtin(instance_index) ii: u32) -> V {
  let P = plumes[ii / PER]; let j = f32(ii % PER); var o: V; o.pos = vec4f(2.0, 2.0, 0.0, 1.0);
  let age = P.b.x; if (P.b.z < 0.0 || age > 11.0 || age < 0.05) { return o; }
  let R = P.a.w; let s = P.b.y * 57.0; let h1 = hash21(vec2f(j, s)); let h2 = hash21(vec2f(j + 40.0, s)); let h3 = hash21(vec2f(j + 80.0, s));
  let an = h1 * 6.2831853; let d = vec2f(cos(an), sin(an)); let block = select(0.0, 1.0, ii % 4u == 0u && R > 0.5 && P.a.z < 75.0); let el = mix(0.35 + 1.00 * h2, 0.65 + 0.70 * h2, block); let sp = sqrt(R) * mix(0.28 + 0.72 * h3, 0.62 + 0.60 * h3, block);
  let v = vec2f(cos(el), sin(el)) * sp; let born = 1.6 * hash21(vec2f(j + 120.0, s));
  let t1 = age - born; let k = pow(f32(vi >> 1u) / f32(SEG), mix(1.0, 2.0, block)); let t = t1 - k * min(mix(0.45 + 1.5 * h2, 3.4, block), t1 * mix(0.55, 0.92, block)); if (t1 <= 0.0) { return o; }
  let here = at(P, d, v, t); let flying = step(textureSampleLevel(tLand, sRep, landUV(here.xz), 1.0).x, altitude(here)); // what has landed is dark, but keeps its place in the ribbon
  let a = scr(here); let b = scr(at(P, d, v, t + 0.05)); var dir = b.xy - a.xy; dir /= max(length(dir), 1e-6);
  let px = 2.0 * u.res.w; let w0 = R * mix(0.005 + 0.016 * h3 * h3, 0.050 + 0.075 * h2 * h2, block) / (u.cU.w * a.z); let w = max(w0 * mix((1.0 - 0.85 * k) * smoothstep(-0.06, 0.10, k), (0.10 + 0.90 * smoothstep(0.0, 0.028, k)) * (0.62 + 1.9 * pow(k, 0.7)), block), px * 0.8) * 2.2; let side = f32(vi & 1u) * 2.0 - 1.0;
  let q = a.xy + vec2f(-dir.y, dir.x) * w * side; o.pos = vec4f(q.x * u.cU.w / u.cR.w, q.y, 0.5, 1.0);
  o.q = vec2f(k, side * 2.2); let life = mix(exp(-age / 3.6), 1.0, block) * (1.0 - smoothstep(7.5, 11.0, age)); o.g = vec4f(flying * smoothstep(0.05, 0.45, t1) * life * min(w0 / (px * 0.8), 1.0), h2, block, w0 / (px * 0.8)); o.z = a.z; return o;
}
@fragment fn fs(v: V) -> @location(0) vec4f {
  let gd = textureLoad(tDist, vec2i(v.pos.xy), 0).x; if (gd > 0.0 && gd < v.z) { discard; }
  let uv = v.pos.xy * u.res.zw; let c = textureSampleLevel(tCl, sCl, uv, 0.0).a; let d = textureSampleLevel(tCDist, sCl, uv, 0.0).x;
  let hz = textureSampleLevel(tHaze, sCl, vec3f(uv, volW(v.z)), 0.0).a; let vis = mix(1.0, c, smoothstep(0.93, 1.02, v.z / d));
  if (v.g.z > 0.5) { // a block: dark, turning, hot at its edges, and the smoke behind it thins and widens
    let n = textureSampleLevel(tNoise, sRep, vec3f(v.q.x * 1.5 - u.tim.w * 0.05, v.q.y * 0.20, v.g.y), 0.0); let y = abs(v.q.y) + (n.x - 0.5) * 1.3 * smoothstep(0.02, 0.2, v.q.x); let body = smoothstep(0.070, 0.045, v.q.x) * smoothstep(2.0, 1.4, abs(v.q.y) + (n.w - 0.5) * 1.2);
    let sm = exp(-y * y * 1.1) * pow(1.0 - v.q.x, 1.5) * smoothstep(0.0, 0.06, v.q.x) * (0.30 + 0.70 * smoothstep(0.35, 0.62, n.w)) * 0.92; let hot = (1.0 - 0.85 * body) * exp(-abs(v.q.x - 0.05) * 30.0) * exp(-y * y * 0.8);
    let al = max(body, sm) * v.g.x * vis; let air = textureSampleLevel(tHaze, sCl, vec3f(uv, volW(v.z)), 0.0).rgb;
    let c0 = mix(vec3f(0.020, 0.011, 0.010) + u.glow.rgb * 0.035, vec3f(0.012, 0.006, 0.005), body) * hz + air; return vec4f(c0 * al + vec3f(1.0, 0.20, 0.03) * hot * 0.42 * v.g.x * vis * hz, al);
  }
  let h = exp(-v.q.y * v.q.y * 1.3) * pow(1.0 - v.q.x, 1.4) * v.g.x;
  return vec4f(fireColour(0.25 + 0.75 * (1.0 - v.q.x)) * h * 11.0 * vis * hz, 0.0);
}
