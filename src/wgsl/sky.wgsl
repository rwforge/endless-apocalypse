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
  // the shell breaks into plates; the gaps widen and show the fire inside
  let w1 = vor(n * 3.1 + (b.xyz - 0.5) * 1.1 + (a.xyz - 0.5) * 1.6); let w2 = vor(n * 8.0 + 5.0 + (d.xyz - 0.5) * 0.9);
  let go = smoothstep(0.0, 1.0, crack * 1.7 - w1.y * 0.7);
  let gap = go * (smoothstep(0.03 + 0.17 * crack * (0.4 + a.w), 0.0, w1.x) + 0.45 * smoothstep(0.02 + 0.09 * crack, 0.0, w2.x) * smoothstep(0.35, 0.9, crack) * smoothstep(0.42, 0.62, a.z));
  let lostPlate = smoothstep(0.72, 1.0, crack) * step(w1.y, 0.16);
  let fire = sat(gap + lostPlate * (0.55 + 0.45 * d.x));
  let limb = pow(1.0 - z, 3.2) * (0.35 + 0.9 * sat(dot(k / max(m, 1e-3), normalize(vec2f(0.55, -0.80))) * 0.8 + 0.35));
  var o = vec3f(1.0, 0.135, 0.060) * crust * (0.50 + 0.55 * crack) + vec3f(1.0, 0.36, 0.10) * (vein * 1.7 + ember * 1.5 + limb * 7.0) + mix(vec3f(1.0, 0.26, 0.05), vec3f(1.0, 0.50, 0.17), fire) * fire * (4.6 + 3.2 * crack) * (0.55 + 0.9 * d.x);
  // discharges: the one cold accent, a few jagged veins round a spot low on the disc
  let q = k - vec2f(-0.12, -0.40); let jr = length(q); let tick = floor(u.tim.w * 7.0);
  let bv = vor(vec3f(q * 7.0, 3.0) + (b.xyz - 0.5) * 1.4 + vec3f(0.0, 0.0, floor(tick * 0.25) * 1.7)); let alive = step(0.40, hash21(vec2f(floor(bv.y * 97.0), tick)));
  let bolt = smoothstep(0.075, 0.0, bv.x) * alive * exp(-jr * jr * 13.0);
  o += vec3f(0.26, 0.28, 1.0) * (bolt * 3.2 + exp(-jr * jr * 220.0) * 5.0 + exp(-jr * jr * 14.0) * 0.16) * u.mstat.y;
  return vec4f(o * u.moonC.w, cov);
}
// broken concentric rings joined by jagged cracks, like lightning frozen in a sheet
fn ringLight(x0: vec2f, seed: f32, on: f32) -> f32 {
  let wn = textureSampleLevel(tNoise, sRep, vec3f(x0 * 0.42, seed), 0.0); let wm = textureSampleLevel(tNoise, sRep, vec3f(x0 * 1.7, seed + 0.4), 0.0); let x = x0 + (wn.zw - 0.5) * 0.34 + (wm.zw - 0.5) * 0.075; let patchy = smoothstep(0.34, 0.62, wn.x * 0.5 + wm.w * 0.5);
  let r = length(x); let an = atan2(x.y, x.x) / 6.2831853 + 0.5; var g = 0.0;
  for (var i = 0; i < 5; i++) {
    let f = f32(i); let R = 0.16 + 0.19 * f + 0.03 * sin(f * 5.0 + seed); let ns = 14.0 + 12.0 * f; let st = floor(an * ns); let h = hash21(vec2f(st, f * 7.0 + seed)); let h2 = hash21(vec2f(st, f * 7.0 + seed + 50.0));
    let d = abs(r - R - (floor(h2 * 3.0) - 1.0) * 0.022 * step(1.0, f)); let live = step(h, 0.30 + 0.45 * on);
    g += live * (0.0022 / (d + 0.0030) + 0.10 * exp(-d * 26.0)) * (0.35 + 1.1 * h2) * smoothstep(on * 1.3, on * 1.3 - 0.25, R);
    let na = 6.0 + 5.0 * f; let sr = floor(r * 34.0); let ha = hash21(vec2f(sr, f * 3.0 + seed + 9.0)); let fa = an * na + (ha - 0.5) * 0.22; let ha2 = hash21(vec2f(floor(fa), f + seed + 21.0));
    let da = abs(fract(fa) - 0.5) / na * 6.2831853 * r; g += step(ha2, 0.55 * on) * (0.0018 / (da + 0.0030)) * smoothstep(0.012, 0.0, abs(r - R - 0.095) - 0.085) * 0.8;
  }
  return (g * (0.15 + 1.5 * patchy) + 0.55 * exp(-abs(r - 0.35) * 3.5) * on) * smoothstep(1.05, 0.70, r);
}
fn sky(rd: vec3f) -> vec3f {
  let el = rd.y; var c = u.skyC.rgb * (0.40 + 0.60 * smoothstep(-0.12, 0.35, el));
  let hc = textureSampleLevel(tNoise, sRep, vec3f(rd.x * 1.3, rd.y * 5.0, u.n2.y + 0.3) + 0.1, 0.0); c *= 0.35 + 1.3 * smoothstep(0.30, 0.75, hc.z * 0.6 + hc.w * 0.4); // high thin cloud
  let m = moonDisc(rd); c = mix(c, m.rgb, m.a);
  let g = acos(clamp(dot(rd, u.moon.xyz), -1.0, 1.0)) - u.moon.w;
  c += u.moonC.rgb * (0.40 * exp(-max(g, 0.0) * 22.0) + 0.16 * exp(-max(g, 0.0) * 5.0)) * (1.0 - m.a);
  for (var i = 0; i < 3; i++) {
    let q = u.ring[i]; if (q.w <= 0.0) { continue; }
    let t = toShell(camPos(), rd, 35.0); let p = camPos() + rd * t; let x = (p.xz - q.xy) / q.z; if (dot(x, x) > 1.2) { continue; }
    let fl = 0.70 + 0.30 * sin(u.tim.w * 23.0 + q.x) * sin(u.tim.w * 37.0);
    c += mix(vec3f(0.30, 0.30, 1.0), vec3f(0.62, 0.78, 1.0), sat(ringLight(x, u.ringB[i].x, q.w) * 0.12)) * ringLight(x, u.ringB[i].x, q.w) * q.w * fl * 2.4;
  }
  return c;
}
