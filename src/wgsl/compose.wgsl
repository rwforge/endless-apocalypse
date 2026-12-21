@fragment fn fs(v: F) -> @location(0) vec4f {
  let px = vec2i(v.pos.xy);
  let c = textureLoad(tCl, px, 0); let d = textureLoad(tDist, px, 0).x;
  var bg = vec3f(0.0);
  if (d > 0.0) { let h = textureSampleLevel(tHaze, sCl, vec3f(v.uv, volW(d)), 0.0); bg = textureLoad(tGround, px, 0).rgb * h.a + h.rgb; }
  else { let h = textureSampleLevel(tHaze, sCl, vec3f(v.uv, 1.0), 0.0); bg = sky(rayDir(v.uv)) * h.a + h.rgb; }
  return vec4f(c.rgb + c.a * bg, 1.0);
}
