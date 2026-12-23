// node tools/live.mjs "<query>" <seconds> [fps] : runs the page as Wallpaper Engine would and reports the frames it draws: average, and the longest gaps between them
// node tools/live.mjs host : what the host may do to it: another quality, another frame rate, a lost graphics device, each while it runs
import { pathToFileURL } from 'node:url'; import path from 'node:path'; import { openPage, ROOT } from './chrome.mjs';
const [q, s, fps] = process.argv.slice(2), host = q === 'host', pg = await openPage('tier=low', 640, 360), wait = (ms) => new Promise((r) => setTimeout(r, ms));
const rate = async (sec) => { const a = await pg.evaluate('__drawn()'); await wait(sec * 1000); const b = await pg.evaluate('__drawn()'); return ((b[0] - a[0]) / (b[1] - a[1]) * 1000).toFixed(2) + ' fps'; };
try {
  await pg.send('Emulation.setDeviceMetricsOverride', { width: 3440, height: 1440, deviceScaleFactor: 1, mobile: false });
  await pg.send('Page.navigate', { url: pathToFileURL(path.join(ROOT, 'index.html')).href + '?' + (host ? 't=100&fps=24' : q + '&fps=' + (fps || 24)) }); await wait(5000);
  if (!host) { await pg.evaluate('__gaps.length=0'); const r = await rate(+s), g = await pg.evaluate('__gaps.slice().sort((a,b)=>b-a)'); console.log(r + ' over ' + s + ' s, longest gaps ' + g.slice(0, 5).map((x) => x.toFixed(0)).join(' ') + ' ms, over 52 ms: ' + g.filter((x) => x > 52).length, JSON.stringify(await pg.evaluate('__state()')), (await pg.evaluate('window.__errors||[]')).join('\n')); }
  else {
    const say = async (n) => console.log(n.padEnd(26) + JSON.stringify(await pg.evaluate('__state()')) + '  ' + await rate(3) + '  ' + (await pg.evaluate('window.__errors||[]')).join(' | '));
    await say('as it starts'); await pg.evaluate("__set({quality:{value:'medium'}}),1"); await wait(4000); await say('quality medium'); await pg.evaluate('__fps(60),1'); await pg.evaluate("__set({quality:{value:'high'}}),1"); await wait(4000); await say('high at 60'); await pg.evaluate('__fps(24),1'); await wait(4000); await say('high at 24');
    await pg.evaluate('__lose()'); await wait(6000); await say('after a lost device'); await pg.evaluate("__set({phase:{value:'rain'},dragon:{value:false},activity:{value:1.5},parallax:{value:true},brightness:{value:0.8}}),1"); await wait(1500); await say('other properties'); 
  }
} finally { await pg.close(); }
