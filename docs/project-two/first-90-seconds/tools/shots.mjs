// Pictures at twice the size for the review page. Usage: node shots.mjs <folder>
import fs from 'node:fs'; import { browser, open, walk } from './walk.mjs'; const out = process.argv[2]; fs.mkdirSync(out, { recursive: true });
const J = [['R', 'zoe'], ['A', 'zoe'], ['B', 'nora', { door: 'compete' }], ['C', 'zoe'], ['D', 'zoe'], ['B', 'eli', { door: 'learn' }, 'Blearn'], ['E', 'nora'], ['E', 'zoe', { text: 'big' }, 'Ebig'], ['E', 'tom', { lang: 'de', size: 'small' }, 'Esmall'], ['E', 'ines', { theme: 'dark' }, 'Edark'], ['E', 'eli', { lang: 'long' }, 'Elong'], ['D', 'nora', {}, 'Dski'], ['D', 'tom', { later: true }, 'Dsoccer'],
  ['D', 'nora', { lang: 'de', size: 'small', theme: 'dark' }, 'Ddark'], ['D', 'eli', { text: 'big' }, 'Dbig'], ['D', 'zoe', { lang: 'long', size: 'small' }, 'Dlong'], ['D', 'ines', { theme: 'dark', motion: 'reduced' }, 'Dreduced'], ['C', 'sam', { lang: 'de' }, 'Cde'], ['A', 'eli', { lang: 'de', size: 'small', text: 'big' }, 'Asmallbig']];
const b = await browser(); await Promise.all([0, 1, 2, 3].map(async () => { const p = await open(b, { dpr: 2 });
  for (let j; (j = J.shift());) { const [concept, who, o = {}, tag = concept] = j;
    await walk(p, { concept, who, ...o, shot: async (n) => { await p.waitForTimeout(320); await p.mouse.move(5, 5); await p.locator('.device').screenshot({ path: `${out}/${tag}-${n}.png` }); } }).catch((e) => console.log('STOP', tag, e.message.slice(0, 200))); } }));
await b.close();
