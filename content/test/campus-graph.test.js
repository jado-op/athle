import assert from 'node:assert/strict';
import test from 'node:test';

import {
  APPLIES_IN, CONTEXTS, EDGES, EDGE_TYPES, MAX_DEGREE, PATHWAYS, REFERENCE_EDGES,
  graphCoverage, shippedGraph, shippedGraphProblems, validateGraph,
} from '../src/campus/graph.js';
import { MISCONCEPTIONS } from '../src/campus/misconceptions.js';
import { CONCEPTS } from '../src/campus/curriculum.js';
import { LESSONS } from '../src/campus/all.js';
import { SCENARIO_KINDS } from '../src/campus/scenario-kinds.js';
import { campusPayload } from '../src/campus/index.js';
import { conceptStates, heldReason, isConceptHeld } from '../src/campus/publication.js';
import { eligibility } from '../src/campus/legacy.js';

const key = (c) => c.id.replace(/^athle\.concept\./, '');
const ok = (r) => `Long enough educational reason number ${r} for this fixture.`;

test('graph: the authored graph is valid', () => {
  assert.deepEqual(validateGraph(), []);
});

test('graph: every edge type has a direction rule, and the reference neighbourhood is progressive overload', () => {
  for (const t of Object.values(EDGE_TYPES)) assert.equal(typeof t.directed, 'boolean');
  const touched = new Set(REFERENCE_EDGES.flatMap((e) => [e.from, e.to]));
  for (const k of ['training-science.progression-is-conditional', 'training-science.stimulus-recovery-adaptation',
    'training-science.effort-and-reps-in-reserve', 'sleep.soreness-is-not-the-objective']) assert.ok(touched.has(k), k);
});

