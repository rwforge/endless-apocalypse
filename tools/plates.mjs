// node tools/plates.mjs : lays out the moon's fracture pattern and writes it into src/wgsl/moon.wgsl and src/seal.js, so the two always agree.
// Uneven plates; eighteen can come loose, in small groups spread over the disc, one group over the sleeper's eye
import { readFileSync, writeFileSync } from 'node:fs'; import path from 'node:path'; import { ROOT } from './chrome.mjs';
const S = (f) => path.join(ROOT, 'src', f), src = ['math.js', 'dragon.js'].map((f) => readFileSync(S(f), 'utf8')).join('\n'), scene = readFileSync(S('scene.js'), 'utf8');
const D = new Function(src + ';return { tri: dragonI, dragonPose, dragonV, eye: () => dEye, n: () => dn }')(), size = +scene.match(/const DRAGON = (\d+)/)[1], [yaw, pitch, roll, mx, my] = scene.match(/LIES = \[([^\]]+)\]/)[1].split(',').map(Number);
const cy = Math.cos(yaw), sy = Math.sin(yaw), cp = Math.cos(pitch), sp = Math.sin(pitch), cr = Math.cos(roll), sr = Math.sin(roll), k = size / 19.58; // 19.58 km: the moon's radius at 150 km
const at = (i) => { const [x, y, z] = [0, 1, 2].map((c) => D.dragonV[i * 4 + c]), X = x * cy + z * sy, Z = z * cy - x * sy, Y = y * cp + Z * sp; return [(X * cr - Y * sr) * k + mx, (X * sr + Y * cr) * k + my, (Z * cp - y * sp) * k]; };
D.dragonPose(1.4, 0.1, 3, 0, 0, 0, 1, 1); const all = Array.from({ length: D.n() }, (_, i) => at(i)), span = (c) => [Math.min(...all.map((p) => p[c])), Math.max(...all.map((p) => p[c]))].map((v) => v.toFixed(2)).join(' to ');
const eyes = [at(D.eye() + 13), at(D.eye() + 41)].sort((a, b) => a[2] - b[2]), eye = eyes[0]; console.log('it lies from ' + span(0) + ' across and ' + span(1) + ' up, in moon radii; the nearer eye at ' + eye.map((v) => v.toFixed(3)).join(', '));
if (process.argv[2] === 'draw') { // a sketch of how it lies in the shell
  writeFileSync(path.join(ROOT, 'captures/dragon/lies.json'), JSON.stringify({ v: all, i: D.tri, eye })); process.exit(); }
let seed = 12345; const rnd = () => { seed = (Math.imul(seed, 1103515245) + 12345) & 0x7fffffff; return seed / 0x7fffffff; };
const want = (x, y) => 0.115 + 0.055 * Math.sin(x * 5.1 + 1.3) * Math.cos(y * 4.3 - 0.7), P = [[eye[0], eye[1]]];
for (let n = 0; n < 60000 && P.length < 72; n++) { const a = rnd() * 2 * Math.PI, r = Math.sqrt(rnd()) * 1.06, x = r * Math.cos(a), y = r * Math.sin(a); if (P.every((p) => Math.hypot(p[0] - x, p[1] - y) > (want(x, y) + want(p[0], p[1])) * 0.62)) P.push([x, y]); }
const GROUPS = [[[-0.50, -0.16], 4], [eye, 3], [[0.60, -0.12], 3], [[-0.30, 0.55], 3], [[0.06, -0.36], 3], [[-0.16, 0.16], 2]], of = GROUPS.flatMap((g, i) => Array(g[1]).fill(i)); // in the order it pushes at them, never two neighbours in a row: flank, eye, tail, crown, claws, the hook of its wing
const used = new Set(), take = (c, n) => P.map((p, i) => [Math.hypot(p[0] - c[0], p[1] - c[1]), i]).filter((q) => !used.has(q[1]) && Math.hypot(...P[q[1]]) < 0.80).sort((a, b) => a[0] - b[0]).slice(0, n).map((q) => (used.add(q[1]), q[1]));
const loose = GROUPS.flatMap(([c, n]) => take(c, n)), list = [...loose, ...P.map((_, i) => i).filter((i) => !used.has(i))].map((i) => P[i]);
const half = list.map((p, i) => Math.min(...list.filter((_, j) => j !== i).map((q) => Math.hypot(p[0] - q[0], p[1] - q[1]))) / 2), f = (v) => v.toFixed(3);
const w = S('wgsl/moon.wgsl'), t = readFileSync(w, 'utf8'), a = t.indexOf('// <plates>'), b = t.indexOf('// </plates>'); if (a < 0 || b < a) throw new Error('moon.wgsl has no <plates> block');
const out = t.slice(0, a) + '// <plates> written by tools/plates.mjs\nconst LOOSE = ' + loose.length + '; const PLATES = ' + list.length + ';\nconst SEALS = array<vec2f, PLATES>(' + list.map((p) => 'vec2f(' + f(p[0]) + ', ' + f(p[1]) + ')').join(', ') + ');\nconst HALF = array<f32, LOOSE>(' + half.slice(0, loose.length).map(f).join(', ') + ');\n' + t.slice(b);
writeFileSync(w, out); writeFileSync(S('seal.js'), '// ---- the plates of the moon that can come loose: x, y on its disc in radii, half width, which push breaks it out. Written by tools/plates.mjs\nconst SHARD = [' + list.slice(0, loose.length).map((p, i) => '[' + [p[0], p[1], half[i]].map(f).join(', ') + ', ' + of[i] + ']').join(', ') + '];\n');
console.log(list.length + ' plates, ' + loose.length + ' loose, half widths ' + f(Math.min(...half.slice(0, loose.length))) + ' to ' + f(Math.max(...half.slice(0, loose.length))));
