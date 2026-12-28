// node docs/project-zero/campus-pilot/try/build.mjs   writes index.html from page.html and content/pilot/campus/activities.mjs.
// Every question, answer and explanation comes from there. Never edit index.html by hand.
import fs from 'node:fs'; import path from 'node:path'; import { fileURLToPath } from 'node:url';
import { PILOT, JOBS, CLOSING, UNSURE_LABEL } from '../../../../content/pilot/campus/activities.mjs';
import { present } from '../../../../content/pilot/campus/checks.mjs';
import { MISCONCEPTIONS } from '../../../../content/src/campus/misconceptions.js';
import { LESSONS } from '../../../../content/src/campus/all.js';
const here = path.dirname(fileURLToPath(import.meta.url)), src = path.resolve(here, '../../../../content/src/campus');
export const OUT = path.join(here, 'index.html');
/** The content file a lesson is written in, for the reviewer's link. */
const files = fs.readdirSync(src, { recursive: true }).filter((f) => f.endsWith('.js')).map((f) => [f, fs.readFileSync(path.join(src, f), 'utf8')]);
const fileOf = (id) => { const hit = files.filter(([, t]) => t.includes(`id: '${id}', `) && t.includes('blocks:')); if (hit.length !== 1) throw new Error(`${id}: ${hit.map((h) => h[0])}`); return `content/src/campus/${hit[0][0]}`; };
export function page() {
  const ideas = PILOT.map((c) => ({ id: c.concept, title: c.title, unsure: c.unsure, options: c.options, explain: c.explain,
    belief: MISCONCEPTIONS.find((m) => m.id === c.misconception).belief, lesson: { id: c.lesson, title: LESSONS.find((l) => l.id === c.lesson).title, file: fileOf(c.lesson) },
    questions: JOBS.map((job) => ({ job, ...c[job] })) }));
  const data = JSON.stringify({ closing: CLOSING, unsureLabel: UNSURE_LABEL, ideas }).replace(/</g, '\\u003c');
  return fs.readFileSync(path.join(here, 'page.html'), 'utf8').replace('/*DATA*/', () => data).replace('/*PRESENT*/', () => present.toString());
}
if (process.argv[1] === fileURLToPath(import.meta.url)) fs.writeFileSync(OUT, page());
