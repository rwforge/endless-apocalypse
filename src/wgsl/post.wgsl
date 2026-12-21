// Film: soft bloom, a curve that lets fire roll from orange through yellow to white, tinted blacks, dither.
fn srgb(c: vec3f) -> vec3f { return select(1.055 * pow(max(c, vec3f(0.0)), vec3f(1.0 / 2.4)) - 0.055, c * 12.92, c < vec3f(0.0031308)); }
@fragment fn fs(v: F) -> @location(0) vec4f {
  let px = vec2i(v.pos.xy);
  var c = textureLoad(tHdr, px, 0).rgb;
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
