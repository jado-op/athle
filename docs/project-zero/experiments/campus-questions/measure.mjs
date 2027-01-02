// Can the scored Campus questions be answered without knowing anything? Run: node docs/project-zero/experiments/campus-questions/measure.mjs
// Reads the content only. Mirrors `CampusPack.reviewQuestion`: the best choice plus the choices that score as wrong.
import fs from 'node:fs';
import { LESSONS } from '../../../../content/src/campus/all.js';
import { isPublished } from '../../../../content/src/campus/publication.js';
import { SCENARIO_KINDS } from '../../../../content/src/campus/scenario-kinds.js';
import { scenarioStepScored } from '../../../../content/src/campus/assessment-items.js';

const WRONG = new Set(['inappropriate', 'misconception', 'potentially_unsafe']);
const ABSOLUTE = /\b(always|never|only|just|all|every|nothing|must|whatever|anyway|ignore|skip|double|twice)\b/i;
const questions = [];
for (const lesson of LESSONS.filter(isPublished))
  for (const block of lesson.blocks.filter((b) => b.type === 'scenario'))
    for (const node of block.nodes.filter((n) => scenarioStepScored(lesson.id, n))) {
      const kinds = node.choices.map((_, i) => SCENARIO_KINDS[`${lesson.id}/${node.id}/${i}`]);
      questions.push({ lesson: lesson.id, best: node.choices[kinds.indexOf('appropriate')].text,
        wrong: node.choices.filter((_, i) => WRONG.has(kinds[i])).map((c) => c.text), first: kinds[0] === 'appropriate' });
    }
const longest = (q, t = (s) => s) => t(q.best).length > Math.max(...q.wrong.map((w) => t(w).length));
const byLesson = Map.groupBy(questions, (q) => q.lesson);
const count = (f) => questions.filter(f).length;
console.log('scored questions', questions.length, 'in lessons', byLesson.size);
console.log('expected right by guessing', (questions.reduce((s, q) => s + 1 / (1 + q.wrong.length), 0)).toFixed(1));
console.log('best answer is the longest', count((q) => longest(q)));
console.log('... at least half as long again', count((q) => q.best.length >= 1.5 * Math.max(...q.wrong.map((w) => w.length))));
console.log('lessons where "always the longest" gets every question right', [...byLesson.values()].filter((v) => v.every((q) => longest(q))).length);
console.log('two options only', count((q) => q.wrong.length === 1), '| best listed first in the lesson', count((q) => q.first));
const wrong = questions.flatMap((q) => q.wrong);
console.log('an absolute word in the best answer', count((q) => ABSOLUTE.test(q.best)), 'of', questions.length, '| in a wrong one', wrong.filter((w) => ABSOLUTE.test(w)).length, 'of', wrong.length);
for (const lang of ['de', 'es', 'fr', 'pt-BR', 'it', 'ja']) {
  const t = JSON.parse(fs.readFileSync(new URL(`../../../../l10n/${lang}.content.json`, import.meta.url)));
  console.log(lang, 'longest', count((q) => longest(q, (s) => t[s] ?? s)));
}
