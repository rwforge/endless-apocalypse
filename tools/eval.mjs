// node tools/eval.mjs "<query>" "<expression>" : runs one expression in the page
import { openPage } from './chrome.mjs';
const pg = await openPage(process.argv[2], 640, 360); try { console.log(JSON.stringify(await pg.evaluate(process.argv[3]))); } finally { await pg.close(); }
