// node tools/ab.mjs <rounds> "<time,time>" <folder of A> <folder of B> ... : compares builds on a shared GPU. Rounds are interleaved and the best time of each is kept,
// because other programs can only add time. Each folder holds an index.html
import { openPage } from './chrome.mjs'; import { pathToFileURL } from 'node:url'; import path from 'node:path';
const [rounds, times, ...dirs] = process.argv.slice(2), ts = times.split(',').map(Number), best = {};
for (let r = 0; r < +rounds; r++) for (const d of dirs) {
  const pg = await openPage('x', 3440, 1440, pathToFileURL(path.resolve(d, 'index.html')).href);
  try { for (const t of ts) { const o = await pg.evaluate('__bench(' + t + ',24)'), k = d + ' ' + t; for (const n of ['cloud', 'total']) { best[k] ??= {}; best[k][n] = Math.min(best[k][n] ?? 1e9, o[n]); } } } finally { await pg.close(); }
}
for (const t of ts) console.log(t + ' s:  ' + dirs.map((d) => path.basename(d) + ' cloud ' + best[d + ' ' + t].cloud.toFixed(2) + ' total ' + best[d + ' ' + t].total.toFixed(2)).join('   '));
