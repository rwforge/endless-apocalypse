// node tools/still.mjs "<query>" <scene time> <out.png> [x,y,w,h ...] : draws one moment again and again; what still changes is sampling noise, not motion
import { openPage, ROOT } from './chrome.mjs'; import { writeFileSync, mkdtempSync, rmSync } from 'node:fs'; import path from 'node:path'; import os from 'node:os'; import { execFileSync } from 'node:child_process';
const [q, t, out, ...boxes] = process.argv.slice(2), d = mkdtempSync(path.join(os.tmpdir(), 'still-')), pg = await openPage(q, 3440, 1440);
try { await pg.evaluate('__shot(' + t + ',12)'); for (let i = 0; i < 12; i++) { await pg.evaluate('__next(' + t + ')'); writeFileSync(path.join(d, String(i).padStart(2, '0') + '.png'), await pg.png()); } } finally { await pg.close(); }
console.log(execFileSync('python', [path.join(import.meta.dirname, 'still.py'), d, path.resolve(ROOT, 'captures', out), ...boxes], { encoding: 'utf8' }).trim()); rmSync(d, { recursive: true, force: true });
