// The ways in: R (the rebuilt setup, for comparison), A, B, C, D. They share the questions, the plan page and what follows.
import { h, t, icon, figure, ask, list, dayName, dayShort, dayDate, weekday, clock, set, NOW, nextOn } from './core.js';
import { D, routes, go, back, here, draw, store, value, count, btn, round, link, h1, rich, choice, chip, steps, phone } from './phone.js';
import { F, plans, plan, weekGrid, weekLine, request, answer, sportName, sportMove, birth, W } from './fields.js';

export const CONCEPTS = {
  R: { name: 'Rebuilt setup', first: 'r.welcome' }, A: { name: 'Fast and personal', first: 'a.welcome' }, B: { name: 'Solve my problem first', first: 'b.doors' },
  C: { name: 'Tell ATHLE', first: 'c.say' }, D: { name: 'One page of sentences', first: 'd.welcome' }, E: { name: 'The living week', first: 'e.open' },
};
const logo = () => h('span', { class: 'logo', role: 'img', 'aria-label': 'ATHLE' });
const bar = (i, n) => [phone.trail.length > 1 ? round('back', 'Back', back) : h('span', { class: 'round none' }), n > 1 ? steps(i, n) : h('span'), h('span', { class: 'round none' })];
const note = (text) => { D.note = text; store(); draw(); };
const next = (to) => () => go(typeof to === 'function' ? to() : to);

/** A page with one question. */
const question = (f, i, n, to, o = {}) => () => {
  const q = F[f], ok = q.ok();
  return { top: bar(i(), n()), cls: 'q', body: [h1(q.title()), q.hint?.() && h('p', { class: 'hint' }, q.hint()), q.view(o), f === 'birthday' && ok && small()],
    foot: btn(ok ? t(o.label ?? 'Next') : q.missing(), () => { answer(f); go(to()); }, { off: !ok, k: 'next' }) };
};
export const small = () => h('div', { class: 'small legal' }, h('p', {}, set.lang === 'de' && birth()?.age < 16 ? t('Terms of Use · Privacy Policy') : t('By continuing you agree to the Terms of Use and the Privacy Policy.')), h('p', {}, t('General training information, not medical advice. Talk to your coach or athletic trainer before changing how you train. Stop and tell an adult if something hurts.')));
const lifter = () => D.experience && D.experience !== 'beginner';

// ---- Welcome pages
const welcome = (to, second) => () => ({ cls: 'hello', body: [h('div', { class: 'hello-top' }, logo()), h('div', { class: 'hello-fig' }, figure('goblet-squat'), figure(sportMove('soccer'))), h1(t('Know what to train today.')), h('p', { class: 'hint' }, t('Made for your sport and your next game.')), D.note && h('p', { class: 'note', role: 'status' }, D.note)],
  foot: [btn(t('Get started'), next(to)), second && link(t('I already have an account'), () => note(t('Signing in is not part of this prototype.')))] });

// ---- R: the rebuilt app's own seven pages
const rq = ['birthday', 'sport', 'lifting', 'place', 'days'];
routes['r.welcome'] = welcome('r.birthday', true);
rq.forEach((f, i) => { if (f !== 'days') routes['r.' + f] = question(f, () => i, () => 5, () => 'r.' + rq[i + 1], { live: false }); });
routes['r.days'] = () => { const ok = D.practice.length > 0 || D.free, w = [2, 3, 4, 5, 6, 7, 1];
  const near = D.games.map((g) => g.inDays ?? g), flip = (n) => { D.games = near.includes(n) ? D.games.filter((g) => (g.inDays ?? g) !== n) : [...D.games, n]; store(); draw(); };
  return { top: bar(4, 5), cls: 'q', body: [h1(t('When do you practice?')), h('p', { class: 'hint' }, t('Your workouts go around it.')),
    h('div', { class: 'chips wide' }, w.map((x) => chip(dayShort(nextOn(x)), () => { D.practice = D.practice.includes(x) ? D.practice.filter((y) => y !== x) : [...D.practice, x]; D.free = false; store(); draw(); }, { on: D.practice.includes(x), k: 'wd' + x }))),
    h('div', { class: 'chips' }, chip(t('No fixed days'), () => { D.free = !D.free; D.practice = []; store(); draw(); }, { on: D.free, k: 'free' })),
    h('p', { class: 'lead gap' }, t('Game today or tomorrow?')), h('div', { class: 'chips' }, chip(t('Today'), () => flip(0), { on: near.includes(0) }), chip(t('Tomorrow'), () => flip(1), { on: near.includes(1) }))],
    foot: btn(ok ? t('Build my plan') : t('Pick your days'), () => { answer('week'); go('plan'); }, { off: !ok, k: 'next' }) }; };

