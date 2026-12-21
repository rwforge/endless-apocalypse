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
  let crust = 0.10 + 0.75 * b.z * a.w + 0.30 * (d.x - 0.35);
  // ember veins, more of them as the shell weakens
  let vein = pow(sat(1.0 - abs(b.z - 0.5) * 9.0), 3.0) * smoothstep(0.50 - 0.25 * crack, 0.72, a.w);
  let em = textureSampleLevel(tNoise, sRep, s * 14.0 + d.zwz * 0.12, 0.0); let ember = pow(sat(1.0 - abs(em.z - 0.5) * 7.0), 3.0) * smoothstep(0.42, 0.66, d.w) * smoothstep(0.35, 0.65, a.z);
  // the shell breaks into plates that shrink over the fire inside; where it is weakest they are gone first
  let w1 = vor(n * 3.4 + (b.xyz - 0.5) * 0.55 + (d.xyz - 0.5) * 0.22); let w2 = vor(n * 9.0 + 5.0 + (d.xyz - 0.5) * 0.6);
  let weak = sat(crack * 1.55 - 0.55 * w1.y); let wide = weak * (0.05 + 0.25 * weak * smoothstep(0.32, 0.72, a.w));
  let edge = w1.x + (d.x - 0.5) * 0.10; let gap = smoothstep(wide, wide * 0.6 - 0.004, edge) * step(0.01, weak); let chip = smoothstep(0.05 * weak, 0.0, w2.x) * smoothstep(0.35, 0.9, weak);
  let fire = max(gap, chip * 0.6); let tone = 0.45 + 0.8 * w1.y; let warm_ = smoothstep(wide + 0.16, wide, edge) * weak;
  let limb = pow(1.0 - z, 5.5) * (0.75 + 0.7 * sat(dot(k / max(m, 1e-3), normalize(vec2f(0.55, -0.80))) * 0.8 + 0.35));
  let seethe = 0.16 + 1.25 * d.x * d.x * (0.3 + b.x); // the fire inside is not even
  var o = vec3f(1.0, 0.135, 0.060) * crust * crust * mix(1.05, 0.55 * tone, crack) + vec3f(1.0, 0.30, 0.08) * (vein * 1.5 * (1.0 - crack) + ember * mix(1.6, 0.4, crack) + limb * mix(13.0, 5.0, crack)) + vec3f(1.0, 0.16, 0.03) * warm_ * 0.9;
  o = mix(o, vec3f(1.0, 0.27 + 0.13 * d.x, 0.045 + 0.05 * d.x) * (3.0 + 3.6 * crack) * seethe, fire);
  // discharges: the one cold accent, a few jagged veins round a spot low on the disc
  let q = k - vec2f(-0.12, -0.40); let jr = length(q); let tick = floor(u.tim.w * 2.0);
  let bv = vor(vec3f(q * 7.0, 3.0) + (b.xyz - 0.5) * 1.4 + vec3f(0.0, 0.0, floor(tick * 0.25) * 1.7)); let alive = step(0.40, hash21(vec2f(floor(bv.y * 97.0), tick)));
  let bolt = smoothstep(0.075, 0.0, bv.x) * alive * exp(-jr * jr * 13.0);
  o += vec3f(0.26, 0.28, 1.0) * (bolt * 3.2 + exp(-jr * jr * 220.0) * 5.0 + exp(-jr * jr * 14.0) * 0.16) * u.mstat.y;
  return vec4f(o * u.moonC.w, cov);
}
// broken concentric rings joined by jagged cracks, like lightning frozen in a sheet
fn ringLight(x0: vec2f, seed: f32, on: f32) -> f32 {
  let wn = textureSampleLevel(tNoise, sRep, vec3f(x0 * 0.42, seed), 0.0); let wm = textureSampleLevel(tNoise, sRep, vec3f(x0 * 1.7, seed + 0.4), 0.0); let x = x0 + (wn.zw - 0.5) * 0.20 + (wm.zw - 0.5) * 0.065; let patchy = smoothstep(0.34, 0.62, wn.x * 0.5 + wm.w * 0.5);
  let r = length(x); let an = atan2(x.y, x.x) / 6.2831853 + 0.5; var g = 0.0;
  for (var i = 0; i < 4; i++) {
    let f = f32(i); let R = 0.20 + 0.235 * f + 0.02 * sin(f * 5.0 + seed); let ns = 14.0 + 12.0 * f; let st = floor(an * ns); let h = hash21(vec2f(st, f * 7.0 + seed)); let h2 = hash21(vec2f(st, f * 7.0 + seed + 50.0));
    let d = abs(r - R - (floor(h2 * 3.0) - 1.0) * 0.022 * step(1.0, f)); let live = step(h, 0.38 + 0.26 * on);
    g += (live * (0.0042 / (d + 0.0036)) * smoothstep(0.10, 0.02, d) * (0.35 + 1.1 * h2) + 0.060 * patchy * exp(-abs(r - R) * 16.0)) * smoothstep(on * 1.3, on * 1.3 - 0.25, R);
    let na = 6.0 + 5.0 * f; let sr = floor(r * 34.0); let ha = hash21(vec2f(sr, f * 3.0 + seed + 9.0)); let fa = an * na + (ha - 0.5) * 0.22; let ha2 = hash21(vec2f(floor(fa), f + seed + 21.0));
    let da = abs(fract(fa) - 0.5) / na * 6.2831853 * r; g += step(ha2, 0.55 * on) * (0.0018 / (da + 0.0030)) * smoothstep(0.012, 0.0, abs(r - R - 0.118) - 0.105) * 0.8;
  }
  return (g * (0.45 + 1.1 * patchy) + 0.10 * exp(-abs(r - 0.35) * 3.5) * on) * smoothstep(1.05, 0.70, r);
}
fn sky(rd: vec3f) -> vec3f {
  let el = rd.y; var c = u.skyC.rgb * (0.40 + 0.60 * smoothstep(-0.12, 0.35, el));
  let hc = textureSampleLevel(tNoise, sRep, vec3f(rd.x * 1.3, rd.y * 5.0, u.n2.y + 0.3) + 0.1, 0.0); c *= 0.35 + 1.3 * smoothstep(0.30, 0.75, hc.z * 0.6 + hc.w * 0.4); // high thin cloud
  let m = moonDisc(rd); c = mix(c, m.rgb, m.a);
  // pieces of the shell: dark ones drifting off all round, burning ones falling below it, each under its own trail
  if (u.mstat.x > 0.2) {
    let e1 = normalize(cross(vec3f(0.0, 1.0, 0.0), u.moon.xyz)); let e2 = cross(u.moon.xyz, e1); let k = vec2f(dot(rd, e1), dot(rd, e2)) / sin(u.moon.w); let kl = length(k); let go = (u.mstat.x - 0.2) / 0.72;
    if (kl < 3.4 && dot(rd, u.moon.xyz) > 0.0) {
      let nz = textureSampleLevel(tNoise, sRep, vec3f(k * 1.1, 0.7), 0.0);
      if (kl < 2.0) {
        let q = k / (1.0 + 0.45 * go) + vec2f(0.0, 0.08 * go * go) + (nz.zw - 0.5) * 0.10; let v1 = vor(vec3f(q * 6.0, 1.5)); let v2 = vor(vec3f(q * 12.0, 4.5)); let ql = length(q);
        let far = smoothstep(0.80, 1.0, ql) * smoothstep(1.55, 1.0, ql) * go; let s1 = 0.42 * fract(v1.y * 7.0) * far; let s2 = 0.40 * fract(v2.y * 9.0) * far;
        let m1 = smoothstep(s1, s1 - 0.05, v1.z) * step(0.45, v1.y); let m2 = smoothstep(s2, s2 - 0.07, v2.z) * step(0.45, v2.y);
        c = mix(c, vec3f(0.050, 0.010, 0.008) + vec3f(1.0, 0.20, 0.04) * smoothstep(s1 - 0.12, s1, v1.z) * 0.9, max(m1, m2 * 0.9));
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
  c += u.moonC.rgb * (0.22 * exp(-max(g, 0.0) * 26.0) + 0.05 * exp(-max(g, 0.0) * 5.0) + u.mstat.x * (1.1 * exp(-max(g, 0.0) * 40.0) + 0.26 * exp(-max(g, 0.0) * 9.0))) * (1.0 - m.a);
  for (var i = 0; i < 3; i++) {
    let q = u.ring[i]; if (q.w <= 0.0) { continue; }
    // a disc leaning towards us, so its circles show; 29 km up, as RING_ALT in scene.js
    let at_ = vec3f(q.x, 29.0 - dot(q.xy, q.xy) / 3000.0, q.y); let to = normalize(at_ - camPos()); let nr = normalize(vec3f(-to.x * 0.90, 0.55, -to.z * 0.90)); let dn = dot(rd, nr); if (dn < 0.02 && dn > -0.02) { continue; }
    let t = dot(at_ - camPos(), nr) / dn; if (t < 0.0) { continue; } let p = camPos() + rd * t - at_; let ax = normalize(cross(vec3f(0.0, 1.0, 0.0), nr)); let x = vec2f(dot(p, ax), dot(p, cross(nr, ax))) / q.z; if (dot(x, x) > 1.2) { continue; }
    let fl = 0.82 + 0.18 * sin(u.tim.w * 3.1 + q.x) * sin(u.tim.w * 5.3); // about one pulse a second: never three flashes in one
    c += mix(vec3f(0.30, 0.30, 1.0), vec3f(0.62, 0.78, 1.0), sat(ringLight(x, u.ringB[i].x, q.w) * 0.12)) * ringLight(x, u.ringB[i].x, q.w) * q.w * fl * 2.4;
  }
  return c;
}
