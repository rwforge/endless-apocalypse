struct F { @builtin(position) pos: vec4f, @location(0) uv: vec2f }
@vertex fn vs(@builtin(vertex_index) i: u32) -> F {
  let q = vec2f(f32((i << 1u) & 2u), f32(i & 2u)); var o: F; o.pos = vec4f(q * 2.0 - 1.0, 0.0, 1.0); o.uv = vec2f(q.x, 1.0 - q.y); return o;
}
