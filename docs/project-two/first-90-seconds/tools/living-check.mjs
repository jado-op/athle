// Does the living week do what it says? Real taps in a browser: node living-check.mjs <page url>. Ends with an error when one fails.
import { createRequire } from 'node:module'; const { chromium } = createRequire('/usr/lib/node_modules/')('playwright');
const url = process.argv[2] ?? 'http://127.0.0.1:8130/index.html', b = await chromium.launch(), N = '.device .page:not(.leaving) '; let bad = 0;
const check = (n, ok, more = '') => { if (!ok) bad++; console.log(`${ok ? 'ok  ' : 'FAIL'} ${n}${ok ? '' : ' ' + more}`); };
async function open(set = {}, view = 'try') {
  const p = await (await b.newContext({ viewport: { width: 1440, height: 950 } })).newPage(); p.setDefaultTimeout(8000); p.on('pageerror', (e) => check('no page error', false, e.message));
  await p.goto(`${url}#${view}`); await p.waitForFunction(() => window.athle);
  await p.evaluate((s) => { Object.assign(athle.set, s); athle.state.concept = 'E'; athle.dress(); athle.restart(); }, set);
  const k = async (x) => { await p.locator(`${N}[data-k="${x}"]`).first().click(); await p.waitForTimeout(70); }, text = () => p.locator(N).innerText(), D = () => p.evaluate(() => JSON.parse(JSON.stringify(athle.D))), h1 = () => p.locator(N + 'h1').innerText();
  const who = async (sport, birth) => { await k('next'); await k(sport); await k('next'); await p.waitForTimeout(320); for (const d of birth) await k('key' + d); await k('next'); await p.waitForTimeout(400); };
  const plan = () => p.waitForFunction(() => /workout|full/i.test(document.querySelector('.device .page:not(.leaving) h1')?.textContent) && !/Two answers|Working|planner/.test(document.querySelector('.device .page:not(.leaving) h1')?.textContent), null, { timeout: 45000 });
  return { p, k, text, D, h1, who, plan };
}
const jobs = {
  async 'drawing, words, trying'() {
    const { p, k, text, D, h1, who, plan } = await open(); await who('soccer', '06032010');
    check('nothing is prescribed before the planner knows enough', !(await p.locator(N + '.lw-pill.workout').count()));
    const box = async (n) => p.locator(`${N}[data-k="day${n}"]`).boundingBox(), a = await box(1), z = await box(3);
    await p.mouse.move(a.x + 90, a.y + 20); await p.mouse.down(); for (let i = 1; i <= 12; i++) await p.mouse.move(a.x + 90, a.y + 20 + ((z.y - a.y) * i) / 12); await p.mouse.up(); await p.waitForTimeout(450);
    let d = (await D()).days; check('a finger drawn down three days fills three days', d[1]?.practice === 'weekly' && d[2]?.practice === 'weekly' && d[3]?.practice === 'weekly' && Object.keys(d).length === 3, JSON.stringify(d));
    await k('day2'); check('a tap takes a day out again', !(await D()).days[2]);
    await k('tail3'); await p.waitForTimeout(400); await k('o-practice-maybe'); check('a day can be unsure', (await D()).days[3].practice === 'maybe' && (await text()).includes('Practice?'));
    check('an unsure day is not told to the planner as practice', JSON.stringify((await D()).practice) === JSON.stringify([4]), JSON.stringify((await D()).practice));
    await k('sayit'); await p.locator(N + '.say-field').fill('game on saturday and practice on monday. My dog is called Rex.'); await k('read');
    await p.waitForFunction(() => document.querySelector('.device .page:not(.leaving) .read'), null, { timeout: 45000 });
    check('what was read is a proposal, not saved', !(await D()).days[4] && (await text()).includes('Game?')); check('what was not understood is said', /Not read/.test(await text()), await text());
    await k('yes').catch(() => k('once')); await p.waitForTimeout(400); check('after yes it is in the week', (await D()).days[4]?.game === 'once' && !!(await D()).days[6]?.practice, JSON.stringify((await D()).days));
    await k('next'); await p.waitForTimeout(350); check('needs both answers', (await p.locator(N + '[data-k="next"]').getAttribute('aria-disabled')) === 'true');
    await k('intermediate'); await k('gym'); await plan(); await p.waitForTimeout(300); const pills = await p.locator(N + '.lw-pill.workout').count(); check('the real plan lands in the week', pills > 0, await h1());
    await k('next'); await p.waitForTimeout(500); const h = await h1(), n = +h.match(/^(\d+)/)?.[1]; check('the headline counts the workouts shown', n === (await p.locator(N + '.lw-pill.workout').count()), `${h} ${await p.locator(N + '.lw-pill.workout').count()}`);
    await k('day3'); await p.waitForFunction(() => /If it happens/.test(document.querySelector('.device .lw-detail')?.textContent), null, { timeout: 20000 }).then(() => check('an unsure day shows both plans', true), () => check('an unsure day shows both plans', false)); await k('day3');
    const before = JSON.stringify((await D()).days); await k('try'); await k('b-game'); await k('day2'); await p.waitForTimeout(1200); check('trying does not touch the answers', JSON.stringify((await D()).days) === before); const tried = await h1();
    await k('putback'); await p.waitForTimeout(400); check('put it back leaves the plan as it was', (await h1()) === h, await h1());
    await k('try'); await k('day2'); await p.waitForTimeout(700); await k('keep'); await p.waitForTimeout(700); const brush = (await D()).days[2]; check('keep saves it', !!brush, tried); await p.locator(N + '.kept .link').click(); await p.waitForTimeout(700); check('undo brings the plan back', JSON.stringify((await D()).days) === before && (await h1()) === h, await h1());
    await k('said-sport'); await p.waitForTimeout(300); await k('tennis'); await k('next'); await p.waitForTimeout(1500); check('a corrected sport keeps the week', JSON.stringify((await D()).days) === before && /Match|match/.test(await text()), await text());
    await k('said-week'); await p.waitForTimeout(400); await k('day1'); await k('next'); await p.waitForTimeout(700); check('days can be corrected from the plan and lead back to it', !(await D()).days[1]?.practice && !(await D()).days[1]?.game && /Your week/.test(await text()), JSON.stringify((await D()).days));
    await p.locator(N + '.foot .link').first().click().catch(() => k('start')); await p.waitForTimeout(700); check('the week goes along to Home', (await p.locator(N + '.week-btn .lw-row').count()) >= 7);
    await k('week'); await p.waitForTimeout(500); check('and opens again from there', /fit|full/.test(await h1()));
  },
  async 'no fixed days, leaving, returning'() {
    const { p, k, D, h1, who, plan } = await open(); await who('volleyball', '01252004'); check('an empty week does not go on by itself', (await p.locator(N + '[data-k="next"]').getAttribute('aria-disabled')) === 'true'); await k('free'); await k('next'); await p.waitForTimeout(300); await k('experienced'); await k('none'); await plan(); const a = await h1();
    await p.locator(N + '.top .round').first().click(); await p.waitForTimeout(350); check('back keeps the answer', (await D()).free && /week look/.test(await h1())); await k('next'); await p.waitForTimeout(500); check('and forward has it all again', (await h1()) === a, await h1());
  },
  async 'closed halfway'() {
    const { p, k, D, h1, who } = await open(); await who('soccer', '06032010'); await k('day1'); const a = JSON.stringify((await D()).days); await p.evaluate(() => { location.hash = ''; location.reload(); }); await p.waitForTimeout(300); await p.waitForFunction(() => window.athle); await p.waitForTimeout(300);
    check('closing halfway loses nothing', JSON.stringify((await D()).days) === a && /week look/.test(await h1()), await h1());
  },
  async 'something hurts'() {
    const { p } = await open({}, 'home'), at = async (key) => { await p.evaluate((x) => { athle.H.key = x; athle.H.idea = true; athle.restart(); }, key); await p.waitForSelector(N + '.week-btn .lw-row'); await p.waitForTimeout(400); return { sure: await p.locator(N + '.week-btn .lw-pill.workout').count(), open: await p.locator(N + '.week-btn .lw-pill.held').count() }; };
    for (const key of ['knee', 'sore']) { const n = await at(key); check(`${key}: no workout after today is shown as certain`, n.sure <= 1 && n.open > 0, JSON.stringify(n)); }
    const n = await at('ordinary'); check('without pain the workouts are certain', n.sure > 1 && !n.open, JSON.stringify(n));
  },
  async 'under 13'() { const { p, k } = await open(); await k('next'); await k('soccer'); await k('next'); await p.waitForTimeout(320); for (const d of '06032015') await k('key' + d); check('stops under 13', (await p.locator(N + '[data-k="next"]').count()) === 0 || (await p.locator(N + '[data-k="next"]').getAttribute('aria-disabled')) === 'true', await p.locator(N).innerText()); },
  async 'reduced motion, large text, keyboard'() {
    const { p, k, D, who } = await open({ motion: 'reduced', text: 'big' }); const fits = () => p.evaluate(() => { const b = document.querySelector('.device .page:not(.leaving) .body'); return b.scrollWidth <= b.clientWidth + 1; });
    await who('skiing', '03142009'); check('nothing runs off the side in large text', await fits()); await p.locator(`${N}[data-k="day4"]`).focus(); await p.keyboard.press('Enter'); await p.waitForTimeout(100); check('a day can be set with the keyboard', (await D()).days[4]?.practice === 'weekly'); check('and the focus stays on it', await p.evaluate(() => document.activeElement?.dataset.k === 'day4'));
    const small = await p.evaluate(() => [...document.querySelectorAll('.device .page:not(.leaving) button')].filter((x) => x.offsetHeight < 44 && x.offsetParent).map((x) => `${x.dataset.k ?? x.ariaLabel} ${x.offsetHeight}`)); check('every button is at least 44 points tall', !small.length, small.join(', '));
  },
};
await Promise.all(Object.entries(jobs).map(async ([n, f]) => { try { await f(); } catch (e) { check(n, false, e.message.slice(0, 300)); } }));
await b.close(); process.exit(bad ? 1 : 0);
