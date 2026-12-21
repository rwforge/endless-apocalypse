// node tools/rec.mjs <out.mp4> <w>x<h> "<query>" <t0> <t1> <scene seconds a frame> [fps] : one piece of a recording, encoded on the graphics card
import { spawn } from 'node:child_process'; import { mkdirSync } from 'node:fs'; import path from 'node:path'; import { openPage, ROOT } from './chrome.mjs';
const [o, size, q, t0, t1, st, fps = 24] = process.argv.slice(2), [w, h] = size.split('x').map(Number), out = path.resolve(ROOT, 'captures', o); mkdirSync(path.dirname(out), { recursive: true });
const ff = spawn('ffmpeg', ['-y', '-loglevel', 'error', '-f', 'image2pipe', '-c:v', 'mjpeg', '-r', String(fps), '-i', '-', '-c:v', 'hevc_nvenc', '-preset', 'p6', '-rc', 'vbr', '-cq', '19', '-b:v', '0', '-pix_fmt', 'yuv420p', '-tag:v', 'hvc1', out], { stdio: ['pipe', 'inherit', 'inherit'] });
const pg = await openPage(q, w, h), a = performance.now(), n = Math.round((t1 - t0) / st);
try {
  await pg.evaluate('__fps(' + 1 / st + ');__shot(' + t0 + ',10,' + 1 / st + ')');
  for (let i = 0; i < n; i++) { if (i) await pg.evaluate('__next(' + (+t0 + i * st) + ')'); const b = Buffer.from((await pg.send('Page.captureScreenshot', { format: 'jpeg', quality: 96, optimizeForSpeed: true })).data, 'base64'); if (!ff.stdin.write(b)) await new Promise((r) => ff.stdin.once('drain', r)); }
} finally { await pg.close(); ff.stdin.end(); }
await new Promise((r) => ff.on('close', r)); console.log(o + ' ' + n + ' frames, ' + ((performance.now() - a) / n).toFixed(0) + ' ms a frame');
