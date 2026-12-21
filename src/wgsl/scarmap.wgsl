// New craters live in a map laid out like the view: angle across, log distance down. As sharp near as far, however many there are.
const RN = 9.0; const RF = 320.0;
fn azSpan() -> f32 { return atan(u.cR.w * 1.25); }
fn azMid() -> f32 { return atan2(u.cF.x, u.cF.z); }
fn scarUV(x: vec2f) -> vec2f { let q = x - vec2f(u.cam.x, 0.0); let r = length(q); return vec2f((atan2(q.x, q.y) - azMid()) / azSpan() * 0.5 + 0.5, log(max(r, 0.01) / RN) / log(RF / RN)); }
fn scarXZ(s: vec2f) -> vec2f { let a = (s.x * 2.0 - 1.0) * azSpan() + azMid(); let r = RN * pow(RF / RN, s.y); return vec2f(u.cam.x + r * sin(a), r * cos(a)); }
