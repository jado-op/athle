// What is a setup question worth? For invented athletes every answer to one question is tried while the rest stays the same.
// Counted: how often the first workout, or the days and kinds of workouts in the first week, are not the same for all answers.
// Usage: node worth.mjs <athle.wasm> <packs> <shard> <of>   (prints JSON; add the shards up with worth-sum.mjs)
import fs from 'node:fs';
import { start } from '../page/js/engine.js';
const [wasm, packs, shard, of] = process.argv.slice(2);
const e = await start(await WebAssembly.compile(fs.readFileSync(wasm)), () => {});
const sports = ['soccer', 'football', 'basketball', 'skiing', 'volleyball', 'tennis', 'track-and-field', 'swimming-diving', 'wrestling', 'rowing'];
for (const p of ['core', ...sports]) e.pack(p, fs.readFileSync(`${packs}/${p}.json`));
e.call('ready');
let s = 7; const rnd = () => ((s = (s * 48271) % 2147483647) / 2147483647), one = (l) => l[Math.floor(rnd() * l.length)];
const weeks = [[], [3, 5], [2, 4, 6], [2, 3, 4, 5], [1, 7]];
const Q = {
  age: [13, 15, 17, 20, 28], sport: sports.slice(0, 5), experience: ['beginner', 'intermediate', 'experienced'], place: ['none', 'home', 'gym'],
  extras: [[], ['dumbbell'], ['dumbbell', 'bench', 'band']], practiceDays: weeks, games: [[], [{ inDays: 1 }], [{ inDays: 4 }], [{ inDays: 6 }]],
  goals: [[], ['strength'], ['speed'], ['endurance'], ['mobility']], phase: [undefined, 'IN_SEASON', 'PRE_SEASON', 'OFF_SEASON'], position: null,
};
const people = Array.from({ length: 48 }, (_, i) => ({ id: 'p' + i, age: one(Q.age), sport: one(sports), experience: one(Q.experience), place: one(Q.place), extras: [],
  practiceDays: one(weeks), games: one(Q.games), goals: [], finished: 0, joinedDaysAgo: 0, practiceStart: 1020, day: 5 + Math.floor(rnd() * 7) }));
const all = Object.fromEntries(e.call('sports').map((x) => [x.slug, x])), out = {};
const plan = (p) => { const { day, ...athlete } = p; return e.call('plan', { now: { y: 2026, m: 10, d: day, h: 16, min: 0 }, athlete, days: 7 }); };
people.forEach((p, i) => {
  if (i % of != shard) return;
  for (const [q, answers] of Object.entries(Q)) {
    const list = q === 'position' ? [undefined, ...all[p.sport].positions.slice(0, 4).map((x) => x.slug)] : answers;
    if (list.length < 2 || (q === 'extras' && p.place !== 'home')) continue;
    const seen = list.map((a) => plan({ ...p, [q]: a }));
    const first = new Set(seen.map((o) => JSON.stringify([o.page.title, o.today && [o.today.minutes, o.today.items.map((x) => [x.slug, x.sets, x.amount])]])));
    const week = new Set(seen.map((o) => JSON.stringify(o.days.map((d) => d.workout && [d.workout.title, d.workout.minutes]))));
    const r = (out[q] ??= { athletes: 0, first: 0, week: 0 });
    r.athletes++; r.first += first.size > 1; r.week += week.size > 1;
  }
});
console.log(JSON.stringify(out));
