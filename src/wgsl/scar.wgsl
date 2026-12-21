struct Crater { a: vec4f, b: vec4f } // x, z, radius, age; seed
struct V { @builtin(position) pos: vec4f, @location(0) s: vec2f, @location(1) @interpolate(flat) i: u32 }
@vertex fn vs(@builtin(vertex_index) vi: u32, @builtin(instance_index) i: u32) -> V {
  let c = craters[i]; let q = c.a.xy - vec2f(u.cam.x, 0.0); let r = length(q); let m = min(c.a.z * 9.0, r * 0.8);
  let a = asin(clamp(m / r, 0.0, 0.99)); let az = atan2(q.x, q.y) - azMid();
  let k = vec2f(f32(vi & 1u), f32(vi >> 1u));
  let s = vec2f(mix(az - a, az + a, k.x) / azSpan() * 0.5 + 0.5, log(mix(r - m, r + m, k.y) / RN) / log(RF / RN));
  var o: V; o.pos = vec4f(s.x * 2.0 - 1.0, 1.0 - s.y * 2.0, 0.0, 1.0); o.s = s; o.i = i; return o;
}
// x height, y heat, z fresh ejecta, w rays
@fragment fn fs(v: V) -> @location(0) vec4f {
  let c = craters[v.i]; let R = c.a.z; let q = scarXZ(v.s) - c.a.xy; let l = length(q); let d = q / max(l, 1e-4); let sd = c.b.x;
  let n = textureSampleLevel(tNoise, sRep, vec3f(q / R * 0.10, sd), 0.0); let f = textureSampleLevel(tNoise, sRep, vec3f(q / R * 0.31, sd + 0.3), 0.0);
  let x = l / (R * (1.0 + 0.10 * sin(d.x * 5.0 + sd * 40.0) + 0.08 * sin(d.y * 7.0 + sd * 90.0) + (n.z - 0.5) * 0.35));
  if (x > 8.5) { discard; }
  let grow = smoothstep(0.0, 2.5, c.a.w);
  let big = smoothstep(1.4, 2.6, R); let depth = 0.34 * R / (1.0 + 0.30 * R); let rim = 0.26 * depth;
  var h = 0.0;
  if (x < 1.0) {
    let bowl = -depth * (1.0 - x * x) + rim * x * x; let st = x * 8.0;
    var wall = -depth + (depth + rim) * smoothstep(0.5, 1.0, mix(x, (floor(st) + smoothstep(0.5, 1.0, fract(st))) / 8.0, 0.8)); wall += 0.45 * depth * exp(-x * x / 0.02);
    h = mix(bowl, wall, big);
  } else { h = rim * pow(x, -3.0) * (1.0 + (f.x - 0.5) * 0.9); }
  h *= grow * (1.0 - smoothstep(2.6, 4.0, x));
  let cool = exp(-c.a.w / 40.0);
  // the floor is molten, then crusts over; cracks and the foot of the wall stay hot longest
  let fine = textureSampleLevel(tNoise, sRep, vec3f(q / R * 0.95, sd + 0.6), 0.0);
  let open = pow(sat(1.0 - abs(f.w - 0.5) * 6.0), 2.0) + 0.7 * pow(sat(1.0 - abs(fine.z - 0.5) * 6.0), 3.0);
  let floorHeat = smoothstep(1.0, 0.62, x) * mix(open, 1.0, exp(-c.a.w / 7.0)) * (0.55 + 0.75 * smoothstep(0.35, 0.80, x)) * cool;
  // hot blocks lie scattered on the ejecta, small and many, thinning outwards
  let spat = pow(smoothstep(0.62, 0.95, fine.x * (0.70 + 0.55 * n.w)), 3.0) * smoothstep(4.6, 1.0, x) * step(0.95, x) * exp(-c.a.w / 26.0) * 0.8;
  // rays: narrow, uneven, thrown further one way than the other
  let an = atan2(d.y, d.x); let ry = textureSampleLevel(tNoise, sRep, vec3f(cos(an) * 0.55 + sd, sin(an) * 0.55, sd * 3.0), 0.0);
  let ray = smoothstep(0.52, 0.80, ry.x) * smoothstep(8.5, 1.0, x * (0.8 + ry.w * 0.7)) * smoothstep(0.9, 1.3, x);
  let blanket = smoothstep(3.4 + (n.w - 0.5) * 2.0, 1.0, x);
  return vec4f(h, (floorHeat * 1.4 + spat) * grow, blanket * grow, ray * grow);
}
