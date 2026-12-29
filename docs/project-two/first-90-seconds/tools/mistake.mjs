// What a mistake and an interruption cost, counted in taps from the plan page. Usage: node mistake.mjs [out.json]
// Three cases: the wrong sport, one practice day too many, and the page closed halfway through the setup.
import fs from 'node:fs'; import { browser, open, walk } from './walk.mjs'; const b = await browser(), out = {}, N = '.device .page:not(.leaving) ';
async function atPlan(concept) { const p = await open(b), stop = new Error('at plan');
  try { await walk(p, { concept, who: 'zoe', tries: false, shot: async (n) => { if (n === 'plan') throw stop; } }); } catch (e) { if (e !== stop) throw e; }
  const from = await p.evaluate(() => athle.count.taps), tap = async (l) => { await l.click(); await p.waitForTimeout(400); }, k = (x) => tap(p.locator(`${N}[data-k="${x}"]`).first());
  return { p, tap, k, here: () => p.evaluate(() => athle.phone.trail.at(-1)), D: () => p.evaluate(() => JSON.parse(JSON.stringify(athle.D))), taps: async () => (await p.evaluate(() => athle.count.taps)) - from,
    back: () => tap(p.locator(N + '[data-k=Back]')), on: async () => { for (let i = 0; i < 9 && !/plan$/.test(await p.evaluate(() => athle.phone.trail.at(-1))); i++) await tap(p.locator(N + '.foot .btn').first()); } }; }
const CASES = {
  async sport(c, x) { if (c === 'E') await x.k('said-sport'); else if (c === 'D') { await x.back(); await x.k('l-sport'); } else for (let i = 0; i < 9 && !(await x.here()).endsWith('.sport'); i++) await x.back();
    await x.k('volleyball'); await x.on(); return (await x.D()).sport === 'volleyball'; },
  // Wednesday was wrong: it has to leave every week, not only this one
  async day(c, x) { if (c === 'E') { await x.k('said-week'); await x.k('day1'); } else if (c === 'R') { for (let i = 0; i < 9 && !(await x.here()).endsWith('.days'); i++) await x.back(); await x.k('wd4'); }
    else { if (c === 'D') { await x.back(); await x.k('l-week'); } else for (let i = 0; i < 9 && !/week|days/.test(await x.here()); i++) await x.back(); await x.k((await x.p.locator(N + '[data-k=pr1]').count()) ? 'pr1' : 'wd4'); }
    await x.on(); const D = await x.D(); return !D.practice.includes(4) && D.practice.length === 2; },
};
await Promise.all(['R', 'D', 'E'].map(async (c) => { out[c] = {};
  for (const [name, f] of Object.entries(CASES)) try { const x = await atPlan(c), right = await f(c, x); out[c][name] = right ? await x.taps() : 'not corrected'; await x.p.context().close(); } catch (e) { out[c][name] = 'stopped: ' + e.message.slice(0, 80); }
  // closed halfway: the same tab opened again
  const p = await open(b); let seen; const halt = new Error('halt'), at = { R: 'place', D: 'line-week', E: 'week' }[c];
  try { await walk(p, { concept: c, who: 'zoe', tries: false, shot: async (n) => { if (n === at) { seen = await p.evaluate(() => [athle.phone.trail.at(-1), athle.D.sport, athle.D.practice.length]); throw halt; } } }); } catch (e) { if (e !== halt) seen = null; }
  await p.evaluate(() => { location.hash = ''; location.reload(); }); await p.waitForTimeout(300); await p.waitForFunction(() => window.athle); await p.waitForTimeout(300);
  const now = await p.evaluate(() => [athle.phone.trail.at(-1), athle.D.sport, athle.D.practice.length]); out[c].returns = seen && JSON.stringify(seen) === JSON.stringify(now) ? 'same page, same answers' : `${JSON.stringify(seen)} -> ${JSON.stringify(now)}`; }));
console.log(JSON.stringify(out, null, 1)); if (process.argv[2]) fs.writeFileSync(process.argv[2], JSON.stringify(out, null, 1)); await b.close();
