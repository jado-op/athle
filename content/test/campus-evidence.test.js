import test from 'node:test';
import assert from 'node:assert/strict';
import { conceptStates } from '../src/campus/publication.js';
import fs from 'node:fs';
import { campusPayload, campusRelease } from '../src/campus/index.js';
import { OBJECTIVES } from '../src/campus/objectives-all.js';
import { assessmentItems } from '../src/campus/assessment-items.js';
import { learningEvidence, retired, withdrawnIdentities } from '../src/campus/learning-evidence.js';

const pack = campusPayload();
const registry = learningEvidence(pack);
const multi = 'tr-practice-counts#a';

test('the bundle companion covers only the delivered modern nodes and retrievals', () => {
  assert.equal(campusRelease(JSON.stringify(pack)).stored.sha256, campusRelease(JSON.stringify(pack)).sha256);
  assert.equal(pack.learningEvidence, undefined);
  assert.deepEqual(registry.items.map(i => i.id).sort(), assessmentItems().filter(i => i.delivered).map(i => i.id).sort());
  assert.equal(registry.objectives.length, 245);
  assert.equal(registry.items.filter(i => i.scoring === 'one_best').length, 141);
  assert.equal(registry.items.filter(i => i.scoring === 'self_check').length, 91);
  assert.equal(registry.items.filter(i => i.scoring === 'unscored').length, 4);
  assert.equal(registry.items.filter(i => !i.mappings.length).length, 5);
  assert.ok(registry.objectives.every(o => !pack.eligibility.heldConcepts.includes(o.concept)));
  assert.ok(!registry.items.some(i => i.id.endsWith('#transfer')));
  assert.deepEqual(JSON.parse(JSON.stringify(registry)), registry);
});

test('one direct target, no direction inferred from authoring order', () => {
  const reversed = learningEvidence(pack, { objectives: [...OBJECTIVES].reverse() });
  for (const r of [registry, reversed]) {
    const shared = r.items.filter(i => i.mappings.length > 1);
    assert.equal(shared.length, 2);
    for (const i of shared) {
      assert.equal(i.mappings.filter(m => m.role === 'secondary').length, 1);
      assert.equal(i.mappings.find(m => m.role === 'primary').objective,
        i.id === multi ? 'obj.training-science.practice-already-counts.practice-is-training'
          : 'obj.long-term.confidence-in-a-claim.not-proven');
    }
  }
});

test('reject missing nodes, ambiguous identifiers, held, restricted and revoked payloads', () => {
  for (const mutate of [
    p => p.lessons.pop(),
    p => p.lessons.push(p.lessons[0]),
    p => p.lessons[0].blocks.push(p.lessons[0].blocks.find(b => b.type === 'retrieval')),
    p => p.eligibility.revoked.push(p.lessons[0].id),
    p => p.eligibility.restricted.push(p.lessons[0].id),
    p => p.lessons[0].revision++,
    p => { p.lessons[0].blocks.find(b => b.type === 'scenario').nodes[0].id = 'retrieval'; },
  ]) {
    const p = structuredClone(pack);
    mutate(p);
    assert.throws(() => learningEvidence(p));
  }
  const p = structuredClone(pack);
  const id = p.lessons.pop().id;
  p.eligibility.revoked.push(id);
  // A stale graph still advertising the withdrawn lesson must be rebuilt too.
  assert.throws(() => learningEvidence(p));
  for (const [key, concept] of Object.entries(p.graph.concepts)) {
    concept.lessons = concept.lessons.filter(lesson => lesson !== id);
    if (!concept.lessons.length) delete p.graph.concepts[key];
  }
  assert.ok(learningEvidence(p).items.every(i => i.lesson !== id));
  const held = assessmentItems().find(i => i.held && i.lesson);
  assert.ok(!registry.items.some(i => i.id === held.id));
});

test('reject dangling, duplicate and unsupported educational links', () => {
  for (const mutate of [
    a => { a.item = 'absent#a'; }, a => { a.method = 'transfer'; },
    (a, o) => o.assessments.push(a), (_, o) => { o.revision = 0; },
  ]) {
    const objectives = structuredClone(OBJECTIVES);
    mutate(objectives[0].assessments[0], objectives[0]);
    assert.throws(() => learningEvidence(pack, { objectives }));
  }
});

test('compare each retained revision to its accepted wording, links and scoring rule', () => {
  const before = JSON.parse(fs.readFileSync(new URL('./campus-v1-revisions.json', import.meta.url)));
  const audit = {};
  learningEvidence(pack, { audit });
  matchRevisions(before, audit, retired, withdrawnIdentities(pack));
  for (const dimension of ['itemRevision', 'mappingRevision', 'scoringRevision']) {
    const versions = new Map([[multi, { [dimension]: 2 }]]);
    const changed = learningEvidence(pack, { versions }).items.find(i => i.id === multi);
    assert.deepEqual(changed, { ...registry.items.find(i => i.id === multi), [dimension]: 2 });
    versions.set(multi, { [dimension]: 0 });
    assert.throws(() => learningEvidence(pack, { versions }));
  }
});

