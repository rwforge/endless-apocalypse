// Air: lit by the light volume, summed along each view ray. rgb light picked up so far, a what still gets through.
@compute @workgroup_size(8, 8)
fn main(@builtin(global_invocation_id) id: vec3u) {
  let dim = vec3u(textureDimensions(tA0));
  if (any(id.xy >= dim.xy)) { return; }
  let uv = (vec2f(id.xy) + 0.5) / vec2f(dim.xy);
  let rd = rayDir(uv);
  var L = vec3f(0.0); var T = vec3f(1.0); var t0 = 0.0;
  for (var k = 0u; k < dim.z && k < 256u; k++) {
    let t = VT0 * pow(VT1 / VT0, (f32(k) + 0.5) / f32(dim.z));
    let p = camPos() + rd * t;
    let alt = altitude(p);
    let dt = t - t0; t0 = t;
    let c = vec3u(id.xy, k);
    let a0 = textureLoad(tA0, c, 0); let a1 = textureLoad(tA1, c, 0);
    let b0 = textureLoad(tB0, c, 0); let b1 = textureLoad(tB1, c, 0);
    var dens = u.haz.x * exp(-max(alt, 0.0) / u.haz.y) + u.haz.w * exp(-max(alt, 0.0) / 14.0);
    dens += 0.012 * smoothstep(75.0, 135.0, t) * exp(-max(alt, 0.0) / 7.0);
    // torn veils between the decks: too thin and soft for the cloud march, so they live in the air
    if (alt > 2.5 && alt < 17.0 && t < 170.0) {
      let q = vec3f(p.x, alt * 1.7, p.z);
      let a = textureSampleLevel(tNoise, sRep, q * u.n2.x * 0.5 + vec3f(0.0, 0.13, u.veil.y), 0.0);
      let b = textureSampleLevel(tNoise, sRep, (q + (a.wzw - 0.5) * 5.0) * u.n2.x * 2.0 + vec3f(0.3, 0.0, u.n2.y * 2.0), 0.0);
      let v = smoothstep(0.50, 0.78, a.z * 0.62 + b.w * 0.45);
      dens += u.veil.x * v * v * smoothstep(2.5, 4.5, alt) * (1.0 - smoothstep(12.0, 17.0, alt)) * smoothstep(3.0, 9.0, t) * (1.0 - smoothstep(110.0, 170.0, t));
    }
    let pa = mix(0.8, 0.55 * hg(dot(rd, a1.xyz), 0.72) + 0.45, sat(a0.w));
    let pb = mix(0.8, 0.55 * hg(dot(rd, b1.xyz), 0.60) + 0.45, sat(b0.w));
    let S = a0.rgb * (0.5 + 0.5 * a0.w) * pa * 0.10 + b0.rgb * (0.6 + b0.w) * pb * mix(0.15, 0.62, smoothstep(45.0, 115.0, t)) + u.hazC.rgb;
    let e = dens * dt * vec3f(0.92, 1.0, 1.16);
    let a = 1.0 - exp(-e);
    L += T * a * S * step(0.0, alt + 0.6); T *= 1.0 - a;
    textureStore(oHaze, c, vec4f(L, dot(T, vec3f(0.3333))));
  }
}
