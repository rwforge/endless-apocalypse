// node tools/shot.mjs <outdir> <w>x<h> "<name>|<query>|<t>" ... [--warm=12] [--bench]
import { mkdirSync, writeFileSync } from 'node:fs'; import path from 'node:path';
import { openPage, ROOT } from './chrome.mjs';
const args = process.argv.slice(2).filter((a) => !a.startsWith('--')), opt = Object.fromEntries(process.argv.filter((a) => a.startsWith('--')).map((a) => a.slice(2).split('=')));
const out = path.resolve(ROOT, 'captures', args[0]), [w, h] = args[1].split('x').map(Number); mkdirSync(out, { recursive: true });
let pg, lastq;
try {
  for (const spec of args.slice(2)) {
    const [name, q, t] = spec.split('|');
    if (!pg) pg = await openPage(q, w, h); else if (q !== lastq) await pg.goto(q); lastq = q;
    const t0 = performance.now(), r = await pg.evaluate('__shot(' + t + ',' + (opt.warm || 12) + ')');
    writeFileSync(path.join(out, name + '.png'), await pg.png());
    console.log(name, r.w + 'x' + r.h, 'vram ' + r.vram + ' MB', Math.round(performance.now() - t0) + ' ms', r.errors.length ? 'ERRORS ' + r.errors.slice(0, 3).join('\n') : '');
    if ('bench' in opt) console.log('  ', JSON.stringify(await pg.evaluate('__bench(' + t + ',40)')));
  }
} finally { if (pg) { if (pg.logs.length) console.log(pg.logs.slice(0, 12).join('\n')); await pg.close(); } }
