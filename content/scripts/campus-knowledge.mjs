/**
 * Writes docs/CAMPUS-KNOWLEDGE-3.1.md: the Phase 3.1 knowledge-architecture inventory, generated from the content
 * (curriculum, lessons, graph, misconceptions, legacy classification) so it can't drift. A content test fails when
 * it is stale. Nothing here is a learning outcome: it describes what is authored and connected, not what athletes learn.
 * Run: node scripts/campus-knowledge.mjs
 */
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { LESSONS } from '../src/campus/all.js';
import { CONCEPTS } from '../src/campus/curriculum.js';
import { existingLessonIDs } from '../src/campus/index.js';
import { classifyLegacy, eligibility } from '../src/campus/legacy.js';
import { LEGACY_DECISIONS } from '../src/campus/legacy-decisions.js';
import { MISCONCEPTIONS } from '../src/campus/misconceptions.js';
import { heldReason } from '../src/campus/publication.js';
import { OBJECTIVES } from '../src/campus/objectives-all.js';
import { METHODS, assessmentItems } from '../src/campus/assessment-items.js';
import { conceptAssessment, objectiveCoverage } from '../src/campus/objectives.js';
import {
  APPLIES_IN, CONTEXTS, EDGES, PATHWAYS, REFERENCE_EDGES, conceptKey, graphCoverage, isHeld, shippedGraph,
} from '../src/campus/graph.js';

const ROOT = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '../..');
export const KNOWLEDGE_DOC = path.join(ROOT, 'docs/CAMPUS-KNOWLEDGE-3.1.md');

/** The gap kinds (Part F taxonomy), in the order they matter. */
export const GAPS = {
  held: 'held for an outside domain review — never shipped, never in the app graph',
  'no-lesson': 'no lesson of any kind teaches it yet',
  'legacy-only': 'only an old short lesson teaches it (not authored to the specification)',
  'no-objective': 'no stable learning objective is written for it yet',
  'no-assessment': 'has objectives, but no lesson item checks any of them (a transfer question alone doesn\'t count: none ships yet)',
  'unscored-only': 'checked only by a think-then-reveal retrieval or an unscored step — nothing scored',
  'no-misconception': 'visible, but no misconception is named for it',
  'no-base': 'not foundational itself, yet nothing it builds on is named',
  'unshipped': 'visible, but not in the shipped graph (no lesson the app can show)',
};

export function knowledgeReport() {
  const legacy = existingLessonIDs(path.join(ROOT, 'app/Shared/Sources'));
  const elig = eligibility();
  const shipped = shippedGraph({ appLessonIDs: legacy });
  const byConcept = new Map(CONCEPTS.map((c) => [conceptKey(c), []]));
  for (const l of LESSONS) for (const c of l.concepts ?? []) byConcept.get(c)?.push(l);
  const misByConcept = new Map();
  for (const m of MISCONCEPTIONS) for (const c of m.concepts) misByConcept.set(c, (misByConcept.get(c) ?? 0) + 1);
  const degree = new Map();
  const bases = new Map();
  for (const e of EDGES) {
    degree.set(e.from, (degree.get(e.from) ?? 0) + 1);
    degree.set(e.to, (degree.get(e.to) ?? 0) + 1);
    if (e.type === 'builds_on') bases.set(e.from, (bases.get(e.from) ?? 0) + 1);
  }
  const isBase = new Set(EDGES.filter((e) => e.type === 'builds_on').map((e) => e.to));
  const assessment = conceptAssessment(OBJECTIVES);
  const objectiveConcepts = new Set(OBJECTIVES.map((o) => o.concept));
  const objectivesByConcept = new Map();
  for (const o of OBJECTIVES) objectivesByConcept.set(o.concept, (objectivesByConcept.get(o.concept) ?? 0) + 1);

  const rows = CONCEPTS.map((c) => {
    const key = conceptKey(c);
    const authored = byConcept.get(key) ?? [];
    const oldLessons = (c.lessons ?? []).filter((id) => legacy.has(id));
    const gaps = [];
    if (isHeld(key)) gaps.push('held');
    else {
      if (!authored.length && !oldLessons.length) gaps.push('no-lesson');
      else if (!authored.length) gaps.push('legacy-only');
      if (!objectiveConcepts.has(key)) gaps.push('no-objective');
      else if (['none', 'transfer-only'].includes(assessment.get(key))) gaps.push('no-assessment');
      else if (assessment.get(key) === 'unscored') gaps.push('unscored-only');
      if (!misByConcept.get(key)) gaps.push('no-misconception');
      if (!bases.get(key) && !isBase.has(key) && authored.length) gaps.push('no-base');
      if (!shipped.concepts[key]) gaps.push('unshipped');
    }
    return { key, c, authored: authored.length, old: oldLessons.length, edges: degree.get(key) ?? 0,
      objectives: objectivesByConcept.get(key) ?? 0, assessment: assessment.get(key) ?? '—',
      misconceptions: misByConcept.get(key) ?? 0, contexts: APPLIES_IN[key] ?? [], gaps };
  });

  const legacyRows = classifyLegacy();
  return { rows, legacyRows, shipped, coverage: graphCoverage(), elig, objectives: objectiveCoverage(OBJECTIVES), items: assessmentItems() };
}

