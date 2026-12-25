// The 141 scored questions the app has today, as the app offers them (`CampusPack.reviewQuestion`), for comparison. Reads only.
import { LESSONS } from '../../src/campus/all.js';
import { isPublished } from '../../src/campus/publication.js';
import { SCENARIO_KINDS } from '../../src/campus/scenario-kinds.js';
import { scenarioStepScored } from '../../src/campus/assessment-items.js';
const WRONG = new Set(['inappropriate', 'misconception', 'potentially_unsafe']);
export const existing = () => LESSONS.filter(isPublished).flatMap((l) => l.blocks.filter((b) => b.type === 'scenario').flatMap((b) =>
  b.nodes.filter((n) => scenarioStepScored(l.id, n)).map((n) => { const k = n.choices.map((_, i) => SCENARIO_KINDS[`${l.id}/${n.id}/${i}`]);
    return { id: `${l.id}#${n.id}`, concept: l.id, prompt: n.prompt, best: n.choices[k.indexOf('appropriate')].text, wrong: n.choices.filter((_, i) => WRONG.has(k[i])).map((c) => c.text) }; })));
