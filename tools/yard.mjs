// node tools/yard.mjs : reads the yardstick a few times and keeps its best in tools/yardstick.json
import { readFileSync, writeFileSync, existsSync } from 'node:fs'; import path from 'node:path';
import { openPage, ROOT } from './chrome.mjs';
const f = path.join(ROOT, 'tools/yardstick.json'), pg = await openPage('state=02&tier=low', 640, 360);
try {
  const r = []; for (let i = 0; i < 6; i++) { r.push(await pg.evaluate('__yard(60)')); await new Promise((r) => setTimeout(r, 300)); }
  const best = Math.min(...r.map((x) => x.p10)), old = existsSync(f) ? JSON.parse(readFileSync(f, 'utf8')).p10 : 1e9;
  console.log(r.map((x) => x.p10 + ' (best ' + x.best + ', p90 ' + x.p90 + ')').join('\n')); if (best < old) writeFileSync(f, JSON.stringify({ p10: best })); console.log('record', Math.min(best, old));
} finally { await pg.close(); }
