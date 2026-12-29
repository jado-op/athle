// E: the living week. One week stays with the athlete from the first page into Home. It is asked about, it answers, it can be tried out.
import { h, t, icon, figure, ask, list, dayName, dayDate, weekday, set, NOW } from './core.js';
import { D, routes, go, back, draw, store, value, count, btn, round, link, h1, rich, chip, steps, phone } from './phone.js';
import { F, plans, request, answer, sportName, birth, W, weekLine } from './fields.js';
import { readMore, small, main } from './flows.js';
import { week, dayRow, painting, paint, flow, touched } from './week.js';
import { POSITIONS } from './sports.js';
import { WORDS } from './words.js';

const none = () => h('span', { class: 'round none' }), page = () => phone.el.querySelector('.page:not(.leaving)');
const top = (mid) => [phone.trail.length > 1 ? round('back', 'Back', () => (D.draft ? stopTrying() : back())) : none(), mid ?? h('span'), none()];
const up = () => page().querySelector('.body')?.scrollTo({ top: 0 });
const redraw = () => { store(); flow(() => draw('none')); };

// ---- What the athlete said about the week. The planner's request is worked out from it, never the other way round.
const model = () => D.draft ?? (D.days ??= {}, D.later ??= [], D);
const day = (m, n) => m.days[n] ?? {};
const put = (m, n, change) => { const x = { ...day(m, n), ...change }; for (const k of Object.keys(x)) if (!x[k]) delete x[k]; if (Object.keys(x).length) m.days[n] = x; else delete m.days[n]; D.free = false; };
const each = (m, k, v) => [0, 1, 2, 3, 4, 5, 6].filter((n) => day(m, n)[k] === v);
function sync(m) {
  const practice = [...each(m, 'practice', 'weekly'), ...each(m, 'practice', 'skip')].map((n) => weekday(n)), weekly = each(m, 'game', 'weekly');
  const games = [...each(m, 'game', 'once'), ...weekly.slice(1), ...m.later].map((inDays) => ({ inDays })), add = each(m, 'practice', 'once'), skip = each(m, 'practice', 'skip');
  return { practice, games, gameWeekday: weekly.length ? weekday(weekly[0]) : undefined, today: { ...m.today, addPracticeOn: add.length ? add : undefined, skipPracticeOn: skip.length ? skip : undefined } };
}
const settle = () => { Object.assign(D, { weekly: false }, sync(D)); store(); };
const body = (m, over) => { const s = sync(m), b = request(); return { ...b, athlete: { ...b.athlete, practiceDays: [...s.practice].sort(), games: s.games, gameWeekday: s.gameWeekday }, today: { ...s.today, ...over } }; };

const got = new Map(); let wanted, wait;
/** The planner's answer for this week, or nothing yet. Only the newest question is asked; an answer is kept with its own question. */
function planOf(m, over) {
  const b = body(m, over), k = JSON.stringify([set.lang, b]), hit = got.get(k);
  if (hit) return hit.failed ? null : hit;
  const send = () => ask('plan', b).then((p) => { got.set(k, p); plans.failed = false; if (page()?.classList.contains('living')) redraw(); }).catch((e) => { console.error(e); plans.failed = true; got.set(k, { failed: true }); setTimeout(() => got.delete(k), 3000); if (page()?.classList.contains('living')) draw('none'); });
  if (over) { if (!asking.has(k)) { asking.add(k); send().finally(() => asking.delete(k)); } return null; }
  if (wanted !== k) { wanted = k; clearTimeout(wait); wait = setTimeout(send, 130); }
  return null;
}
const asking = new Set();
const lift = (p, n) => { const w = p?.days[n]?.workout; return w && w.type !== 'mobility' ? w : null; };
const say = (w) => (w ? `${w.title} · ${w.minutes} min` : '');
const words = () => { const [practice, Practice, event, Event] = WORDS[D.sport]?.[set.lang === 'de' ? 'de' : 'en'] ?? ['practice', 'Practice', 'game', 'Game']; return { practice, Practice, event, Event }; };

