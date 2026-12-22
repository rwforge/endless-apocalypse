// Puts what is held inside the moon behind the gap in its shell, and behind the cloud and land before that.
struct V { @builtin(position) pos: vec4f, @location(0) q: vec2f }
@vertex fn vs(@builtin(vertex_index) vi: u32) -> V { let c = vec2f(f32(vi & 1u), f32(vi >> 1u)) * 2.0 - 1.0; let a = u.drag.xy + c * u.drag.z; var o: V; o.pos = vec4f(a.x * u.cU.w / u.cR.w, a.y, 0.5, 1.0); o.q = vec2f(c.x * 0.5 + 0.5, 0.5 - c.y * 0.5); return o; }
@fragment fn fs(v: V) -> @location(0) vec4f {
  let s = textureSampleLevel(tDrag, sCl, v.q, 0.0); if (s.a <= 0.0) { discard; }
  if (textureLoad(tDist, vec2i(v.pos.xy), 0).x > 0.0) { discard; }
  let uv = v.pos.xy * u.res.zw; let k = onDisc(rayDir(uv)); if (dot(k, k) > 0.9) { discard; }
  // the shell's own thickness hides it at the upper left, as in sky.wgsl; threads and crust close over it; shards fall past in front
  var open = openAt(plate(rough(k))) * mix(0.15, 1.0, openAt(plate(rough(k + vec2f(-0.026, 0.034))))); if (open <= 0.0) { discard; }
  for (var j = 0; j < 7; j++) { let B = u.shB[j]; let d = k - u.shA[j].xy; if (B.x > 0.5 && B.z < 6.0 && dot(d, d) < 0.085) { let cs = cos(u.shA[j].z); let sn = sin(u.shA[j].z); if (plate(rough(vec2f(d.x * cs + d.y * sn, -d.x * sn + d.y * cs) + SEALS[j])).i == j) { discard; } } }
  let p = plate(rough(k)); if (p.i < 7) { open *= 1.0 - 0.75 * smoothstep(0.35, 0.9, u.shB[p.i].y); }
  return s * open * textureSampleLevel(tCl, sCl, uv, 0.0).a;
}
