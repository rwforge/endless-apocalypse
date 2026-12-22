// Puts the sleeper behind the holes in the moon's shell, and behind the cloud and land before that. It is seen through murk: softened, and half lost in it.
struct V { @builtin(position) pos: vec4f, @location(0) q: vec2f }
@vertex fn vs(@builtin(vertex_index) vi: u32) -> V { let c = vec2f(f32(vi & 1u), f32(vi >> 1u)) * 2.0 - 1.0; let a = u.drag.xy + c * u.drag.z; var o: V; o.pos = vec4f(a.x * u.cU.w / u.cR.w, a.y, 0.5, 1.0); o.q = vec2f(c.x * 0.5 + 0.5, 0.5 - c.y * 0.5); return o; }
@fragment fn fs(v: V) -> @location(0) vec4f {
  if (textureLoad(tDist, vec2i(v.pos.xy), 0).x > 0.0) { discard; }
  let uv = v.pos.xy * u.res.zw; let k = onDisc(rayDir(uv)); if (dot(k, k) > 0.96) { discard; }
  var open = openAt(plate(rough(k))) * mix(0.12, 1.0, openAt(plate(rough(k + vec2f(-0.017, 0.022))))); if (open <= 0.004) { discard; }
  let kn = rough(k) - k; // shards and crumbs fall past in front of it
  for (var j = 0; j < LOOSE; j++) { let B = u.shB[j]; let d = k - u.shA[j].xy; if (B.x > 0.5 && B.z < 12.0 && dot(d, d) < HALF[j] * HALF[j] * 1.6) { discard; } }
  let p = plate(rough(k)); if (p.i < LOOSE) { open *= 1.0 - 0.8 * smoothstep(0.30, 0.9, u.shB[p.i].y); }
  let n = textureSampleLevel(tNoise, sRep, vec3f(k * 0.42, 0.13 + u.tim.w * 0.0021), 0.0); let far = 0.0022 + 0.0034 * n.z; var s = textureSampleLevel(tDrag, sCl, v.q, 0.0) * 1.5; var w = 1.5;
  for (var i = 0; i < 14; i++) { let a = f32(i) * 2.39996; let r = sqrt((f32(i) + 0.5) / 14.0); s += textureSampleLevel(tDrag, sCl, v.q + vec2f(cos(a), sin(a)) * r * far, 0.0); w += 1.0; }
  s /= w; let lost = 0.05 + 0.34 * smoothstep(0.40, 0.80, n.x);
  return vec4f(s.rgb * (1.0 - 0.45 * lost), s.a * (1.0 - lost)) * open * textureSampleLevel(tCl, sCl, uv, 0.0).a;
}