/** The rows of the week: what was said, what was only read, and what the planner puts between. `was` is the plan before a try. */
function rows(m, p, { was, reads } = {}) {
  const w = words(), out = Array.from({ length: 7 }, (_, n) => {
    const x = day(m, n), a = lift(p, n), b = was && lift(was, n), moved = was && p && say(a) !== say(b);
    return { n, words: w, practice: reads?.practice.includes(n) ? 'read' : x.practice === 'skip' ? null : x.practice === 'maybe' ? 'maybe' : x.practice ? 'yes' : null, game: reads?.games.includes(n) ? 'read' : x.game ? 'yes' : null,
      workout: a, changed: moved && !!a, was: moved && b ? say(b) : x.practice === 'skip' ? w.Practice : null, tail: tail(x), open: D.openDay === n };
  });
  for (const n of [...m.later, ...(reads?.games.filter((g) => g > 6) ?? [])].sort((a, b) => a - b)) out.push({ n, later: true, words: w, game: m.later.includes(n) ? 'yes' : 'read', open: D.openDay === n, tail: m.later.includes(n) ? t('once') : null });
  return out;
}
const tail = (x) => (x.practice === 'maybe' ? t('not sure') : x.practice === 'skip' ? t('off') : x.practice === 'once' || (x.game === 'once' && !x.practice) ? t('once') : x.practice === 'weekly' || x.game === 'weekly' ? t('weekly') : null);

// ---- The first page: the logo's dots become the week
const next = (to) => () => go(to);
routes['e.open'] = () => ({ cls: 'living e-open', body: [h('div', { class: 'e-name' }, h('span', { class: 'logo', role: 'img', 'aria-label': 'ATHLE' })), week(rows({ days: {}, later: [] }), { hidden: true }), h1(t('Your week comes first. Training fits around it.')), D.note && h('p', { class: 'note', role: 'status' }, D.note)],
  foot: [btn(t('Start with your sport'), next('e.sport'), { k: 'next' }), link(t('I already have an account'), () => { D.note = t('Signing in is not part of this prototype.'); draw('none'); })] });

// ---- Who is it for: one question a page, everything already said stays in reach above it
const SHORT = { sport: () => [sportName(), D.position && POSITIONS[D.sport]?.find((x) => x[0] === D.position)?.[set.lang === 'de' ? 2 : 1]].filter(Boolean).join(', '), birthday: () => (birth()?.age ? t('%@ years', birth().age) : ''), lifting: () => ({ beginner: t('New to lifting'), intermediate: t('Knows the basics'), experienced: t('Lifts regularly') })[D.experience], place: () => ({ gym: t('Gym'), home: t('At home'), none: t('No equipment') })[D.place] };
const chipFor = (k, name, on) => h('button', { type: 'button', 'data-k': 'said-' + k, 'aria-label': `${name}, ${t('Edit')}`, on: { click: on } }, name, icon('edit', 13));
const saidBar = (keys, more) => { const on = keys.filter((k) => F[k].ok()); return on.length > 0 && h('div', { class: 'said', role: 'group', 'aria-label': t('What you said') }, more, on.map((k) => chipFor(k, SHORT[k](), () => { D.fix = k; go('e.fix'); }))); };
const asks = (f, to, before = []) => () => { const q = F[f], ok = q.ok();
  return { cls: 'living q', top: top(h('span', { class: 'top-t' })), body: [saidBar(before), h1(q.title()), q.hint?.() && h('p', { class: 'hint' }, q.hint()), q.view(), f === 'birthday' && ok && small()],
    foot: btn(ok ? t('Next') : q.missing(), () => { answer(f); go(to); }, { off: !ok, k: 'next' }) }; };
routes['e.sport'] = asks('sport', 'e.birthday');
routes['e.birthday'] = asks('birthday', 'e.week', ['sport']);
/** Correcting an earlier answer never loses the place: Done comes back to where the athlete was. */
routes['e.fix'] = () => { const q = F[D.fix], ok = q.ok(), pos = D.fix === 'sport' && POSITIONS[D.sport];
  if (D.position && !POSITIONS[D.sport]?.some((x) => x[0] === D.position)) D.position = undefined;
  return { cls: 'living q', top: top(h('span', { class: 'top-t' }, t('Change your answer'))), body: [h1(q.title()), q.view(), pos && positions()], foot: btn(ok ? t('Done') : q.missing(), () => { settle(); back(); }, { off: !ok, k: 'next' }) }; };
