// Second pass: water-cut gullies. Stripes that run downhill, each octave following the slopes the last one made, so valleys branch.
fn H(c: vec2i) -> f32 { return textureLoad(tIn, c & vec2i(2047), 0).x; }
fn stripes(q: vec2f, n: i32, side: vec2f, seed: i32) -> vec2f {
  let c = vec2i(floor(q)); let f = q - floor(q); var s = vec2f(0.0); var ws = 1e-4;
  for (var y = -1; y <= 2; y++) { for (var x = -1; x <= 2; x++) {
    let o = vec2i(x, y); let r = rnd(vec3i(c + o, 2), n, seed).xy - 0.5; let v = f - vec2f(o) - r * 0.9;
    let w = max(exp(-dot(v, v) * 2.0) - 0.011, 0.0); let ph = dot(v, side) * 6.2831853; s += vec2f(cos(ph), sin(ph)) * w; ws += w;
  } }
  s /= ws; return s / max(length(s), 0.35);
}
@compute @workgroup_size(8, 8)
fn main(@builtin(global_invocation_id) id: vec3u) {
  let c = vec2i(id.xy); let uv = (vec2f(id.xy) + 0.5) / 2048.0; let base = textureLoad(tIn, c, 0);
  let e = 5; let k = 2048.0 / 96.0 / f32(2 * e);
  var g = vec2f(H(c + vec2i(e, 0)) - H(c - vec2i(e, 0)), H(c + vec2i(0, e)) - H(c - vec2i(0, e))) * k; // km per km
  var h = base.x; var cut = 0.0; var amp = 0.36; var n = 40; var valley = 0.0;
  for (var i = 0; i < 5; i++) {
    let sl = length(g); let dir = g / max(sl, 1e-4); let side = vec2f(-dir.y, dir.x);
    let st = stripes(uv * f32(n), n, side, 401 + i * 7);
    let on = smoothstep(0.03, 0.42, sl);                       // flats stay flat
    let top = 1.0 - 0.75 * smoothstep(2.4, 4.2, base.x);        // crests keep their edge
    let d = amp * on * top; cut += d * (st.x - 0.55);
    g += -st.y * side * d * 6.2831853 * f32(n) / 96.0 * 0.55;
    valley = mix(valley, sat(-st.x), on * 0.55);
    amp *= 0.50; n *= 2;
  }
  textureStore(oOut, id.xy, vec4f(h + cut, base.y, valley, base.z));
}
