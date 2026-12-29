// Home in eighteen moments. The card, the list and the change rows are the rebuilt app's own rules answering (NowCard, HomeList,
// ChangeToday). Where a moment has a proposal, the switch beside the phone shows the rule of today or the proposal.
import { h, t, icon, figure, ask, set, dayName, dayDate, clock, NOW } from './core.js';
import { D, routes, go, back, draw, btn, link, h1, round, chip, choice, phone } from './phone.js';
import { MOMENTS, PEOPLE } from './moments.js';
import { compare, main, amount } from './flows.js';
import { request, plans } from './fields.js';
import { homeWeek } from './living.js';
import { week, flow } from './week.js';

export const H = { key: 'ordinary', idea: true, extra: null };
export const moment = () => (H.key === 'mine' ? H.mine : MOMENTS.find((m) => m[0] === H.key));
/** The way in ends here: Home with the athlete's own answers, and nothing left to do. */
phone.finish = (how = 'on') => {
  const { now, athlete, today } = request();
  Object.assign(H, { key: 'mine', extra: null, try: null, away: false, mine: ['mine', '', null, { now, athlete: { ...athlete, finished: D.setDone ? 1 : 0 }, days: 8, today: { ...today, isFirstDay: true, checkInSkipped: true, usualDayKnown: false, ...(D.setDone ? { workoutDone: true, firstWorkoutFinished: true } : {}), ...held() } }, [], D.remind ? { note: D.remind === 'after' ? 'ATHLE reminds you when practice is over.' : ['ATHLE reminds you on %@.', D.remind] } : {}] });
  const w = D.setDone && !D.easy ? plans.now?.today ?? plans.last?.today : null; H.done = w ? { title: w.title, minutes: w.minutes } : null; // what was really done, not what would be planned now
  phone.trail = ['home']; draw(how);
};
const held = () => (D.safe?.pain || (D.safe?.ill && D.safe.ill !== 'no') ? { checkedIn: true, illness: D.safe.ill ?? 'no', ...(D.safe.pain && D.safe.area ? { pain: [D.safe.area], painLevel: 'some' } : {}) } : {});
const got = {};
function answerFor(body) {
  const k = set.lang + JSON.stringify(body);
  if (!got[k]) { got[k] = { wait: true }; ask('plan', body).then((p) => { got[k] = p; draw(); }).catch(() => { delete got[k]; got[k] = { wait: true, failed: true }; draw(); }); }
  return got[k];
}
const base = () => moment()[3], now = () => ({ ...base(), today: { ...base().today, ...(H.extra ?? {}) } });
const CLOCK = () => { const n = base().now; return new Intl.DateTimeFormat(set.lang === 'de' ? 'de-DE' : 'en-US', { timeZone: 'UTC', weekday: 'short', day: 'numeric', month: 'short' }).format(new Date(Date.UTC(n.y, n.m - 1, n.d))); };
const tone = { training: 'training', game: 'game', body: 'bodily', mind: 'mind', calm: 'calm' };
const press = (action) => () => ({ start: () => go('h.pre'), seeExercises: () => go('h.look'), continueWorkout: () => go('h.look'), checkIn: () => go('h.differs'), somethingDifferent: () => go('h.differs'), normalDay: () => { H.extra = { ...H.extra, checkedIn: true }; draw(); }, skipCheckIn: () => { H.extra = { ...H.extra, checkInSkipped: true }; draw(); }, noPracticeToday: () => { H.try = { practice: 'off' }; go('h.try'); }, evening: () => go('h.evening'), eveningLater: () => { H.extra = { ...H.extra, eveningSkipped: true }; draw(); } }[action] ?? (() => { H.away = true; draw(); }))();

export const TABS = [['home', 'Home'], ['body', 'Twin'], ['campus', 'Campus'], ['gym', 'Workout']];
const tabs = () => h('nav', { class: 'tabs', 'aria-label': t('Main pages') }, TABS.map(([i, n], k) => h('button', { type: 'button', 'aria-current': k ? null : 'page', 'data-k': 'tab' + k, on: { click: () => { if (k) { H.away = true; draw(); } } } }, icon(i), h('span', {}, t(n)))));

