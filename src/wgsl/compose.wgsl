@fragment fn fs(v: F) -> @location(0) vec4f {
  let px = vec2i(v.pos.xy); let c = textureLoad(tCl, px, 0); let g = textureLoad(tLandC, px, 0); let gd = textureLoad(tDist, px, 0).x;
  if (g.a >= 0.999 && c.a >= 0.999) { return vec4f(g.rgb + c.rgb, 1.0); }
  var sk = vec3f(0.0);
  if (g.a < 0.999) { let h = textureSampleLevel(tHaze, sCl, vec3f(v.uv, 1.0), 0.0); sk = sky(rayDir(v.uv)) * h.a + h.rgb; }
  // cloud and dust in front of the land cover it; what is behind a ridge shows only where the ridge leaves the pixel free
  let cd = textureSampleLevel(tCDist, sCl, v.uv, 0.0).x; let front = select(1.0, 1.0 - smoothstep(0.90, 1.0, cd / max(gd, 0.1)), gd > 0.0 && g.a > 0.001);
  let a = c.rgb + c.a * (g.rgb + (1.0 - g.a) * sk); let b = g.rgb + (1.0 - g.a) * (c.rgb + c.a * sk);
  return vec4f(select(mix(b, a, front), a, g.a <= 0.001), 1.0);
}