test('graph: invalid fixtures are each caught', () => {
  const a = 'training-science.stimulus-recovery-adaptation';
  const b = 'training-science.progression-is-conditional';
  const c = 'training-science.effort-and-reps-in-reserve';
  const d = 'training-science.strength-and-skill';
  const e = 'training-science.power-is-fast-force';
  const base = { misconceptions: [], pathways: [], appliesIn: {} };
  const cases = [
    [[{ from: b, to: a, type: 'requires', reason: ok(1) }], /unknown type/],
    [[{ from: b, to: 'nope.nothing', type: 'builds_on', reason: ok(1) }], /unknown concept/],
    [[{ from: a, to: a, type: 'applies', reason: ok(1) }], /points at itself/],
    [[{ from: b, to: a, type: 'builds_on', reason: 'too short' }], /educational reason/],
    [[{ from: b, to: a, type: 'builds_on', reason: 'You must read this first or nothing will make sense.' }], /claims too much/],
    [[{ from: b, to: a, type: 'builds_on', reason: ok(1) }, { from: b, to: a, type: 'builds_on', reason: ok(2) }], /listed twice/],
    [[{ from: a, to: b, type: 'contrasts', reason: ok(1) }, { from: b, to: a, type: 'contrasts', reason: ok(2) }], /list once/],
    [[{ from: b, to: a, type: 'builds_on', reason: ok(1) }, { from: a, to: b, type: 'deepens', reason: ok(2) }], /loop/],
    [[a, c, d, e].map((to, i) => ({ from: b, to, type: 'builds_on', reason: ok(i) })), /foundational edges/],
    [[{ from: b, to: 'nutrition.food-has-several-jobs', type: 'builds_on', reason: ok(1) }], /rest on a held one/],
  ];
  for (const [edges, re] of cases) {
    const problems = validateGraph({ ...base, edges });
    assert.ok(problems.some((p) => re.test(p)), `${re}: ${problems.join(' | ') || 'no problem found'}`);
  }
  // Over-connection.
  const many = CONCEPTS.filter((x) => x.subcategory === 'tactics' || x.subcategory === 'digital').map(key).slice(0, MAX_DEGREE + 1)
    .map((to, i) => ({ from: 'psychology.after-a-mistake', to, type: 'same_mechanism', reason: ok(i) }));
  assert.ok(validateGraph({ ...base, edges: many }).some((p) => /over-connected/.test(p)));
  // Age: a prerequisite for older readers than the concept.
  const older = CONCEPTS.map((x) => (key(x) === a ? { ...x, minAge: 16 } : x));
  assert.ok(validateGraph({ ...base, concepts: older, edges: [{ from: b, to: a, type: 'builds_on', reason: ok(1) }] })
    .some((p) => /older readers/.test(p)));
  // Pathways: a held step, the wrong order, an unknown context.
  // A held step is allowed (it ships as a count) but the pathway needs 3 open steps.
  assert.deepEqual(validateGraph({ ...base, edges: [], pathways: [{ id: 'p', title: 'A pathway', summary: 'A short test summary for a pathway.', steps: [a, b, c, 'nutrition.food-has-several-jobs'] }] }), []);
  assert.ok(validateGraph({ ...base, edges: [], pathways: [{ id: 'p', steps: [a, b, c, 'nutrition.food-has-several-jobs'] }] }).some((p) => /needs a title/.test(p)));
  assert.ok(validateGraph({ ...base, edges: [], pathways: [{ id: 'p', steps: [a, b, 'nutrition.food-has-several-jobs', 'nutrition.before-practice'] }] }).some((p) => /fewer than 3 open steps/.test(p)));
  // waitsForReview only where one end really is held.
  assert.deepEqual(validateGraph({ ...base, edges: [{ from: b, to: 'nutrition.food-has-several-jobs', type: 'builds_on', reason: ok(1), waitsForReview: true }] }), []);
  assert.ok(validateGraph({ ...base, edges: [{ from: b, to: a, type: 'builds_on', reason: ok(1), waitsForReview: true }] }).some((p) => /neither end is held/.test(p)));
  assert.ok(validateGraph({ ...base, edges: [{ from: b, to: a, type: 'builds_on', reason: ok(1) }], pathways: [{ id: 'p', steps: [b, a, c, d] }] })
    .some((p) => /comes before what it builds on/.test(p)));
  assert.ok(validateGraph({ ...base, edges: [], appliesIn: { [a]: ['moon-landing'] } }).some((p) => /unknown context/.test(p)));
  // Misconceptions in a held domain must be marked held.
  assert.ok(validateGraph({ ...base, edges: [], misconceptions: [{ id: 'mc.x', belief: 'Protein alone builds strength.', concepts: ['nutrition.protein-without-obsession'], sources: ['nu-protein/retrieval'] }] })
    .some((p) => /mark it held/.test(p)));
});

test('graph: the shipped graph holds code keys only, no held concept, only edges between shown concepts', () => {
  const g = shippedGraph();
  assert.deepEqual(shippedGraphProblems(g), []);
  assert.deepEqual(shippedGraphProblems({ edges: [['a', 'b', 'Builds on']] }).length, 1, 'free text is caught');
  for (const k of Object.keys(g.concepts)) {
    assert.ok(!/^(nutrition|supplements|substances)\./.test(k), k);
    assert.notEqual(k, 'injury-anatomy.pain-is-a-separate-signal');
    assert.ok(g.concepts[k].lessons.length > 0, k);
  }
  for (const [from, to] of g.edges) assert.ok(g.concepts[from] && g.concepts[to], `${from} → ${to}`);
  for (const p of g.pathways) for (const s of p.steps) assert.ok(g.concepts[s], `${p.id}: ${s}`);
  const restricted = new Set(campusPayload().eligibility.restricted);
  for (const c of Object.values(g.concepts)) for (const id of c.lessons) assert.ok(!restricted.has(id), id);
  assert.deepEqual(campusPayload().graph, g, 'the pack carries the same graph');
});

test('graph: the misconception register covers every misconception a lesson addresses, once', () => {
  const expected = new Set();
  for (const l of LESSONS) {
    l.blocks.forEach((b) => { if (b.type === 'retrieval' && b.misconception) expected.add(`${l.id}/retrieval`); });
  }
  for (const [k, kind] of Object.entries(SCENARIO_KINDS)) if (kind === 'misconception') expected.add(k);
  const listed = MISCONCEPTIONS.flatMap((m) => m.sources);
  assert.equal(new Set(listed).size, listed.length, 'no lesson part under two beliefs');
  for (const s of expected) assert.ok(listed.includes(s), `missing ${s}`);
  for (const s of listed) assert.ok(expected.has(s), `not a misconception: ${s}`);
});