function table(head, rows) {
  return [`| ${head.join(' | ')} |`, `| ${head.map(() => '---').join(' | ')} |`, ...rows.map((r) => `| ${r.join(' | ')} |`)].join('\n');
}

const LEGACY_DECISION = {
  superseded: 'Replaced by an authored lesson with the same id (revision ≥ 2); the old text is gone.',
  duplicate: 'Teaches a concept another lesson already covers; stays readable, never counted as authored. Merge when the concept is authored.',
  'held-concept': 'Teaches a held concept; not shown in the app until the outside review.',
  unmapped: 'No concept in the specification fits; stays readable, kept out of the graph. Decide: map, write a concept, or retire.',
  'needs-review': 'Topic needs an outside review; not shown until then.',
  retire: 'Fully carried by another lesson (Phase 3.1B decision); hidden, its id maps to that lesson, the original text is archived in docs/CAMPUS-LEGACY-ARCHIVE.md.',
  hold: 'Its unique lines touch a held domain (illness, weight, tournament fuel); hidden until an outside review, archived word for word.',
};

export function knowledgeMarkdown() {
  const { rows, legacyRows, shipped, coverage, elig, objectives: oc, items } = knowledgeReport();
  const kinds = {};
  for (const i of items) { const k = `${i.kind}${i.kind === 'scenario' ? (i.scored ? ', scored' : ', unscored') : ''}${i.held ? ', held' : ''}`; kinds[k] = (kinds[k] ?? 0) + 1; }
  const count = (g) => rows.filter((r) => r.gaps.includes(g)).length;
  const bySub = new Map();
  for (const r of rows) {
    const s = bySub.get(r.c.subcategory) ?? { n: 0, held: 0, authored: 0, edges: 0, mis: 0 };
    s.n += 1; if (r.gaps.includes('held')) s.held += 1; if (r.authored) s.authored += 1;
    s.edges += r.edges; s.mis += r.misconceptions; bySub.set(r.c.subcategory, s);
  }
  const legacyCount = {};
  for (const l of legacyRows) legacyCount[l.class] = (legacyCount[l.class] ?? 0) + 1;
  const heldMis = MISCONCEPTIONS.filter((m) => m.held).length;

  return `# Campus knowledge architecture — Phase 3.1 inventory

Generated by \`content/scripts/campus-knowledge.mjs\` from the content itself; a content test fails when this file is
stale. It describes what is **authored and connected**, never what athletes have learned — no learning outcome has been
measured. The graph's edges were drafted with model help and every reason was read by hand; **none of it is expert
reviewed**. Held domains (nutrition, supplements, substances, the pain concept) are listed for completeness only: they
never ship, and nothing here marks them reviewed.

## Summary

| | |
| --- | --- |
| Concepts in the specification | ${rows.length} |
| Held for outside review | ${count('held')} |
| Concepts with an authored lesson (incl. held ones, not all shown) | ${rows.filter((r) => r.authored).length} |
| Edges (all, incl. held) | ${coverage.edges} — ${Object.entries(coverage.byType).map(([t, n]) => `${t} ${n}`).join(', ')} |
| Reference neighbourhood (progressive overload, hand-written) | ${REFERENCE_EDGES.length} edges |
| Shipped graph (in the signed pack) | ${Object.keys(shipped.concepts).length} concepts, ${shipped.edges.length} edges, ${shipped.pathways.length} pathways |
| Isolated concepts | ${coverage.isolated.length} |
| Misconceptions | ${MISCONCEPTIONS.length} (${heldMis} held: in a held domain or from a held lesson, never shipped) |
| Contexts (applies_in vocabulary) | ${CONTEXTS.length}, on ${Object.keys(APPLIES_IN).length} concepts |
| Old short lessons classified | ${legacyRows.length} — ${Object.entries(legacyCount).map(([k, n]) => `${k} ${n}`).join(', ')} |
| Lessons the app may not show (restricted + revoked) | ${elig.restricted.length + elig.revoked.length} |

## Learning objectives and what really checks them (Phase 3.1B D)

${oc.objectives} objectives for ${rows.length - oc.conceptsWithout.length} of ${rows.length} concepts (${oc.held} on held concepts; they
never ship). Objectives were drafted with model help from the lessons' own text and every mapping carries a written
rationale; **none is expert reviewed, and no number here says anything about what athletes learned**.

| Strongest evidence an objective has | Objectives |
| --- | --- |
| A scored scenario step (one best choice among clearly wrong ones) | ${oc.scored} |
| Only unscored items (a think-then-reveal retrieval, an unscored step, or a transfer question) | ${oc.unscoredOnly} |
| Recognition only | ${oc.recognitionOnly} |
| Self-assessed only | ${oc.selfAssessedOnly} |
| Mapped to a transfer question | ${oc.transfer} — **${oc.transferDelivered} delivered** (transfer questions are authored, not in the pack) |
| Nothing checks it yet | ${oc.none} |

By method (an objective can use several): ${Object.entries(oc.byMethod).map(([m, n]) => `${m} ${n}`).join(', ')}.
Methods mean: ${Object.entries(METHODS).map(([m, d]) => `**${m}** ${d}`).join('; ')}.

Assessment items (${items.length}): ${Object.entries(kinds).sort().map(([k, n]) => `${k} ${n}`).join('; ')}.
Items no objective claims: ${oc.unmappedItems.length}${oc.unmappedItems.length ? ` — ${oc.unmappedItems.map((i) => `\`${i}\``).join(', ')}` : ''}.

Known honesty limits: many transfer questions repeat their lesson's retrieval prompt nearly word for word, so "mapped to a
transfer question" overstates real transfer; a retrieval is never scored (the athlete compares their own answer).

## Gap taxonomy

${table(['Gap', 'Meaning', 'Concepts'], Object.entries(GAPS).map(([g, m]) => [`\`${g}\``, m, String(count(g))]))}

