// Burning meteors: a head, a flame that breaks up along the path, a halo. Drawn over the clouds and dimmed by what lies in front.
// A meteor that has struck flies on underground, unseen, so that its trail and the pieces behind it finish their fall.
struct Met { a: vec4f, b: vec4f, c: vec4f } // head xyz, radius; tail end xyz, seed (below 0: a flash on the ground, no meteor); brightness, flicker time, place on its path in km (0 where it strikes), blur length km
struct V { @builtin(position) pos: vec4f, @location(0) q: vec2f, @location(1) @interpolate(flat) i: u32, @location(2) @interpolate(flat) s: vec4f, @location(3) @interpolate(flat) w: vec2f } // s: radius, length, depth, where along the trail the ground is; w: how much of its foot is in view, how far apart in depth the ground round it lies
fn proj(p: vec3f) -> vec3f { let d = p - camPos(); let w = dot(d, u.cF.xyz); return vec3f(dot(d, u.cR.xyz) / (u.cR.w * w) * u.cR.w / u.cU.w, dot(d, u.cU.xyz) / (u.cU.w * w), w); }
@vertex fn vs(@builtin(vertex_index) vi: u32, @builtin(instance_index) i: u32) -> V {
  let m = mets[i]; let h = proj(m.a.xyz); let e = proj(m.b.xyz);
  let ax = e.xy - h.xy; let len = max(length(ax), 1e-5); let dx = ax / len; let dy = vec2f(-dx.y, dx.x);
  let r = m.a.w / (u.cU.w * max(h.z, 0.1)); let pad = r * 9.0 + 0.004;
  let c = vec2f(f32(vi & 1u), f32(vi >> 1u));
  var cut = -1e3; var z = h.z; if (m.c.z > 0.0) { let g = proj(m.a.xyz + normalize(m.b.xyz - m.a.xyz) * m.c.z); cut = distance(g.xy, h.xy); z = g.z; }
  let s = mix(max(-pad, cut - r * 1.5), len + pad * 0.5, c.x); let t = (c.y * 2.0 - 1.0) * pad;
  let q = h.xy + dx * s + dy * t;
  var o: V; o.pos = vec4f(q.x * u.cU.w / u.cR.w, q.y, 0.5, 1.0);
  if (h.z < 0.2 || e.z < 0.2) { o.pos = vec4f(2.0, 2.0, 0.0, 1.0); }
  o.q = vec2f(s, t); o.i = i; o.s = vec4f(r, len, z, cut);
  // near the ground its light also falls on what lies a little in front of it; a ridge that hides it hides that too
  let foot = h.xy + dx * max(cut, 0.0); let soft = clamp(r * 9.0 * u.cU.w * z * z / 11.0, 0.03 * z, 0.30 * z); var seen = 0.0;
  for (var k = 0; k < 5; k++) { let q0 = foot + vec2f(f32(k - 2) * r * 0.6, r * 0.8); let px = vec2i(vec2f(q0.x * u.cU.w / u.cR.w * 0.5 + 0.5, 0.5 - q0.y * 0.5) * u.res.xy); let gd = textureLoad(tDist, clamp(px, vec2i(0), vec2i(u.res.xy) - 1), 0).x; if (gd <= 0.0 || gd > z - soft * 0.35) { seen += 0.2; } }
  o.w = vec2f(seen, soft); return o;
}
@fragment fn fs(v: V) -> @location(0) vec4f {
  let m = mets[v.i]; let r = v.s.x; let len = v.s.y;
  let gd = textureLoad(tDist, vec2i(v.pos.xy), 0).x; var clear = 1.0; if (gd > 0.0) { clear = mix(step(v.s.z, gd), smoothstep(v.s.z - v.w.y, v.s.z - v.w.y * 0.25, gd), v.w.x); } if (clear <= 0.0) { discard; }
  let uv = v.pos.xy * u.res.zw; let c = textureSampleLevel(tCl, sCl, uv, 0.0).a; let d = textureSampleLevel(tCDist, sCl, uv, 0.0).x;
  let vis = clear * mix(1.0, c, smoothstep(0.86, 1.06, v.s.z / d)) * textureSampleLevel(tHaze, sCl, vec3f(uv, volW(v.s.z)), 0.0).a;
  if (m.b.w < 0.0) { // where one strikes: a round flash, a little uneven, that lies on the ground
    let q = vec2f(v.q.y, v.q.x * select(1.35, 0.80, v.q.x > 0.0)) / r; let n = textureSampleLevel(tNoise, sRep, vec3f(normalize(q + 1e-4) * 0.10, m.b.w * 3.0 + m.c.y * 0.15), 0.0); let e = length(q) * (0.80 + 0.7 * (n.x - 0.25)); let f = exp(-e * e * 1.5);
    return vec4f((mix(vec3f(1.0, 0.13, 0.035), vec3f(1.0, 0.46, 0.15), sat(f * 1.5)) * f + vec3f(1.0, 0.30, 0.09) * 0.035 / (1.0 + e * e) * sat(1.0 - length(q) / 8.0) * sat(1.0 - length(q) / 8.0)) * m.c.x * vis, 0.0);
  }
  let x = v.q.x / len; let y = v.q.y / r;            // 0..1 along the trail, radii across
  let k = sat(x);
  let km = m.c.z - v.q.x * v.s.z * u.cU.w;            // place on the path: what the trail does stays there
  let fl = m.c.y;
  let n1 = textureSampleLevel(tNoise, sRep, vec3f(km / m.a.w * 0.035, fl * 0.03, m.b.w), 0.0);
  let n2 = textureSampleLevel(tNoise, sRep, vec3f(km / m.a.w * 0.12, y * 0.11 + fl * 0.05, m.b.w + 0.4), 0.0);
  let n3 = textureSampleLevel(tNoise, sRep, vec3f(v.q.x / r * 0.07 - fl * 1.3, y * 0.13, m.b.w + 0.7), 0.0);
  let wob = ((n1.z - 0.5) * 2.6 + (n2.z - 0.5) * 0.8) * smoothstep(0.10, 0.8, k);
  let bl = m.c.w / (v.s.z * u.cU.w);                  // the head moves this far while the shutter is open
  let qx = v.q.x - clamp(v.q.x, -bl, 0.0); let gain = 1.0 / (1.0 + bl / (r * 2.2));
  let nose = min(qx, 0.0) / r * 1.1;
  let hk = sat(v.q.x / (r * 9.0));                     // the burning head is about nine radii long
  let wid = mix(1.0, 0.34, smoothstep(0.0, 0.8, hk)) * mix(1.0, 1.5, k) * (0.85 + 0.5 * (n3.z - 0.5));
  let yy = length(vec2f((y + wob) / wid, nose));
  let core = exp(-yy * yy * 3.4) * pow(1.0 - hk, 2.8) * gain;
  // pieces tear off, fall back along the trail and burn out
  var bits = 0.0;
  if (r > u.res.w * 3.0) { for (var i = 0; i < 9; i++) {
    let f = f32(i); let h1 = fract(f * 0.618 + m.b.w * 7.3); let life = fract(h1 * 5.7 + fl * (0.22 + 0.16 * h1)); let bx = r * (3.5 + 24.0 * life * (0.6 + 0.6 * h1)); let by = r * (fract(h1 * 17.3) - 0.5) * (1.2 + 7.5 * life);
    let br = r * (0.24 - 0.13 * life) * (0.5 + fract(h1 * 31.0)); let e = vec2f((v.q.x - bx) / (br * 3.4), (v.q.y - by) / br); bits += exp(-dot(e, e) * 1.5) * (1.0 - life) * smoothstep(0.0, 0.10, life);
  } }
  let gap = smoothstep(0.34, 0.66, n2.x * 0.55 + n3.x * 0.45); let spark = pow(sat(n2.y * 1.6 - 0.62), 3.0) * 2.6;
  let trail = exp(-yy * yy * 1.7) * mix(1.0, gap, smoothstep(0.03, 0.22, k)) * (pow(1.0 - k, 2.1) + spark * pow(1.0 - k, 1.2)) * smoothstep(-0.5, 1.5, v.q.x / r);
  let ht = sat((core + 0.35 * bits) * 1.5);
  let heat = m.c.x * (core + 0.060 * trail + 0.30 * bits) * step(x, 1.0);
  let col = mix(vec3f(1.0, 0.11, 0.035), vec3f(1.0, 0.46, 0.15), sat(ht * 1.4 + 0.30 * pow(1.0 - k, 6.0)));
  let hd = length(vec2f(min(v.q.x, 0.0) + max(v.q.x - len * 0.12, 0.0) * 0.6, v.q.y)) / r;
  let halo = m.c.x * 0.010 * vec3f(1.0, 0.36, 0.12) / (1.0 + hd * hd * 0.55) * sat(1.0 - hd / 9.0) * sat(1.0 - hd / 9.0);
  let above = select(1.0, smoothstep(v.s.w - r * 0.9, v.s.w + r * 1.1, v.q.x), m.c.z > 0.0); // what has gone into the ground is gone
  return vec4f((col * heat + halo) * above * vis, 0.0);
}
