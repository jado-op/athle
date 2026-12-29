// Opens all 18 Home moments: records what the planner answers and, with a folder, takes the pictures.
// Usage: node home.mjs <answers.json|-> <en|de|long> [folder] [size] [text] [theme] [motion]
import fs from 'node:fs'; import { browser, open } from './walk.mjs';
const [file, lang, folder, size = 'normal', text = 'normal', theme = 'light', motion = 'full'] = process.argv.slice(2), b = await browser(), p = await open(b, { view: 'home', dpr: +(process.env.DPR ?? 1) });
await p.evaluate((s) => { Object.assign(athle.set, s); athle.dress(); }, { lang, size, text, theme, motion });
const keys = await p.evaluate(async () => (await import('./js/moments.js')).MOMENTS.map((m) => [m[0], !!m[5]?.proposal])), only = process.env.ONLY?.split(','); let n = 0;
if (folder) fs.mkdirSync(folder, { recursive: true });
for (const [k, pr] of keys) for (const idea of pr ? [true, false] : [true]) { if (only && !only.includes(k)) continue;
  await p.evaluate(([k, idea]) => { athle.H.key = k; athle.H.idea = idea; athle.restart(); }, [k, idea]); await p.waitForSelector('.device .a-head', { timeout: 20000 });
  if (folder) { await p.waitForTimeout(350); await p.locator('.device').screenshot({ path: `${folder}/${String(++n).padStart(2, '0')}-${k}${pr ? (idea ? '-proposal' : '-rule-today') : ''}.png` }); }
  if (file !== '-' && idea) { const tries = await p.locator('[data-k=change]').count() ? ['h.change', 'h.differs'] : [];
    for (const page of tries) { await p.evaluate((x) => athle.phone.go(x), page); await p.waitForSelector('.page:not(.leaving) .options .choice'); const c = p.locator('.page:not(.leaving) .options .choice'), m = await c.count();
      for (let i = page === 'h.differs' ? 2 : 0; i < m; i++) { await c.nth(i).click(); await p.waitForFunction(() => document.querySelector('.device .page:not(.leaving) .foot .btn'), null, { timeout: 20000 }); await p.evaluate(() => athle.phone.go(null, { back: true })); await p.waitForFunction(() => !document.querySelector('.leaving')); }
      await p.evaluate(() => athle.phone.go(null, { back: true })); await p.waitForFunction(() => !document.querySelector('.leaving')); } } }
if (file !== '-') fs.writeFileSync(file, JSON.stringify(await p.evaluate(() => athle.engine.asked)));
console.log(lang, await p.evaluate(() => [Object.keys(athle.engine.asked).length, [...athle.missing]])); await b.close();