// ---- A: only what the first plan needs, and the plan appears while the week is filled in
const aSteps = () => ['birthday', 'sport', 'lifting', ...(lifter() ? ['place'] : []), 'week'];
routes['a.welcome'] = welcome('a.birthday', true);
for (const f of ['birthday', 'sport', 'lifting', 'place', 'week']) routes['a.' + f] = question(f, () => aSteps().indexOf(f), () => aSteps().length, () => { const s = aSteps(), i = s.indexOf(f); return i === s.length - 1 ? 'plan' : 'a.' + s[i + 1]; }, { label: f === 'week' ? 'Show my plan' : 'Next' });

// ---- B: the athlete's reason first
const DOORS = [['train', 'Know what to train today', ['sport', 'birthday', 'lifting', 'around'], 'plan'], ['fit', 'Fit training around my sport', ['sport', 'birthday', 'lifting', 'week'], 'plan'],
  ['compete', 'Get ready for a competition', ['sport', 'event', 'birthday', 'lifting'], 'b.count'], ['develop', 'Understand my development', [], 'b.develop'], ['learn', 'Learn how training works', [], 'b.learn']];
const door = () => DOORS.find((d) => d[0] === D.door) ?? DOORS[0];
routes['b.doors'] = () => ({ cls: 'q', top: [h('span', { class: 'round none' }), logo(), h('span', { class: 'round none' })], body: [h1(t('What would you like help with today?')), h('div', { class: 'options', role: 'radiogroup' }, DOORS.map(([k, n]) => choice(t(n), null, () => { D.door = k; store(); draw(); }, D.door === k, k)))],
  foot: btn(D.door ? t('Next') : t('Pick one'), () => { answer('door'); const d = door(); go(d[2].length ? 'b.' + d[2][0] : d[3]); }, { off: !D.door, k: 'next' }) });
const bNext = (f) => () => { const [, , s, end] = door(), i = s.indexOf(f); return i < 0 || i === s.length - 1 ? end : 'b.' + s[i + 1]; };
for (const f of ['birthday', 'sport', 'lifting', 'week']) routes['b.' + f] = question(f, () => Math.max(0, door()[2].indexOf(f)), () => door()[2].length || 4, bNext(f));
F.around = { title: () => t("What's around today?"), hint: () => t('Practice counts as training.'), ok: () => D.practiceToday != null && D.soon != null, missing: () => t('Answer both'),
  view: () => { const set1 = (v) => { D.practiceToday = v; D.today.addPracticeOn = v ? [0] : []; store(); draw(); }, set2 = (v) => { D.soon = v; D.games = v ? [v === 'today' ? 0 : v === 'tomorrow' ? 1 : +v] : []; store(); draw(); };
    return [h('p', { class: 'lead' }, t('Practice with your team today?')), h('div', { class: 'chips' }, chip(t('Yes'), () => set1(true), { on: D.practiceToday === true, k: 'py' }), chip(t('No'), () => set1(false), { on: D.practiceToday === false, k: 'pn' })),
      h('p', { class: 'lead gap' }, t('Next game or competition?')), h('div', { class: 'chips' }, [['today', 'Today'], ['tomorrow', 'Tomorrow'], ['2', 'In 2 days'], ['3', 'In 3 days'], ['', 'Later or none']].map(([k, n]) => chip(t(n), () => set2(k), { on: D.soon === k, k: 's' + k })))]; } };
routes['b.around'] = question('around', () => 3, () => 4, bNext('around'));
F.event = { title: () => t('When is it?'), ok: () => D.games.length > 0 && !!D.games[0].kind, missing: () => (D.games.length ? t('How much does it matter?') : t('Pick the day')),
  view: () => [h('div', { class: 'days', role: 'radiogroup', 'aria-label': t('When is it?') }, Array.from({ length: 21 }, (_, n) => h('button', { type: 'button', class: 'day', role: 'radio', 'aria-checked': String(D.games[0]?.inDays === n), 'aria-label': dayDate(n), 'data-k': 'ev' + n, on: { click: () => { D.games = [{ inDays: n, kind: D.games[0]?.kind }]; store(); draw(); } } }, h('small', {}, dayShort(n).slice(0, 2)), String(dayDate(n).match(/\d+/)[0])))),
    h('p', { class: 'lead gap' }, t('How much does it matter?')), h('div', { class: 'chips' }, [['league', 'A normal one'], ['big', 'My big one']].map(([k, n]) => chip(t(n), () => { D.games = [{ inDays: D.games[0]?.inDays ?? 11, kind: k }]; store(); draw(); }, { on: D.games[0]?.kind === k, k })))] };
