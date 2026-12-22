// Film: soft bloom, a curve that lets fire roll from orange through yellow to white, tinted blacks, dither.
fn srgb(c: vec3f) -> vec3f { return select(1.055 * pow(max(c, vec3f(0.0)), vec3f(1.0 / 2.4)) - 0.055, c * 12.92, c < vec3f(0.0031308)); }
@fragment fn fs(v: F) -> @location(0) vec4f {
  let px = vec2i(v.pos.xy);
  // hot air: over fire and glowing ground what lies behind trembles, a pixel or two, in waves that climb. Not in the sky: there is nothing hot in it
  let el = rayDir(v.uv).y; let low = smoothstep(0.075, -0.010, el); var c: vec3f; var off = vec2f(0.0);
  if (low > 0.0) {
    let g0 = textureSampleLevel(tBloom, sCl, v.uv + vec2f(0.0, 0.010), 0.0).rgb; let g1 = textureSampleLevel(tBloom, sCl, v.uv + vec2f(0.0, 0.032), 0.0).rgb;
    let heat = smoothstep(0.10, 1.10, max(g0.r - g0.b * 1.5, 0.75 * (g1.r - g1.b * 1.5))) * low;
    if (heat > 0.01) {
      let far = 1.0 + 1.6 * smoothstep(-0.16, -0.02, el); let q = vec2f(v.uv.x * u.cR.w / u.cU.w, v.uv.y) * far; // finer the further off
      let n1 = textureSampleLevel(tNoise, sRep, vec3f(q.x * 2.3, q.y * 1.3 + u.tim.w * 0.05, 0.31), 1.0); let n2 = textureSampleLevel(tNoise, sRep, vec3f(q.x * 5.0 + 0.4, q.y * 2.7 + u.tim.w * 0.125, 0.77), 1.6);
      off = ((n1.zw - 0.5) * 1.1 + (n2.zw - 0.5) * 0.9) * vec2f(1.0, 0.7) * heat * u.film.z;
    }
  }
  if (dot(off, off) > 1e-9) { c = textureSampleLevel(tHdr, sCl, v.uv + off * vec2f(u.cU.w / u.cR.w, 1.0), 0.0).rgb; } else { c = textureLoad(tHdr, px, 0).rgb; }
  let b = textureSampleLevel(tBloom, sCl, v.uv, 0.0).rgb;
  c = mix(c, b, u.film.y);
  c *= u.film.x;
  let q = (v.uv - 0.5) * vec2f(1.0, 0.8); c *= 1.0 - 0.55 * dot(q, q);
  // dim warm light stays red and only bright warm light turns orange and yellow, as in the film's frames
  let warm = smoothstep(0.15, 0.75, (c.r - c.b) / (c.r + c.b + 1e-4)); let k = clamp(c.r, 0.03, 1.0);
  c *= mix(vec3f(1.0), vec3f(1.06, pow(k, 0.24), pow(k, 0.18)), warm);
  c = 1.0 - exp(-c);
  let l = dot(c, LUM);
  c = mix(vec3f(l), c, 1.0 + 0.10 * (1.0 - l));
  c = max(c, vec3f(0.0)) * (1.0 - u.lift.rgb) + u.lift.rgb;
  let n = hash21(v.pos.xy + u.jit.z * 61.0) + hash21(v.pos.xy + 37.0 + u.jit.z * 83.0) - 1.0;
  return vec4f(srgb(c) + n / 255.0, 1.0);
}
