// Sparks around a standing column of fire: each climbs, spreads and is born again at the foot. Drawn at full size.
const PER = 2600u; // as in render.js
struct V { @builtin(position) pos: vec4f, @location(0) q: vec2f, @location(1) @interpolate(flat) g: vec2f, @location(2) @interpolate(flat) z: f32 }
@vertex fn vs(@builtin(vertex_index) vi: u32, @builtin(instance_index) ii: u32) -> V {
  let P = plumes[ii / PER]; let j = f32(ii % PER); var o: V; o.pos = vec4f(2.0, 2.0, 0.0, 1.0);
  let age = P.b.x; if (P.b.z < 0.0 || P.c.w <= 0.02 || age > 21.0) { return o; }
  let R = P.a.w; let s = P.b.y * 57.0; let h1 = hash21(vec2f(j, s)); let h2 = hash21(vec2f(j + 500.0, s)); let life = 3.2 + 3.0 * h2; let turn = age / life + h1; let ph = fract(turn); if (turn < 1.0) { return o; }
  let born = age - ph * life; if (born > 13.5) { return o; }
  let n = floor(turn); let h3 = hash21(vec2f(j + 1000.0, s + n)); let h4 = hash21(vec2f(j + 1500.0, s + n)); let h5 = hash21(vec2f(j + 2000.0, s + n));
  let H = P.b.z * (1.0 - exp(-age / 1.6)) * (0.35 + 0.95 * h5); let y = H * (1.0 - (1.0 - ph) * (1.0 - ph)); let vy = 2.0 * H * (1.0 - ph) / life;
  let an = 6.2831853 * h3 + ph * 1.5; let r = R * (0.10 + 0.62 * sqrt(-log(1.0 - 0.93 * h4)) * (0.55 + 0.75 * ph) + ph * 0.9 * h4 * h4 * h4);
  let wn = WIND * (0.5 * P.b.w * age * windy(y) + 1.6 * ph * ph * life * (0.4 + h5)); let c = P.a.xyz + vec3f(cos(an) * r + wn.x, y, sin(an) * r + wn.y) - camPos(); let w = max(dot(c, u.cF.xyz), 0.05); let a = vec2f(dot(c, u.cR.xyz), dot(c, u.cU.xyz)) / (u.cU.w * w);
  let px = 2.0 * u.res.w; let w0 = R * (0.004 + 0.013 * pow(h2, 6.0)) / (u.cU.w * w); let ww = max(w0, px * 0.7) * 2.0; let len = ww + vy * u.mstat.z / (u.cU.w * w);
  let q = vec2f(f32(vi & 1u) * 2.0 - 1.0, f32(vi >> 1u) * 2.0 - 1.0); let e = a + q * vec2f(ww, len); o.pos = vec4f(e.x * u.cU.w / u.cR.w, e.y, 0.5, 1.0);
  o.q = q * 2.0; o.g = vec2f(P.c.w * smoothstep(0.0, 0.08, ph) * (1.0 - ph) * min(w0 / (px * 0.7), 1.0) * (1.0 - smoothstep(12.5, 17.5, age)), h4); o.z = w; return o;
}
@fragment fn fs(v: V) -> @location(0) vec4f {
  let gd = textureLoad(tDist, vec2i(v.pos.xy), 0).x; if (gd > 0.0 && gd < v.z) { discard; }
  let uv = v.pos.xy * u.res.zw; let c = textureSampleLevel(tCl, sCl, uv, 0.0).a; let d = textureSampleLevel(tCDist, sCl, uv, 0.0).x;
  let hz = textureSampleLevel(tHaze, sCl, vec3f(uv, volW(v.z)), 0.0).a; let vis = mix(1.0, c, smoothstep(0.93, 1.02, v.z / d));
  return vec4f(fireColour(0.35 + 0.65 * v.g.y) * exp(-dot(v.q, v.q) * 1.2) * v.g.x * 16.0 * vis * hz, 0.0);
}