const positions = () => h('div', { class: 'more' }, h('p', { class: 'lead' }, t('Your position or discipline')), h('p', { class: 'hint' }, t('You can leave this open.')), h('div', { class: 'chips' }, POSITIONS[D.sport].map(([k, en, de]) => chip(set.lang === 'de' ? de : en, () => { D.position = D.position === k ? undefined : k; store(); draw(); }, { on: D.position === k, k: 'pos-' + k }))));

// ---- The week. Practice or game in the hand, then tap a day or draw down the days
const brush = () => (D.brush ??= 'practice');
/** A tap puts it in or takes it out. While trying, a weekly practice is only off this once and comes back as it was. */
function mark(n, on) {
  const m = model(), k = brush(), now = day(m, n)[k], was = D.draft && D.days[n]?.[k]; on ??= !now || now === 'skip';
  put(m, n, { [k]: on ? (was && was !== 'skip' ? was : k === 'practice' && !D.draft ? 'weekly' : 'once') : D.draft && k === 'practice' && now === 'weekly' ? 'skip' : null });
}
const press = { pressed: (d) => !!day(model(), d.n)[brush()] && day(model(), d.n)[brush()] !== 'skip', on: (d) => { if (d.later) { D.openDay = D.openDay === d.n ? null : d.n; return redraw(); } mark(d.n); if (!D.draft) settle(); D.openDay = null; redraw(); } };
const openTail = (d) => { D.openDay = D.openDay === d.n ? null : d.n; redraw(); };
const tools = (extra) => h('div', { class: 'tools' }, h('div', { class: 'brush', role: 'radiogroup', 'aria-label': t('What are you adding?') }, [['practice', words().Practice], ['game', words().Event]].map(([k, n]) => h('button', { type: 'button', role: 'radio', class: 'tool ' + k, 'aria-checked': String(brush() === k), 'data-k': 'b-' + k, on: { click: () => { D.brush = k; D.openDay = null; store(); draw('none'); } } }, h('i', {}), n))), extra);
/** What one day can be. Opened from the word at its end. */
function options(d) {
  const m = model(), x = day(m, d.n), name = dayName(d.n), w = words(), pick = (k, v) => () => { if (d.later) m.later = m.later.filter((y) => y !== d.n); else put(m, d.n, { [k]: v }); D.openDay = null; if (!D.draft) settle(); redraw(); }, c = (k, v, label) => chip(label, pick(k, v), { on: x[k] === v, k: `o-${k}-${v}` });
  if (d.later) return [h('div', { class: 'chips' }, chip(t('Remove'), pick(), { pressed: false, k: 'o-remove' }))];
  return [x.practice && [h('p', { class: 'small-t' }, w.Practice), h('div', { class: 'chips' }, c('practice', 'weekly', t('Every %@', name)), c('practice', 'once', t('Only this one')), c('practice', 'maybe', t('Not sure yet')), (D.days[d.n]?.practice === 'weekly') && c('practice', 'skip', t('Off this week')), chip(t('Remove'), pick('practice', null), { pressed: false, k: 'o-practice-no' }))],
    x.game && [h('p', { class: 'small-t' }, w.Event), h('div', { class: 'chips' }, c('game', 'once', t('Only this one')), c('game', 'weekly', t('Every %@', name)), chip(t('Remove'), pick('game', null), { pressed: false, k: 'o-game-no' }))]];
}
const empty = (m) => !Object.keys(m.days).length && !m.later.length;
/** What is in the week so far, in counts. No training is promised before the planner knows enough. */
function summary(m) {
  if (D.free) return t('No fixed days. The whole week is open.');
  if (empty(m)) return ' ';
  const n = (k) => [0, 1, 2, 3, 4, 5, 6].filter((d) => ['weekly', 'once'].includes(day(m, d)[k])).length, p = n('practice'), g = n('game'), one = (c, w) => c && t(c === 1 ? '%@ on 1 day' : '%@ on %@ days', w, c);
  return [one(p, words().Practice), one(g, words().Event), m.later.length > 0 && `${words().Event}: ${list(m.later.map((d) => dayDate(d)))}`].filter(Boolean).join(' · ');
}
const adding = () => h('div', { class: 'cal' }, h('p', { class: 'lead' }, t('When is it?')), h('div', { class: 'days' }, Array.from({ length: 35 }, (_, i) => 7 + i).map((n) => h('button', { type: 'button', class: 'day', 'aria-pressed': String(model().later.includes(n)), 'aria-label': dayDate(n), 'data-k': 'ev' + n, on: { click: () => { const m = model(); m.later = m.later.includes(n) ? m.later.filter((x) => x !== n) : [...m.later, n].sort((a, b) => a - b); D.free = false; D.adding = false; if (!D.draft) settle(); redraw(); } } }, h('small', {}, dayDate(n).split(/[ ,.]+/)[0].slice(0, 2)), String(dayDate(n).match(/\d+/)[0])))));
routes['e.week'] = () => { const m = model(), r = D.read && !D.read.wait ? D.read : null, ok = !empty(m) || D.free;
  if (D.saying) return telling();
  const later = h('button', { type: 'button', class: 'plain', 'data-k': 'later-game', 'aria-expanded': String(!!D.adding), on: { click: () => { D.adding = !D.adding; redraw(); page().querySelector('.cal')?.scrollIntoView({ block: 'nearest' }); } } }, icon('plus', 16), t('%@ after this week', words().Event));
  return { cls: 'living e-week', top: top(saidBar(['sport', 'birthday'])), body: [h1(t('What does your week look like?')), week(rows(m, null, { reads: r }), { painting: true, press, tail: openTail, detail: options }), h('div', { class: 'under' }, later, empty(m) && !r && h('button', { type: 'button', class: 'plain', 'aria-pressed': String(!!D.free), 'data-k': 'free', on: { click: () => { D.free = !D.free; store(); draw('none'); } } }, D.free && icon('check', 16), t('No fixed days'))), D.adding && adding()],
    foot: r ? reading(r) : [h('p', { class: 'g-line', 'aria-live': 'polite' }, summary(m)), tools(h('button', { type: 'button', class: 'tool say-it', 'data-k': 'sayit', on: { click: () => { D.saying = true; redraw(); phone.el.querySelector('.say-field')?.focus(); } } }, t('Say it'))), btn(!ok ? t('Tap your days') : phone.trail.at(-2) === 'e.plan' ? t('Done') : t('Next'), () => { settle(); answer('week'); D.brush = 'practice'; phone.trail.at(-2) === 'e.plan' ? back() : go('e.around'); }, { off: !ok, k: 'next' })] }; };

