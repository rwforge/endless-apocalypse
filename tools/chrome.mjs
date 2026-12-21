// One headless Chrome at below-normal priority, driven over the DevTools protocol. Closed when done.
import { spawn } from 'node:child_process';
import { readFileSync, rmSync, mkdtempSync, existsSync, writeFileSync } from 'node:fs';
import os from 'node:os'; import path from 'node:path';
import { fileURLToPath, pathToFileURL } from 'node:url';
export const ROOT = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
// one at a time on this machine: whoever comes second waits for the first to close
const LOCK = path.join(os.tmpdir(), 'wall.lock');
const alive = (pid) => { try { process.kill(pid, 0); return true; } catch (e) { return e.code === 'EPERM'; } };
const unlock = () => { try { if (+readFileSync(LOCK, 'utf8') === process.pid) rmSync(LOCK, { force: true }); } catch {} };
async function lock() {
  for (let i = 0; i < 1200; i++) {
    try { writeFileSync(LOCK, String(process.pid), { flag: 'wx' }); process.on('exit', unlock); return; } catch (e) { if (e.code !== 'EEXIST') throw e; }
    let pid = 0; try { pid = +readFileSync(LOCK, 'utf8'); } catch {} if (pid && !alive(pid)) { try { rmSync(LOCK, { force: true }); } catch {} continue; }
    await new Promise((r) => setTimeout(r, 250));
  }
  throw new Error('another capture still holds ' + LOCK);
}
export async function openPage(query, w = 3440, h = 1440, page = pathToFileURL(path.join(ROOT, 'index.html')).href) {
  await lock();
  os.setPriority(0, os.constants.priority.PRIORITY_BELOW_NORMAL); // Chrome inherits it
  const dir = mkdtempSync(path.join(os.tmpdir(), 'wall-'));
  const exe = 'C:/Program Files/Google/Chrome/Application/chrome.exe';
  const proc = spawn(exe, ['--headless=new', '--remote-debugging-port=0', '--user-data-dir=' + dir, '--no-first-run', '--disable-extensions', '--mute-audio', '--hide-scrollbars',
    '--enable-webgpu-developer-features', '--disable-background-networking', 'about:blank'], { stdio: 'ignore' });
  const pf = path.join(dir, 'DevToolsActivePort');
  let port = '';
  for (let i = 0; i < 150 && !port; i++) { // the file exists before Chrome has finished writing it
    await new Promise((r) => setTimeout(r, 100));
    try { if (existsSync(pf)) port = readFileSync(pf, 'utf8').split('\n')[0].trim(); } catch {}
  }
  if (!port) { proc.kill(); throw new Error('Chrome did not open its debugging port'); }
  const tabs = await (await fetch('http://127.0.0.1:' + port + '/json')).json();
  const ws = new WebSocket(tabs.find((t) => t.type === 'page').webSocketDebuggerUrl);
  await new Promise((r, j) => { ws.onopen = r; ws.onerror = j; });
  let id = 0; const wait = new Map(), logs = [];
  ws.onmessage = (m) => {
    const d = JSON.parse(m.data);
    if (d.id) { const w = wait.get(d.id); wait.delete(d.id); d.error ? w[1](new Error(d.error.message)) : w[0](d.result); }
    else if (d.method === 'Runtime.consoleAPICalled') logs.push(d.params.type + ': ' + d.params.args.map((a) => a.value ?? a.description).join(' '));
    else if (d.method === 'Runtime.exceptionThrown') logs.push('exception: ' + (d.params.exceptionDetails.exception?.description || d.params.exceptionDetails.text));
  };
  const send = (method, params = {}) => new Promise((r, j) => { const n = ++id; wait.set(n, [r, j]); ws.send(JSON.stringify({ id: n, method, params })); });
  const evaluate = async (expression) => { const r = await send('Runtime.evaluate', { expression, awaitPromise: true, returnByValue: true }); if (r.exceptionDetails) throw new Error(r.exceptionDetails.exception?.description || r.exceptionDetails.text); return r.result.value; };
  const close = async () => { try { await Promise.race([send('Browser.close'), new Promise((r) => setTimeout(r, 2000))]); } catch {} try { proc.kill(); } catch {} await new Promise((r) => setTimeout(r, 400)); try { rmSync(dir, { recursive: true, force: true, maxRetries: 5, retryDelay: 200 }); } catch {} unlock(); };
  const goto = async (query) => {
    await send('Page.navigate', { url: page + '?driven&' + query });
    for (let i = 0; i < 300; i++) { await new Promise((r) => setTimeout(r, 100)); const s = await evaluate('window.__failed ? "fail:" + window.__failed : window.__ready ? "ok" : ""').catch(() => ''); if (s === 'ok') return; if (s) throw new Error(s + '\n' + logs.join('\n')); }
    throw new Error('page did not get ready\n' + logs.join('\n'));
  };
  await send('Runtime.enable'); await send('Page.enable');
  await send('Emulation.setDeviceMetricsOverride', { width: w, height: h, deviceScaleFactor: 1, mobile: false });
  try { await goto(query); } catch (e) { await close(); throw e; }
  const png = async () => Buffer.from((await send('Page.captureScreenshot', { format: 'png' })).data, 'base64');
  return { send, evaluate, close, png, logs, goto };
}
