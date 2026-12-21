// node tools/bench.mjs [tier] "<name>|<query>|<t>" ... : GPU time per pass at 3440x1440, tenth percentile of 40 frames back to back,
// with the yardstick before and after. More than 10% above its record means the GPU was shared or clocked down: repeat later.
import { readFileSync } from 'node:fs'; import path from 'node:path';
import { openPage, ROOT } from './chrome.mjs';
const [tier, ...specs] = process.argv.slice(2), rec = JSON.parse(readFileSync(path.join(ROOT, 'tools/yardstick.json'), 'utf8')).p10;
const pg = await openPage(specs[0].split('|')[1] + '&tier=' + tier, 3440, 1440);
try {
  const y0 = (await pg.evaluate('__yard(40)')).p10; const rows = []; let vram = 0;
  for (const s of specs) {
    const [name, q, t] = s.split('|'); if (s !== specs[0]) await pg.goto(q + '&tier=' + tier);
    rows.push([name, await pg.evaluate('__bench(' + t + ',40)')]); vram = (await pg.evaluate('__shot(' + t + ',0)')).vram;
  }
  const y1 = (await pg.evaluate('__yard(40)')).p10, ok = Math.max(y0, y1) <= rec * 1.1;
  console.log('tier ' + tier + '  yardstick ' + y0 + ' / ' + y1 + ' ms, record ' + rec + (ok ? '  valid' : '  CONTENDED: do not use'));
  const k = Object.keys(rows[0][1]); console.log('state'.padEnd(12) + k.map((x) => x.padStart(9)).join(''));
  for (const [n, r] of rows) console.log(n.padEnd(12) + k.map((x) => r[x].toFixed(2).padStart(9)).join(''));
  console.log('average'.padEnd(12) + k.map((x) => (rows.reduce((a, r) => a + r[1][x], 0) / rows.length).toFixed(2).padStart(9)).join('') + '   textures ' + vram + ' MB');
} finally { await pg.close(); }
