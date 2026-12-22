// Joins src/ into one self-contained index.html: node build.mjs [--readable]
import { readFileSync, writeFileSync, readdirSync } from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
const here = path.dirname(fileURLToPath(import.meta.url)), readable = process.argv.includes('--readable');
const read = (f) => readFileSync(path.join(here, 'src', f), 'utf8').replace(/\r\n/g, '\n');
const JS = ['host.js', 'math.js', 'bluenoise.js', 'gpu.js', 'tiers.js', 'dragon.js', 'seal.js', 'scene.js', 'render.js', 'main.js']; // order matters
const strip = (s) => readable ? s : s.replace(/\/\/[^\n]*/g, '').replace(/[ \t]+/g, ' ').replace(/\n\s*/g, '\n').trim();
const wgsl = {};
for (const f of readdirSync(path.join(here, 'src/wgsl'))) wgsl[f.replace('.wgsl', '')] = strip(read('wgsl/' + f));
const js = 'const WGSL = ' + JSON.stringify(wgsl, null, readable ? 1 : 0) + ';\n' + JS.map(read).join('\n');
const html = read('template.html').replace('/*SCRIPT*/', () => js.replace(/<\/script/g, '<\\/script'));
writeFileSync(path.join(here, 'index.html'), html);
console.log('index.html ' + (html.length / 1024).toFixed(1) + ' kB');
