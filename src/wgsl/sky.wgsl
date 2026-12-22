// Behind and above the overcast: thin cold air, the moon, the rings the strikes come from.
fn vor(p: vec3f) -> vec3f { // distance to the nearest edge between plates, plate id, distance to its middle
  let c = floor(p); let f = p - c; var d1 = 9.0; var d2 = 9.0; var id = 0.0;
  for (var z = -1.0; z <= 1.0; z += 1.0) { for (var y = -1.0; y <= 1.0; y += 1.0) { for (var x = -1.0; x <= 1.0; x += 1.0) {
    let o = vec3f(x, y, z); let q = c + o; let h = vec3f(hash21(q.xy + q.z * 17.0), hash21(q.yz + q.x * 31.0 + 7.0), hash21(q.zx + q.y * 13.0 + 3.0)); let d = distance(o + h * 0.9, f);
    if (d < d1) { d2 = d1; d1 = d; id = h.x; } else if (d < d2) { d2 = d; }
  } } }
  return vec3f(d2 - d1, id, d1);
}
struct Crust { o: vec3f, b: vec4f, d: vec4f }
fn crust(k: vec2f) -> Crust { // the shell's surface at a place on the disc; a shard keeps it when it breaks out
  let m = min(length(k), 0.999); let crack = u.mstat.x;
  let z = sqrt(max(1.0 - m * m, 0.0)); let n = vec3f(k, sqrt(max(1.0 - 0.86 * m * m, 0.0))); // flattened a little towards the rim, or the pattern is squeezed into streaks there
  let s = n * 0.17 + vec3f(0.31, 0.17, 0.5);
  let a = textureSampleLevel(tNoise, sRep, s, 0.0); let b = textureSampleLevel(tNoise, sRep, s * 3.1 + a.zwz * 0.05, 0.0); let d = textureSampleLevel(tNoise, sRep, s * 8.7, 0.0);
  // stone that smoulders: broad dark seas in deep red, rough only where the cracks open it; golden points gather in drifts, as in the film at 2:31
  let b2 = textureSampleLevel(tNoise, sRep, (s + vec3f(0.0040, -0.0052, 0.0)) * 3.1 + a.zwz * 0.05, 0.0); let d2 = textureSampleLevel(tNoise, sRep, s * 8.7 + vec3f(0.022, -0.028, 0.0), 0.0);
  let open_ = smoothstep(0.05, 0.50, crack); let relief = mix(1.0, clamp(0.55 + 3.2 * (b.w - b2.w) + 2.2 * (d.x - d2.x), 0.05, 1.9), mix(0.28, 1.0, open_)); let seas = smoothstep(0.34, 0.66, a.w * 0.7 + b.w * 0.3);
  let rock = mix(0.16, 1.0, seas) * (0.50 + mix(0.35, 0.9, open_) * b.x) * relief;
  let pulse = 0.72 + 0.28 * sin(u.tim.w * 0.6 + a.z * 11.0);
  let em = textureSampleLevel(tNoise, sRep, s * 21.0 + d.zwz * 0.10, 0.0); let em2 = textureSampleLevel(tNoise, sRep, s * 29.0 + 0.37, 0.0); let drift = smoothstep(0.42, 0.72, a.z * 0.55 + b.z * 0.45);
  let ember = (pow(smoothstep(0.70, 0.98, em.x), 2.2) * 0.8 + pow(smoothstep(0.60, 0.95, em2.w), 2.5) * smoothstep(0.52, 0.75, em.z)) * drift * drift * pulse;
  // the shell breaks into plates that shrink over the fire inside; where it is weakest they are gone first
  let w1 = vor(n * 3.4 + (b.xyz - 0.5) * 0.55 + (d.xyz - 0.5) * 0.22); let w2 = vor(n * 9.0 + 5.0 + (d.xyz - 0.5) * 0.6);
  let weak = sat(crack * 1.55 - 0.55 * w1.y); let wide = weak * (0.05 + 0.25 * weak * smoothstep(0.32, 0.72, a.w));
  let edge = w1.x + (d.x - 0.5) * 0.10; let gap = smoothstep(wide, wide * 0.6 - 0.004, edge) * step(0.01, weak); let chip = smoothstep(0.05 * weak + 0.015, 0.0, w2.x) * smoothstep(0.35, 0.9, weak);
  let vein = smoothstep(0.055, 0.0, w1.x + (d.x - 0.5) * 0.05) * smoothstep(0.46, 0.70, a.w * 0.5 + b.z * 0.5) * pulse * (1.0 - open_); // the first hairlines, along the plates that will part
  let fire = max(gap, chip * 0.6); let tone = 0.45 + 0.8 * w1.y; let warm_ = smoothstep(wide + 0.16, wide, edge) * weak;
  let limb = pow(1.0 - z, 6.0) * (0.55 + 0.9 * sat(dot(k / max(m, 1e-3), normalize(vec2f(0.55, -0.80))) * 0.8 + 0.35));
  let seethe = 0.16 + 1.25 * d.x * d.x * (0.3 + b.x); // the fire inside is not even
  var o = mix(vec3f(0.66, 0.062, 0.020), vec3f(0.62, 0.090, 0.030), open_) * rock * mix(1.0, 1.7 * tone, crack) + vec3f(1.0, 0.105, 0.026) * 0.065 * (1.0 - open_) * (0.6 + 0.8 * a.x) + vec3f(1.0, 0.30, 0.08) * (vein * 1.3 + ember * mix(1.25, 0.35, open_) + limb * mix(9.0, 5.0, crack)) + vec3f(1.0, 0.16, 0.03) * warm_ * 0.9;
  o = mix(o, vec3f(1.0, 0.24 + 0.12 * d.x, 0.038 + 0.04 * d.x) * (0.9 + 4.2 * crack) * seethe, fire);
  return Crust(o, b, d);
}
fn moonDisc(rd: vec3f) -> vec4f { // rgb, coverage
  let r = u.moon.w; let c = dot(rd, u.moon.xyz);
  if (c < cos(r * 1.05) || u.moonC.w <= 0.0) { return vec4f(0.0); }
  let e1 = normalize(cross(vec3f(0.0, 1.0, 0.0), u.moon.xyz)); let e2 = cross(u.moon.xyz, e1);
  let k = vec2f(dot(rd, e1), dot(rd, e2)) / sin(r); let m = length(k);
  let cov = 1.0 - smoothstep(0.992, 1.004, m); if (cov <= 0.0) { return vec4f(0.0); }
  let cr = crust(k); var o = cr.o; let b = cr.b; let d = cr.d;
  let lamp = u.mstat.y; o *= 1.0 + 0.22 * lamp; // the cracks flare as it strains; the shell itself is stone, and nothing shows through it
  // the seal: a plate's outline burns through before it goes; then one looks inside
  let kr = rough(k); let p = plate(kr); var gap_ = 0.0;
  if (p.i < LOOSE) {
    let A = u.shA[p.i]; let B = u.shB[p.i]; o += vec3f(1.0, 0.30, 0.055) * 4.5 * smoothstep(0.002 + 0.008 * A.w, 0.0, p.e) * A.w * A.w * (1.0 - B.x);
    if (B.x > 0.5) {
      let shut = max(shutTo(p.i), 0.0); let open = openAt(p); let in_ = max(p.hole - shut, 0.0); let t_ = u.tim.w;
      // fire behind it, in slow smoke; the dragon stands black before it
      let m1 = textureSampleLevel(tNoise, sRep, vec3f(k * 0.42, 0.13 + t_ * 0.0021), 0.0); let m2 = textureSampleLevel(tNoise, sRep, vec3f(k * 1.35 + vec2f(0.0, -t_ * 0.0060), 0.7), 0.0);
      let m3 = textureSampleLevel(tNoise, sRep, vec3f(k * vec2f(3.6, 2.4) + (m2.zw - 0.5) * 0.35 + vec2f(0.0, -t_ * 0.0180), 0.21), 0.0);
      let ep0 = vec2f(k.x, k.y - t_ * 0.022) * 26.0; let ec = floor(ep0); let eh = hash21(ec + 3.0); let ep = fract(ep0) - 0.5 - 0.6 * (vec2f(hash21(ec + 11.0), hash21(ec + 29.0)) - 0.5);
      let smoke = pow(smoothstep(0.22, 0.80, m1.x * 0.45 + m2.w * 0.55), 1.6) * (0.25 + 1.7 * m3.x * m3.x);
      var ins = mix(vec3f(1.0, 0.070, 0.007), vec3f(1.0, 0.135, 0.015), sat(lamp * 0.8)) * (0.10 + 0.95 * smoke) * exp(-dot(k, k) * 0.35) * (0.30 + 4.2 * lamp * lamp) + vec3f(1.0, 0.24, 0.035) * step(0.80, eh) * exp(-dot(ep, ep) * 130.0) * 0.9;
      let fresh = select(0.16 * A.w, 1.7 * exp(-B.z * 5.5) + 0.5 * exp(-B.z * 1.8), B.z > 0.0); ins += vec3f(1.0, 0.09 + 0.30 * min(fresh, 1.3), 0.008 + 0.10 * min(fresh, 1.3)) * 9.0 * fresh * fresh * (0.35 + m3.x); // the burst through a new hole
      let h = held(k, 0.009 + 0.008 * m1.z, 12); let lost = 0.02 + 0.12 * smoothstep(0.45, 0.80, m1.x); ins = ins * (1.0 - h.a * (1.0 - lost)) + h.rgb * (1.0 - lost) * (1.0 + 1.5 * lamp);
      // the shell is thick: its broken side shows on the upper left, lit by what is inside; the edge is hot
      let wall = 1.0 - openAt(plate(rough(k + vec2f(-0.020, 0.026)))); ins = mix(ins, vec3f(0.10, 0.018, 0.009) * (0.25 + 1.1 * d.x) * (0.35 + 2.0 * lamp) + vec3f(1.0, 0.22, 0.034) * 0.35 * exp(-in_ * 90.0), wall * 0.92); ins += vec3f(1.0, 0.24, 0.036) * 1.5 * exp(-in_ * 260.0);
      // a thin haze hangs in the opening and creeps out over its rim
      let mist = smoothstep(0.38, 0.72, m2.z * 0.45 + m3.w * 0.55); ins = mix(ins, vec3f(1.0, 0.165, 0.045) * (0.030 + 0.20 * lamp * lamp) * (0.6 + 0.8 * m2.x), (0.08 + 0.46 * mist) * (1.0 - 0.45 * min(lamp, 1.0)) * smoothstep(0.0, 0.03, in_));
      // mending: a web of molten gold knits in from the rim, and the crust closes behind it
      let gold = vec3f(1.0, 0.24, 0.032); let begun = smoothstep(0.0, 0.04, B.y);
      if (begun > 0.0) { let w1 = vor(vec3f(kr * 12.0 + (b.zw - 0.5) * 1.2, 0.5)).x; let w2 = vor(vec3f(kr * 25.0, 3.5)).x; let grown = B.y * 0.23; let there = smoothstep(grown + 0.004, grown - 0.022, p.hole + (d.x - 0.5) * 0.03) * begun;
        let knit = max(smoothstep(0.11, 0.015, w1), 0.55 * smoothstep(0.13, 0.02, w2)) * there; ins = ins * (1.0 - 0.6 * there) + gold * 3.4 * knit; let live = B.w * (0.18 + 0.82 * smoothstep(0.40, 0.62, m2.z * 0.6 + m3.w * 0.4)); o += gold * live * (0.7 * smoothstep(0.012, 0.0, abs(p.hole)) + 1.5 * knit); } // healed, only some threads still glow, and wander
      gap_ = open; o = mix(o, ins, open);
    }
  }
  if (p.hole < 0.0 && p.hole > -0.14 && u.drag.y > 0.0) { let sm = textureSampleLevel(tNoise, sRep, vec3f(k * vec2f(2.2, 1.5) + vec2f(0.0, -u.tim.w * 0.012), 0.55), 0.0); let w = exp(p.hole * 26.0) * smoothstep(0.30, 0.75, sm.x) * u.drag.y; o = mix(o, vec3f(1.0, 0.20, 0.050) * (0.40 + 0.3 * lamp), 0.42 * w); }
  return vec4f(o * u.moonC.w, cov * (1.0 + gap_));
}
fn sky(rd: vec3f) -> vec4f { // rgb, and how much of it is the moon or its shards, which stand nearer than the sky
  let el = rd.y; var c = u.skyC.rgb * (0.40 + 0.60 * smoothstep(-0.12, 0.35, el));
  let hc = textureSampleLevel(tNoise, sRep, vec3f(rd.x * 1.3, rd.y * 5.0, u.n2.y + 0.3) + 0.1, 0.0); c *= 0.35 + 1.3 * smoothstep(0.30, 0.75, hc.z * 0.6 + hc.w * 0.4); // high thin cloud
  var m = moonDisc(rd);
  // low down it shines through ever more air: it reddens, dims and dissolves before the far plain takes it
  let dip = sqrt(2.0 * u.cam.y / R0); let sink = smoothstep(-dip + 0.004, -dip + 0.085, rd.y); m = vec4f(m.rgb * mix(vec3f(0.50, 0.24, 0.16), vec3f(1.0), sink), m.a); let dense = 1.0 - smoothstep(-dip + 0.012, -dip + 0.066, rd.y);
  c = mix(c, m.rgb, min(m.a, 1.0) * (1.0 - 0.92 * dense)); var body = m.a * (1.0 - 0.92 * dense); // what has dissolved takes the haze of the far sky, not the thin air before the moon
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
  // the plates that snapped: light bursts out where they were, splinters fly, and they turn over and over on their way out and down
  let ks = onDisc(rd); if (dot(rd, u.moon.xyz) > 0.5 && dot(ks, ks) < 9.0) {
    for (var j = 0; j < LOOSE; j++) {
      let B = u.shB[j]; if (B.x < 0.5 || B.z > 11.0) { continue; } let A = u.shA[j]; let C = u.shC[j]; let hw = HALF[j]; let v0 = ks - SEALS[j];
      if (B.z < 1.6) { let dir = normalize(SEALS[j] + 1e-4); let al = dot(v0, dir); if (al > -0.12 && al < 1.5) { let ac = v0.x * dir.y - v0.y * dir.x; let wd = 0.6 * hw + 0.20 * max(al, 0.0); let st = textureSampleLevel(tNoise, sRep, vec3f(ac / (0.16 + max(al, 0.0)) * 0.9, f32(j) * 0.31, B.z * 0.10), 0.0); let hotter = exp(-B.z * 3.5); c += vec3f(1.0, 0.09 + 0.20 * hotter, 0.010 + 0.045 * hotter) * smoothstep(-0.12, 0.14, al) * exp(-ac * ac / (wd * wd)) * exp(-max(al, 0.0) * 2.2) * smoothstep(0.35, 0.75, st.x) * (0.5 * A.w * A.w * step(B.z, 0.0) + 3.0 * exp(-B.z * 4.6) * step(1e-4, B.z)); }
        if (B.z > 0.0) { c += vec3f(1.0, 0.09 + 0.26 * exp(-B.z * 5.0), 0.010 + 0.070 * exp(-B.z * 5.0)) * 2.6 * exp(-B.z * 6.0) * exp(-dot(v0, v0) * 26.0); } }
      if (B.z > 0.0 && B.z < 3.2) { for (var m = 0; m < 8; m++) { // splinters, stretched by their speed while they are fast
        let h = fract(vec3f(f32(j) * 0.731 + f32(m) * 0.377, f32(j) * 0.419 + f32(m) * 0.613, f32(j) * 0.157 + f32(m) * 0.829)); let to = normalize(SEALS[j] + (h.xy - 0.45) * 1.5 + 1e-4); let r = hw * (0.07 + 0.17 * h.z * h.z) * smoothstep(3.2, 2.0, B.z); let go_ = (1.2 + 4.0 * h.x) * exp(-B.z / 0.6);
        let q0 = v0 - to * ((1.2 + 4.0 * h.x) * 0.6 * (1.0 - exp(-B.z / 0.6)) + 0.10 * B.z) + vec2f(0.0, 0.075 * B.z * B.z); let sm = go_ * 0.021; let al2 = clamp(dot(q0, to), -sm, sm); let q = q0 - to * al2; if (dot(q, q) > r * r * 9.0) { continue; } let an = B.z * (3.0 + 6.0 * h.y) + h.z * 6.0; let g = vec2f(q.x * cos(an) + q.y * sin(an), q.y * cos(an) - q.x * sin(an));
        let e = r * (1.0 - 0.80 * abs(al2) / max(sm, 1e-4) * smoothstep(0.004, 0.02, sm)) - max(abs(g.x) * 0.9 + abs(g.y) * 0.45, abs(g.y) * 1.5 - g.x * 0.3); if (e > 0.0) { let cv = smoothstep(0.0, 0.003, e); c = mix(c, vec3f(0.030, 0.007, 0.004) + vec3f(1.0, 0.27, 0.045) * (4.5 * exp(-B.z * 2.2) + 0.7 * exp(-e * 400.0)), cv); body = mix(body, 1.0, cv); } } }
      let v = ks - A.xy; let sp = length(C.xy); let falls = smoothstep(2.2, 5.0, B.z);
      if (B.z > 0.0) { let to = C.xy / max(sp, 1e-3); let al = -dot(v, to); let len = 0.10 + 0.42 * sp; if (al > 0.0 && al < len) { let l = al / len; let n = textureSampleLevel(tNoise, sRep, vec3f(ks * 3.2 + f32(j) * 0.37, B.z * 0.12), 0.0); let ac = v.x * to.y - v.y * to.x + (n.z - 0.5) * 0.12 * l; let wd = hw * (0.75 - 0.30 * l); c += vec3f(1.0, 0.22, 0.035) * exp(-ac * ac / (wd * wd)) * smoothstep(0.30, 0.72, n.x + 0.4 * (1.0 - l)) * pow(1.0 - l, 1.5) * (0.5 * exp(-B.z * 0.9) + 1.7 * falls * smoothstep(0.96, 1.10, length(ks))); } }
      if (!near(ks, j)) { continue; }
      let pc = piece(ks, j); let q = pc.q; let p = pc.face; let p2 = pc.back;
      let n3 = textureSampleLevel(tNoise, sRep, vec3f(q * 2.1, 0.2), 0.0);
      if (p2.i == j) { let cv = smoothstep(0.0, 0.004, p2.e); c = mix(c, vec3f(0.040, 0.008, 0.005) * (0.35 + n3.x) + vec3f(1.0, 0.20, 0.028) * 0.30 * n3.w * n3.w, cv); body = mix(body, 1.0, cv); }
      if (p.i != j) { continue; }
      let n1 = textureSampleLevel(tNoise, sRep, vec3f(q * 0.62, 0.5), 0.0); let n4 = textureSampleLevel(tNoise, sRep, vec3f(q * 2.1 + vec2f(0.03, -0.04), 0.2), 0.0);
      let rock = (0.25 + 0.9 * n3.x) * clamp(0.60 + 3.5 * (n3.x - n4.x), 0.05, 1.9); let vein = pow(sat(1.0 - abs(n1.z - 0.5) * 16.0), 3.0) * n3.w; let glint = pow(sat(1.0 - C.w), 2.0);
      var s = vec3f(0.085, 0.015, 0.008) * rock * (0.45 + 0.8 * C.w + 3.0 * glint) + vec3f(1.0, 0.24, 0.036) * (0.9 * exp(-p.e * 420.0) + 0.5 * vein + 0.6 * falls * exp(-p.e * 80.0));
      let cool = smoothstep(0.0, 0.9, B.z); if (cool < 1.0) { s = mix((crust(q).o + vec3f(1.0, 0.30, 0.055) * 4.5 * smoothstep(0.010, 0.0, p.e)) * u.moonC.w, s, cool); } // it leaves with the crust's own glow and cools on the way
      let cv = smoothstep(0.0, 0.004, p.e); c = mix(c, s, cv); body = mix(body, 1.0, cv);
    }
  }
  return vec4f(c, body);
}
