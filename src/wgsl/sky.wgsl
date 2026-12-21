// Behind and above the overcast: thin cold air, the moon, the rings the strikes come from.
fn vor(p: vec3f) -> vec3f { // distance to the nearest edge between plates, plate id, distance to its middle
  let c = floor(p); let f = p - c; var d1 = 9.0; var d2 = 9.0; var id = 0.0;
  for (var z = -1.0; z <= 1.0; z += 1.0) { for (var y = -1.0; y <= 1.0; y += 1.0) { for (var x = -1.0; x <= 1.0; x += 1.0) {
    let o = vec3f(x, y, z); let q = c + o; let h = vec3f(hash21(q.xy + q.z * 17.0), hash21(q.yz + q.x * 31.0 + 7.0), hash21(q.zx + q.y * 13.0 + 3.0)); let d = distance(o + h * 0.9, f);
    if (d < d1) { d2 = d1; d1 = d; id = h.x; } else if (d < d2) { d2 = d; }
  } } }
  return vec3f(d2 - d1, id, d1);
}
fn moonDisc(rd: vec3f) -> vec4f { // rgb, coverage
  let r = u.moon.w; let c = dot(rd, u.moon.xyz); let crack = u.mstat.x;
  if (c < cos(r * 1.05) || u.moonC.w <= 0.0) { return vec4f(0.0); }
  let e1 = normalize(cross(vec3f(0.0, 1.0, 0.0), u.moon.xyz)); let e2 = cross(u.moon.xyz, e1);
  let k = vec2f(dot(rd, e1), dot(rd, e2)) / sin(r); let m = length(k);
  let cov = 1.0 - smoothstep(0.992, 1.004, m); if (cov <= 0.0) { return vec4f(0.0); }
  let z = sqrt(max(1.0 - m * m, 0.0)); let n = vec3f(k, z);
  let s = n * 0.17 + vec3f(0.31, 0.17, 0.5);
  let a = textureSampleLevel(tNoise, sRep, s, 0.0); let b = textureSampleLevel(tNoise, sRep, s * 3.1 + a.zwz * 0.05, 0.0); let d = textureSampleLevel(tNoise, sRep, s * 8.7, 0.0);
  // rock: dark seas and rough highlands, lit from below right, with embers in its deepest seams that glow and fade slowly
  let b2 = textureSampleLevel(tNoise, sRep, (s + vec3f(0.0040, -0.0052, 0.0)) * 3.1 + a.zwz * 0.05, 0.0); let d2 = textureSampleLevel(tNoise, sRep, s * 8.7 + vec3f(0.022, -0.028, 0.0), 0.0);
  let relief = clamp(0.55 + 3.2 * (b.w - b2.w) + 2.2 * (d.x - d2.x), 0.05, 1.9); let rock = mix(0.35, 1.0, smoothstep(0.40, 0.60, a.w)) * (0.35 + 0.9 * b.x) * relief;
  let pulse = 0.72 + 0.28 * sin(u.tim.w * 0.6 + a.z * 11.0);
  let vein = pow(sat(1.0 - abs(b.z - 0.5) * 13.0), 3.0) * smoothstep(0.44, 0.66, a.w * 0.6 + d.w * 0.4) * pulse;
  let em = textureSampleLevel(tNoise, sRep, s * 14.0 + d.zwz * 0.12, 0.0); let ember = pow(sat(1.0 - abs(em.z - 0.5) * 11.0), 3.0) * smoothstep(0.46, 0.66, d.w) * smoothstep(0.40, 0.65, a.z) * pulse;
  // the shell breaks into plates that shrink over the fire inside; where it is weakest they are gone first
  let w1 = vor(n * 3.4 + (b.xyz - 0.5) * 0.55 + (d.xyz - 0.5) * 0.22); let w2 = vor(n * 9.0 + 5.0 + (d.xyz - 0.5) * 0.6);
  let weak = sat(crack * 1.55 - 0.55 * w1.y); let burst = u.flareB.z; let wide = weak * (0.05 + 0.25 * weak * smoothstep(0.32, 0.72, a.w) + burst * 0.12);
  let edge = w1.x + (d.x - 0.5) * 0.10; let gap = smoothstep(wide, wide * 0.6 - 0.004, edge) * step(0.01, weak); let chip = smoothstep(0.05 * weak, 0.0, w2.x) * smoothstep(0.35, 0.9, weak);
  let fire = max(gap, chip * 0.6); let tone = 0.45 + 0.8 * w1.y; let warm_ = smoothstep(wide + 0.16, wide, edge) * weak;
  let limb = pow(1.0 - z, 6.0) * (0.55 + 0.9 * sat(dot(k / max(m, 1e-3), normalize(vec2f(0.55, -0.80))) * 0.8 + 0.35));
  let seethe = 0.16 + 1.25 * d.x * d.x * (0.3 + b.x); // the fire inside is not even
  var o = vec3f(0.62, 0.090, 0.030) * rock * mix(1.0, 1.7 * tone, crack) + vec3f(1.0, 0.30, 0.08) * (vein * 1.9 * (1.0 - 0.7 * crack) + ember * mix(1.3, 0.4, crack) + limb * mix(9.0, 5.0, crack)) + vec3f(1.0, 0.16, 0.03) * warm_ * 0.9;
  o = mix(o, vec3f(1.0, 0.27 + 0.13 * d.x - 0.07 * u.flareB.z, 0.045 + 0.05 * d.x - 0.03 * u.flareB.z) * (3.0 + 3.6 * crack) * (1.0 - 0.45 * u.flareB.z) * seethe, fire);
  // where it burst the plates are gone, following their own edges; the broken rim burns
  let brk = k.y - mix(1.6, 0.46 + 1.0 * (a.w - 0.5) + 0.62 * (w1.y - 0.5) + 0.25 * (d.x - 0.5), smoothstep(0.0, 1.0, u.flareB.z)); let left = 1.0 - smoothstep(-0.012, 0.012, brk);
  o += vec3f(1.0, 0.26, 0.045) * 4.0 * smoothstep(-0.10, 0.0, brk) * u.flareB.z;
  let inner = vec3f(1.0, 0.17, 0.025) * (0.35 + 1.5 * a.x * b.x) * exp(-2.2 * max(brk, 0.0)) * (1.0 - smoothstep(0.80, 1.0, m)) * 0.85; // the far wall, seen through the hole
  return vec4f(mix(inner, o, left) * u.moonC.w, cov * mix(0.75 * (1.0 - smoothstep(0.55, 1.0, m)), 1.0, left));
}
fn sky(rd: vec3f) -> vec3f {
  let el = rd.y; var c = u.skyC.rgb * (0.40 + 0.60 * smoothstep(-0.12, 0.35, el));
  let hc = textureSampleLevel(tNoise, sRep, vec3f(rd.x * 1.3, rd.y * 5.0, u.n2.y + 0.3) + 0.1, 0.0); c *= 0.35 + 1.3 * smoothstep(0.30, 0.75, hc.z * 0.6 + hc.w * 0.4); // high thin cloud
  let m = moonDisc(rd); let mo = m; c = mix(c, m.rgb, m.a);
  // pieces of the shell: dark ones drifting off all round, burning ones falling below it, each under its own trail
  if (u.mstat.x > 0.2) {
    let e1 = normalize(cross(vec3f(0.0, 1.0, 0.0), u.moon.xyz)); let e2 = cross(u.moon.xyz, e1); let k = vec2f(dot(rd, e1), dot(rd, e2)) / sin(u.moon.w); let kl = length(k); let go = (u.mstat.x - 0.2) / 0.72 * (1.0 + 0.9 * u.flareB.z);
    if (kl < 3.4 && dot(rd, u.moon.xyz) > 0.0) {
      let nz = textureSampleLevel(tNoise, sRep, vec3f(k * 1.1, 0.7), 0.0);
      let since = clamp(u.tim.y - 146.0, 0.0, 60.0);
      if (kl < 3.2 && since > 0.0 && since < 40.0) {
        for (var i = 0; i < 2; i++) { // two sizes, the smaller fly faster
          let sz = 7.0 + 7.0 * f32(i); let grow_ = 1.0 + since * (0.075 + 0.05 * f32(i)); let q = (k + vec2f(0.0, 0.0022 * since * since)) / grow_; let v1 = vor(vec3f(q * sz, 1.5 + 3.0 * f32(i))); let ql = length(q);
          let s1 = (0.10 + 0.26 * fract(v1.y * 7.0)) * step(0.52, v1.y) * smoothstep(1.25, 0.75, ql) * smoothstep(0.0, 1.5, since) * smoothstep(40.0, 22.0, since) / sqrt(grow_); if (s1 <= 0.0) { continue; }
          let e = v1.z + (nz.y - 0.5) * 0.10; let m1 = smoothstep(s1, s1 - 0.045, e) * smoothstep(0.88, 1.02, kl);
          c = mix(c, vec3f(1.0, 0.17, 0.025) * (0.10 + 1.5 * fract(v1.y * 23.0) * exp(-since * 0.07)) * (0.5 + 0.9 * nz.x), m1);
        }
      }
      let tick = u.tim.w * 0.055;
      for (var i = -1.0; i <= 1.0; i += 1.0) { for (var j = 0.0; j < 2.0; j += 1.0) {
        let col = floor(k.x * 5.0) + i; let h = hash21(vec2f(col, 3.0 + j * 9.0)); let h2_ = hash21(vec2f(col, 70.0 + j * 9.0)); let run = tick * (0.7 + 0.6 * h2_) + h; let f = fract(run); let hh = hash21(vec2f(col + 40.0, floor(run) + j * 9.0));
        let x0 = (col + 0.15 + 0.7 * hh) / 5.0; if (abs(x0) > 1.25 || hh > 0.72 * go) { continue; }
        let y0 = -0.55 - 2.6 * f * (0.5 + 0.5 * f); let size = 0.018 + 0.045 * hh * hh; let dx = k.x - x0 * (1.0 + 0.10 * f) + (nz.x - 0.5) * 0.10 * smoothstep(0.0, 0.6, k.y - y0); let dy = k.y - y0;
        let tail = 0.35 + 0.8 * h2_; let up_ = dy / tail; let show = smoothstep(0.0, 0.12, f) * smoothstep(1.0, 0.75, f) * smoothstep(0.9, 1.05, kl);
        if (up_ > -0.2 && up_ < 1.0) { let wd = size * (1.0 + 0.8 * up_); let torn = smoothstep(0.25, 0.75, textureSampleLevel(tNoise, sRep, vec3f(k.x * 7.0, (k.y - y0) * 2.6, h * 9.0), 0.0).x + 0.45 * (1.0 - up_)); c += vec3f(1.0, 0.24, 0.045) * exp(-dx * dx / (wd * wd)) * torn * smoothstep(-0.02, 0.05, up_) * pow(1.0 - max(up_, 0.0), 1.5) * 2.6 * show; }
        let rock = smoothstep(1.0, 0.75, length(vec2f(dx, dy * 0.8)) / size + (nz.y - 0.5) * 0.9); c = mix(c, vec3f(0.06, 0.013, 0.010), rock * show);
      } }
    }
  }
  let g = acos(clamp(dot(rd, u.moon.xyz), -1.0, 1.0)) - u.moon.w;
  c += u.moonC.rgb * (0.22 * exp(-max(g, 0.0) * 26.0) + 0.05 * exp(-max(g, 0.0) * 5.0) + u.mstat.x * (1.1 * exp(-max(g, 0.0) * 40.0) + 0.26 * exp(-max(g, 0.0) * 9.0)) + u.flareB.z * 0.20 * exp(-max(g, 0.0) * 8.0)) * (1.0 - m.a);
  for (var i = 0; i < 3; i++) { // where a volley is coming through, the air above the overcast burns
    let q = u.tear[i]; if (q.w <= 0.0) { continue; }
    let to = normalize(vec3f(q.x, 27.0 - dot(q.xy, q.xy) / 3000.0, q.y) - camPos()); let a = acos(clamp(dot(rd, to), -1.0, 1.0));
    let n = textureSampleLevel(tNoise, sRep, vec3f(rd.x * 1.6 + rd.y * 0.45, rd.y * 1.3 + u.tim.w * 0.008, q.z), 0.0); let fl = 0.12 + 1.6 * pow(smoothstep(0.35, 0.80, n.x * 0.6 + n.w * 0.4), 2.0);
    c += vec3f(1.0, 0.13, 0.018) * q.w * fl * 0.22 * exp(-a * a * 40.0);
  }
  if (u.flare.w > 0.002) { // the flare-out: a burning heart, rays, and a front that runs outwards
    let f = u.flare; let a = acos(clamp(dot(rd, f.xyz), -1.0, 1.0)); let e1 = normalize(cross(vec3f(0.0, 1.0, 0.0), f.xyz)); let e2 = cross(f.xyz, e1); let d = normalize(vec2f(dot(rd, e1), dot(rd, e2)) + 1e-5);
    let n = textureSampleLevel(tNoise, sRep, vec3f(d * 0.62, u.flareB.w + a * 0.30 - u.flareB.x * 0.05), 0.0); let m = textureSampleLevel(tNoise, sRep, vec3f(d * 1.9, u.flareB.w + 0.4 + a * 0.55 - u.flareB.x * 0.11), 0.0); let ray = pow(smoothstep(0.38, 0.78, n.x * 0.6 + m.z * 0.4), 2.0);
    let front = (a - 0.05 - 0.085 * u.flareB.x) / (0.022 + 0.008 * u.flareB.x);
    c += vec3f(1.0, 0.20, 0.034) * f.w * (0.8 * exp(-a * a * 75.0) + 1.9 * ray * exp(-a * 5.0) + 0.75 * exp(-front * front) * (0.25 + 1.5 * m.x)) * (1.0 - 0.6 * mo.a);
  }
  return c;
}
