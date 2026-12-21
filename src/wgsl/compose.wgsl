@fragment fn fs(v: F) -> @location(0) vec4f {
  let px = vec2i(v.pos.xy); let c = textureLoad(tCl, px, 0); let g = textureLoad(tLandC, px, 0);
  var bg = g.rgb;
  if (g.a < 0.999) { let h = textureSampleLevel(tHaze, sCl, vec3f(v.uv, 1.0), 0.0); bg += (sky(rayDir(v.uv)) * h.a + h.rgb) * (1.0 - g.a); }
  return vec4f(c.rgb + c.a * bg, 1.0);
}
