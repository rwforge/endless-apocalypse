// What is held inside the moon, drawn flat onto the moon's disc: black, with embers only along its bones. How much light it stops is in the last channel.
// Each of a pixel's four samples shows another moment inside half a frame.
struct V { @builtin(position) pos: vec4f, @location(0) p: vec3f, @location(1) k: f32, @location(2) @interpolate(flat) s: u32, @location(3) n: vec3f }
@vertex fn vs(@builtin(vertex_index) vi: u32, @builtin(instance_index) ii: u32) -> V { let g = drg[vi * 2u]; var o: V; o.pos = vec4f(g.xy * (1.0 + 0.08 * g.z) / 1.12, 0.5, 1.0); o.p = g.xyz; o.k = g.w; o.s = ii; o.n = drg[vi * 2u + 1u].xyz; return o; }
struct O { @location(0) c: vec4f, @builtin(sample_mask) m: u32 }
@fragment fn fs(v: V) -> O {
  let skin = v.k > 0.5 && v.k < 1.5; let face = normalize(cross(dpdx(v.p), dpdy(v.p)) + vec3f(0.0, 0.0, 1e-9)); var c = vec3f(0.0030, 0.0009, 0.0007); var a = 1.0;
  let n1 = textureSampleLevel(tNoise, sRep, select(v.p * 1.6 + 0.3, vec3f(v.n.x * 1.1, v.n.y * 0.42, 0.37), skin), 0.0);
  if (skin) { // stretched leather: a little of the fire comes through, more where it is thin; folds run along the fingers
    let vein = pow(sat(1.0 - abs(n1.z - 0.5) * 9.0), 3.0); a = clamp(0.97 - 0.26 * v.n.z * n1.x * n1.x + 0.05 * vein, 0.0, 0.985);
    c += vec3f(1.0, 0.085, 0.010) * (0.020 * pow(sat(1.0 - abs(face.z)), 2.0) + 0.012 * n1.w * v.n.z);
  } else { let r = pow(1.0 - sat(abs(normalize(v.n + 1e-6).z)), 2.6); c += vec3f(1.0, 0.13, 0.016) * r * select(0.16, 0.24, v.k > 1.5) * (0.2 + 1.5 * n1.w * n1.w); }
  var o: O; o.c = vec4f(c * a, a); o.m = 1u << v.s; return o;
}
