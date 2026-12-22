// Impacts as volumes: fireball, fire column, then dust that wraps it, rises, spreads and thins out.
// plumes: x, y of the ground, z, size R in km; age s, seed, height reached in km, drift; direction of flight, speed
// a smoke trail is the same record with a negative height: its point is the head, or where it struck
struct Plume { a: vec4f, b: vec4f, c: vec4f }
// one steady wind for smoke, dust, fire and sparks: km a second ten kilometres up, across and ahead. It is weaker near the ground
const WIND = vec2f(0.085, 0.024);
fn windy(h: f32) -> f32 { return h / (1.0 + h / 12.0) * 0.1835; } // 0 on the ground, 1 at ten kilometres
fn fireColour(h: f32) -> vec3f { let k = sat(h); return vec3f(1.0, 0.13 + 0.42 * k, 0.020 + 0.17 * k * k); }
