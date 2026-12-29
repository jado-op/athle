// One question each. A tap selects, the button at the bottom moves on (Jacob's rule). Every concept uses the same ones.
import { h, t, icon, figure, ask, NOW, weekday, dayName, dayDate, dayShort, list, set, dateOf } from './core.js';
import { D, draw, store, choice, chip, count, rich, phone } from './phone.js';
import { SPORTS, FIRST } from './sports.js';

export const sportName = (s = D.sport) => { const x = SPORTS.find((p) => p.slug === s); return x ? (set.lang === 'de' ? x.de : x.name) : ''; };
const again = () => { store(); draw('none'); };
const MOVE = { soccer: 'soccer-plant-and-strike', football: 'football-first-step-get-off', basketball: 'basketball-form-shooting-ladder', skiing: 'skiing-tuck-glides', 'swimming-diving': 'swimming-diving-dive-start-practice', tennis: 'tennis-serve-trophy-position', volleyball: 'volleyball-approach-and-swing-footwork', 'track-and-field': 'sprint-block-starts' };
export const sportMove = (s) => MOVE[s];

// ---- Birthday
const order = () => (set.lang === 'de' ? ['d', 'm'] : ['m', 'd']);
export function birth(digits = D.birth ?? '') {
  if (digits.length < 8) return null;
  const a = +digits.slice(0, 2), b = +digits.slice(2, 4), y = +digits.slice(4), [m, d] = order()[0] === 'm' ? [a, b] : [b, a];
  const x = new Date(Date.UTC(y, m - 1, d));
  if (x.getUTCMonth() !== m - 1 || x.getUTCDate() !== d || y < 1930 || y > NOW.y) return { wrong: true };
  const today = dateOf(0); let age = NOW.y - y;
  if (today.getUTCMonth() < m - 1 || (today.getUTCMonth() === m - 1 && today.getUTCDate() < d)) age--;
  return age < 0 ? { wrong: true } : { age };
}
const birthday = {
  title: () => t("When's your birthday?"), hint: () => t('We use it to set safe training for your age.'),
  ok: () => { const b = birth(); return !!b && !b.wrong && b.age >= 13; }, missing: () => t('Enter your birthday'),
  view() {
    const v = D.birth ?? '', b = birth(), part = (i, n, name) => h('span', { class: 'date-part' + (v.length >= i && v.length < i + n ? ' now' : '') }, h('span', { class: 'date-num' }, v.slice(i, i + n).padEnd(n, '–')), h('span', { class: 'date-name' }, name));
    const names = { m: t('Month'), d: t('Day') };
    const press = (k) => { D.birth = k === 'del' ? v.slice(0, -1) : (v + k).slice(0, 8); if (k !== 'del' && D.birth.length === 8) D.birthOpen = false; again(); };
    // a complete date needs no keys any more: they make room for what the athlete has to read once
    const closed = b && !b.wrong && b.age >= 13 && !D.birthOpen;
    const say = b?.wrong ? h('p', { class: 'note warn', role: 'alert' }, t("That date doesn't exist. Check the day and month."))
      : b && b.age < 13 ? h('p', { class: 'note warn', role: 'alert' }, t('ATHLE is for athletes 13 and up. Come back once you turn 13.'))
      : b && b.age < 16 && set.lang === 'de' ? h('p', { class: 'note' }, t('You can start now. Your training stays on this phone unless a parent says yes.'))
      : h('p', { class: 'note', 'aria-live': 'polite' }, b ? t("You're %@.", b.age) : ' ');
    return h('div', { class: 'bday' }, h(closed ? 'button' : 'div', closed ? { type: 'button', class: 'date', 'aria-label': `${t('Birthday')}, ${t('Edit')}`, 'data-k': 'date', on: { click: () => { D.birthOpen = true; again(); } } } : { class: 'date', role: 'group', 'aria-label': t('Birthday') }, part(0, 2, names[order()[0]]), part(2, 2, names[order()[1]]), part(4, 4, t('Year')), closed && icon('edit', 18)), say,
      !closed && h('div', { class: 'keys' }, [1, 2, 3, 4, 5, 6, 7, 8, 9, '', 0, 'del'].map((k) => k === '' ? h('span') : h('button', { type: 'button', 'data-k': 'key' + k, 'aria-label': k === 'del' ? t('Delete') : null, on: { click: () => press(k === 'del' ? k : String(k)) } }, k === 'del' ? icon('del', 26) : String(k)))));
  },
  line: () => t("I'm **%@**.", birth()?.age ?? '…'),
};