routes['b.event'] = question('event', () => 1, () => 4, bNext('event'));
routes['b.count'] = () => {
  const n = D.games[0].inDays, p = plan({}, Math.min(21, n + 1)), rows = p?.days.slice(0, n + 1) ?? [];
  if (p) value('countdown');
  const last = rows.filter((d) => d.workout && d.workout.type !== 'mobility').at(-1), gap = last ? n - last.inDays : null;
  return { top: bar(3, 4), cls: 'count', body: [h1(n ? t('%@ days to go.', n) : t('%@ today.', W('Event', 'Game'))), h('p', { class: 'hint', 'aria-live': 'polite' }, !p ? weekLine(null) : last ? (gap > 1 ? gap === 2 ? t('Last workout: %@. Then one day without.', last.inDays ? last.name : t('today')) : t('Last workout: %@. Then %@ days without one before it.', last.inDays ? last.name : t('today'), gap - 1) : t('Last workout: %@.', last.inDays ? last.name : t('today'))) : t('No workout before it. Practice is enough.')),
    h('ol', { class: 'road' }, rows.map((d) => h('li', { class: d.game ? 'goal' : d.workout ? 'work' : 'free' }, h('span', { class: 'r-day' }, d.inDays ? dayDate(d.inDays) : t('Today')), h('i', {}), h('span', { class: 'r-what' }, d.game ? W('Event', 'Game') : d.workout ? `${d.workout.title} · ${d.workout.minutes} min` : t('Free'))))),
    !D.practice.length && p && h('button', { type: 'button', class: 'row-btn', 'data-k': 'addweek', on: { click: () => { D.door = 'fit'; go('b.week'); } } }, t('Not in here yet: your practice days'), icon('next', 18))],
    foot: btn(t("Show today's plan"), next('plan'), { off: !p }) };
};
routes['b.develop'] = () => { return { top: bar(0, 1), cls: 'q', body: [h1(t("ATHLE doesn't know you yet.")), h('p', { class: 'hint' }, t('It only says what your own training shows. This is when it starts.')),
  h('dl', { class: 'when' }, [['After your first workout', 'Which muscles worked and when they are ready again'], ['After 14 nights', 'What a normal night is for you (with a watch)'], ['After 4 hard leg days', 'How long your legs need'], ['After 10 rated games', 'What your best games have in common']].map(([a, b]) => [h('dt', {}, t(a)), h('dd', {}, t(b))]))],
  foot: [btn(t('Start with a workout'), () => { D.door = 'train'; go('b.sport'); }), link(t('Something else'), back)] }; };
routes['b.learn'] = () => { // the same invented player twice, once with a game on Saturday and once without
  const ex = (games) => ({ now: { ...NOW, d: 5 }, days: 7, athlete: { id: 'ex', sport: 'soccer', age: 17, experience: 'experienced', place: 'gym', practiceDays: [3], games, phase: 'IN_SEASON', lowerDaysAgo: 8, upperDaysAgo: 3 }, today: {} });
  if (D.guess != null && !D.lesson) Promise.all([ask('plan', ex([{ inDays: 5 }])), ask('plan', ex([]))]).then((l) => { D.lesson = l.map((p) => p.days.filter((d) => d.workout?.items.length && d.workout.type !== 'mobility').map((d) => [d.inDays, d.workout.title, d.workout.minutes])); count.exampleTaps ??= count.taps; store(); draw(); }).catch(() => {});
  const L = D.lesson, day = (n) => dayName(n - 1), names = (l) => list(l.map((x) => day(x[0])));
  return { top: bar(0, 1), cls: 'q', body: [h1(t('Your game is on Saturday. When do your legs work hard?')), h('div', { class: 'options', role: 'radiogroup' }, [[2, null], [4, null]].map(([n]) => choice(day(n), null, () => { D.guess = n; store(); draw(); }, D.guess === n, 'g' + n))),
    L && D.guess != null && h('div', { class: 'answer', 'aria-live': 'polite' }, h('p', { class: 'say' }, L[0].some((x) => x[0] === D.guess) ? t("%@ works. That's where ATHLE puts it.", day(D.guess)) : t('%@ is too close to the game. ATHLE moves it.', day(D.guess))),
      h('ul', { class: 'mini' }, h('li', {}, h('span', {}, t('With the game')), h('b', {}, names(L[0]))), h('li', {}, h('span', {}, t('Without a game')), h('b', {}, names(L[1])))), h('p', { class: 'small' }, t("Leg days in ATHLE's plan for an example player, 17.")))],
    foot: [btn(L ? t('Now with my week') : t('Pick a day'), () => { D.door = 'fit'; go('b.sport'); }, { off: !L, k: 'next' }), link(t('Something else'), back)] };
};

