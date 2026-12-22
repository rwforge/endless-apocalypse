// node tools/film.mjs <out.mp4> <w>x<h> <render scale> "<query>" <t0> <t1> <fps> [crf] : a film to show: each frame drawn larger than it is kept, one unbroken run, H.264 that plays
// everywhere, colours marked as what they are. In the background it may take many minutes; it prints how far it is
import { spawn } from 'node:child_process'; import { mkdirSync } from 'node:fs'; import path from 'node:path'; import { openPage, ROOT } from './chrome.mjs';
const [o, size, k, q, t0, t1, fps, crf = 17] = process.argv.slice(2), [w, h] = size.split('x').map(Number), out = path.resolve(ROOT, 'captures', o), n = Math.round((t1 - t0) * fps); mkdirSync(path.dirname(out), { recursive: true });
const ff = spawn('ffmpeg', ['-y', '-loglevel', 'error', '-f', 'image2pipe', '-c:v', 'mjpeg', '-r', fps, '-i', '-', '-vf', 'scale=' + w + ':' + h + ':flags=lanczos+accurate_rnd+full_chroma_int:in_range=full:out_range=tv:in_color_matrix=bt601:out_color_matrix=bt709,format=yuv420p',
  '-threads', '4', '-c:v', 'libx264', '-preset', 'slow', '-crf', String(crf), '-profile:v', 'high', '-g', String(fps * 2), '-x264-params', 'aq-mode=3:deblock=-1,-1', '-color_range', 'tv', '-colorspace', 'bt709', '-color_primaries', 'bt709', '-color_trc', 'bt709', '-movflags', '+faststart', out], { stdio: ['pipe', 'inherit', 'inherit'] });
const pg = await openPage(q, w * k, h * k), a = performance.now(); let closed = false; const end = new Promise((r) => ff.on('close', () => { closed = true; r(); }));
try {
  await pg.evaluate('__fps(' + fps + ');__shot(' + t0 + ',24,' + fps + ')');
  for (let i = 0; i < n && !closed; i++) {
    if (i) await pg.evaluate('__next(' + (+t0 + i / fps) + ')'); const b = Buffer.from((await pg.send('Page.captureScreenshot', { format: 'jpeg', quality: 98, optimizeForSpeed: true })).data, 'base64');
    if (!ff.stdin.write(b)) await Promise.race([end, new Promise((r) => ff.stdin.once('drain', r))]);
    if (i % 300 === 299) console.log(i + 1 + ' of ' + n + ' frames, ' + ((performance.now() - a) / (i + 1)).toFixed(0) + ' ms each');
  }
  const e = await pg.evaluate('window.__errors||[]'); if (e.length) console.log('GPU ERRORS ' + e[0]);
} finally { await pg.close(); ff.stdin.end(); }
await end; console.log(o + ' ' + n + ' frames, ' + ((performance.now() - a) / n).toFixed(0) + ' ms each');