// ---- In their own words. What was read is drawn hollow and only counts once the athlete says yes
function telling() {
  const field = h('textarea', { class: 'say-field', rows: '3', 'aria-label': t('Your week in your own words'), placeholder: t('Practice Tuesday and Thursday, game on Saturday.'), 'data-k': 'say', on: { input: (e) => { count.typed += Math.max(0, e.target.value.length - (D.text ?? '').length); D.text = e.target.value; store(); page().querySelector('.foot .btn')?.setAttribute('aria-disabled', String(!D.text.trim())); } } }, D.text ?? ''); field.value = D.text ?? '';
  return { cls: 'living e-week', top: top(saidBar(['sport', 'birthday'])), body: [h1(t('What does your week look like?')), week(rows(model()))],
    foot: [field, h('div', { class: 'two-btn' }, btn(t('Cancel'), () => { D.saying = false; redraw(); }, { cls: 'glass' }), btn(t('Read it'), () => (D.text?.trim() ? listen() : field.focus()), { k: 'read' }))] };
}
async function listen() {
  const r = readMore(D.text), practice = new Set(), games = new Set(); let every = !!r.every, kit, unread = [], failed = false;
  try { // the app's own reader; the words stay on this page
    const a = await ask('tell', { now: NOW, text: D.text }); unread = a.unread ?? [];
    for (const c of a.proposals ?? []) {
      if (c.kind === 'practice' && c.happening) for (let i = 0; i < c.length; i++) practice.add((c.inDays + i) % 7);
      if (c.kind === 'practiceDays') { [0, 1, 2, 3, 4, 5, 6].filter((n) => c.days.includes(weekday(n))).forEach((n) => practice.add(n)); every = true; }
      if (c.kind === 'game') games.add(c.inDays);
      if (c.kind === 'equipment' && c.values.length) kit = c.values;
    }
  } catch { failed = true; }
  if (r.range) [0, 1, 2, 3, 4, 5, 6].filter((n) => r.practice?.includes(weekday(n))).forEach((n) => practice.add(n));
  D.saying = false; D.read = { practice: [...practice].sort(), games: [...games].sort((a, b) => a - b), every, everyGame: !!r.everyGame, kit, unread, failed }; redraw();
}
function reading(r) {
  const n = r.practice.length + r.games.length, w = words(), at = (x) => (x > 6 ? dayDate(x) : x ? dayName(x) : t('Today'));
  const take = (weekly) => () => { for (const x of r.practice) put(D, x, { practice: weekly ? 'weekly' : 'once' }); for (const x of r.games) if (x > 6) D.later = [...new Set([...D.later, x])].sort((a, b) => a - b); else put(D, x, { game: weekly && r.everyGame ? 'weekly' : 'once' }); if (r.kit) { D.place = 'home'; D.extras = r.kit; } D.read = null; settle(); redraw(); };
  const no = btn(t('Not right'), () => { D.read = null; D.saying = true; redraw(); }, { cls: 'glass', k: 'no' });
  if (!n) return [h('p', { class: 'g-line', role: 'status' }, r.failed ? t("The planner didn't load. Check your connection.") : t('No days found in that. Try “Practice Tuesday, game Saturday”, or tap the days.')), h('div', { class: 'two-btn' }, no, btn(t('Tap the days'), () => { D.read = null; redraw(); }))];
  return [h('div', { role: 'status', class: 'read' }, h('p', { class: 'lead' }, t('Is this right?')), r.practice.length > 0 && h('p', {}, `${w.Practice}: ${list(r.practice.map(at))}`), r.games.length > 0 && h('p', {}, `${w.Event}: ${list(r.games.map(at))}`), r.kit && h('p', {}, t('You train at home with what you have.')), r.unread.length > 0 && h('p', { class: 'small' }, t('Not read: “%@”', r.unread.join('”, “')))),
    r.practice.length && !r.every ? [h('div', { class: 'two-btn' }, btn(t('Yes, only this week'), take(false), { cls: 'glass', k: 'once' }), btn(t('Yes, every week'), take(true), { k: 'yes' })), link(t('Not right'), () => { D.read = null; D.saying = true; redraw(); })] : h('div', { class: 'two-btn' }, no, btn(t('Yes, add it'), take(r.every), { k: 'yes' }))];
}

