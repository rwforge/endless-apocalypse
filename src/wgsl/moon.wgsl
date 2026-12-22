// The moon's seal: seven plates that tear loose and are mended again. Places are on its disc, in radii; the first seven as SHARD in scene.js.
const SEALS = array<vec2f, 16>(vec2f(0.08, 0.10), vec2f(-0.17, 0.27), vec2f(0.31, 0.31), vec2f(0.37, -0.03), vec2f(0.14, -0.21), vec2f(-0.15, -0.07), vec2f(0.06, 0.47),
  vec2f(-0.46, 0.12), vec2f(-0.36, -0.34), vec2f(0.02, -0.52), vec2f(0.46, -0.36), vec2f(0.68, 0.14), vec2f(0.56, 0.52), vec2f(0.30, 0.74), vec2f(-0.12, 0.72), vec2f(-0.44, 0.50));
const EMAX = 0.150; // furthest a place in a plate is from its edge
struct Plate { i: i32, e: f32 }
fn plate(k: vec2f) -> Plate { var d1 = 9.0; var d2 = 9.0; var n = 0; for (var i = 0; i < 16; i++) { let d = distance(k, SEALS[i]); if (d < d1) { d2 = d1; d1 = d; n = i; } else if (d < d2) { d2 = d; } } return Plate(n, (d2 - d1) * 0.5); }
fn rough(k: vec2f) -> vec2f { return k + (textureSampleLevel(tNoise, sRep, vec3f(k * 0.55, 0.31), 0.0).zw - 0.5) * 0.17 + (textureSampleLevel(tNoise, sRep, vec3f(k * 2.3, 0.63), 0.0).zw - 0.5) * 0.045; }
fn onDisc(rd: vec3f) -> vec2f { let e1 = normalize(cross(vec3f(0.0, 1.0, 0.0), u.moon.xyz)); let e2 = cross(u.moon.xyz, e1); return vec2f(dot(rd, e1), dot(rd, e2)) / sin(u.moon.w); }
fn shutTo(i: i32) -> f32 { return (u.shB[i].y * 1.25 - 0.25) * EMAX; } // the crust has grown in from the edges this far
fn openAt(p: Plate) -> f32 { if (p.i > 6) { return 0.0; } let s = shutTo(p.i); return u.shB[p.i].x * smoothstep(s - 0.004, s + 0.004, p.e); }
const MOON_AIR = 58.0; // km of air before the moon: it stands behind the rain, not behind the whole horizon
const GAP_AIR = 20.0; // and before its dark inside hardly any, so that it stays dark