/** What the proposal does differently, from the same planner answer. */
function proposal(p, key) {
  const hm = p.home;
  // the rebuilt card still says "Your first workout is Sunday" after the first one is done, when practice comes later that day
  if (key === 'mine') return base().today.workoutDone && /^practice/.test(hm.state) ? { home: { ...hm, tone: 'calm', title: t('First workout done'), line: t('Next: %@.', hm.title), buttons: [] } } : null;
  if (key === 'before') return !p.today ? null : { home: { state: 'workout', tone: 'training', title: p.today.title, line: `${p.today.minutes} min. ${p.today.reasons[0]?.line ?? ''}`, buttons: [{ label: t('Start'), action: 'start' }], link: { label: t('See exercises'), action: 'seeExercises' } }, row: t('Anything different this morning?') };
  if (key === 'tomorrow') return { home: { ...hm, title: p.words.eventTomorrow, line: t('Practice is your training today. Nothing heavy, so your legs stay fresh.'), tone: 'game' } };
  if (key === 'rest') { const d = p.days.slice(1).find((x) => x.workout && x.workout.type !== 'mobility'); return { home: { state: 'restDay', tone: 'calm', title: t('Rest day'), line: t('You played yesterday.') + (d ? ' ' + t('Next workout: %@.', d.name) : ''), buttons: [], link: null } }; }
}
// ---- The living week on every day, not only the first: what is on, what changes, tried on the week itself
const lift = (d) => (d?.workout && !/mobility|recovery/i.test(d.workout.type) ? d.workout : null), said = (w) => (w ? `${w.title} · ${w.minutes} min` : null);
const quietWeek = (p) => ['paused', 'sick'].includes(p.home.state); // nothing here may look like a promise while training is off
const laterGame = () => (base().athlete.games ?? []).map((g) => g.inDays).filter((n) => n > 6).sort((a, b) => a - b).slice(0, 1);
/** The planner's days as rows. The planner counts pain for today only and asks again each morning, so while something hurts
 *  the workouts after today are shown as open, never as a promise. With `was`, a day that differs shows what stood there before. */
function weekRows(p, was) {
  const w = p.words, end = p.list.find((r) => r.kind.startsWith('finished') && r.done), hurts = !!p.home.painLine;
  const out = p.days.slice(0, 7).map((d, n) => {
    const o = was?.days[n], over = n === 0 && !!end, a = over ? { title: end.title, minutes: parseInt(end.value, 10) || lift(d)?.minutes } : lift(d), b = lift(o), held = hurts && n > 0 && !!a, moved = !!was && !over && (said(a) !== said(b) || (held && !was.home.painLine)), gone = [o?.practice && !d.practice && w.Practice, o?.game && !d.game && w.Event, moved && said(b)].filter(Boolean);
    return { n, words: w, src: d, practice: d.practice ? 'yes' : null, game: d.game ? 'yes' : null, workout: a, held, done: over, changed: moved && !!a, was: gone.join(', ') || null, open: H.day === n };
  });
  return [...out, ...laterGame().map((n) => ({ n, later: true, words: w, game: 'yes', open: H.day === n }))];
}
const weekCard = (p) => [h('h2', {}, t('Your week')), h('button', { type: 'button', class: 'week-btn', 'data-k': 'week', 'aria-label': t('Your week'), on: { click: () => { H.day = null; phone.trail = ['home', 'h.week']; flow(() => draw('none')); } } }, week(weekRows(p), { compact: true, hidden: true, now: base().now }))];
const toHome = () => { H.day = null; phone.trail = ['home']; flow(() => draw('none')); };
const inside = (d) => { const w = d.held ? null : lift(d.src), out = [];
  if (d.held) out.push(h('p', {}, t('It depends on how it feels then.')));
  if (w) out.push(h('p', {}, w.reasons?.[0]?.line ?? ''), w.items?.some((i) => i.main) && h('p', { class: 'small' }, `${t('Main lifts')}: ${w.items.filter((i) => i.main).map((i) => i.name).join(', ')}`));
  if (d.src?.practice) out.push(h('p', { class: 'small' }, t('Your workouts go around it.')));
  if (!w && !d.held && !d.src?.practice && !d.game) out.push(h('p', { class: 'small' }, t('Nothing planned.')));
  if (d.game) out.push(h('p', { class: 'small' }, t('Everything before it is planned toward this day.')));
  return out; };
routes['h.week'] = () => { const p = answerFor(now()); if (p.wait) return { top: top(t('Your week')), body: [h('p', { class: 'hint', role: 'status' }, t('Working it out.'))] };
  const n = p.days.slice(0, 7).filter(lift).length, open = !!p.home.painLine && p.days.slice(1, 7).some(lift);
  return { cls: 'living', top: [round('back', 'Back', toHome), h('span', { class: 'top-t' }, t('Your week')), h('span', { class: 'round none' })], body: [h1(open ? t('Workouts after today are open.') : n === 1 ? t('One workout this week.') : n ? t('%@ workouts this week.', n) : t('No workouts this week.')), week(weekRows(p), { now: base().now, press: { expands: true, on: (d) => { H.day = H.day === d.n ? null : d.n; flow(() => draw('none')); } }, detail: inside })], foot: btn(t('Change today'), () => { H.day = null; go('h.change'); }, { cls: 'glass', k: 'change' }) }; };