// ---- C: in their own words. D: one page of sentences. Both end in the same lines, so a mistake is fixed by tapping it.
const EXAMPLES = ["I'm a soccer player. I have training Monday through Thursday and a match on Saturday. I'd like to become stronger.", 'I ski race. Practice every Saturday and Sunday, race next Saturday.', "I play basketball and I'm new to the gym."];
routes['c.say'] = () => { const text = D.text ?? '';
  const field = h('textarea', { class: 'say-field', rows: '5', 'aria-label': t('Tell ATHLE about you and your week'), placeholder: t('I play … I practice on … My next game is …'), 'data-k': 'say', on: { input: (e) => { count.typed += Math.max(0, e.target.value.length - (D.text ?? '').length); D.text = e.target.value; store(); const b = phone.el.querySelector('.page:not(.leaving) .foot .btn'); if (b) b.setAttribute('aria-disabled', String(!D.text.trim())); } } }, text); field.value = text;
  return { cls: 'q', top: [phone.trail.length > 1 ? round('back', 'Back', back) : h('span', { class: 'round none' }), logo(), h('span', { class: 'round none' })], body: [h1(t('Tell ATHLE about you and your week.')), field, h('p', { class: 'lead' }, t('For example')), h('div', { class: 'examples' }, EXAMPLES.map((x, i) => h('button', { type: 'button', class: 'example', 'data-k': 'ex' + i, on: { click: () => { D.text = t(x); store(); draw(); } } }, t(x))))],
    foot: [btn(t('Read it'), () => { if (!D.text?.trim()) return phone.el.querySelector('.say-field').focus(); read(); }, { k: 'next' }), link(t('Answer questions instead'), () => (phone.trail.at(-2) === 'd.lines' ? back() : go('d.lines')))] }; };