// ---- What the planner still needs. The answer lands in the week above as soon as it can
const three = (key, q, opts) => h('div', { class: 'ask', role: 'radiogroup', 'aria-label': q }, h('p', { class: 'ask-q' }, q), h('div', { class: 'seg' }, opts.map(([v, n, s]) => h('button', { type: 'button', role: 'radio', 'aria-checked': String(D[key] === v), 'data-k': v, on: { click: (e) => { touched(e, phone.el); D[key] = v; redraw(); } } }, h('span', {}, t(n)), h('small', {}, t(s))))));
const KIT = [['dumbbell', 'Dumbbells'], ['band', 'Bands'], ['bench', 'Bench'], ['kettlebell', 'Kettlebell'], ['pull-up-bar', 'Pull-up bar']];
routes['e.around'] = () => { const ok = !!D.experience && !!D.place, p = ok ? planOf(D) : null; learn(p); if (p) value('first workouts in the own week');
  return { cls: 'living e-around', top: top(saidBar(['sport', 'birthday'])), body: [h1(ok ? rich(weekLine(p)) : t('Two answers, then your workouts go in.')), week(rows(D, p), { compact: true }),
      three('experience', t('Have you done strength training before?'), [['beginner', 'New to it', 'under 6 months'], ['intermediate', 'The basics', 'up to 2 years'], ['experienced', 'Regularly', 'over 2 years']]),
      three('place', t('Where can you train?'), [['gym', 'In a gym', 'with weights'], ['home', 'At home', 'with what I have'], ['none', 'Anywhere', 'just my body']]),
      D.place === 'home' && h('div', { class: 'chips' }, KIT.map(([k, n]) => chip(t(n), () => { D.extras = D.extras.includes(k) ? D.extras.filter((x) => x !== k) : [...D.extras, k]; redraw(); }, { on: D.extras.includes(k), k })))],
    foot: btn(ok ? t('See my week') : t('Answer both'), () => { answer('lifting'); answer('place'); settle(); D.openDay = null; go('e.plan'); }, { off: !ok, k: 'next' }) }; };
