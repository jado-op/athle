import test from 'node:test';
import assert from 'node:assert/strict';
import { OBJECTIVES } from '../src/campus/objectives-all.js';
import { loadObjectives, objectiveCoverage, validateObjectives } from '../src/campus/objectives.js';
import { assessmentItems } from '../src/campus/assessment-items.js';
import { isConceptHeld } from '../src/campus/publication.js';

test('objectives: every one is valid and every concept has one (Phase 3.1B D13–15)', () => {
  assert.deepEqual(validateObjectives(OBJECTIVES), []);
  const cov = objectiveCoverage(OBJECTIVES);
  assert.deepEqual(cov.conceptsWithout, []);
  assert.equal(cov.objectives, OBJECTIVES.length);
});

test('objectives: the static index holds exactly the files in objectives/', async () => {
  const loaded = await loadObjectives();
  assert.deepEqual(loaded.map((o) => o.id).sort(), OBJECTIVES.map((o) => o.id).sort());
});

test('objectives: coverage is truthful — no transfer is delivered, retrievals never scored, held kept apart', () => {
  const items = assessmentItems();
  const cov = objectiveCoverage(OBJECTIVES, { items });
  assert.equal(cov.transferDelivered, 0, 'transfer questions are not in the pack');
  for (const i of items) if (i.kind === 'retrieval') assert.equal(i.scored, false, i.id);
  assert.equal(cov.scored + cov.unscoredOnly + cov.none, cov.objectives);
  const held = OBJECTIVES.filter((o) => isConceptHeld(o.concept)).length;
  assert.equal(cov.held, held);
  // An open objective never claims a held item (the validator's rule, checked on the real set).
  const byID = new Map(items.map((i) => [i.id, i]));
  for (const o of OBJECTIVES) {
    if (isConceptHeld(o.concept)) continue;
    for (const a of o.assessments) assert.notEqual(byID.get(a.item)?.held, true, `${o.id} → ${a.item}`);
  }
});

test('objectives: invalid fixtures are each caught', () => {
  const items = assessmentItems();
  const open = OBJECTIVES.find((o) => !isConceptHeld(o.concept) && o.assessments.some((a) => byKind(items, a.item) === 'retrieval'));
  const base = structuredClone(open);
  const check = (o, re) => assert.ok(validateObjectives([o], { items }).some((p) => re.test(p)), `expected ${re}`);
  const heldItem = items.find((i) => i.held && i.kind === 'scenario');
  check({ ...base, assessments: [{ item: heldItem.id, method: 'application', rationale: 'A held step mapped from an open objective.' }] },
    /held item|doesn't teach/);
  const retrieval = base.assessments.find((a) => byKind(items, a.item) === 'retrieval');
  check({ ...base, assessments: [{ ...retrieval, method: 'recognition' }] }, /can't be recognition/);
  const foreign = items.find((i) => i.kind === 'transfer' && i.concept !== base.concept);
  check({ ...base, assessments: [{ item: foreign.id, method: 'transfer', rationale: 'Another concept\'s transfer question.' }] },
    /another concept's transfer/);
  check({ ...base, assessments: [{ item: 'nope#a', method: 'application', rationale: 'An item that does not exist at all.' }] }, /unknown item/);
  check({ ...base, id: 'objective.bad' }, /id/);
  check({ ...base, statement: 'Unlock your potential and crush every goal you have set.' }, /./);
});

function byKind(items, id) { return items.find((i) => i.id === id)?.kind; }