// ---- Sport
const sport = {
  title: () => t("What's your sport?"), ok: () => !!D.sport, missing: () => t('Pick your sport'),
  view() {
    const pick = (s) => { D.sport = s; D.find = null; again(); };
    if (D.find != null) {
      const q = D.find.toLowerCase().trim(), hits = SPORTS.filter((s) => !q || [s.name, s.de, ...(s.also ?? [])].some((n) => n.toLowerCase().includes(q)));
      const field = h('input', { class: 'find', type: 'search', placeholder: t('Search 60 sports'), 'aria-label': t('Search 60 sports'), value: D.find, 'data-k': 'find', on: { input: (e) => { D.find = e.target.value; const y = e.target.selectionStart; again(); const f = phone.el.querySelector('.page:not(.leaving) .find'); f.focus(); f.setSelectionRange(y, y); } } });
      field.value = D.find;
      return h('div', { class: 'sport' }, h('div', { class: 'find-row' }, icon('search'), field, h('button', { type: 'button', class: 'link', on: { click: () => { D.find = null; again(); } } }, t('Cancel'))),
        h('div', { class: 'options', role: 'radiogroup' }, hits.slice(0, 40).map((s) => choice(set.lang === 'de' ? s.de : s.name, null, () => pick(s.slug), D.sport === s.slug)), !hits.length && h('p', { class: 'note' }, t('Not found. Try another word.'))));
    }
    const tiles = [...FIRST]; if (D.sport && !tiles.includes(D.sport)) tiles.splice(0, 1, D.sport);
    return h('div', { class: 'sport' }, h('div', { class: 'tiles', role: 'radiogroup', 'aria-label': t("What's your sport?") }, tiles.map((s) => h('button', { type: 'button', class: 'tile', role: 'radio', 'aria-checked': String(D.sport === s), 'data-k': s, on: { click: () => pick(s) } }, MOVE[s] ? figure(MOVE[s], 'still') : h('span', { class: 'fig' }), h('span', {}, sportName(s))))),
      h('button', { type: 'button', class: 'row-btn', 'data-k': 'more', on: { click: () => { D.find = ''; again(); phone.el.querySelector('.page:not(.leaving) .find')?.focus(); } } }, icon('search'), t('Another sport'), h('span', { class: 'push' }, t('60 sports'))));
  },
  line: () => t('My sport is **%@**.', sportName() || '…'),
};

// ---- Experience, place
const one = (key, options) => h('div', { class: 'options', role: 'radiogroup' }, options.map(([v, a, b]) => choice(t(a), b && t(b), () => { D[key] = v; again(); }, D[key] === v, v)));
const lifting = {
  title: () => t('Have you done strength training before?'), hint: () => t('It sets how much you start with.'), ok: () => !!D.experience, missing: () => t('Pick one'),
  view: () => one('experience', [['beginner', "No, I'm new to it", 'Less than 6 months'], ['intermediate', 'I know the basics', '6 months to 2 years'], ['experienced', 'Yes, regularly', 'More than 2 years']]),
  line: () => ({ beginner: t('Strength training is **new to me**.'), intermediate: t('I know the **basics** of strength training.'), experienced: t('I do strength training **regularly**.') })[D.experience] ?? t('I have done strength training **…**'),
};
const KIT = [['dumbbell', 'Dumbbells'], ['band', 'Bands'], ['bench', 'Bench'], ['kettlebell', 'Kettlebell'], ['pull-up-bar', 'Pull-up bar']];
const place = {
  title: () => t('Where can you do strength training?'), ok: () => !!D.place, missing: () => t('Pick one'),
  view: () => [one('place', [['gym', 'In a gym', 'Weights and machines'], ['home', 'At home', 'With what I have there'], ['none', 'No equipment', 'Just my body']]),
    D.place === 'home' && h('div', { class: 'more' }, h('p', { class: 'lead' }, t('Got any of these?')), h('div', { class: 'chips' }, KIT.map(([k, n]) => chip(t(n), () => { D.extras = D.extras.includes(k) ? D.extras.filter((x) => x !== k) : [...D.extras, k]; again(); }, { on: D.extras.includes(k), k }))))],
  line: () => ({ gym: t('I train **in a gym**.'), home: t('I train **at home**.'), none: t('I train **without equipment**.') })[D.place] ?? t('I train **…**'),
};

