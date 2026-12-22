// The moon's seal: plates that tear loose and are mended again. Places are on its disc, in radii.
// <plates> written by tools/plates.mjs
const LOOSE = 18; const PLATES = 72;
const SEALS = array<vec2f, PLATES>(vec2f(-0.428, 0.005), vec2f(-0.516, -0.387), vec2f(-0.738, -0.077), vec2f(-0.556, 0.089), vec2f(0.311, 0.536), vec2f(0.339, 0.361), vec2f(0.109, 0.619), vec2f(0.550, -0.159), vec2f(0.694, -0.054), vec2f(0.574, 0.008), vec2f(-0.337, 0.622), vec2f(-0.389, 0.457), vec2f(-0.149, 0.649), vec2f(0.034, -0.411), vec2f(0.201, -0.392), vec2f(0.044, -0.211), vec2f(-0.188, 0.180), vec2f(0.062, 0.118), vec2f(-0.328, -0.484), vec2f(-0.157, -0.309), vec2f(-0.027, 0.648), vec2f(-0.252, 0.812), vec2f(0.260, -1.021), vec2f(0.226, -0.686), vec2f(-0.813, -0.203), vec2f(0.000, 0.889), vec2f(-0.221, -1.026), vec2f(-0.236, -0.881), vec2f(-0.362, 0.272), vec2f(-0.546, -0.712), vec2f(-0.354, 0.983), vec2f(0.335, -0.571), vec2f(-0.771, 0.584), vec2f(-0.099, -0.091), vec2f(0.559, 0.768), vec2f(0.279, 0.136), vec2f(0.329, 0.949), vec2f(-0.564, 0.170), vec2f(0.888, -0.317), vec2f(-0.730, 0.320), vec2f(1.030, 0.137), vec2f(-0.007, -0.899), vec2f(-0.913, 0.369), vec2f(0.166, -0.550), vec2f(-0.096, 0.476), vec2f(0.359, -0.335), vec2f(0.529, 0.589), vec2f(-0.580, 0.300), vec2f(-0.757, -0.357), vec2f(0.667, 0.216), vec2f(-0.421, 0.124), vec2f(0.902, -0.483), vec2f(0.722, 0.559), vec2f(0.720, -0.382), vec2f(-0.411, -0.862), vec2f(0.545, 0.104), vec2f(0.608, -0.849), vec2f(0.176, 0.928), vec2f(-0.075, -0.586), vec2f(0.039, -0.768), vec2f(-1.039, -0.069), vec2f(0.051, 1.003), vec2f(0.409, -0.153), vec2f(0.851, 0.419), vec2f(-0.856, -0.484), vec2f(-0.032, 0.773), vec2f(0.730, 0.038), vec2f(-0.991, 0.145), vec2f(-0.682, 0.177), vec2f(0.940, -0.161), vec2f(-0.711, 0.751), vec2f(0.424, 0.002));
const HALF = array<f32, LOOSE>(0.060, 0.105, 0.074, 0.041, 0.089, 0.089, 0.069, 0.071, 0.049, 0.050, 0.086, 0.086, 0.061, 0.084, 0.081, 0.093, 0.098, 0.109);
// </plates>
struct Plate { i: i32, e: f32 } // which, and how far inside its edge
fn plate(k: vec2f) -> Plate { var d1 = 9.0; var d2 = 9.0; var n = 0; for (var i = 0; i < PLATES; i++) { let v = k - SEALS[i]; let d = dot(v, v); if (d < d1) { d2 = d1; d1 = d; n = i; } else if (d < d2) { d2 = d; } } return Plate(n, (sqrt(d2) - sqrt(d1)) * 0.5); }
fn rough(k: vec2f) -> vec2f { return k + (textureSampleLevel(tNoise, sRep, vec3f(k * 0.55, 0.31), 0.0).zw - 0.5) * 0.17 + (textureSampleLevel(tNoise, sRep, vec3f(k * 2.3, 0.63), 0.0).zw - 0.5) * 0.075; }
fn onDisc(rd: vec3f) -> vec2f { let e1 = normalize(cross(vec3f(0.0, 1.0, 0.0), u.moon.xyz)); let e2 = cross(u.moon.xyz, e1); return vec2f(dot(rd, e1), dot(rd, e2)) / sin(u.moon.w); }
fn shutTo(i: i32) -> f32 { return (u.shB[i].y * 1.25 - 0.25) * HALF[i]; } // the crust has grown in from the edges this far
fn openAt(p: Plate) -> f32 { if (p.i >= LOOSE) { return 0.0; } let s = shutTo(p.i); return u.shB[p.i].x * smoothstep(s - 0.0025, s + 0.0025, p.e); }
const MOON_AIR = 58.0; // km of air before the moon: it stands behind the rain, not behind the whole horizon
const GAP_AIR = 14.0; // and before its dark inside hardly any, so that it stays dark
// a shard that broke out, tipping as it falls, so one sees it narrow and widen: where on the crust this place of its face was, and of the back that shows below it
struct Piece { q: vec2f, face: Plate, back: Plate, tip: f32 }
fn piece(k: vec2f, j: i32) -> Piece {
  let A = u.shA[j]; let B = u.shB[j]; let v = k - A.xy; let hw = HALF[j]; let tip = 0.70 + 0.30 * cos(B.z * (0.9 + 0.13 * f32(j % 5))); let cs = cos(A.z); let sn = sin(A.z); let big = 1.0 + 0.05 * min(B.z, 3.0);
  let a = v.x * cs + v.y * sn; let b = -v.x * sn + v.y * cs; let off = hw * 0.34 * sqrt(max(1.0 - tip * tip, 0.0)) + hw * 0.08; let q = vec2f(a, b / tip) / big + SEALS[j];
  return Piece(q, plate(rough(q)), plate(rough(vec2f(a, (b + off) / tip) / big + SEALS[j])), tip);
}
fn near(k: vec2f, j: i32) -> bool { let B = u.shB[j]; let v = k - u.shA[j].xy; return B.x > 0.5 && B.z < 12.0 && dot(v, v) < 0.16; } // a long plate reaches much further than its half width