routes.home = () => {
  const m = moment(), p = answerFor(now()), who = PEOPLE[m[2]]?.name;
  if (p.wait) return { cls: 'home', body: [h('p', { class: 'hint', role: 'status' }, p.failed ? t("The planner didn't load. Check your connection.") : t('Working it out.'))] };
  const pr = (m[5]?.proposal || H.key === 'mine') && H.idea && !H.extra ? proposal(p, m[0]) : null, hm = pr?.home ?? p.home, paused = hm.state === 'paused', w = p.today;
  const fig = ['workout', 'workoutOpen', 'notTraining'].includes(hm.state) && w ? figure(main(w)?.slug) : null;
  const rows = p.list.filter((r) => !(pr && r.kind === 'workout') && !(m[0] === 'rest' && pr && r.kind === 'evening'));
  const row = (r) => (H.key === 'mine' && H.done && r.kind.startsWith('finished') && r.done ? { ...r, title: H.done.title, value: `${H.done.minutes} min` } : r);
  return { cls: 'home', body: [
    h('header', { class: 'h-top' }, h('span', { class: 'avatar', 'aria-hidden': 'true' }, who ? who[0] : icon('person', 20)), h('span', { class: 'h-name' }, 'Home'), round('search', 'Search', () => { H.away = true; draw(); })),
    hm.painLine && h('div', { class: 'pain' }, icon('hurt', 20), h('span', {}, hm.painLine), link(t('Update'), () => go('h.differs'))),
    h('section', { class: 'aura ' + tone[hm.tone] + (paused ? ' paused' : '') }, h('p', { class: 'a-small' }, CLOCK() + (hm.coming ? ` · ${hm.coming}` : who ? ` · ${t('Hi %@', who)}` : '')), h('div', { class: 'a-main' }, h('div', {}, h('h1', { class: 'a-head', tabindex: '-1' }, hm.title), hm.line && h('p', { class: 'a-line' }, hm.line)), fig),
      hm.buttons.map((b) => btn(b.label, press(b.action), { k: 'act-' + b.action })), hm.link && link(hm.link.label, press(hm.link.action))),
    H.key === 'mine' && homeWeek(),
    H.extra && h('p', { class: 'kept', role: 'status' }, icon('check', 18), t('Changed for today.'), link(t('Undo'), () => { H.extra = null; draw(); })),
    !H.extra && m[5]?.note && h('p', { class: 'kept', role: 'status' }, icon(H.key === 'mine' ? 'bell' : 'edit', 18), t(...[m[5].note].flat()), link(t('Undo'), () => { if (H.key === 'mine') { m[5] = {}; } else H.away = true; draw(); })),
    pr?.row && h('button', { type: 'button', class: 'row-btn', 'data-k': 'diff', on: { click: () => go('h.differs') } }, pr.row, icon('next', 18)),
    !paused && h('div', { class: 'two-btn' }, h('button', { type: 'button', class: 'btn glass', 'data-k': 'hurts', on: { click: () => go('h.pain') } }, h('span', {}, t('Something hurts'))), h('button', { type: 'button', class: 'btn glass', 'data-k': 'change', on: { click: () => go('h.change') } }, h('span', {}, t('Change today')))),
    H.key !== 'mine' && H.idea && !quietWeek(p) && weekCard(p),
    rows.length > 0 && [h('h2', {}, t('Today')), h('ul', { class: 'today' }, rows.map(row).map((r) => h('li', { class: r.done ? 'done' : r.planned === false ? 'offer' : '' }, h('i', {}, r.done && icon('check', 14)), h('span', {}, r.title), h('span', { class: 'push' }, r.value))))],
    H.key !== 'mine' && !paused && (!H.idea || quietWeek(p)) && next(p),
    H.away && h('p', { class: 'note', role: 'status' }, t('This page is not part of the prototype.'))],
    foot: tabs() };
};
/** Tomorrow and the next competition, as on the app's Home. While training is paused nothing here leads into it. */
function next(p) {
  const d = p.days[1], a = base().athlete, w = d?.workout, at = (m) => (m == null ? '' : ' · ' + clock(m));
  const tomorrow = !d ? null : d.game ? p.words.Event + at(d.gameStart) : d.off ? t('Rest day') : w ? `${w.title}, ${w.minutes} min` : d.practice ? p.words.Practice + at(d.practiceStart) : t('Rest day');
  const days = [...p.days.filter((x) => x.inDays > 0 && x.game).map((x) => x.inDays), ...(a.games ?? []).map((g) => g.inDays).filter((n) => n > 0)], g = days.length ? Math.min(...days) : null;
  const rows = [tomorrow && [t('Tomorrow'), tomorrow], g != null && [t('Next %@', p.words.event), g === 1 ? t('Tomorrow') : g < 7 ? dayName(g, base().now) : dayDate(g, base().now)]].filter(Boolean);
  return [h('h2', {}, t('Next')), h('ul', { class: 'today next' }, rows.map(([k, v]) => h('li', {}, h('span', {}, k), h('span', { class: 'push' }, v))))];
}
const top = (title) => [round('back', 'Back', back), h('span', { class: 'top-t' }, title), h('span', { class: 'round none' })];
routes['h.look'] = () => { const p = answerFor(now()), w = p.today; return { top: top(w?.title ?? ''), body: [h1(w ? `${w.title}, ${w.minutes} min` : ''), h('ul', { class: 'why' }, w?.reasons.map((r) => h('li', {}, r.line))), h('ol', { class: 'exercises' }, w?.items.map((i) => h('li', {}, figure(i.slug, 'still'), h('span', {}, h('b', {}, i.name), h('small', {}, `${i.sets} × ${i.amount}`)))))], foot: btn(t('Start'), () => go('h.pre')) }; };
routes['h.pre'] = () => { const s = (H.safe ??= {}), done = s.pain === false && s.ill === false, seg = (q, k) => h('div', { class: 'ask', role: 'radiogroup', 'aria-label': q }, h('p', { class: 'ask-q' }, q), h('div', { class: 'seg' }, [[false, t('No')], [true, t('Yes')]].map(([v, n]) => h('button', { type: 'button', role: 'radio', 'aria-checked': String(s[k] === v), 'data-k': k + v, on: { click: () => { if (v) { H.safe = {}; go(k === 'pain' ? 'h.pain' : 'h.sick', { replace: true }); } else { s[k] = v; draw(); } } } }, n))));
  return { top: top(t('Before you start')), body: [h1(t('Anything wrong today?')), seg(t('Does anything hurt?'), 'pain'), seg(t('Are you sick, or told to rest?'), 'ill')], foot: btn(done ? t('Start') : t('Answer both questions first.'), () => { H.safe = {}; go('h.started'); }, { off: !done, k: 'next' }) }; };