// ---- The week: practice and games go in, ATHLE's row answers underneath, day under day
export function request(extra = {}, days = 14) {
  const b = birth(), wds = [...D.practice].sort();
  return { now: NOW, days, athlete: { id: 'p2-' + (D.who ?? 'you'), sport: D.sport ?? 'soccer', age: b?.age ?? 16, experience: D.experience ?? 'beginner', place: D.place ?? 'none', extras: D.extras, practiceDays: wds,
    games: D.weekly ? [] : D.games.map((n) => (typeof n === 'number' ? { inDays: n } : n)), gameWeekday: D.weekly && D.games.length ? weekday(D.games[0].inDays ?? D.games[0]) : D.gameWeekday, goals: D.goals, phase: D.phase, position: D.position, finished: 0, joinedDaysAgo: 0 }, today: { ...D.today, ...extra } };
}
export const plans = { now: null, key: '', words: null };
/** Asks for the plan of what is known now and redraws once it is there. Older answers that arrive late are dropped. */
export function plan(extra, days) {
  const body = request(extra, days), key = JSON.stringify([set.lang, body]);
  if (plans.key === key) return plans.now;
  plans.key = key; const before = plans.now; plans.now = null;
  clearTimeout(plans.wait); plans.wait = setTimeout(() => ask('plan', body).then((p) => { if (plans.key === key) { plans.now = p; plans.words = p.words; plans.failed = false; draw('none'); } }).catch(() => { if (plans.key === key) { plans.failed = true; draw('none'); } }), before ? 220 : 20);
  plans.last = before ?? plans.last;
  return null;
}
export const W = (k, fallback) => plans.words?.[k] ?? t(fallback);

