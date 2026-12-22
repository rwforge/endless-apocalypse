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
  let weak = sat(crack * 1.55 - 0.55 * w1.y); let wide = weak * (0.05 + 0.25 * weak * smoothstep(0.32, 0.72, a.w));
  let edge = w1.x + (d.x - 0.5) * 0.10; let gap = smoothstep(wide, wide * 0.6 - 0.004, edge) * step(0.01, weak); let chip = smoothstep(0.05 * weak, 0.0, w2.x) * smoothstep(0.35, 0.9, weak);
  let fire = max(gap, chip * 0.6); let tone = 0.45 + 0.8 * w1.y; let warm_ = smoothstep(wide + 0.16, wide, edge) * weak;
  let limb = pow(1.0 - z, 6.0) * (0.55 + 0.9 * sat(dot(k / max(m, 1e-3), normalize(vec2f(0.55, -0.80))) * 0.8 + 0.35));
  let seethe = 0.16 + 1.25 * d.x * d.x * (0.3 + b.x); // the fire inside is not even
  var o = vec3f(0.62, 0.090, 0.030) * rock * mix(1.0, 1.7 * tone, crack) + vec3f(1.0, 0.30, 0.08) * (vein * 1.9 * (1.0 - 0.7 * crack) + ember * mix(1.3, 0.4, crack) + limb * mix(9.0, 5.0, crack)) + vec3f(1.0, 0.16, 0.03) * warm_ * 0.9;
  o = mix(o, vec3f(1.0, 0.24 + 0.12 * d.x, 0.038 + 0.04 * d.x) * (0.9 + 4.2 * crack) * seethe, fire);
  // the seal: a plate's outline burns through before it goes; then one looks inside
  let kr = rough(k); let p = plate(kr); var gap_ = 0.0;
  if (p.i < 7) {
    let A = u.shA[p.i]; let B = u.shB[p.i]; o += vec3f(1.0, 0.30, 0.055) * 5.5 * smoothstep(0.004 + 0.020 * A.w, 0.0, p.e) * A.w * A.w * (1.0 - B.x);
    if (B.x > 0.5) {
      let shut = shutTo(p.i); let open = openAt(p); let in_ = max(p.e - shut, 0.0);
      // a smouldering dark, brighter low down, hot along the broken edge; the shell's thickness shows on the upper left
      var ins = vec3f(1.0, 0.11, 0.014) * (0.010 + 0.085 * pow(a.x * b.x * 1.5, 2.0) + 0.050 * sat(-k.y * 1.6 + 0.10)) + vec3f(1.0, 0.25, 0.040) * (2.6 * exp(-in_ * 130.0) + 0.16 * exp(-in_ * 22.0));
      let wall = 1.0 - openAt(plate(rough(k + vec2f(-0.026, 0.034)))); ins = mix(ins, vec3f(0.11, 0.022, 0.011) * (0.3 + 1.2 * d.x) + vec3f(1.0, 0.22, 0.034) * 0.55 * exp(-in_ * 45.0), wall * 0.9);
      // mending: golden threads knit across from the edges, and the crust closes behind them
      let c = SEALS[p.i]; let v = kr - c; let x = atan2(v.y, v.x) / 6.2831853 * 11.0 + (b.z - 0.5) * 2.2; let t1 = abs(fract(x) - 0.5) / 11.0 * 6.2831853 * length(v); let t2 = abs(fract(p.e / 0.034 + (b.w - 0.5) * 1.1) - 0.5) * 0.034;
      let grown = sat(B.y * 1.9) * EMAX * 1.05; let there = smoothstep(grown, grown - 0.022, p.e) * step(0.001, B.y); let knit = max(smoothstep(0.0065, 0.0015, t1), 0.75 * smoothstep(0.0050, 0.0012, t2)) * there; let front_ = exp(-abs(p.e - grown) * 120.0) * step(0.001, B.y) * (1.0 - smoothstep(0.80, 1.0, B.y));
      let gold = vec3f(1.0, 0.47, 0.13); ins += gold * (2.3 * knit + 1.5 * front_);
      gap_ = open; o = mix(o + gold * B.w * (2.0 * smoothstep(0.013, 0.002, p.e) + 0.35 * knit), ins, open);
    }
  }
  return vec4f(o * u.moonC.w, cov * (1.0 + gap_));
}
fn sky(rd: vec3f) -> vec4f { // rgb, and how much of it is the moon or its shards, which stand nearer than the sky
  let el = rd.y; var c = u.skyC.rgb * (0.40 + 0.60 * smoothstep(-0.12, 0.35, el));
  let hc = textureSampleLevel(tNoise, sRep, vec3f(rd.x * 1.3, rd.y * 5.0, u.n2.y + 0.3) + 0.1, 0.0); c *= 0.35 + 1.3 * smoothstep(0.30, 0.75, hc.z * 0.6 + hc.w * 0.4); // high thin cloud
  let m = moonDisc(rd); c = mix(c, m.rgb, min(m.a, 1.0)); var body = m.a;
  // pieces of the shell: dark ones drifting off all round, burning ones falling below it, each under its own trail
  if (u.mstat.x > 0.2) {
    let e1 = normalize(cross(vec3f(0.0, 1.0, 0.0), u.moon.xyz)); let e2 = cross(u.moon.xyz, e1); let k = vec2f(dot(rd, e1), dot(rd, e2)) / sin(u.moon.w); let kl = length(k); let go = (u.mstat.x - 0.2) / 0.72;
    if (kl < 3.4 && dot(rd, u.moon.xyz) > 0.0) {
      let nz = textureSampleLevel(tNoise, sRep, vec3f(k * 1.1, 0.7), 0.0);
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
  c += u.moonC.rgb * (0.22 * exp(-max(g, 0.0) * 26.0) + 0.05 * exp(-max(g, 0.0) * 5.0) + u.mstat.x * (1.1 * exp(-max(g, 0.0) * 40.0) + 0.26 * exp(-max(g, 0.0) * 9.0))) * (1.0 - min(m.a, 1.0));
  // the shards that tore loose: turning slowly, hot along their edges, a torn trail of embers above each
  if (dot(rd, u.moon.xyz) > 0.5) {
    let k = onDisc(rd);
    for (var j = 0; j < 7; j++) {
      let A = u.shA[j]; let B = u.shB[j]; let v = k - A.xy; if (B.x < 0.5 || B.z > 16.0 || abs(v.x) > 0.34 || v.y < -0.34 || v.y > 1.9) { continue; }
      let hot = smoothstep(1.0, 5.5, B.z);
      if (v.y > 0.0) { let n = textureSampleLevel(tNoise, sRep, vec3f(k.x * 3.4 + f32(j) * 0.37, v.y * 0.95 - B.z * 0.10, f32(j) * 0.21), 0.0); let l = v.y / (0.25 + 1.3 * hot); let w = 0.055 + 0.060 * l; let y = v.x + (n.z - 0.5) * 0.22 * l; c += vec3f(1.0, 0.21, 0.035) * exp(-y * y / (w * w)) * smoothstep(0.30, 0.75, n.x + 0.35 * (1.0 - l)) * pow(sat(1.0 - l), 1.6) * 2.4 * hot * smoothstep(0.96, 1.12, length(k)); }
      if (dot(v, v) > 0.085) { continue; }
      let cs = cos(A.z); let sn = sin(A.z); let q = vec2f(v.x * cs + v.y * sn, -v.x * sn + v.y * cs) + SEALS[j]; let p = plate(rough(q));
      // its side, seen from below left: the same outline a little further back
      let off = vec2f(0.030, 0.042) * (0.6 + 0.4 * sin(B.z * 0.4 + f32(j))); let v2 = v - off; let q2 = vec2f(v2.x * cs + v2.y * sn, -v2.x * sn + v2.y * cs) + SEALS[j]; let p2 = plate(rough(q2));
      let n3 = textureSampleLevel(tNoise, sRep, vec3f(q * 2.1, 0.2), 0.0);
      if (p2.i == j) { let side = vec3f(0.050, 0.010, 0.006) * (0.4 + n3.x) + vec3f(1.0, 0.23, 0.035) * (0.55 * n3.w * n3.x + 0.9 * exp(-p2.e * 150.0)); let cv = smoothstep(0.0, 0.005, p2.e); c = mix(c, side, cv); body = mix(body, 1.0, cv); }
      if (p.i != j) { continue; }
      let n1 = textureSampleLevel(tNoise, sRep, vec3f(q * 0.62, 0.5), 0.0); let n2 = textureSampleLevel(tNoise, sRep, vec3f(q * 0.62 + vec2f(0.012, -0.016), 0.5), 0.0); let n4 = textureSampleLevel(tNoise, sRep, vec3f(q * 2.1 + vec2f(0.03, -0.04), 0.2), 0.0);
      let rock = (0.25 + 0.9 * n3.x) * clamp(0.55 + 5.0 * (n1.w - n2.w) + 3.0 * (n3.x - n4.x), 0.05, 1.9); let vein = pow(sat(1.0 - abs(n1.z - 0.5) * 16.0), 3.0) * n3.w;
      let s = vec3f(0.20, 0.034, 0.015) * rock + vec3f(1.0, 0.25, 0.040) * (2.4 * exp(-p.e * 190.0) + 1.3 * vein + 0.7 * hot * smoothstep(0.06, 0.0, p.e) * (0.3 + n3.x));
      let cv = smoothstep(0.0, 0.006, p.e); c = mix(c, s, cv); body = mix(body, 1.0, cv);
    }
  }
  return vec4f(c, body);
}