const DAYS = [['sunday', 'sun', 'sonntag'], ['monday', 'mon', 'montag'], ['tuesday', 'tue', 'tues', 'dienstag'], ['wednesday', 'wed', 'mittwoch'], ['thursday', 'thu', 'thur', 'thurs', 'donnerstag'], ['friday', 'fri', 'freitag'], ['saturday', 'sat', 'samstag'], ['sunday', 'sun', 'sonntag']];
/** Prototype only: the app's own reader (TellParser) takes days, games, kit and goals. Sport, age and experience are read here, and which words were understood. */
export function readMore(text) {
  const s = ' ' + text.toLowerCase().replace(/[’']/g, "'") + ' ', out = { hits: [] }, hit = (m, f) => m && out.hits.push([m, f]);
  const names = SPORT_WORDS.find(([w]) => new RegExp(`[^\\p{L}]${w}s?[^\\p{L}]`, 'u').test(s)); if (names) { out.sport = names[1]; hit(names[0], 'sport'); }
  const age = s.match(/(?:i'm|i am|ich bin|age|aged) (\d\d)[^\d]/) ?? s.match(/(\d\d) (?:years|jahre)/); if (age) { out.age = +age[1]; hit(age[1], 'birthday'); }
  const e = s.match(/new to (?:the )?(?:gym|strength|lifting|weights)[^,.]*|never lifted|neu im (?:gym|kraft\w*)|noch nie kraft\w*/) ? 'beginner' : s.match(/lift (?:regularly|for years)|trainiere regelmäßig/) ? 'experienced' : null; if (e) { out.experience = e; hit((s.match(/new to (?:the )?(?:gym|strength|lifting|weights)|never lifted|neu im \p{L}+|lift regularly/u) ?? [''])[0], 'lifting'); }
  const index = (w) => DAYS.findIndex((d) => d.includes(w)), word = DAYS.flat().sort((a, b) => b.length - a.length).join('|');
  for (const part of s.split(/[.;!]|, (?=(?:race|match|game|and a|spiel|rennen))| and (?:a |my |have a )(?=(?:race|match|game))| und (?:ein |am \p{L}+ )?(?=(?:spiel|rennen))/u)) {
    const game = /match|game|race|meet|spiel(?!e )|rennen|wettkampf/.test(part) && !/i (?:ski )?race[^\p{L}]*$/u.test(part.trim()), days = new Set();
    for (const m of part.matchAll(new RegExp(`(${word})s?\\s*(?:through|to|until|bis|-|–)\\s*(${word})`, 'g'))) { out.range = true; for (let k = index(m[1]) || 7, g = 0; g < 7; g++) { days.add(k % 7); if (k % 7 === index(m[2]) % 7) break; k++; } hit(m[0].trim(), 'week'); }
    for (const m of part.matchAll(new RegExp(`(?<![\\p{L}])(${word})s?(?![\\p{L}])`, 'gu'))) { days.add(index(m[1]) % 7); hit(m[0], 'week'); }
    if (!days.size) continue;
    if (game) out.game = [...days].map((d) => d + 1); else out.practice = [...days].map((d) => d + 1);
    if (/every|jeden|jede/.test(part)) { out.every = true; if (game) out.everyGame = true; }
  }
  return out;
}
const SPORT_WORDS = [['ski race', 'skiing'], ['skiing', 'skiing'], ['ski', 'skiing'], ['skirennen', 'skiing'], ['soccer', 'soccer'], ['fußball', 'soccer'], ['basketball', 'basketball'], ['volleyball', 'volleyball'], ['tennis', 'tennis'], ['handball', 'team-handball'], ['swim', 'swimming-diving'], ['swimming', 'swimming-diving'], ['schwimmen', 'swimming-diving'], ['football', 'football'], ['track', 'track-and-field'], ['leichtathletik', 'track-and-field'], ['wrestling', 'wrestling'], ['rowing', 'rowing'], ['hockey', 'ice-hockey'], ['lacrosse', 'lacrosse']];
async function read() {
  const r = readMore(D.text); D.read = { hits: r.hits, open: [], wait: true }; D.said = []; go('d.lines');
  if (r.sport) D.sport = r.sport; if (r.experience) D.experience = r.experience; if (r.age) D.read.age = r.age;
  const days = new Set(), games = new Set(); let every = !!r.every;
  try { // the app's own reader finds the days, the games, the kit and the goals
    for (const c of (await ask('tell', { now: NOW, text: D.text })).proposals ?? []) {
      if (c.kind === 'practice' && c.happening) for (let i = 0; i < c.length; i++) days.add(weekday(c.inDays + i));
      if (c.kind === 'practiceDays') { c.days.forEach((d) => days.add(d)); every = true; }
      if (c.kind === 'game') games.add(c.inDays);
      if (c.kind === 'equipment' && c.values.length) { D.place = 'home'; D.extras = c.values; }
      if (c.kind === 'goals') D.goals = c.values;
    }
  } catch { /* the lines work without it */ }
  if (r.range) r.practice?.forEach((d) => days.add(d)); // "through" is not in the app's reader yet
  D.practice = [...days]; D.games = [...games].sort((a, b) => a - b).map((n) => ({ inDays: n })); if (every && D.games.length === 1 && r.everyGame) D.weekly = true;
  D.weekSure = every || !days.size; D.active = null; D.read.wait = false; store(); if (here() === 'd.lines') draw();
}
routes['d.welcome'] = welcome('d.lines', true);
const LINES = ['sport', 'birthday', 'lifting', 'week'];
const known = (f) => F[f].ok() && (f !== 'week' || D.weekSure !== false);
const label = { sport: 'Sport', birthday: 'Birthday', lifting: 'Strength training', place: 'Place', week: 'Your week' };
routes['d.lines'] = () => {
  if (D.read?.wait) return { cls: 'lines', top: [round('back', 'Back', back), h('span', { class: 'top-t' }, t('Is this right?')), h('span', { class: 'round none' })], body: [h('p', { class: 'hint', role: 'status' }, t('Working it out.'))] };
  const lines = lifter() ? ['sport', 'birthday', 'lifting', 'place', 'week'] : LINES, open = lines.filter((f) => !known(f)), typed = !!D.read, act = (D.active ??= open[0] ?? (D.done ? null : 'week'));
  const all = !open.length, set1 = (f) => { D.active = f; store(); draw(); };
  const mark = () => { let s = D.text, out = []; const hits = D.read.hits.map((x) => x[0]).filter(Boolean).sort((a, b) => b.length - a.length); const re = hits.length ? new RegExp(`(${hits.map((x) => x.replace(/[.*+?^${}()|[\]\\]/g, '\\$&')).join('|')})`, 'gi') : null; s.split(re ?? /$^/).forEach((x) => out.push(hits.some((q) => q.toLowerCase() === x?.toLowerCase()) ? h('mark', {}, x) : x)); return h('p', { class: 'own' }, out, h('button', { type: 'button', class: 'link', on: { click: back } }, t('Edit'))); };
  const row = (f) => h('button', { type: 'button', class: `sentence${f === act ? ' now' : ''}${known(f) ? '' : ' open'}`, 'aria-expanded': String(f === act), 'data-k': 'l-' + f, on: { click: () => set1(f) } }, h('span', {}, f === 'birthday' && !F.birthday.ok() && D.read?.age ? rich(t("I'm **%@**.", D.read.age)) : known(f) || (f === 'week' && F.week.ok()) ? rich(F[f].line()) : t(label[f])), known(f) && f !== act && icon('edit', 16));
  requestAnimationFrame(() => phone.el.querySelector('.page:not(.leaving) .sentence.now')?.scrollIntoView({ block: 'nearest' }));
  const q = act && F[act], sure = act === 'week' && typed && D.weekSure === false && F.week.ok();
  return { cls: 'lines', top: [phone.trail.length > 1 ? round('back', 'Back', back) : h('span', { class: 'round none' }), h('span', { class: 'top-t' }, typed ? t('Is this right?') : t('About you')), h('span', { class: 'round none' })],
    body: [h('h1', { class: 'sr', tabindex: '-1' }, typed ? t('Is this right?') : t('About you')), typed && !D.said?.length && mark(), h('div', { class: 'sentences' }, lines.map(row)), !typed && !D.sport && link(t('Or say it in one go'), () => go('c.say')), typed && D.goals.length > 0 && h('p', { class: 'small' }, t('Goal noted. It starts to count once ATHLE knows your season.'))],
    foot: [act && h('section', { class: 'dock', 'aria-label': t(label[act]) }, h('p', { class: 'dock-t' }, q.title()), act === 'birthday' && h('p', { class: 'hint' }, q.hint()), q.view({ weekly: !typed }), act === 'birthday' && q.ok() && small(), sure && h('p', { class: 'lead' }, t('Is every week like this?'))),
      sure ? h('div', { class: 'two-btn' }, btn(t('Yes, every week'), () => { D.weekly = D.games.length === 1 && (D.games[0].inDays ?? D.games[0]) < 7; /* a tournament in two weeks is not a weekly one */ D.weekSure = true; D.active = null; D.done = true; answer('week'); store(); draw(); }), btn(t('Only this week'), () => { D.weekSure = true; D.active = null; D.done = true; answer('week'); store(); draw(); }, { cls: 'glass' }))
        : btn(all && (act === 'week' || !act) ? t('Show my plan') : F[act]?.ok() ? t('Next') : q.missing(), () => { if (act) answer(act); if (all && (act === 'week' || !act)) return go('plan'); const rest = lines.filter((f) => !known(f) && f !== act); set1(rest[0] ?? 'week'); }, { off: !!act && !F[act].ok(), k: 'next' })] };
};

// ---- The first plan: what to do, why, the week, and trying a change before keeping it
const TRIES = (p) => [p?.days[0].practice && ['off', 'Practice is off today', { practice: 'off', addPracticeOn: undefined }], p?.today && p.today.minutes > 15 && ['short', 'Only 15 minutes', { minutes: 15 }], p?.today && D.place === 'gym' && ['nogym', "Can't get to the gym", { noGym: true }],
  p?.days.slice(1, 7).some((d) => d.game) && ['game', '%@ is moved a day earlier', { gameEarlier: true }], !p?.days.slice(0, 7).some((d) => d.game) && ['add', '%@ tomorrow', { gameAdded: true }]].filter(Boolean);
const tried = {};
function attempt(k, change) {
  const body = request(change.gameEarlier || change.gameAdded ? {} : change);
  if (change.gameEarlier) { const i = body.athlete.games.findIndex((g) => g.inDays > 0); body.athlete.games = body.athlete.games.map((g, j) => (j === i ? { ...g, inDays: g.inDays - 1 } : g)); if (body.athlete.gameWeekday) body.athlete.gameWeekday = ((body.athlete.gameWeekday + 5) % 7) + 1; }
  if (change.gameAdded) body.athlete.games = [{ inDays: 1 }, ...body.athlete.games];
  const key = set.lang + JSON.stringify(body);
  if (!tried[key]) { tried[key] = { wait: true }; ask('plan', body).then((p) => { tried[key] = p; draw(); }).catch((e) => { console.error(e); delete tried[key]; }); }
  return tried[key].wait ? null : [tried[key], body];
}
export const main = (w) => w?.items.find((i) => i.main) ?? w?.items.find((i) => !i.warmUp) ?? w?.items[0];
export function dayCard(p, { start, other } = {}) {
  const w = p.today, d = w ? null : p.days.slice(1).find((x) => x.workout && x.workout.type !== 'mobility'), s = w ?? d?.workout;
  if (!s) return h('section', { class: 'aura calm' }, h('p', { class: 'a-title wide' }, p.page.title), h('p', { class: 'a-line' }, p.page.line));
  return h('section', { class: 'aura training' }, h('p', { class: 'a-small' }, w ? `${t('Today')} · ${dayName(0)}` : `${t('Your first workout')} · ${d.name}, ${d.date}`),
    h('div', { class: 'a-main' }, h('div', {}, h('p', { class: 'big' }, String(s.minutes), h('small', {}, ' min')), h('p', { class: 'a-title' }, s.title)), figure(main(s)?.slug)), h('p', { class: 'a-line' }, w ? p.page.line : s.reasons.map((r) => r.line).slice(0, 2).join(' ')),
    start && btn(p.page.button, start, { k: 'start' }), other && w && p.page.otherRow && link(p.page.otherRow, other));
}
routes.plan = () => {
  const p = plan({}); if (p) { value('plan'); if (!D.planAt) { D.planAt = count.taps; } }
  const shown = p ?? plans.last, w = p?.today, tryIt = D.trying && TRIES(p).find((x) => x[0] === D.trying), res = tryIt && attempt(tryIt[0], tryIt[2]);
  const season = p?.today?.codes?.includes('SEASON_UNKNOWN') || !D.phase;
  if (!p) return { top: bar(0, 1).with(1, h('span', { class: 'top-t' }, t('Your plan'))), body: [h('p', { class: 'hint', role: 'status' }, plans.failed ? weekLine(null) : t('Working it out.'))] };
  return { cls: 'plan', top: [round('back', 'Back', back), h('span', { class: 'top-t' }, t('Your plan')), h('span', { class: 'round none' })],
    body: [h1(w ? t('This fits you today.') : p.days[0].practice ? t('%@ is your training today.', p.words.Practice) : p.page.title), dayCard(p, { other: p.other && D.concept !== 'x' ? () => { D.today.noGym = true; store(); draw(); } : null }),
      w && h('ul', { class: 'why' }, w.reasons.slice(0, 3).map((r) => h('li', {}, r.line))),
      D.concept !== 'R' && [h('h2', {}, t('Your next 7 days')), weekGrid(p), h('p', { class: 'g-line' }, rich(weekLine(p)))],
      TRIES(p).length > 0 && D.concept !== 'R' && [h('h2', {}, t('What if…')), h('div', { class: 'chips' }, TRIES(p).map(([k, n]) => chip(t(n, p.words.Event), () => { D.trying = D.trying === k ? null : k; store(); draw(); requestAnimationFrame(() => phone.el.querySelector('.page:not(.leaving) .try')?.scrollIntoView({ block: 'nearest', behavior: 'smooth' })); }, { on: D.trying === k, k: 't' + k }))),
        tryIt && h('section', { class: 'try', 'aria-live': 'polite' }, !res ? h('p', { class: 'hint' }, t('Working it out.')) : [compare(p, res[0]), same(p, res[0]) ? btn(t('OK'), () => { D.trying = null; store(); draw(); }, { cls: 'glass' }) : h('div', { class: 'two-btn' }, btn(t('Put it back'), () => { D.trying = null; store(); draw(); }, { cls: 'glass' }), btn(t('Keep it'), () => { keep(tryIt[2], res[1]); }))])],
      D.kept && !D.trying && h('p', { class: 'kept', role: 'status' }, icon('check', 18), t('Kept.'), link(t('Undo'), () => { Object.assign(D, JSON.parse(D.kept)); D.kept = null; store(); draw(); })),
      season && D.concept !== 'R' && [h('h2', {}, t('Not known yet')), h('button', { type: 'button', class: 'row-btn', 'aria-expanded': String(!!D.askSeason), 'data-k': 'season', on: { click: () => { D.askSeason = !D.askSeason; store(); draw(); } } }, t('Is your season on right now?'), h('span', { class: 'push' }, t('Until then, workouts stay short.'))),
        D.askSeason && h('div', { class: 'chips' }, [['IN_SEASON', 'Yes'], ['PRE_SEASON', 'It starts soon'], ['OFF_SEASON', 'No']].map(([k, n]) => chip(t(n), () => { D.phase = k; D.askSeason = false; store(); draw(); }, { on: D.phase === k, k })))]],
    foot: w && w.type === 'afterPractice' && p.days[0].practice && D.concept !== 'R' ? [btn(t('Remind me after %@', p.words.practice), () => { D.remind = 'after'; phone.finish(); }, { k: 'later' }), link(t('Start now'), () => go('safe'))] : w ? btn(p.page.button, () => go('safe'), { k: 'start' }) : (() => { const d = p.days.slice(1).find((x) => x.workout && x.workout.type !== 'mobility'); return [btn(d ? t('Remind me on %@', d.name) : t('Done for now'), () => { D.remind = d?.name; phone.finish(); }, { k: 'start' }), link(p.page.button, () => { D.easy = true; go('safe'); })]; })() };
};
function keep(change, body) {
  D.kept = JSON.stringify({ today: D.today, games: D.games }); D.trying = null;
  if (change.gameEarlier || change.gameAdded) D.games = body.athlete.games; else D.today = { ...D.today, ...change };
  store(); draw();
}
/** Before and after, only where they differ. Both sides come from the planner. */
const rowsOf = (a, b) => {
  const say = (d) => [d.game && W('Event', 'Game'), d.practice && W('Practice', 'Practice'), d.workout && d.workout.type !== 'mobility' && `${d.workout.title} · ${d.workout.minutes} min`].filter(Boolean).join(' + ') || t('Free');
  const rows = a.days.slice(0, 8).map((d, i) => [d.inDays ? d.name : t('Today'), say(d), say(b.days[i])]).filter(([, x, y]) => x !== y);
  return rows;
};
const same = (a, b) => !rowsOf(a, b).length;
export function compare(a, b) {
  const cut = rowsOf(a, b);
  return cut.length ? h('table', { class: 'cmp' }, h('caption', { class: 'sr' }, t('What changes')), cut.map(([d, x, y]) => h('tr', {}, h('th', { scope: 'row' }, d), h('td', {}, h('span', { class: 'was' }, x), h('span', { class: 'sr' }, ` ${t('becomes')} `), h('span', { class: 'arrow', 'aria-hidden': 'true' }, ' → '), h('span', { class: 'now' }, y.replace(/ (?=\S+ min)/g, '\u00a0').replace(/ min/g, '\u00a0min')))))) : h('p', { class: 'say' }, t('Nothing changes. Your week already fits that.'));
}

// ---- Before the workout: the two safety questions. Nothing is chosen in advance, nothing can be skipped.
const AREAS = [['head', 'Head'], ['chest', 'Chest'], ['shoulder', 'Shoulder'], ['back', 'Upper or lower back'], ['hip', 'Hip'], ['knee', 'Knee'], ['ankle', 'Ankle or foot']];
routes.safe = () => {
  const s = (D.safe ??= {}), done = s.pain != null && s.ill != null && (!s.pain || s.area);
  const pick = (k, v) => { s[k] = v; if (k === 'pain' && !v) delete s.area; store(); draw(); };
  const group = (q, sub, k, opts) => h('div', { class: 'ask', role: 'radiogroup', 'aria-label': q }, h('p', { class: 'ask-q' }, q), sub && h('p', { class: 'ch-sub' }, sub), h('div', { class: 'seg' }, opts.map(([v, n]) => h('button', { type: 'button', role: 'radio', 'aria-checked': String(s[k] === v), 'data-k': k + v, on: { click: () => pick(k, v) } }, n))));
  return { cls: 'q', top: [round('back', 'Back', back), h('span', { class: 'top-t' }, t('Before you start')), h('span', { class: 'round none' })],
    body: [h1(t('Anything wrong today?')), group(t('Does anything hurt?'), t('Not normal sore muscles.'), 'pain', [[false, t('No')], [true, t('Yes')]]),
      s.pain && h('div', {}, h('p', { class: 'lead' }, t('Where does it hurt?')), h('div', { class: 'chips' }, AREAS.map(([k, n]) => chip(t(n), () => pick('area', k), { on: s.area === k, k })))),
      group(t('Are you sick, or told to rest?'), t('By a doctor, athletic trainer or coach.'), 'ill', [['no', t('No')], ['unsure', t('Not sure')], ['yes', t('Yes')]])],
    foot: btn(done ? t('Next') : t('Answer both questions first.'), () => { answer('safety'); if (s.pain || s.ill !== 'no') go('held'); else go('set'); }, { off: !done, k: 'next' }) };
};
routes.held = () => {
  const s = D.safe, extra = { checkedIn: true, illness: s.ill, ...(s.pain ? { pain: [s.area], painLevel: 'some' } : {}) }, body = request(extra), k = set.lang + JSON.stringify(body);
  if (!tried[k]) { tried[k] = { wait: true }; ask('plan', body).then((p) => { tried[k] = p; draw(); }).catch((e) => { console.error(e); delete tried[k]; }); }
  const p = tried[k], hm = p.home;
  return { cls: 'q', top: [round('back', 'Back', back), h('span', { class: 'round none' })], body: p.wait ? [h('p', { class: 'hint' }, t('Working it out.'))] : [h1(hm.title), hm.line && h('p', { class: 'hint' }, hm.line), s.pain && h('p', { class: 'note' }, t("Your team can't see this. Tell your coach yourself.")), p.today && [dayCard({ ...p, page: { ...p.page, line: t('We changed it. It leaves out what hurts.') } })]],
    foot: p.wait ? null : p.today ? [btn(t('Start'), () => { D.eased = true; go('set'); }), link(t('Not today'), () => phone.finish())] : btn(t('Done for today'), () => phone.finish()) };
};
/** The number big, its unit small. */
export const amount = (a = '') => (/^\d+$/.test(a) ? [a, h('small', {}, ' ' + t('reps'))] : /^\d+/.test(a) ? [a.match(/^\d+/)[0], h('small', {}, a.replace(/^\d+/, ''))] : [a]);
routes.set = () => {
  const p = plans.now ?? plans.last, w = D.easy ? p?.easy : p?.today, items = w?.items ?? [], i = items[0] ?? {}, on = D.setDone;
  return { cls: 'set', top: [round('close', 'Stop', () => phone.finish()), h('span', { class: 'top-t' }, t('%@ of %@', items.indexOf(i) + 1, items.length)), h('span', { class: 'round none' })],
    body: [h('div', { class: 'set-fig' }, figure(i.slug)), h1(i.name ?? ''), h('p', { class: 'big' }, ...amount(i.amount)), h('p', { class: 'hint' }, i.effort || i.why || ''), on && h('p', { class: 'kept', role: 'status' }, icon('check', 18), t('Saved.'), link(t('Undo'), () => { D.setDone = false; store(); draw(); }))],
    foot: on ? [btn(t('Finish (skips ahead in this prototype)'), () => phone.finish())] : [btn(t('Done'), () => { D.setDone = true; count.setAt ??= performance.now(); count.setTaps ??= count.taps; store(); draw(); }), link(t('Something hurts'), () => { D.safe = { pain: true }; go('safe'); })] };
};
