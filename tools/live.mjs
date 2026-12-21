// node tools/live.mjs "<query>" <seconds> : runs the page as a visitor would and counts the frames it draws
import { pathToFileURL } from 'node:url'; import path from 'node:path'; import { openPage, ROOT } from './chrome.mjs';
const [q, s] = process.argv.slice(2), pg = await openPage(q + '&tier=low', 640, 360);
try {
  await pg.send('Emulation.setDeviceMetricsOverride', { width: 3440, height: 1440, deviceScaleFactor: 1, mobile: false });
  await pg.send('Page.navigate', { url: pathToFileURL(path.join(ROOT, 'index.html')).href + '?' + q });
  await new Promise((r) => setTimeout(r, 4000)); const a = await pg.evaluate('__drawn()'); await new Promise((r) => setTimeout(r, s * 1000)); const b = await pg.evaluate('__drawn()');
  console.log(((b[0] - a[0]) / (b[1] - a[1]) * 1000).toFixed(2) + ' frames per second over ' + ((b[1] - a[1]) / 1000).toFixed(1) + ' s', (await pg.evaluate('window.__errors||[]')).join('\n'));
} finally { await pg.close(); }
