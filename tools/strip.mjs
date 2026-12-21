// node tools/strip.mjs <outdir> <w>x<h> "<query>" <t0> <step s> <n> : frames a step apart, each stepped at 1/24 s in between
import { mkdirSync, writeFileSync } from 'node:fs'; import path from 'node:path';
import { openPage, ROOT } from './chrome.mjs';
const [dir, size, q, t0, st, n] = process.argv.slice(2), [w, h] = size.split('x').map(Number), out = path.resolve(ROOT, 'captures', dir); mkdirSync(out, { recursive: true });
const pg = await openPage(q, w, h);
try {
  await pg.evaluate('__shot(' + t0 + ',14)'); const sub = Math.max(1, Math.round(+st * 24));
  for (let i = 0; i < +n; i++) {
    if (i) await pg.evaluate('(async()=>{for(let k=1;k<=' + sub + ';k++)await __next(' + (+t0 + (i - 1) * sub / 24) + '+k/24)})()');
    writeFileSync(path.join(out, String(i).padStart(3, '0') + '.png'), await pg.png());
  }
  const e = await pg.evaluate('window.__errors||[]'); console.log(n + ' frames', e.length ? e[0] : '');
} finally { await pg.close(); }
