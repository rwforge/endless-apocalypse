// Burning debris thrown out by a strike: ballistic arcs, thick and thin, each drawn as a curved ribbon.
const SEG = 12u; const PER = 30u;
struct V { @builtin(position) pos: vec4f, @location(0) q: vec2f, @location(1) @interpolate(flat) g: vec3f, @location(2) @interpolate(flat) z: f32 }
fn at(P: Plume, d: vec2f, v: vec2f, t: f32) -> vec3f { return P.a.xyz + vec3f(d.x * (v.x * t + 0.55 * P.a.w * fract(v.y * 91.0)), 0.35 + 0.5 * P.a.w * fract(v.x * 57.0) + v.y * t - 0.5 * 0.115 * sqrt(P.a.w) * t * t, d.y * (v.x * t + 0.55 * P.a.w * fract(v.y * 91.0))); }
fn thrown(P: Plume, v: vec3f, from_: vec3f, t: f32) -> vec3f { return P.a.xyz + (from_ + v * t * exp(-0.03 * t) - vec3f(0.0, 0.5 * 0.26 * t * t, 0.0)) * P.a.w; } // off the dragon's wing: outwards, then down
fn scr(p: vec3f) -> vec3f { let d = p - camPos(); let w = max(dot(d, u.cF.xyz), 0.05); return vec3f(dot(d, u.cR.xyz) / (u.cU.w * w), dot(d, u.cU.xyz) / (u.cU.w * w), w); }
@vertex fn vs(@builtin(vertex_index) vi: u32, @builtin(instance_index) ii: u32) -> V {
  let P = plumes[ii / PER]; let j = f32(ii % PER); var o: V; o.pos = vec4f(2.0, 2.0, 0.0, 1.0);
  let age = P.b.x; let fan = P.b.z < -2.5; if ((P.b.z < 0.0 && !fan) || age > 11.0 || age < 0.05) { return o; }
  let R = P.a.w; let s = P.b.y * 57.0; let h1 = hash21(vec2f(j, s)); let h2 = hash21(vec2f(j + 40.0, s)); let h3 = hash21(vec2f(j + 80.0, s));
  let an = h1 * 6.2831853; let d = vec2f(cos(an), sin(an)); let el = 0.35 + 1.00 * h2; let sp = sqrt(R) * (0.28 + 0.72 * h3);
  let v = vec2f(cos(el), sin(el)) * sp; let born = select(1.6, 1.1, fan) * hash21(vec2f(j + 120.0, s));
  let h4 = hash21(vec2f(j + 160.0, s)); let vf = (P.c.xyz + (vec3f(h1, h2, h4) - 0.5) * vec3f(0.9, 0.9, 1.5)) * (0.9 + 2.1 * h3); let vo = vec3f(P.c.x * (3.4 * h1 + 1.0), 1.6 * h4 * abs(P.c.x), 3.0 * (h2 - 0.6)); // from all along the wing
  let t1 = age - born; let k = f32(vi >> 1u) / f32(SEG); let t = t1 - k * min(select(0.45 + 1.5 * h2, 0.30 + 1.0 * h2 * h2, fan), t1 * 0.55); if (t1 <= 0.0) { return o; }
  let here = select(at(P, d, v, t), thrown(P, vf, vo, t), fan); let flying = step(textureSampleLevel(tLand, sRep, landUV(here.xz), 1.0).x, altitude(here)); // what has landed is dark, but keeps its place in the ribbon
  let a = scr(here); let b = scr(select(at(P, d, v, t + 0.05), thrown(P, vf, vo, t + 0.05), fan)); var dir = b.xy - a.xy; dir /= max(length(dir), 1e-6);
  let px = 2.0 * u.res.w; let w0 = select(R * (0.005 + 0.016 * h3 * h3), P.a.w * (0.005 + 0.010 * h2 * h2 * h2), fan) / (u.cU.w * a.z); let w = max(w0 * (1.0 - 0.75 * k), px * 0.8) * 2.2; let side = f32(vi & 1u) * 2.0 - 1.0;
  let q = a.xy + vec2f(-dir.y, dir.x) * w * side; o.pos = vec4f(q.x * u.cU.w / u.cR.w, q.y, 0.5, 1.0);
  o.q = vec2f(k, side * 2.2); let life = select(exp(-age / 3.6) * (1.0 - smoothstep(8.0, 11.0, age)), 0.95 * exp(-age / 7.0) * (1.0 - smoothstep(8.5, 10.4, age)), fan); o.g = vec3f(flying * select(smoothstep(0.05, 0.45, t1), smoothstep(0.3, 2.2, t1), fan) * life * min(w0 / (px * 0.8), 1.0), h2, 0.0); o.z = a.z; return o;
}
@fragment fn fs(v: V) -> @location(0) vec4f {
  let gd = textureLoad(tDist, vec2i(v.pos.xy), 0).x; if (gd > 0.0 && gd < v.z) { discard; }
  let uv = v.pos.xy * u.res.zw; let c = textureSampleLevel(tCl, sCl, uv, 0.0).a; let d = textureSampleLevel(tCDist, sCl, uv, 0.0).x;
  let hz = textureSampleLevel(tHaze, sCl, vec3f(uv, volW(v.z)), 0.0).a; let vis = mix(1.0, c, smoothstep(0.93, 1.02, v.z / d));
  let h = exp(-v.q.y * v.q.y * 1.3) * pow(1.0 - v.q.x, 1.4) * v.g.x;
  return vec4f(fireColour(0.25 + 0.75 * (1.0 - v.q.x)) * h * 11.0 * vis * hz, 0.0);
}