export function weekGrid(p, { edit = false, was } = {}) {
  const cols = [0, 1, 2, 3, 4, 5, 6];
  if (edit && p && count.rowTaps == null && (D.practice.length || D.games.length || D.free)) { count.rowTaps = count.taps; count.rowWords = count.words; } // the planner answers to the athlete's own week, before the plan page
  const practice = (n) => (p && !edit ? p.days[n].practice : D.practice.includes(weekday(n))), game = (n) => (p && !edit ? p.days[n].game : D.games.some((g) => (g.inDays ?? g) === n));
  const cell = (n, on, label, press, cls) => press
    ? h('button', { type: 'button', class: `cell ${cls}`, 'aria-pressed': String(on), 'aria-label': label, 'data-k': cls + n, on: { click: press } }, h('i', {}))
    : h('span', { class: `cell ${cls}${on ? ' on' : ''}`, role: 'img', 'aria-label': on ? label : null, 'aria-hidden': on ? null : 'true' }, h('i', {}));
  const toggle = (n) => { const w = weekday(n); D.practice = D.practice.includes(w) ? D.practice.filter((x) => x !== w) : [...D.practice, w]; D.free = false; again(); };
  const toggleGame = (n) => { D.games = game(n) ? D.games.filter((g) => (g.inDays ?? g) !== n) : [...D.games, n].sort((a, b) => a - b); D.free = false; D.weekly = false; again(); };
  const work = (n) => { const w = p?.days[n].workout; return w && w.type !== 'mobility' ? w : null; };
  return h('div', { class: 'grid' + (p ? '' : ' waiting') },
    h('div', { class: 'g-row g-head' }, h('span', { class: 'g-name' }), cols.map((n) => h('span', { class: 'g-day' + (n ? '' : ' today') }, n ? dayShort(n).slice(0, 3) : t('Today')))),
    h('div', { class: 'g-row' }, h('span', { class: 'g-name' }, W('Practice', 'Practice')), cols.map((n) => cell(n, practice(n), `${W('Practice', 'Practice')}, ${dayName(n)}`, edit && (() => toggle(n)), 'pr'))),
    h('div', { class: 'g-row' }, h('span', { class: 'g-name' }, W('Event', 'Game')), cols.map((n) => cell(n, game(n), `${W('Event', 'Game')}, ${dayName(n)}`, edit && (() => toggleGame(n)), 'ga'))),
    h('div', { class: 'g-row g-athle', 'aria-live': 'polite' }, h('span', { class: 'g-name' }, t('Workout')), cols.map((n) => { const w = work(n), o = was && was.days[n].workout; const changed = was && (o?.minutes !== w?.minutes || o?.title !== w?.title);
      return h('span', { class: `cell wo${w ? ' on' : ''}${changed ? ' changed' : ''}`, role: 'img', 'aria-label': w ? `${dayName(n)}: ${w.title}, ${w.minutes} min` : null, 'aria-hidden': w ? null : 'true' }, h('i', {}, w ? String(w.minutes) : '')); })));
}
/** One true sentence about the week, from the plan's own days. */
export function weekLine(p) {
  if (!p) return plans.failed ? t("The planner didn't load. Check your connection.") : t('Working it out.');
  const w = p.days.slice(0, 7).filter((d) => d.workout && d.workout.type !== 'mobility');
  if (w.length) return w.length === 1 ? t('One workout fits: **%@**.', w[0].inDays ? w[0].name : t('today')) : t('%@ workouts fit: **%@**.', w.length, list(w.map((d) => (d.inDays ? d.name : t('today')))));
  const later = p.days.slice(7).find((d) => d.workout && d.workout.type !== 'mobility');
  const why = p.days.slice(0, 7).some((d) => d.game) ? t('This week is full with practice and the %@.', p.words.event) : t('No workout fits this week.');
  return why + (later ? ' ' + t('Your first workout: **%@**.', `${later.name}, ${later.date}`) : '');
}
const week = {
  title: () => t('What does your week look like?'), hint: () => t('Tap your days. Your workouts go around them.'), ok: () => D.practice.length + D.games.length > 0 || D.free, missing: () => t('Tap your days'),
  view: ({ live = true, weekly = true } = {}) => { const p = live && week.ok() ? plan() : null;
    return h('div', { class: 'week' }, weekGrid(p, { edit: true }), h('p', { class: 'g-line', 'aria-live': 'polite' }, week.ok() && live ? rich(weekLine(p)) : ' '),
      weekly && D.games.length === 1 && h('button', { type: 'button', class: 'chip', 'aria-pressed': String(!!D.weekly), 'data-k': 'weekly', on: { click: () => { D.weekly = !D.weekly; again(); } } }, t('%@ every %@', W('Event', 'Game'), dayName(D.games[0].inDays ?? D.games[0]))),
      !D.games.length && !D.practice.length && h('button', { type: 'button', class: 'chip', 'aria-pressed': String(!!D.free), 'data-k': 'free', on: { click: () => { D.free = !D.free; if (D.free) { D.practice = []; D.games = []; } again(); } } }, t('No fixed days'))); },
  line: () => { const p = D.practice.length, g = D.games[0]; if (!p && g == null) return D.free ? t('I have **no fixed days**.') : t('My week: **…**');
    const o = [2, 3, 4, 5, 6, 7, 1], days = o.filter((x) => D.practice.includes(x)).map((x) => dayShort([0, 1, 2, 3, 4, 5, 6].find((n) => weekday(n) === x)));
    return [p ? t('I practice on **%@**.', list(days)) : '', g != null ? D.weekly ? t('%@ every **%@**.', W('Event', 'Game'), dayName(g.inDays ?? g)) : t('%@ on **%@**.', W('Event', 'Game'), (g.inDays ?? g) > 6 ? dayDate(g.inDays ?? g) : dayName(g.inDays ?? g)) : ''].filter(Boolean).join(' '); },
};
export const F = { birthday, sport, lifting, place, week };
export const answer = (f) => { if (!D.said?.includes(f)) { D.said = [...(D.said ?? []), f]; count.answers++; } };
