// Synthetic athletes for the parity checks: representative sports, time limits, competition dates, experience, equipment and
// every safety restriction. `now` is given by the caller; the app always plans for the real "now".
const base = { gym: { place: 'gym' }, home: { place: 'home', extras: ['dumbbell'] }, none: { place: 'none' } };
const A = (id, sport, age, experience, kit, practiceDays, more = {}) => ({ id, sport, age, experience, ...base[kit], practiceDays, ...more });
// `phase: 'given'` = the athlete said when the season is. Without it the season is unknown, as for everyone straight after setup.
const lifter = { finished: 5, joinedDaysAgo: 70, phase: 'given' }, fresh = { finished: 0, joinedDaysAgo: 0 };
export const season = { in: { seasonStartsIn: -40, seasonEndsIn: 60 }, pre: { seasonStartsIn: 25, seasonEndsIn: 120 }, off: { seasonStartsIn: 150, seasonEndsIn: 240 } };
const g = (...days) => ({ games: days.map((inDays) => ({ inDays })) });
export const CASES = [];
const add = (name, athlete, today = {}) => CASES.push({ name, athlete, today });
const every = [
  ['soccer', 16, 'intermediate', 'gym', [2, 4, 5], { ...season.in, ...g(3, 10), position: 'midfielder' }],
  ['skiing', 17, 'experienced', 'gym', [7, 1], { ...season.pre, ...g(11) }],
  ['football', 16, 'intermediate', 'gym', [2, 3, 4, 5], { ...season.in, ...g(3, 10), position: 'linebacker' }],
  ['basketball', 15, 'intermediate', 'home', [2, 4, 6], { ...season.in, ...g(4) }],
  ['volleyball', 22, 'experienced', 'gym', [], { ...season.off }],
  ['tennis', 19, 'intermediate', 'gym', [3, 6], { ...season.pre, ...g(18) }],
  ['swimming-diving', 14, 'beginner', 'none', [2, 3, 4, 5, 6], { ...season.pre }],
  ['cross-country', 34, 'intermediate', 'none', [], { ...season.pre, ...g(20) }],
  ['rowing', 20, 'experienced', 'gym', [2, 4, 7], { ...season.off }],
  ['golf', 47, 'beginner', 'home', [7], { ...season.in, ...g(1) }],
  ['wrestling', 18, 'experienced', 'gym', [2, 3, 5], { ...season.in, ...g(0) }],
];
for (const [sport, age, exp, kit, days, more] of every) {
  add(`${sport} usual day`, A(sport, sport, age, exp, kit, days, { ...more, ...lifter }));
  add(`${sport} first day`, A(sport + '-new', sport, age, exp, kit, days, { ...more, ...fresh }));
  add(`${sport} 20 minutes`, A(sport, sport, age, exp, kit, days, { ...more, ...lifter }), { minutes: 20 });
  add(`${sport} no gym`, A(sport, sport, age, exp, kit, days, { ...more, ...lifter }), { noGym: true });
}
const [soccer, ski] = every, S = (more, today, name) => add(name, A('soccer', 'soccer', 16, 'intermediate', 'gym', soccer[4], { ...season.in, position: 'midfielder', ...lifter, ...more }), today);
S(g(1), {}, 'game tomorrow'); S(g(0), {}, 'game today'); S(g(-1), {}, 'game yesterday'); S(g(2, 5), {}, 'two games ahead');
for (const [n, games] of [['one game', g(4)], ['the same game every week', g(4, 11)]]) add(`beginner, four practices, ${n}`, A('soccer-new', 'soccer', 16, 'beginner', 'none', [2, 3, 4, 5], { ...fresh, ...games }));
S({ practiceDays: [1, 2, 3, 4, 5, 6, 7] }, { practice: 'off' }, 'practice off today'); S({ practiceDays: [] }, {}, 'no fixed days');
S({ practiceDays: [1, 2, 3, 4, 5, 6, 7] }, {}, 'practice every day, a week behind them');
S({ practiceDays: [] }, { busyOn: [0] }, "can't train today"); S({ practiceDays: [] }, { status: 'travel' }, 'travelling');
for (const area of ['knee', 'back', 'shoulder', 'ankle', 'head']) S({ practiceDays: [] }, { pain: [area], painLevel: 'some' }, `safety: ${area} hurts`);
S({ practiceDays: [] }, { pain: ['knee'], painLevel: 'lot' }, 'safety: knee hurts a lot'); S({ practiceDays: [] }, { painOpen: ['knee'] }, 'safety: knee from yesterday, not cleared');
S({ practiceDays: [] }, { status: 'sick' }, 'safety: sick'); S({ practiceDays: [] }, { illness: 'yes' }, 'safety: ill in the check-in'); S({ practiceDays: [] }, { illness: 'unsure' }, 'safety: maybe ill');
S({ practiceDays: [] }, { status: 'paused' }, 'safety: paused after a head knock'); S({ practiceDays: [], age: 13 }, {}, 'age 13 says intermediate');
S({ practiceDays: [], joinedDaysAgo: 40 }, {}, 'joined 40 days ago');
// Only what a comparison may look at: decisions and content, never wording that depends on language files.
export const digest = (out) => ({ phase: out.phase, held: out.held ?? null, gate: out.gate, today: short(out.today), days: out.days.map((d) => ({ in: d.inDays, practice: d.practice, game: d.game, workout: short(d.workout) })) });
const short = (w) => w == null ? null : { title: w.title, type: w.type, minutes: w.minutes, codes: w.codes, items: w.items.map((i) => `${i.slug} ${i.sets}x${i.amount}`) };
// What the real app is asked for the same comparison (`parity-app.yml`): `node athletes.mjs > cases.json`.
if (process.argv[1]?.endsWith('athletes.mjs')) process.stdout.write(JSON.stringify(CASES));
