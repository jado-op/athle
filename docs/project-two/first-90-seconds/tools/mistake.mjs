// How much it costs to notice a wrong sport on the plan page and put it right. Counted, not estimated.
import { browser, open, walk } from './walk.mjs'; const b = await browser(), out = {};
const N = '.device .page:not(.leaving) ';
await Promise.all(['R', 'A', 'B', 'C', 'D'].map(async (concept) => { const p = await open(b), here = () => p.evaluate(() => athle.phone.trail.at(-1)), taps = () => p.evaluate(() => athle.count.taps), stop = new Error('at plan'); let start;
  try { await walk(p, { concept, who: 'zoe', tries: false, shot: async (n) => { if (n === 'plan') throw stop; } }); } catch (e) { if (e !== stop) throw e; }
  start = await taps(); const tap = async (l) => { await l.click(); await p.waitForTimeout(360); };
  if ('CD'.includes(concept)) { await tap(p.locator(N + '[data-k=Back]')); await tap(p.locator(N + '[data-k=l-sport]')); } else for (let i = 0; i < 9 && !(await here()).endsWith('.sport'); i++) await tap(p.locator(N + '[data-k=Back]'));
  await tap(p.locator(N + '[data-k=volleyball]')); for (let i = 0; i < 9 && (await here()) !== 'plan'; i++) await tap(p.locator(N + '.foot .btn').first());
  out[concept] = { taps: await taps() - start, sport: await p.evaluate(() => athle.D.sport), at: await here() }; }));
console.log(JSON.stringify(out)); await b.close();
