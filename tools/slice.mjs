// node tools/slice.mjs "<query>" <t> <altitude> <x0> <z0> <size km> <name>=<WGSL vec4f> ... -> captures/slice/<name>.json
import { mkdirSync, writeFileSync } from 'node:fs'; import path from 'node:path'; import { openPage, ROOT } from './chrome.mjs';
const [q, t, alt, x0, z0, size, ...parts] = process.argv.slice(2), out = path.join(ROOT, 'captures/slice'); mkdirSync(out, { recursive: true });
const f = (v) => (+v).toFixed(4), pg = await openPage(q, 640, 360);
try { for (const p of parts) { const i = p.indexOf('='), r = await pg.evaluate('__slice(' + [t, JSON.stringify(f(alt)), JSON.stringify(f(x0)), JSON.stringify(f(z0)), size, JSON.stringify(p.slice(i + 1))].join(',') + ')'); writeFileSync(path.join(out, p.slice(0, i) + '.json'), JSON.stringify(r)); } }
finally { if (pg.logs.length) console.log(pg.logs.slice(0, 5).join('\n')); await pg.close(); }
