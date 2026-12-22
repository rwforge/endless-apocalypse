@fragment fn fs(v: F) -> @location(0) vec4f {
  let px = vec2i(v.pos.xy); let c = textureLoad(tCl, px, 0); let g = textureLoad(tLandC, px, 0); let gd = textureLoad(tDist, px, 0).x;
  if (g.a >= 0.999 && c.a >= 0.999) { return vec4f(g.rgb + c.rgb, 1.0); }
  var sk = vec3f(0.0);
  if (g.a < 0.999 && c.a > 0.003) { let s = sky(rayDir(v.uv)); /* not behind solid cloud */ let h = mix(textureSampleLevel(tHaze, sCl, vec3f(v.uv, 1.0), 0.0), textureSampleLevel(tHaze, sCl, vec3f(v.uv, volW(mix(MOON_AIR, GAP_AIR, sat(s.a - 1.0)))), 0.0), min(s.a, 1.0)); sk = s.rgb * h.a + h.rgb;
  }
  // The march stops at the land, so what it found lies in front of it. Only where a ridge meets the sky does the pixel hold what stands
  // behind the ridge (see resolve.wgsl): there cloud further off than the ridge shows only where the ridge leaves the pixel free.
  // cd must not be asked anywhere else: a ray that meets no dust returns the land's own distance.
  var front = 1.0;
  if (gd > 0.0 && g.a > 0.001) {
    var open_ = false; var ridge = gd; let lim = vec2i(u.res.xy) - 1;
    for (var y = -1; y <= 1; y++) { for (var x = -1; x <= 1; x++) { let d = textureLoad(tDist, clamp(px + vec2i(x, y), vec2i(0), lim), 0).x; if (d <= 0.0) { open_ = true; } else { ridge = max(ridge, d); } } }
    if (open_) { front = 1.0 - smoothstep(0.90, 1.0, textureSampleLevel(tCDist, sCl, v.uv, 0.0).x / ridge); }
  }
  let a = c.rgb + c.a * (g.rgb + (1.0 - g.a) * sk); let b = g.rgb + (1.0 - g.a) * (c.rgb + c.a * sk);
  return vec4f(select(mix(b, a, front), a, g.a <= 0.001), 1.0);
}