routes['h.started'] = () => { const w = answerFor(now()).today, i = w?.items[0] ?? {}; return { cls: 'set', top: [round('close', 'Stop', () => { phone.trail = ['home']; draw('back'); }), h('span', { class: 'top-t' }, w?.title ?? ''), h('span', { class: 'round none' })], body: [h('div', { class: 'set-fig' }, figure(i.slug)), h1(i.name ?? ''), h('p', { class: 'big' }, ...amount(i.amount)), h('p', { class: 'hint' }, i.effort ?? '')], foot: btn(t('Finish (skips ahead in this prototype)'), () => { H.extra = { ...H.extra, workoutDone: true }; phone.trail = ['home']; draw('back'); }) }; };
const areas = [['head', 'Head'], ['chest', 'Chest'], ['shoulder', 'Shoulder'], ['back', 'Upper or lower back'], ['hip', 'Hip'], ['knee', 'Knee'], ['ankle', 'Ankle or foot']];
routes['h.pain'] = () => ({ top: top(t('Something hurts')), body: [h1(t('Where does it hurt?')), h('p', { class: 'hint' }, t('Not normal sore muscles.')), h('div', { class: 'options' }, areas.map(([k, n]) => choice(t(n), null, () => { H.try = { pain: [k], painLevel: 'some', checkedIn: true }; go('h.try'); }, false, k)))] });
routes['h.sick'] = () => ({ top: top(''), body: [h1(t('Are you sick, or told to rest?')), h('p', { class: 'hint' }, t('By a doctor, athletic trainer or coach.'))], foot: btn(t('Yes'), () => { H.try = { illness: 'yes', checkedIn: true }; go('h.try'); }) });
routes['h.differs'] = () => ({ top: top(t('This morning')), body: [h1(t("What's different this morning?")), h('p', { class: 'hint' }, t('Say only what is not as usual.')), h('div', { class: 'options' }, [['Something hurts', () => go('h.pain')], ["I'm sick", () => go('h.sick')], ['My legs are sore', () => { H.try = { soreLegs: true, checkedIn: true, readiness: 'belowNormal' }; go('h.try'); }], ['I slept badly', () => { H.try = { sleepHours: 5.2, checkedIn: true, readiness: 'belowNormal' }; go('h.try'); }], ['I have less time', () => { H.try = { minutes: 20, checkedIn: true }; go('h.try'); }]].map(([n, f]) => choice(t(n), null, f, false)))] });
const CHANGE = { cantTrain: { cantTrain: true }, lessTime: { minutes: 20 }, noGym: { noGym: true }, practiceOrGame: { practice: 'off' }, sick: { illness: 'yes' }, away: { status: 'travel' }, backToNormal: 'normal', trained: null };
routes['h.change'] = () => { const p = answerFor(now()); return { top: top(t('Change today')), body: [h1(t("What's different?")), h('div', { class: 'options' }, (p.change ?? []).filter((c) => CHANGE[c.id] && !(H.idea && ['lessTime', 'noGym', 'cantTrain'].includes(c.id) && p.list.some((r) => r.kind.startsWith('finished') && r.done))).map((c) => choice(c.title, null, () => { H.try = CHANGE[c.id] === 'normal' ? { status: 'normal', minutes: null, noGym: false, practice: null } : CHANGE[c.id]; go('h.try'); }, false, c.id)))] }; };
const drop = () => { H.try = null; phone.trail = ['home']; flow(() => draw('none')); }, keep = () => { H.extra = { ...H.extra, ...H.try }; H.try = null; phone.trail = ['home']; flow(() => draw('none')); };
routes['h.try'] = () => {
  const a = answerFor(now()), body = { ...base(), today: { ...now().today, ...H.try } }, b = answerFor(body);
  if (a.wait || b.wait) return { top: top(t('Not saved yet')), body: [h('p', { class: 'hint', role: 'status' }, t('Working it out.'))] };
  const w = b.today, trying = H.idea && !quietWeek(b);
  if (trying) { const c = weekRows(b, a), n = c.filter((d) => d.was || d.changed).length, mine = c[0].done ? null : lift(b.days[0]), still = b.days[0].practice && H.try.cantTrain;
    return { cls: 'living trying', top: [round('close', 'Put it back', drop), h('span', { class: 'top-t' }, t('Not saved yet')), h('span', { class: 'round none' })], body: [h1(!n && !still ? t('Your week stays as it is.') : mine ? `${t('Today')}: ${mine.title}, ${mine.minutes} min.` : `${b.home.title}.`), h('p', { class: 'hint' }, still ? t('%@ stays in your week until you say it is off.', b.words.Practice) : !n ? t('It already fits that.') : n === 1 && c[0].was ? t('The rest of your week stays.') : t('%@ days change.', n)), week(c, { now: base().now }), b.home.painLine && h('p', { class: 'note' }, t("Your team can't see this. Tell your coach yourself."))],
      foot: h('div', { class: 'two-btn' }, btn(t('Put it back'), drop, { cls: 'glass', k: 'putback' }), btn(t('Use this plan'), keep, { k: 'keep' })) }; }
  return { top: top(t('Not saved yet')), body: [h1(w && b.home.state !== 'paused' ? `${w.title}, ${w.minutes} min` : b.home.title), h('p', { class: 'hint' }, b.home.line ?? ''), h('h2', {}, t('What changes')), compare(a, b), b.home.painLine && h('p', { class: 'note' }, t("Your team can't see this. Tell your coach yourself."))],
    foot: [btn(t('Use this plan'), keep), link(t('Put it back'), drop)] };
};
routes['h.evening'] = () => ({ top: top(t('Today')), body: [h1(t('How hard was practice?')), h('div', { class: 'options', role: 'radiogroup' }, ['Easy', 'Normal', 'Hard', 'Very hard', "It didn't happen"].map((x) => choice(t(x), null, () => { H.eve = x; draw(); }, H.eve === x)))], foot: [btn(H.eve ? t('Save') : t('Pick one'), () => { H.extra = { ...H.extra, eveningAnswered: true }; H.eve = null; phone.trail = ['home']; draw('back'); }, { off: !H.eve, k: 'next' }), link(t('Not tonight'), () => { H.extra = { ...H.extra, eveningSkipped: true }; phone.trail = ['home']; draw('back'); })] });