test('revisions remain checked after bumps and retired IDs cannot be revived', () => {
  const row = [[2, 'new'], [1, 'map'], [1, 'score']];
  const ledger = { a: row };
  matchRevisions(ledger, { a: row }, new Set());
  assert.throws(() => matchRevisions(ledger, { a: [[2, 'changed'], ...row.slice(1)] }, new Set()));
  assert.throws(() => matchRevisions(ledger, { a: [[3, 'changed'], ...row.slice(1)] }, new Set()));
  assert.throws(() => matchRevisions(ledger, {}, new Set()));
  matchRevisions(ledger, {}, new Set(['a']));
  assert.throws(() => matchRevisions(ledger, { a: row }, new Set(['a'])));
});

test('feedback, response format and branching affect item semantics', () => {
  const baseline = {};
  learningEvidence(pack, { audit: baseline });
  const edited = structuredClone(pack);
  const lesson = edited.lessons[0];
  const retrieval = lesson.blocks.find(b => b.type === 'retrieval');
  retrieval.misconception = 'Changed feedback';
  const node = lesson.blocks.find(b => b.type === 'scenario').nodes[0];
  node.next = 'different-branch';
  const audit = {};
  learningEvidence(edited, { audit });
  for (const key of [lesson.id + '#retrieval', lesson.id + '#' + node.id]) {
    assert.notEqual(audit[key][0][1], baseline[key][0][1]);
  }
  retrieval.responseMode = 'new-format';
  assert.throws(() => learningEvidence(edited));
});

function matchRevisions(before, current, retiredIDs, withdrawnIDs = new Set()) {
  for (const [id, values] of Object.entries(current)) {
    assert.ok(!retiredIDs.has(id), 'retired ID reused: ' + id);
    assert.deepEqual(values, before[id], 'review the revision and fingerprint together: ' + id);
  }
  for (const id of Object.keys(before)) {
    assert.ok(Object.hasOwn(current, id) || retiredIDs.has(id) || withdrawnIDs.has(id), 'reserve missing ID: ' + id);
  }
  for (const id of retiredIDs) if (!id.startsWith("obj.")) assert.ok(Object.hasOwn(before, id), 'retain ledger history: ' + id);
}

test('reject prompt drift and keep the complete mapping stable across authoring order', () => {
  const changed = structuredClone(pack);
  changed.lessons[0].blocks.find(b => b.type === 'retrieval').prompt += ' changed';
  assert.throws(() => learningEvidence(changed));
  assert.deepEqual(learningEvidence(pack, { objectives: [...OBJECTIVES].reverse() }).items, registry.items);
});

test('only shipped objectives and delivered items survive, including unmapped prompts', () => {
  const evidence = registry;
  const inventory = assessmentItems();
  const states = conceptStates();
  const visible = OBJECTIVES.filter(o => states[o.concept].state === 'shipped');
  assert.equal(OBJECTIVES.length, 328);
  assert.equal(inventory.length, 483);
  assert.equal(evidence.objectives.length, 245);
  assert.deepEqual(evidence.objectives.map(o => o.id), visible.map(o => o.id));
  const delivered = inventory.filter(i => i.delivered && !i.held);
  assert.equal(evidence.items.length, 236);
  assert.deepEqual(evidence.items.map(i => i.id).sort(), delivered.map(i => i.id).sort());
  for (const item of evidence.items) {
    const source = delivered.find(i => i.id === item.id);
    assert.equal(item.scoring, source.scored ? 'one_best' : source.kind === 'retrieval' ? 'self_check' : 'unscored');
    assert.equal(item.lessonRevision, source.revision);
    const expected = visible.flatMap(o => o.assessments.filter(a => a.item === item.id).map(a => [o.id, a.method]));
    assert.deepEqual(item.mappings.map(m => [m.objective, m.method]).sort(), expected.sort());
    assert.equal(item.mappings.filter(m => m.role === 'primary').length, expected.length ? 1 : 0);
  }
  assert.equal(evidence.items.filter(i => !i.mappings.length && i.scoring === 'one_best').length, 3);
  assert.deepEqual(evidence.items.filter(i => i.mappings.length > 1).map(i => i.id).sort(),
    ['sc-read-claims#retrieval', 'tr-practice-counts#a']);
  const counts = visible.map(o => {
    const matches = evidence.items.filter(i => i.mappings.some(m => m.objective === o.id));
    return matches.length ? matches.filter(i => i.scoring === 'one_best').length : -1;
  });
  assert.deepEqual([-1, 0, 1, 2].map(n => counts.filter(c => c === n).length), [71, 49, 111, 14]);
});