A concept can carry several gaps. \`no-base\` is a prompt to look, not an error: some ideas really are starting points.

## By subcategory

${table(['Subcategory', 'Concepts', 'Held', 'With authored lesson', 'Edge ends', 'Misconceptions'],
    [...bySub.entries()].map(([s, v]) => [s, v.n, v.held, v.authored, v.edges, v.mis].map(String)))}

## Pathways (optional, never required, no progress pressure)

${table(['Pathway', 'Steps (concept keys, prerequisites first)', 'Ships'], PATHWAYS.map((p) => {
    const sp = shipped.pathways.find((s) => s.id === p.id);
    return [p.id, p.steps.join(' → '), !sp ? 'not yet (fewer than 3 showable steps)'
      : sp.waiting ? `yes, ${sp.steps.length} steps; ${sp.waiting} held step(s) shipped only as a count` : 'yes'];
  }))}

The app shows shipped pathways in Campus ("Pathways"): a title, a one-line summary and the lessons in order. Any lesson
opens, any can be skipped; no progress, ticks or locks. A held step is only counted ("One step waits for an outside review.").

## Held concepts and why (one definition: \`publication.js\`)

${table(['Concept', 'Why it is held'], rows.filter((r) => r.gaps.includes('held')).map((r) => [`\`${r.key}\``, heldReason(r.key)]))}

Relationships kept on purpose although one end is held (authored, never shipped, \`waitsForReview\`):

${table(['From', 'Type', 'To', 'Reason'], EDGES.filter((e) => e.waitsForReview).map((e) => [`\`${e.from}\``, e.type, `\`${e.to}\``, e.reason]))}

## Every concept

${table(['Concept', 'Authored', 'Old', 'Objectives', 'Checked by', 'Edges', 'Misconc.', 'Contexts', 'Gaps'], rows.map((r) => [
    `\`${r.key}\``, String(r.authored), String(r.old), String(r.objectives), r.assessment, String(r.edges), String(r.misconceptions),
    r.contexts.join(', ') || '—', r.gaps.map((g) => `\`${g}\``).join(' ') || '—']))}

