// node tools/flash.mjs "<query>" <t0> <t1> : frame by frame at 24 fps and small size; reads the prompt's two flash rules
import { openPage } from './chrome.mjs'; import { writeFileSync, mkdtempSync, rmSync } from 'node:fs'; import path from 'node:path'; import os from 'node:os'; import { execFileSync } from 'node:child_process';
const [q, a, b] = process.argv.slice(2), d = mkdtempSync(path.join(os.tmpdir(), 'flash-')), pg = await openPage(q, 860, 360), n = Math.round((b - a) * 24);
try { await pg.evaluate('__shot(' + a + ',8)'); for (let i = 0; i < n; i++) { if (i) await pg.evaluate('__next(' + (+a + i / 24) + ')'); writeFileSync(path.join(d, String(i).padStart(4, '0') + '.png'), await pg.png()); } } finally { await pg.close(); }
console.log(execFileSync('python', [path.join(import.meta.dirname, 'flash.py'), d, a], { encoding: 'utf8' }).trim()); rmSync(d, { recursive: true, force: true });
