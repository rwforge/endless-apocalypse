// Puts the dragon into the picture, behind the cloud and land that stand before it.
struct V { @builtin(position) pos: vec4f, @location(0) q: vec2f }
@vertex fn vs(@builtin(vertex_index) vi: u32) -> V { let c = vec2f(f32(vi & 1u), f32(vi >> 1u)) * 2.0 - 1.0; let a = u.drag.xy + c * u.drag.z; var o: V; o.pos = vec4f(a.x * u.cU.w / u.cR.w, a.y, 0.5, 1.0); o.q = vec2f(c.x * 0.5 + 0.5, 0.5 - c.y * 0.5); return o; }
@fragment fn fs(v: V) -> @location(0) vec4f {
  let s = textureSampleLevel(tDrag, sCl, v.q, 0.0); if (s.a <= 0.0) { discard; }
  let gd = textureLoad(tDist, vec2i(v.pos.xy), 0).x; if (gd > 0.0 && gd < u.drag.w) { discard; }
  let uv = v.pos.xy * u.res.zw; let c = textureSampleLevel(tCl, sCl, uv, 0.0).a; let d = textureSampleLevel(tCDist, sCl, uv, 0.0).x;
  return s * u.flareB.y * mix(1.0, c, smoothstep(0.86, 1.06, u.drag.w / d));
}