## Legacy register (Part J)

${table(['Class', 'Decision', 'Lessons'], Object.entries(LEGACY_DECISION).map(([k, d]) => [
    `\`${k}\``, d, legacyRows.filter((l) => l.class === k).map((l) => `\`${l.id}\``).join(', ') || '—']))}

Phase 3.1B decisions for the duplicates and unmapped lessons (\`legacy-decisions.js\`; originals archived word for word in
\`docs/CAMPUS-LEGACY-ARCHIVE.md\`). A merge or migrate stays readable until its unique lines are carried into the target;
nothing unique is dropped. "Owner" marks a call left to the owner.

${table(['Old lesson', 'Decision', 'Target', 'Unique lines to carry', 'Owner'], Object.entries(LEGACY_DECISIONS).map(([id, d]) => [
    `\`${id}\``, d.decision, d.target ? `\`${d.target}\`` : '—', String((d.unique ?? []).length), d.needsOwner ? 'yes' : '—']))}

Duplicates and the concept they share:

${table(['Old lesson', 'Topic', 'Concept already covered'], legacyRows.filter((l) => l.class === 'duplicate').map((l) => [
    `\`${l.id}\``, l.topic, (l.concepts ?? []).map((c) => `\`${c}\``).join(', ')]))}
`;
}

/**
 * The developer portal's knowledge inspector (Phase 3.1B L): every concept with its lessons, objectives and the items
 * that check them, its edges with their authored reasons, pathways, misconceptions and gaps. Content only — no athlete
 * data, no score of any kind.
 */
export function knowledgeInspector() {
  const { rows, legacyRows, shipped } = knowledgeReport();
  const lessonsByConcept = new Map();
  for (const l of LESSONS) for (const c of l.concepts ?? []) {
    const list = lessonsByConcept.get(c) ?? []; list.push({ id: l.id, title: l.title, held: l.status === 'held_domain_review' }); lessonsByConcept.set(c, list);
  }
  const shippedKeys = new Set(shipped.edges.map((e) => `${e.from}|${e.to}|${e.type}`));
  return {
    note: 'Content only: what is authored and connected. Nothing here measures what any athlete learned, and nothing is expert reviewed.',
    gaps: GAPS,
    concepts: rows.map((r) => ({
      key: r.key, title: r.c.title, subcategory: r.c.subcategory, objective: r.c.objective, held: r.gaps.includes('held'),
      heldReason: r.gaps.includes('held') ? heldReason(r.key) : null, gaps: r.gaps, assessment: r.assessment, contexts: r.contexts,
      lessons: lessonsByConcept.get(r.key) ?? [], oldLessons: (r.c.lessons ?? []),
      objectives: OBJECTIVES.filter((o) => o.concept === r.key).map((o) => ({ id: o.id, statement: o.statement, assessments: o.assessments })),
      misconceptions: MISCONCEPTIONS.filter((m) => m.concepts.includes(r.key)).map((m) => ({ id: m.id, belief: m.belief, held: !!m.held })),
      edges: EDGES.filter((e) => e.from === r.key || e.to === r.key).map((e) => ({ from: e.from, to: e.to, type: e.type, reason: e.reason,
        waitsForReview: !!e.waitsForReview, shipped: shippedKeys.has(`${e.from}|${e.to}|${e.type}`) })),
      pathways: PATHWAYS.filter((p) => p.steps.includes(r.key)).map((p) => p.id),
    })),
    pathways: PATHWAYS.map((p) => ({ id: p.id, title: p.title, summary: p.summary, steps: p.steps,
      shipped: shipped.pathways.some((s) => s.id === p.id) })),
    legacy: legacyRows.map((l) => ({ id: l.id, class: l.class, by: l.by ?? null, decision: l.decision?.decision ?? null, needsOwner: !!l.decision?.needsOwner })),
  };
}

if (process.argv[1] && fileURLToPath(import.meta.url) === path.resolve(process.argv[1])) {
  const at = process.argv.indexOf('--json');
  if (at > 0) { fs.writeFileSync(process.argv[at + 1], JSON.stringify(knowledgeInspector())); process.exit(0); }
  fs.writeFileSync(KNOWLEDGE_DOC, knowledgeMarkdown());
  console.log(`wrote ${path.relative(ROOT, KNOWLEDGE_DOC)}`);
}