test('audit objective wording and legacy verdicts without changing wire data', () => {
  const accepted = JSON.parse(fs.readFileSync(new URL('./campus-objective-verdict.json', import.meta.url)));
  for (const id of retired) if (id.startsWith("obj.")) assert.ok(Object.hasOwn(accepted, id), id);
  const companionAudit = {};
  learningEvidence(pack, { companionAudit });
  for (const [id, row] of Object.entries(companionAudit)) assert.deepEqual(row, accepted[id], id);
  const away = withdrawnIdentities(pack);
  for (const id of Object.keys(accepted)) assert.ok(Object.hasOwn(companionAudit, id) || retired.has(id) || away.has(id), id);
  const objectives = structuredClone(OBJECTIVES);
  const o = objectives.find(x => companionAudit[x.id]);
  o.statement += ' changed';
  const edited = structuredClone(pack);
  const lesson = edited.lessons.find(l => l.id === 'tr-practice-counts');
  lesson.blocks.find(b => b.type === 'scenario').nodes.find(n => n.id === 'a').choices[0].verdict += '!';
  const changed = {};
  learningEvidence(edited, { objectives, companionAudit: changed });
  for (const id of [o.id, multi]) assert.notEqual(changed[id][1], companionAudit[id][1]);
});

test('independent wording, mapping and scoring fingerprints', () => {
  function row(payload, objectives = OBJECTIVES) {
    const audit = {};
    learningEvidence(payload, { objectives, audit });
    return audit[multi];
  }
  const before = row(pack);
  const objectives = structuredClone(OBJECTIVES);
  const secondary = registry.items.find(i => i.id === multi).mappings.find(m => m.role === 'secondary');
  const target = objectives.find(o => o.id === secondary.objective);
  target.assessments = target.assessments.filter(a => a.item !== multi);
  const edited = structuredClone(pack);
  const lesson = edited.lessons.find(l => l.id === 'tr-practice-counts');
  const node = lesson.blocks.find(b => b.type === 'scenario').nodes.find(n => n.id === 'a');
  const wrong = node.choices.find(c => ['inappropriate', 'misconception'].includes(c.kind));
  wrong.kind = wrong.kind === 'misconception' ? 'inappropriate' : 'misconception';
  const rescored = row(edited);
  wrong.kind = wrong.kind === 'misconception' ? 'inappropriate' : 'misconception';
  wrong.why += '!';
  [row(edited), row(pack, objectives), rescored].forEach((after, dimension) => {
    assert.deepEqual(after.map((r, i) => r[1] !== before[i][1]), [0, 1, 2].map(i => i === dimension));
  });
});

test('a temporary withdrawal keeps its ledger rows reserved and checked on return (N1)', () => {
  const before = JSON.parse(fs.readFileSync(new URL('./campus-v1-revisions.json', import.meta.url)));
  const accepted = JSON.parse(fs.readFileSync(new URL('./campus-objective-verdict.json', import.meta.url)));
  const p = structuredClone(pack);
  const lesson = p.lessons.find(l => l.id === 'iq-decide-first') ?? p.lessons[0];
  p.lessons = p.lessons.filter(l => l !== lesson);
  p.eligibility.revoked.push(lesson.id);
  for (const [key, concept] of Object.entries(p.graph.concepts)) {
    concept.lessons = concept.lessons.filter(id => id !== lesson.id);
    if (!concept.lessons.length) delete p.graph.concepts[key];
  }
  const away = withdrawnIdentities(p);
  const audit = {}, companionAudit = {};
  learningEvidence(p, { audit, companionAudit });
  const base = {};
  learningEvidence(pack, { audit: base });
  const gone = Object.keys(base).filter(id => !Object.hasOwn(audit, id));
  assert.ok(gone.length > 0 && gone.every(id => id.startsWith(lesson.id + '#')));
  // Without the withdrawn set the ledger would have to be deleted or retired for good.
  assert.throws(() => matchRevisions(before, audit, retired));
  matchRevisions(before, audit, retired, away);
  for (const id of Object.keys(accepted)) {
    assert.ok(Object.hasOwn(companionAudit, id) || retired.has(id) || away.has(id), id);
  }
  // Reinstated with changed wording and no reviewed ledger row: still refused.
  const back = {};
  learningEvidence(pack, { audit: back });
  back[gone[0]] = [[1, 'changed'], ...back[gone[0]].slice(1)];
  assert.throws(() => matchRevisions(before, back, retired, withdrawnIdentities(pack)));
  // The withdrawn set never covers delivered items.
  assert.ok(!registry.items.some(i => withdrawnIdentities(pack).has(i.id)));
});
