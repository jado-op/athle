// Project Zero experiments on the real engine (aos-engine simulate). node make.mjs OUT_DIR
import fs from 'node:fs'; import path from 'node:path';
const out = process.argv[2]; fs.mkdirSync(out, { recursive: true });
const w = (name, o) => fs.writeFileSync(path.join(out, name + '.json'), JSON.stringify({ title: name, focus: 'project zero', seed: '1', ...o }));
const A = (sport, x = {}) => ({ id: 'pz-' + sport, sport, age: 16, experience: 'intermediate', equipment: 'fullGym', ...x });
// A · one athlete, only the sport changes: is the programming really different?
const SPORTS = ['soccer', 'basketball', 'skiing', 'swimming-diving', 'volleyball', 'golf', 'wrestling', 'cross-country', 'baseball', 'football'];
for (const s of SPORTS) {
  w('A-in-' + s, { athlete: A(s), schedule: { practiceDays: [1, 3, 5], gameDays: [6], seasonStartDay: -14, seasonEndDay: 120 }, days: 56 });
  w('A-off-' + s, { athlete: A(s), schedule: { practiceDays: [2], seasonStartDay: 170, seasonEndDay: 260 }, days: 56 });
}
// B · a new athlete with nothing: no kit, no practice given, by season phase
const PH = { pre: [30, 120], in: [-14, 90], post: [-120, -10], off: [170, 260] };
for (const s of ['soccer', 'basketball', 'cross-country', 'volleyball', 'swimming-diving', 'golf', 'skiing', 'tennis']) for (const [p, [a, b]] of Object.entries(PH)) {
  w(`B-${p}-${s}`, { athlete: A(s, { equipment: 'bodyweight', experience: 'beginner', age: 14 }), schedule: { practiceDays: [], seasonStartDay: a, seasonEndDay: b }, days: 7 });
}
// C · what "experience not asked" costs: the same true beginner, told and not told
for (const e of ['beginner', 'intermediate']) w('C-' + e, { athlete: A('basketball', { age: 15, experience: e }), schedule: { practiceDays: [1, 3, 5], seasonStartDay: 60, seasonEndDay: 160 }, days: 28 });
// D · a whole year of an alpine racer
w('D-year-skier', { athlete: A('skiing', { goals: ['strength', 'power'] }), schedule: { practiceDays: [2, 4, 6], gameDays: [7], seasonStartDay: 180, seasonEndDay: 290 }, days: 364,
  events: [{ day: 100, until: 120, kind: 'break' }, { day: 200, until: 206, kind: 'examWeek' }] });
// E · three weeks away, then back: what do the first loads do?
w('E-break', { athlete: A('basketball', { experience: 'experienced', age: 17, goals: ['strength'] }), schedule: { practiceDays: [2], seasonStartDay: 120, seasonEndDay: 220 }, days: 70, events: [{ day: 28, until: 48, kind: 'break' }] });
// F · weekly competitions entered as "game" and as "meet" (the app's taper reads the type)
for (const kind of ['game', 'meet']) w('F-' + kind, { athlete: A('track-and-field', { position: 'sprints', age: 17 }), days: 56,
  schedule: { practiceDays: [1, 2, 4], seasonStartDay: -14, seasonEndDay: 120, ...(kind === 'game' ? { gameDays: [6] } : {}) },
  events: kind === 'meet' ? [...Array(8).keys()].map((i) => ({ day: i * 7 + 5, kind: 'keyEvent' })) : [] });
