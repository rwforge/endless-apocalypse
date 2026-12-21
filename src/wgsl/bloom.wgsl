@fragment fn down(v: F) -> @location(0) vec4f {
  let o = 1.0 / vec2f(textureDimensions(tIn)); var c = vec3f(0.0);
  c += textureSampleLevel(tIn, sCl, v.uv + o * vec2f(-1.0, -1.0), 0.0).rgb; c += textureSampleLevel(tIn, sCl, v.uv + o * vec2f(1.0, -1.0), 0.0).rgb;
  c += textureSampleLevel(tIn, sCl, v.uv + o * vec2f(-1.0, 1.0), 0.0).rgb; c += textureSampleLevel(tIn, sCl, v.uv + o * vec2f(1.0, 1.0), 0.0).rgb;
  return vec4f(min(c * 0.25, vec3f(60.0)), 1.0);
}
@fragment fn up(v: F) -> @location(0) vec4f {
  let o = 1.0 / vec2f(textureDimensions(tIn)); var c = textureSampleLevel(tIn, sCl, v.uv, 0.0).rgb * 4.0;
  c += (textureSampleLevel(tIn, sCl, v.uv + o * vec2f(1.0, 0.0), 0.0).rgb + textureSampleLevel(tIn, sCl, v.uv - o * vec2f(1.0, 0.0), 0.0).rgb
      + textureSampleLevel(tIn, sCl, v.uv + o * vec2f(0.0, 1.0), 0.0).rgb + textureSampleLevel(tIn, sCl, v.uv - o * vec2f(0.0, 1.0), 0.0).rgb) * 2.0;
  c += textureSampleLevel(tIn, sCl, v.uv + o, 0.0).rgb + textureSampleLevel(tIn, sCl, v.uv - o, 0.0).rgb
     + textureSampleLevel(tIn, sCl, v.uv + o * vec2f(1.0, -1.0), 0.0).rgb + textureSampleLevel(tIn, sCl, v.uv + o * vec2f(-1.0, 1.0), 0.0).rgb;
  return vec4f(c / 16.0, 0.72);
}
