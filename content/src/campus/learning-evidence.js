import { createHash } from 'node:crypto';
import { validateObjectives } from './objectives.js';
import { OBJECTIVES } from './objectives-all.js';
import { assessmentItems } from './assessment-items.js';
import { isConceptHeld } from './publication.js';

// A compound prompt is still one item. The second target is context only.
const primary = new Map([
  ['tr-practice-counts#a', 'obj.training-science.practice-already-counts.practice-is-training'],
  ['sc-read-claims#retrieval', 'obj.long-term.confidence-in-a-claim.not-proven'],
]);

// Bump only the changed dimensions for a retained identity. A new educational
// meaning needs a fresh source ID. Retired identities may never be reassigned.
const revisions = new Map(); // id -> { itemRevision, mappingRevision, scoringRevision }
// Append keys here when retiring an item. Keep the original fingerprint in the ledger.
export const retired = new Set();
// N1 (#12 review 7794813584): a temporary withdrawal (revoked or restricted lesson, held item or concept)
// keeps its ledger rows. They stay reserved, are skipped by the exact comparison while withdrawn and must
// match their accepted row again when the lesson returns. Only `retired` gives an identity up for good.
export function withdrawnIdentities(pack, { objectives = OBJECTIVES } = {}) {
  const { restricted, revoked, heldConcepts } = pack.eligibility;
  const hidden = new Set([...restricted, ...revoked]);
  const graph = pack.graph.concepts;
  const out = new Set();
  for (const i of assessmentItems()) if (i.held || hidden.has(i.lesson)) out.add(i.id);
  for (const o of objectives) {
    if (!Object.hasOwn(graph, o.concept) || heldConcepts.includes(o.concept) || isConceptHeld(o.concept)) out.add(o.id);
  }
  return out;
}
const valid = (value, id) => { if (!value) throw new Error('Invalid Campus learning evidence: ' + id); };
const positive = n => Number.isSafeInteger(n) && n > 0;
const fingerprint = value => createHash('sha256').update(JSON.stringify(value)).digest('hex').slice(0, 16);

export function learningEvidence(pack, { objectives = OBJECTIVES, versions = revisions, audit, companionAudit } = {}) {
  const { restricted, revoked, heldConcepts } = pack.eligibility;
  const hidden = new Set([...restricted, ...revoked]);
  const graph = pack.graph.concepts;
  const authored = assessmentItems();
  const errors = validateObjectives(objectives, { items: authored });
  valid(!errors.length, errors.join(', '));
  const source = new Map(authored.map(i => [i.id, i]));
  valid(source.size === authored.length, 'duplicate authored item');
  for (const [key, concept] of Object.entries(graph)) {
    valid(!heldConcepts.includes(key) && !isConceptHeld(key) &&
      concept.lessons.every(id => !hidden.has(id)), key);
  }
  const links = new Map(), seen = new Set(), records = [], items = [];
  for (const o of objectives) {
    valid(!seen.has(o.id) && !retired.has(o.id) && positive(o.revision) &&
      o.id.startsWith('obj.' + o.concept + '.'), o.id);
    seen.add(o.id);
    if (!Object.hasOwn(graph, o.concept) || heldConcepts.includes(o.concept) || isConceptHeld(o.concept)) continue;
    valid(graph[o.concept].lessons.some(id => !hidden.has(id)), o.id);
    if (companionAudit) companionAudit[o.id] = [o.revision, fingerprint([o.statement, o.type, o.response])];
    records.push({ id: o.id, concept: o.concept, revision: o.revision });
    for (const { item, method } of o.assessments) {
      const src = source.get(item);
      valid(src, item);
      if (!src.delivered || src.held || hidden.has(src.lesson)) continue;
      valid(graph[o.concept].lessons.includes(src.lesson), item);
      const list = links.get(item) ?? [];
      valid(!list.some(m => m.objective === o.id), item);
      list.push({ objective: o.id, method });
      links.set(item, list);
    }
  }
  const delivered = new Set();
  for (const lesson of pack.lessons) {
    valid(!hidden.has(lesson.id) && positive(lesson.revision), lesson.id);
    for (const b of lesson.blocks) {
      const retrieval = b.type === 'retrieval';
      if (!retrieval && b.type !== 'scenario') continue;
      if (retrieval) valid(b.responseMode === 'think_then_reveal', lesson.id + '#retrieval');
      for (const n of retrieval ? [b] : b.nodes) {
        const id = lesson.id + '#' + (retrieval ? 'retrieval' : n.id);
        const src = source.get(id);
        valid(src?.delivered && !src.held && src.prompt === n.prompt && src.kind === b.type && !retired.has(id) &&
          !delivered.has(id) && src.lesson === lesson.id && src.revision === lesson.revision, id);
        delivered.add(id);
        const list = links.get(id) ?? [];
        const first = primary.get(id) ?? (list.length === 1 ? list[0].objective : null);
        valid(!list.length || list.some(m => m.objective === first), id);
        // Keep the audited primary first even if authoring order changes.
        list.sort((a, b) => Number(b.objective === first) - Number(a.objective === first) ||
          (a.objective < b.objective ? -1 : a.objective > b.objective ? 1 : 0));
        const mappings = list.map(({ objective, method }) => {
          valid((retrieval ? ['recall', 'explanation', 'self_assessed'] : ['recognition', 'application']).includes(method), id);
          return { objective, method, role: objective === first ? 'primary' : 'secondary' };
        });
        const kinds = retrieval ? [] : n.choices.map(c => c.kind);
        const scored = kinds.includes('appropriate') && kinds.some(k =>
          ['misconception', 'inappropriate', 'potentially_unsafe'].includes(k));
        valid(scored === src.scored, id);
        const scoring = retrieval ? 'self_check' : scored ? 'one_best' : 'unscored';
        const response = retrieval ? 'think_reveal' : 'single_choice';
        const { itemRevision = 1, mappingRevision = 1, scoringRevision = 1 } = versions.get(id) ?? {};
        valid([itemRevision, mappingRevision, scoringRevision].every(positive), id);
        items.push({ id, lesson: lesson.id, lessonRevision: lesson.revision, itemRevision, mappingRevision,
          scoringRevision, response, scoring, mappings });
        if (companionAudit && !retrieval) {
          companionAudit[id] = [scoringRevision, fingerprint(n.choices.map(c => c.verdict))];
        }
        if (audit) audit[id] = [
          [itemRevision, fingerprint([n.prompt, n.reveal, n.misconception, n.next, b.responseMode, n.choices?.map(c => [c.text, c.why, c.next])])],
          [mappingRevision, fingerprint(mappings)],
          [scoringRevision, fingerprint([response, scoring, kinds])],
        ];
      }
    }
  }
  for (const src of source.values()) {
    if (src.delivered && !hidden.has(src.lesson)) valid(delivered.has(src.id), src.id);
  }
  return { version: 1, objectives: records, items };
}
