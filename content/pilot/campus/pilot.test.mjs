// node --test content/pilot/campus/pilot.test.mjs   (not part of `npm test`: that runs content/test/ only)
import test from 'node:test'; import assert from 'node:assert/strict'; import fs from 'node:fs'; import path from 'node:path'; import { fileURLToPath } from 'node:url';
import * as C from './checks.mjs'; import { PILOT, scored, JOBS } from './activities.mjs'; import { markdown, OUT, reviewer, REVIEW } from './render.mjs';
import { campusPayload } from '../../src/campus/index.js'; import { conceptKey, conceptStates, isConceptHeld, isPublished } from '../../src/campus/publication.js';
import { OUT as TRY, page } from '../../../docs/project-zero/campus-pilot/try/build.mjs';
import { LESSONS } from '../../src/campus/all.js'; import { MISCONCEPTIONS } from '../../src/campus/misconceptions.js'; import { CONCEPTS } from '../../src/campus/curriculum.js';
const root = fileURLToPath(new URL('../../../', import.meta.url));
const qs = scored().map((q) => ({ id: q.id, prompt: q.prompt, best: q.options[0][0], wrong: q.options.slice(1).map((o) => o[0]) }));

test('ten concepts, four activities each, none held, each taught by a published lesson, each with a known misconception', () => {
  assert.equal(PILOT.length, 10); assert.equal(qs.length, 30); assert.equal(new Set(PILOT.map((c) => c.concept)).size, 10);
  for (const c of PILOT) { assert.ok(CONCEPTS.some((x) => conceptKey(x) === c.concept)); assert.equal(isConceptHeld(c.concept), false, c.concept);
    assert.ok(LESSONS.some((l) => l.id === c.lesson && isPublished(l) && l.concepts.includes(c.concept)), c.lesson);
    const m = MISCONCEPTIONS.find((x) => x.id === c.misconception); assert.ok(m && !m.held && m.concepts.includes(c.concept), c.misconception);
    assert.ok(c.explain.prompt && c.explain.compare.length && c.unsure); }
});
test('nothing outside this folder uses the pilot, and the pack does not contain it', () => {
  const hits = []; const skip = new Set(['node_modules', '.git', 'dist', 'docs']);
  const walk = (d) => { for (const e of fs.readdirSync(d, { withFileTypes: true })) { const p = path.join(d, e.name); if (e.isDirectory()) { if (!skip.has(e.name) && p !== path.join(root, 'content/pilot')) walk(p); } else if (/\.(m?js|swift|json|ya?ml|sh)$/.test(e.name) && fs.statSync(p).size < 3e6 && /pilot\/campus|campus-pilot/.test(fs.readFileSync(p, 'utf8'))) hits.push(p); } };
  walk(root); assert.deepEqual(hits, []);
  const pack = JSON.stringify(campusPayload()); for (const q of qs) assert.ok(!pack.includes(q.prompt), q.id);
});
test('no question touches a topic that waits for a professional', () => { for (const q of qs) assert.ok(!C.HELD_WORDS.test([q.prompt, q.best, ...q.wrong].join(' ')), q.id); });
test('no simple trick finds the best answer, and none avoids it', () => {
  for (const r of C.ruleScores(qs)) assert.ok(r.right >= 5 && r.right < 15, `${r.name}: ${r.right} of 30`);
  assert.ok(C.lengthTest(qs).p > 0.05); for (const q of qs) assert.ok(C.spread(q) <= 1.4, `${q.id} ${C.spread(q)}`);
});
test('the options alone never carry the answer: one shared set per idea, each option right exactly once', () => {
  const a = C.setAnswer(qs); assert.deepEqual([a.sets, a.single, a.neverRight, a.ceiling], [10, 0, 0, 10]);
  for (const c of PILOT) assert.deepEqual(JOBS.map((j) => c[j].right).sort(), [0, 1, 2], c.concept);
});
test('the best answer lands in every place about equally often', () => { const n = [0, 0, 0]; for (const q of qs) for (let o = 0; o < 100; o++) n[C.present([0, 1, 2], q.id, o).indexOf(0)]++; for (const x of n) assert.ok(x > 900 && x < 1100, String(n)); });
test('three different answers, each with its own explanation, in short plain sentences', () => {
  for (const q of scored()) { assert.equal(new Set(q.options.map((o) => o[0])).size, 3); assert.ok(q.options.every((o) => o[1].length > 20)); assert.ok(C.longestSentence(q.prompt) <= 25, `${q.id} ${C.longestSentence(q.prompt)}`); }
  for (const c of PILOT) assert.equal(new Set(JOBS.map((j) => c[j].prompt)).size, 3);
});
test('the readable versions match the data', () => { assert.equal(fs.readFileSync(OUT, 'utf8'), markdown()); assert.equal(fs.readFileSync(REVIEW, 'utf8'), reviewer()); assert.equal(fs.readFileSync(TRY, 'utf8'), page()); });