const learn = (p) => { if (p && !D.draft) { plans.now = p; plans.last = p; plans.words = p.words; } };

// ---- The first plan is the same week, now with ATHLE's part in it. Any of it can be tried out before it counts
const draftOf = () => structuredClone({ days: D.days, later: D.later, today: D.today });
const stopTrying = () => { D.draft = null; D.openDay = null; redraw(); };
function insideDay(d) {
  const p = plans.now, x = day(D, d.n), w = lift(p, d.n), name = words();
  if (x.practice === 'maybe') { const q = planOf(D, { addPracticeOn: [...(sync(D).today.addPracticeOn ?? []), d.n] }), c = q && p ? changes(p, q).filter(([n]) => n !== d.n || lift(p, n)) : null;
    return [h('p', {}, t('ATHLE leaves this out until you know.')), h('p', { class: 'small', 'aria-live': 'polite' }, !c ? t('Working it out.') : c.length ? `${t('If it happens:')} ${c.map(([n, a, b]) => `${n ? dayName(n) : t('Today')}: ${say(a) || t('no workout')} → ${say(b) || t('no workout')}`).join('. ')}.` : t('If it happens, your workouts stay as they are.')), h('div', { class: 'chips' }, chip(t("It's on"), () => { put(D, d.n, { practice: 'once' }); D.openDay = null; settle(); redraw(); }, { pressed: false, k: 'on' }), chip(t("It's off"), () => { put(D, d.n, { practice: null }); D.openDay = null; settle(); redraw(); }, { pressed: false, k: 'off' }))]; }
  if (w) return [h('div', { class: 'd-work' }, figure(main(w)?.slug, 'still'), h('ul', { class: 'why' }, w.reasons.slice(0, 3).map((r) => h('li', {}, r.line))))];
  return h('p', {}, x.game ? t('%@ comes first. No workout that day.', name.Event) : x.practice && x.practice !== 'skip' ? t('%@ is your training that day.', name.Practice) : t('Nothing planned. Rest is part of the week.'));
}
/** Days whose workout differs between two of the planner's answers. */
const changes = (a, b) => a.days.slice(0, 14).map((_, n) => [n, lift(a, n), lift(b, n)]).filter(([, x, y]) => say(x) !== say(y));
const unknown = () => [POSITIONS[D.sport] && !D.position && ['position', t('Your position or discipline'), t('It changes some exercises.'), () => { D.fix = 'sport'; go('e.fix'); }],
  !D.phase && ['season', t('Is your season on right now?'), t('Until then, workouts stay short.'), () => { D.askSeason = !D.askSeason; redraw(); }]].filter(Boolean);
