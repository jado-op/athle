/**
 * Every assessment item Campus has authored, with a stable id, what kind of response it asks for, and whether the
 * app really scores or even delivers it (Phase 3.1B, Part D). This is the list objectives may map to; an item is
 * never mapped just because it sits in the lesson (each mapping carries its own rationale in objectives/*.js).
 *
 * Item ids:
 *   `<lesson>#<node>`      a scenario step (the app's review item id is the same string, CampusPack.reviewItems)
 *   `<lesson>#retrieval`   the lesson's think-then-reveal question
 *   `<concept>#transfer`   the concept's transfer question in curriculum.js
 *
 * `scored` mirrors the app exactly: a scenario step becomes a scored single-choice review item only when it has an
 * appropriate choice and, with the choices that score as wrong (inappropriate, misconception, potentially unsafe),
 * at least two options. Think-then-reveal is never scored (the athlete compares their own answer: self-assessed).
 * Transfer questions are authored but not in the pack, so not delivered at all.
 */
import { LESSONS } from './all.js';
import { CONCEPTS } from './curriculum.js';
import { SCENARIO_KINDS } from './scenario-kinds.js';
import { conceptKey, isLessonHeld, isConceptHeld, isPublished } from './publication.js';

/** How an item asks: what the learner has to produce. Order = how much it shows of understanding. */
export const METHODS = {
  recognition: 'picks the right answer among options',
  recall: 'brings the answer back from memory without options',
  explanation: 'says why, in their own words',
  application: 'uses the idea on a concrete situation',
  transfer: 'uses it on a situation unlike the lesson',
  self_assessed: 'compares their own answer with a reveal; nothing is checked',
};

const WRONG = new Set(['inappropriate', 'misconception', 'potentially_unsafe']);

/** The scored-ness rule of CampusPack.reviewItems, on the content side. */
export function scenarioStepScored(lessonID, node) {
  const kinds = node.choices.map((_, i) => SCENARIO_KINDS[`${lessonID}/${node.id}/${i}`]);
  const best = kinds.indexOf('appropriate');
  if (best < 0) return false;
  return 1 + kinds.filter((k) => WRONG.has(k)).length >= 2;
}

export function assessmentItems({ lessons = LESSONS, concepts = CONCEPTS } = {}) {
  const items = [];
  for (const l of lessons) {
    const held = isLessonHeld(l);
    const delivered = isPublished(l);
    for (const b of l.blocks) {
      if (b.type === 'scenario') {
        for (const n of b.nodes) {
          const scored = scenarioStepScored(l.id, n);
          items.push({ id: `${l.id}#${n.id}`, kind: 'scenario', lesson: l.id, revision: l.revision ?? 1, held, delivered,
            scored, prompt: n.prompt, defaultMethod: 'application' });
        }
      } else if (b.type === 'retrieval') {
        items.push({ id: `${l.id}#retrieval`, kind: 'retrieval', lesson: l.id, revision: l.revision ?? 1, held, delivered,
          scored: false, prompt: b.prompt, defaultMethod: 'recall' });
      }
    }
  }
  for (const c of concepts) {
    if (!c.transfer) continue;
    const key = conceptKey(c);
    items.push({ id: `${key}#transfer`, kind: 'transfer', concept: key, revision: 1, held: isConceptHeld(key),
      delivered: false, scored: false, prompt: c.transfer, defaultMethod: 'transfer' });
  }
  return items;
}

export const itemsByID = (items = assessmentItems()) => new Map(items.map((i) => [i.id, i]));
