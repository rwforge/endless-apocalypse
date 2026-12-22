// node tools/set.mjs [name] : the whole capture set at 3440x1440 and High into captures/<name>, with its numbers
import { mkdirSync, writeFileSync, rmSync } from 'node:fs'; import path from 'node:path'; import { execFileSync } from 'node:child_process';
import { openPage, ROOT } from './chrome.mjs';
const name = process.argv[2] || 'set', out = path.join(ROOT, 'captures', name); rmSync(out, { recursive: true, force: true }); mkdirSync(out, { recursive: true });
const STILLS = [['1_dark-barrage', 33], ['2_near-meteor', 83.4], ['3_moon-and-fire-rain', 116], ['4_seal-breaks', 151.75], ['5_dust', 89], ['6_burnt-land', 208]];
const STRIPS = [['near-meteor', 81.8, 0.4], ['impact', 84, 1.2], ['seal', 146.2, 0.35]], CYCLE = Array.from({ length: 12 }, (_, i) => i * 20 + 6);
const t0 = Date.now(), pg = await openPage('x', 3440, 1440), py = (...a) => execFileSync('python', a, { cwd: ROOT, encoding: 'utf8' });
const save = async (f) => writeFileSync(path.join(out, f), await pg.png());
try {
  for (const [n, t] of STILLS) { await pg.evaluate('__shot(' + t + ',12)'); await save(n + '.png'); }
  await pg.send('Emulation.setDeviceMetricsOverride', { width: 1720, height: 720, deviceScaleFactor: 1, mobile: false });
  for (const [n, s, d] of STRIPS) { for (let i = 0; i < 8; i++) { await pg.evaluate('__shot(' + (s + i * d) + ',6)'); await save('_' + n + i + '.png'); } }
  for (const t of CYCLE) { await pg.evaluate('__shot(' + t + ',5)'); await save('_cycle' + t + '.png'); }
  await pg.goto('loop=1'); await pg.evaluate('__shot(0,6)'); await save('_loop0.png'); await pg.evaluate('__shot(240,6)'); await save('_loop240.png');
  const speeds = await pg.evaluate('__speeds()'); console.log(speeds); console.log(await pg.evaluate('__count()'));
  const err = await pg.evaluate('window.__errors||[]'); if (err.length) console.log('GPU ERRORS ' + err[0]);
} finally { await pg.close(); }
for (const [n, s, d] of STRIPS) py('tools/crop.py', 'captures/' + name + '/strip_' + n + '.png', '860', '360', ...Array.from({ length: 8 }, (_, i) => 'captures/' + name + '/_' + n + i + '.png||' + (s + i * d).toFixed(1) + ' s'));
py('tools/crop.py', 'captures/' + name + '/strip_cycle.png', '860', '360', ...CYCLE.map((t) => 'captures/' + name + '/_cycle' + t + '.png||' + t + ' s'));
console.log(py('tools/table.py', name)); console.log('loop: ' + py('tools/diff.py', 'captures/' + name + '/_loop0.png', 'captures/' + name + '/_loop240.png').trim()); console.log(Math.round((Date.now() - t0) / 1000) + ' s');