routes['e.plan'] = () => {
  const m = model(), trying = !!D.draft, p = planOf(m), before = trying ? plans.now : null; learn(p); if (p && !trying) { value('plan'); D.planAt ||= count.taps; }
  const show = p ?? plans.now, diff = trying && p && before ? changes(before, p) : [], touchedWeek = trying && JSON.stringify(draftOf()) !== JSON.stringify(D.draft); if (trying && p) lastTry = p;
  const w = p?.today, t2 = m.today ?? {}, flip = (k, v) => () => { if (t2[k] === v) delete m.today[k]; else m.today = { ...m.today, [k]: v }; redraw(); };
  if (trying) return { cls: 'living e-plan trying', top: [round('close', 'Put it back', stopTrying), h('span', { class: 'top-t' }, t('Trying it out')), none()],
    body: [h1(!touchedWeek ? t('Change anything. Nothing is saved yet.') : !p ? (plans.failed ? weekLine(null) : t('Working it out.')) : diff.length ? t(diff.length === 1 ? 'One workout changes.' : '%@ workouts change.', diff.length) : t('Your workouts stay as they are.')), week(rows(m, p ?? lastTry ?? before, { was: p && before }), { painting: true, press, tail: openTail, detail: options }),
      diff.some(([n]) => n > 6) && h('p', { class: 'small' }, `${t('Next week')}: ${diff.filter(([n]) => n > 6).map(([n, a, b]) => `${dayName(n)}: ${say(a) || t('no workout')} → ${say(b) || t('no workout')}`).join('. ')}.`)],
    foot: [tools([D.place === 'gym' && h('button', { type: 'button', class: 'tool', 'aria-pressed': String(!!t2.noGym), 'data-k': 't-nogym', on: { click: flip('noGym', true) } }, t('No gym today')), before?.today && h('button', { type: 'button', class: 'tool', 'aria-pressed': String(t2.minutes === 20), 'data-k': 't-short', on: { click: flip('minutes', 20) } }, t('20 min today'))]),
      h('div', { class: 'two-btn' }, btn(t('Put it back'), stopTrying, { cls: 'glass', k: 'putback' }), btn(t('Keep it'), () => { D.kept = JSON.stringify(draftOf()); Object.assign(D, structuredClone(D.draft)); D.draft = null; D.openDay = null; settle(); redraw(); up(); }, { off: !touchedWeek || !p, k: 'keep' }))] };
  const act = { start: () => go('safe'), easy: () => { D.easy = true; go('safe'); }, home: () => home() }, a = p?.page;
  const look = { expands: true, on: (d) => { D.openDay = D.openDay === d.n ? null : d.n; redraw(); } };
  return { cls: 'living e-plan', top: top(h('span', { class: 'top-t' }, t('Your week'))),
    body: [h1(rich(p ? weekLine(p) : weekLine(null))), week(rows(D, show), { press: look, detail: insideDay }), D.kept && h('p', { class: 'kept', role: 'status' }, icon('check', 18), t('Kept.'), link(t('Undo'), () => { Object.assign(D, JSON.parse(D.kept)); D.kept = null; settle(); redraw(); })),
      h('h2', {}, t('Made from your answers')), saidBar(['sport', 'birthday', 'lifting', 'place'], chipFor('week', t('Your days'), () => { D.brush = 'practice'; D.openDay = null; go('e.week'); })),
      unknown().length > 0 && [h('h2', {}, t('Not known yet')), h('div', { class: 'open-list' }, unknown().map(([k, q, why, on]) => h('button', { type: 'button', class: 'plain-row', 'data-k': 'u-' + k, 'aria-expanded': k === 'season' ? String(!!D.askSeason) : null, on: { click: on } }, h('span', {}, q, h('small', {}, why)), icon('next', 16)))), D.askSeason && h('div', { class: 'chips' }, [['IN_SEASON', 'Yes'], ['PRE_SEASON', 'It starts soon'], ['OFF_SEASON', 'No']].map(([k, n]) => chip(t(n), () => { D.phase = k; D.askSeason = false; redraw(); }, { on: D.phase === k, k })))]],
    foot: !p ? null : [h('div', { class: 'two-btn' }, btn(t('Try a change'), () => { D.draft = draftOf(); D.openDay = null; D.brush = 'practice'; redraw(); up(); }, { cls: 'glass', k: 'try' }), btn(w ? a.button : t('Go to Home'), () => (w ? (act[a.action] ?? home)() : home()), { k: 'start' })), w && a.action !== 'home' ? link(t('Later'), home) : a.link && a.linkAction === 'start' && link(a.link, () => go('safe'))] };
};
let lastTry;
/** No goodbye page: the week gets smaller and today's card opens above it. */
const home = () => { settle(); D.openDay = null; flow(() => phone.finish('none')); };
export const homeWeek = () => D.concept === 'E' && D.days && plans.now && h('button', { type: 'button', class: 'week-btn', 'data-k': 'week', 'aria-label': t('Your week'), on: { click: () => { phone.trail = ['home', 'e.plan']; flow(() => draw('none')); store(); } } }, week(rows(D, plans.now), { compact: true, hidden: true }));

phone.hooks.add(() => { const p = page(); if (p) paint(p); });
let hooked; export const hookPainting = () => { if (hooked === phone.el) return; hooked = phone.el; let on = true; painting(phone.el, { active: () => !!page()?.querySelector('.lw.painting') && set.text !== 'big', start: (n) => { on = !press.pressed({ n }); mark(n, on); redraw(); }, over: (n) => { if (n < 7) { mark(n, on); redraw(); } }, end: () => { if (!D.draft) settle(); D.openDay = null; } }); };
