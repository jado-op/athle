// node content/pilot/campus/report.mjs   prints every check for the pilot and for the questions in the app today.
import * as C from './checks.mjs';
import { PILOT, scored } from './activities.mjs';
import { existing } from './existing.mjs';
const pilot = scored().map((q) => ({ id: q.id, concept: q.concept, prompt: q.prompt, best: q.options[0][0], wrong: q.options.slice(1).map((o) => o[0]), terms: q.terms }));
const old = existing(); const f = (x) => (Math.round(x * 10) / 10).toString(); const pc = (x) => `${Math.round(100 * x)} %`;
for (const [name, qs] of [['PILOT', pilot], ['IN THE APP TODAY', old]]) {
  console.log(`\n== ${name}: ${qs.length} questions`);
  const t = C.lengthTest(qs), r = C.lengthRanks(qs);
  console.log(`best is the longest: ${t.longest} of ${t.n}, by chance ${f(t.expected)}, exact p ${t.p.toPrecision(2)}, 95 % interval ${t.interval.map(pc).join(' to ')}`);
  console.log(`length rank with three answers (${r.three}): longest ${f(r.longest)}, middle ${f(r.middle)}, shortest ${f(r.shortest)}`);
  const sp = qs.map(C.spread).sort((a, b) => a - b); console.log(`longest / shortest answer: median ${sp[sp.length >> 1].toFixed(2)}, max ${sp.at(-1).toFixed(2)}, above 1.4: ${sp.filter((x) => x > 1.4).length}`);
  for (const s of C.ruleScores(qs)) console.log(`  rule "${s.name}": ${f(s.right)} right, chance ${f(s.chance)}`);
  const wrong = qs.flatMap((q) => q.wrong); console.log(`absolute word: best ${qs.filter((q) => C.ABSOLUTE.test(q.best)).length}/${qs.length}, wrong ${wrong.filter((w) => C.ABSOLUTE.test(w)).length}/${wrong.length}`);
  console.log(`small learner, options only, trained on the other concepts: ${f(C.leaveGroupOut(qs, (q) => q.concept))} right, chance ${f(C.ruleScores(qs)[0].chance)}`);
  const g = qs.map((q) => C.grade([q.prompt, q.best, ...q.wrong].map((x) => x.replace(/[”"]/g, '').replace(/([^.!?])$/, '$1.')).join(' '))).sort((a, b) => a - b);
  console.log(`reading grade: median ${f(g[g.length >> 1])}, highest ${f(g.at(-1))}; longest sentence ${Math.max(...qs.map((q) => C.longestSentence(q.prompt)))} words; prompts over 35 words: ${qs.filter((q) => C.words(q.prompt).length > 35).length}`);
  const a = C.setAnswer(qs); console.log(`option sets: ${a.sets}, used once: ${a.single}, options never right: ${a.neverRight}; best possible score from the options alone: ${a.ceiling} (chance ${f(a.chance)})`);
  const rp = C.repeated(qs.map((q) => [q.id, q.prompt])).map((x) => x[0]); console.log(`repeated 5-word phrases between question texts: ${rp.length}${name === 'PILOT' ? ` (${rp.join(' / ')})` : ''}`);
}
const w = C.train(old); console.log(`\nlearner trained on today's questions, tried on the pilot: ${f(pilot.reduce((s, q) => s + C.guess(w, q), 0))} of ${pilot.length}, chance ${f(pilot.length / 3)}`);
console.log('flags in the pilot:');
for (const q of pilot) { const all = [q.prompt, q.best, ...q.wrong].join(' '); const x = [];
  if (C.spread(q) > 1.4) x.push(`length spread ${C.spread(q).toFixed(2)}`); if (C.longestSentence(all) > 20) x.push(`sentence ${C.longestSentence(all)} words`);
  const terms = C.SPORT_TERMS.filter((t) => new RegExp(`\\b${t}s?\\b`, 'i').test(all) && !(t in q.terms)); if (terms.length) x.push(`unexplained: ${terms}`);
  if (C.IDIOMS.test(all)) x.push('idiom'); if (C.HELD_WORDS.test(all)) x.push('held topic word');
  if (x.length) console.log(' ', q.id, x.join('; ')); }
const pos = [0, 0, 0]; for (const q of pilot) for (let o = 0; o < 200; o++) pos[C.present([0, 1, 2], q.id, o).indexOf(0)]++;
console.log('place of the best answer over 200 showings each:', pos.map((x) => pc(x / 6000)).join(' '));
console.log('same order twice in a row:', pc(pilot.reduce((s, q) => { let n = 0; for (let o = 0; o < 200; o++) n += C.present([0, 1, 2], q.id, o).join() === C.present([0, 1, 2], q.id, o + 1).join(); return s + n / 200; }, 0) / pilot.length));
console.log('\nwhat a number of questions can show (chance 1/3, false alarm at most 5 %):');
for (const n of [30, 120]) console.log(` n=${n}`, [0.4, 0.5, 0.6, 0.7].map((q) => { const p = C.power(n, q); return `true ${pc(q)}: noticed ${pc(p.power)} (alarm from ${p.threshold})`; }).join(' · '));
console.log(' 10 of 30 =', C.interval(10, 30).map(pc).join(' to ')); for (const [k, n] of [[4, 5], [5, 5], [6, 8], [8, 8]]) console.log(` ${k} of ${n} testers right =`, C.interval(k, n).map(pc).join(' to '));
for (const n of [5, 8]) console.log(` a problem that ${'30 %'} of athletes have shows up at least once among ${n}: ${pc(1 - 0.7 ** n)}; one that 10 % have: ${pc(1 - 0.9 ** n)}`);
