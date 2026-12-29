// Drives the prototype like a person would: one way in, one invented athlete, from the first page to Home.
import { createRequire } from 'node:module'; const { chromium } = createRequire('/usr/lib/node_modules/')('playwright');
export const URL0 = process.env.URL0 ?? 'http://127.0.0.1:8123/index.html';
export const browser = () => chromium.launch();
export async function open(b, { view = 'try', dpr = 1, video, reduced = false } = {}) {
  const c = await b.newContext({ viewport: { width: 1440, height: 1100 }, deviceScaleFactor: dpr, reducedMotion: reduced ? 'reduce' : 'no-preference', ...(video ? { recordVideo: video } : {}) }), p = await c.newPage();
  p.setDefaultTimeout(8000); p.on('pageerror', (e) => console.log('ERR', e.message)); await p.goto(`${URL0}#${view}`); await p.waitForFunction(() => window.athle); return p;
}
const NOW = '.device .page:not(.leaving) ';
export async function walk(p, { concept, who, lang = 'en', size = 'normal', text = 'normal', theme = 'light', motion = 'full', door = 'train', later = false, pause = 15, shot = async () => {}, tries = true, slow = 0 }) {
  await p.evaluate(([c, w, s]) => { Object.assign(athle.set, s); athle.state.concept = c; athle.state.who = w; athle.dress(); athle.restart(); }, [concept, who, { lang, size, text, theme, motion }]);
  const { say, birth, tell } = await p.evaluate(async (w) => (await import('./js/moments.js')).PEOPLE[w], who), wait = (ms) => p.waitForTimeout(ms);
  const tap = async (el) => { await el.click(); await wait(slow || pause); }, k = (x) => tap(p.locator(`${NOW}[data-k="${x}"]`).first()), has = (x) => p.locator(`${NOW}[data-k="${x}"]`).count();
  const main = () => tap(p.locator(NOW + '.foot .btn').first()), here = () => p.evaluate(() => athle.phone.trail.at(-1));
  const calm = async () => { await wait(260); await p.waitForFunction((n) => !document.querySelector(n + '[role=status]')?.textContent?.match(/Working|rechne/) && !document.querySelector(n + '.waiting'), NOW, { timeout: 20000 }); };
  const A = {
    async sport() { if (await has(say.sport)) return k(say.sport); await k('more'); await p.fill('.find', lang === 'de' ? { tennis: 'Tennis' }[say.sport] ?? say.sport.slice(0, 5) : say.sport.slice(0, 5)); await tap(p.locator(NOW + '.options .choice').first()); },
    async birthday() { for (const d of lang === 'de' ? birth.slice(2, 4) + birth.slice(0, 2) + birth.slice(4) : birth) await k('key' + d); }, async lifting() { await k(say.experience); },
    async place() { await k(say.place ?? 'none'); for (const e of say.extras ?? []) await k(e); },
    async week() { const n = await p.evaluate(() => ({ practice: athle.D.practice, games: athle.D.games.map((g) => g.inDays ?? g) })); for (let i = 0; i < 7; i++) { const w = ((2 + i) % 7) + 1; if (say.practice.includes(w) !== n.practice.includes(w)) await k('pr' + i); if (say.games.includes(i) !== n.games.includes(i)) await k('ga' + i); } if (say.weekly) await k('weekly'); if (say.free) await k('free'); await calm(); },
    async days() { for (const w of say.practice) await k('wd' + w); if (say.free) await k('free'); },
    async around() { await k(say.practice.includes(3) ? 'py' : 'pn'); await k(say.games.includes(3) ? 's3' : 's'); }, async event() { await k('ev' + (say.games[0] ?? 11)).catch(() => k('ev11')); await k('big'); },
    async learn() { await k('g4'); await p.waitForSelector('.answer', { timeout: 20000 }); }, async doors() { await k(door); }, async develop() {}, async welcome() {},
    async say() { await p.locator(NOW + '.say-field').pressSequentially(tell[lang] ?? tell.en, { delay: slow ? 18 : 0 }); },
  };
  // what the message got right: compared with what the athlete meant
  const check = () => p.evaluate((s) => { const D = athle.D, set = (a, b) => JSON.stringify([...a].sort((x, y) => x - y)) === JSON.stringify([...b].sort((x, y) => x - y)), g = D.games.map((x) => x.inDays ?? x);
    return { sport: D.sport ? D.sport === s.sport : null, experience: D.experience ? D.experience === s.experience : null, practice: D.practice.length || !s.practice.length ? set(D.practice, s.practice) : null, games: g.length || !s.games.length ? set(g.filter((x) => x < 7), s.games.filter((x) => x < 7)) : null, extras: D.extras.length || !s.extras ? set(D.extras, s.extras ?? []) : null }; }, say);
  let read = null;
  await shot('open'); let r;
  if (concept === 'E') {
    const go = async (name) => { await shot(name); await k('next'); await wait(420); };
    await go('open-week'); await A.sport(); await go('sport'); await A.birthday(); await go('birthday');
    for (let n = 0; n < 7; n++) if (say.practice.includes(((2 + n) % 7) + 1)) await k('day' + n);
    if (say.games.length) await k('b-game');
    for (const g of say.games) if (g < 7) { await k('day' + g); if (say.weekly) { await tap(p.locator(`${NOW}[data-k="tail${g}"]`)); await k('o-game-weekly'); } } else { await k('later-game'); await k('ev' + g); }
    if (!say.practice.length && !say.games.length) await k('free');
    await wait(450); await go('week'); await A.lifting(); await A.place(); await p.waitForFunction((n) => /fit|full|pass|voll/i.test(document.querySelector(n + 'h1')?.textContent), NOW, { timeout: 45000 }); await wait(500); await go('around'); r = 'plan';
  }
  for (let i = 0; i < 16 && r !== 'plan'; i++) {
    r = await here(); if (r === 'plan') break; const f = r.split('.')[1];
    if (f === 'count') { await calm(); await shot('countdown'); await main(); await wait(300); continue; }
    if (f === 'lines' && concept === 'C' && !read) { await calm(); read = await check(); await shot('read'); if (read.practice === false || read.games === false) { await k('l-week'); await A.week(); await shot('corrected'); } }
    if (f === 'lines') { const act = await p.evaluate(() => athle.D.active), off = await p.locator(NOW + '.foot .btn[aria-disabled=true]').count(); if (off || (act === 'week' && !(await p.evaluate(() => athle.D.practice.length + athle.D.games.length + !!athle.D.free)))) await A[act](); await calm(); await shot('line-' + act); await main(); }
    else { await (A[f] ?? (async () => {}))(); if (f !== 'welcome') await shot(f); await main(); }
    await wait(300);
  }
  if (r !== 'plan') throw new Error(`stopped at ${r}`);
  await calm(); await wait(250); await shot('plan'); const plan = await p.evaluate(() => ({ taps: athle.count.taps, keys: athle.count.keys, pages: athle.count.pages, words: athle.count.words, answers: athle.count.answers }));
  if (tries && concept === 'E') { await k('try'); await wait(400); await k('b-game'); await k('day4'); await wait(700); await shot('whatif'); await k('putback'); await wait(400); }
  else if (tries) { const chips = p.locator(NOW + '.chip[data-k^="t"]'); for (let i = 0; i < await chips.count(); i++) { await tap(chips.nth(i)); await p.waitForSelector('.try .cmp, .try .say', { timeout: 12000 }); await wait(400); if (!i) await shot('whatif'); if (tries !== 'all') break; } if (await p.locator(NOW + '.try').count()) await tap(p.locator(NOW + '.try .btn').first()); }
  const before = await p.evaluate(() => athle.count.taps), rest = await p.evaluate(() => { const l = document.querySelector('.device .page:not(.leaving) [data-k=later]'); return !!l; });
  if (rest && !later) await tap(p.locator(NOW + '.foot .link').first()); else await k(rest ? 'later' : 'start'); await wait(350);
  if ((await here()) === 'safe') { await k('painfalse'); await k('illno'); await shot('safe'); await main(); await wait(350); await shot('set'); await main(); await wait(350); await shot('set-done'); await main(); }
  await wait(700); await p.waitForSelector('.device .a-head', { timeout: 12000 }); await shot('home');
  return p.evaluate(([plan, extra, read]) => ({ ...athle.count, log: athle.count.log.join('>'), plan, setTaps: athle.count.setTaps == null ? null : athle.count.setTaps - extra, missing: [...athle.missing], read }), [plan, before - plan.taps, read]);
}