test('graph: coverage report numbers add up', () => {
  const cov = graphCoverage();
  assert.equal(cov.concepts, CONCEPTS.length);
  assert.equal(cov.edges, EDGES.length);
  assert.equal(Object.values(cov.byType).reduce((a, b) => a + b, 0), EDGES.length);
  assert.ok(PATHWAYS.length >= 7);
  for (const ctx of Object.values(APPLIES_IN).flat()) assert.ok(CONTEXTS.includes(ctx));
});

test('docs/CAMPUS-KNOWLEDGE-3.1.md is current (run node scripts/campus-knowledge.mjs)', async () => {
  const { knowledgeMarkdown, KNOWLEDGE_DOC } = await import('../scripts/campus-knowledge.mjs');
  const fs = await import('node:fs');
  assert.equal(fs.readFileSync(KNOWLEDGE_DOC, 'utf8'), knowledgeMarkdown());
});

test('publication: one held definition — the graph, eligibility and the inventory agree', () => {
  const states = conceptStates();
  const held = Object.keys(states).filter((k) => states[k].state === 'held').sort();
  assert.deepEqual(held, [...eligibility().heldConcepts].sort(), 'graph/publication and legacy eligibility agree');
  assert.equal(held.length, 37);
  // The two concepts the old graph rule missed: held because their only modern lesson is held.
  assert.match(heldReason('digital.online-conflict-and-abuse'), /dg-online-safety/);
  assert.match(heldReason('injury-anatomy.bones-joints-and-tendons'), /\bpain\b/);
  assert.equal(Object.values(states).filter((s) => s.state === 'unshipped').length, 0, 'every open concept has a lesson the app can show');
  for (const k of held) assert.equal(campusPayload().graph.concepts[k], undefined, k);
  assert.equal(isConceptHeld('training-science.stimulus-recovery-adaptation'), false);
});

test('pathways: Moving well keeps its held first step only as a count (regression, Phase 3.1B)', () => {
  const authored = PATHWAYS.find((p) => p.id === 'moving-well');
  assert.equal(authored.steps[0], 'injury-anatomy.bones-joints-and-tendons');
  const shipped = campusPayload().graph.pathways.find((p) => p.id === 'moving-well');
  assert.ok(!shipped.steps.includes('injury-anatomy.bones-joints-and-tendons'), 'held content never ships');
  assert.equal(shipped.waiting, 1, 'the left-out step is said, not silently dropped');
  assert.equal(shipped.steps[0], 'injury-anatomy.muscles-work-together');
  for (const p of campusPayload().graph.pathways) {
    const a = PATHWAYS.find((x) => x.id === p.id);
    assert.equal(p.steps.length + (p.waiting ?? 0), a.steps.length, p.id);
  }
});

test('graph texts: a reason for exactly the shipped edges and a title for every shipped pathway, nothing held', async () => {
  const { shippedGraph, shippedGraphTexts, edgeKey, EDGES } = await import('../src/campus/graph.js');

  const g = shippedGraph();
  const { edgeReasons, pathwayTexts } = shippedGraphTexts(g);
  assert.deepEqual(Object.keys(edgeReasons).sort(), g.edges.map((e) => e.join('|')).sort());
  for (const [k, r] of Object.entries(edgeReasons)) {
    assert.ok(typeof r === 'string' && r.length > 10, k);
    assert.equal(r, EDGES.find((e) => edgeKey(e) === k).reason);
    assert.doesNotMatch(r, /you need to learn|first learn|before you can/i, k);
  }
  assert.ok(!Object.keys(edgeReasons).some((k) => k.includes('bones-joints-and-tendons')), 'a held edge shipped a reason');
  assert.deepEqual(Object.keys(pathwayTexts).sort(), g.pathways.map((p) => p.id).sort());
  for (const t of Object.values(pathwayTexts)) assert.ok(t.title && t.summary);

});
