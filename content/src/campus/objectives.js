/**
 * Stable learning objectives (Phase 3.1B, Part D). An objective says what a learner should be able to do with a
 * concept — not a target to hit, not a learning record, and never about a particular athlete. About 1–3 per
 * concept, only as many as the concept really has.
 *
 * Shape (one file per subcategory in objectives/, each exporting OBJECTIVES):
 *   id          'obj.<concept key>.<slug>' — stable; a changed meaning gets a new id, wording fixes raise `revision`
 *   concept     the parent concept key (curriculum.js id without 'athle.concept.')
 *   type        one of OBJECTIVE_TYPES
 *   statement   "Explain why …" — what the learner can do, one sentence, plain words
 *   purpose     why it matters in an athlete's life, one sentence
 *   material    lesson ids that teach it (must teach the concept)
 *   claims      claim ids that support it (from lessons' evidence), [] when it rests on no empirical claim
 *   response    the response the objective calls for: choice | short_answer | explanation | decision | self_check
 *   assessments [{ item, method, rationale }] — items from assessment-items.js that really check THIS objective.
 *               method from METHODS; rationale (20–200 chars) says why the item checks it. [] is allowed and
 *               reported truthfully as unassessed. Never map an item only because it is in the lesson.
 *   revision    content revision of the objective (starts at 1)
 *
 * Objectives in a held concept are authored like any other, flagged held by derivation, never shipped.
 */
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath, pathToFileURL } from 'node:url';
import { CLAIMS, LESSONS } from './all.js';
import { CONCEPTS } from './curriculum.js';
import { METHODS, assessmentItems } from './assessment-items.js';
import { conceptKey, isConceptHeld } from './publication.js';
import { BANNED } from './validate.js';

export const OBJECTIVE_TYPES = {
  recall: 'remember a fact or term',
  explain: 'say why or how something works',
  compare: 'tell two related ideas apart',
  interpret_evidence: 'read what a study, number or chart can and cannot say',
  identify_misconception: 'spot and correct a common wrong belief',
  evaluate_decision: 'judge whether a choice fits the situation',
  apply: 'use the idea in a concrete situation',
  identify_missing_info: 'notice what you would need to know before deciding',
  transfer: 'use the idea in a situation unlike the lesson',
};
export const RESPONSES = ['choice', 'short_answer', 'explanation', 'decision', 'self_check'];

const DIR = path.join(path.dirname(fileURLToPath(import.meta.url)), 'objectives');

/** Every authored objective, in file order (subcategory files sorted by name). */
export async function loadObjectives(dir = DIR) {
  const out = [];
  if (!fs.existsSync(dir)) return out;
  for (const f of fs.readdirSync(dir).filter((x) => x.endsWith('.js')).sort()) {
    const mod = await import(pathToFileURL(path.resolve(dir, f)).href);
    out.push(...(mod.OBJECTIVES ?? []));
  }
  return out;
}

const ID = /^obj\.[a-z0-9-]+\.[a-z0-9-]+\.[a-z0-9-]+$/;

export function validateObjectives(objectives, { concepts = CONCEPTS, lessons = LESSONS, claims = CLAIMS, items = assessmentItems() } = {}) {
  const problems = [];
  const conceptKeys = new Set(concepts.map(conceptKey));
  const lessonByID = new Map(lessons.map((l) => [l.id, l]));
  const conceptByKey = new Map(concepts.map((c) => [conceptKey(c), c]));
  const claimIDs = new Set(claims.map((c) => c.id));
  const itemByID = new Map(items.map((i) => [i.id, i]));
  const seen = new Set();
  const perConcept = new Map();
  for (const o of objectives) {
    const at = `objective ${o.id}`;
    if (!ID.test(o.id ?? '')) problems.push(`${at}: id must be obj.<subcategory>.<concept>.<slug>`);
    if (seen.has(o.id)) problems.push(`${at}: listed twice`);
    seen.add(o.id);
    if (!conceptKeys.has(o.concept)) { problems.push(`${at}: unknown concept ${o.concept}`); continue; }
    if (!o.id.startsWith(`obj.${o.concept}.`)) problems.push(`${at}: id must start with obj.${o.concept}.`);
    perConcept.set(o.concept, (perConcept.get(o.concept) ?? 0) + 1);
    if (!OBJECTIVE_TYPES[o.type]) problems.push(`${at}: unknown type ${o.type}`);
    if (!RESPONSES.includes(o.response)) problems.push(`${at}: unknown response ${o.response}`);
    for (const f of ['statement', 'purpose']) {
      const t = o[f] ?? '';
      if (t.length < 20 || t.length > 220) problems.push(`${at}: ${f} 20–220 characters`);
      for (const [re, what] of BANNED) if (re.test(t)) problems.push(`${at}: ${f} has ${what}`);
    }
    if (!Number.isInteger(o.revision) || o.revision < 1) problems.push(`${at}: revision ≥ 1`);
    // Material must really teach the concept (a modern lesson listing it, or the concept's own lesson list).
    const c = conceptByKey.get(o.concept);
    if (!Array.isArray(o.material) || o.material.length === 0) problems.push(`${at}: needs material`);
    for (const id of o.material ?? []) {
      const l = lessonByID.get(id);
      const teaches = (l && (l.concepts ?? []).includes(o.concept)) || (c.lessons ?? []).includes(id);
      if (!teaches) problems.push(`${at}: material ${id} doesn't teach ${o.concept}`);
    }
    for (const id of o.claims ?? []) if (!claimIDs.has(id)) problems.push(`${at}: unknown claim ${id}`);
    if (!Array.isArray(o.assessments)) { problems.push(`${at}: assessments must be a list (empty is fine)`); continue; }
    const mapped = new Set();
    for (const a of o.assessments) {
      const item = itemByID.get(a.item);
      if (!item) { problems.push(`${at}: unknown item ${a.item}`); continue; }
      if (mapped.has(a.item)) problems.push(`${at}: item ${a.item} mapped twice`);
      mapped.add(a.item);
      if (!METHODS[a.method]) problems.push(`${at}: unknown method ${a.method}`);
      if ((a.rationale ?? '').length < 20 || a.rationale.length > 200) problems.push(`${at}: ${a.item} needs a 20–200 character rationale`);
      // The item must belong to this concept: its lesson teaches the concept, or it is the concept's transfer.
      if (item.kind === 'transfer' && item.concept !== o.concept) problems.push(`${at}: ${a.item} is another concept's transfer question`);
      if (item.lesson && !((lessonByID.get(item.lesson)?.concepts ?? []).includes(o.concept))) {
        problems.push(`${at}: ${a.item} is in a lesson that doesn't teach ${o.concept}`);
      }
      // Honesty about method: a think-then-reveal can't be called recognition; unscored items can't claim scoring.
      if (item.kind === 'retrieval' && a.method === 'recognition') problems.push(`${at}: ${a.item} has no options, it can't be recognition`);
      if (item.kind === 'scenario' && ['recall', 'explanation', 'self_assessed'].includes(a.method)) {
        problems.push(`${at}: ${a.item} is a choice between options (recognition, application or transfer)`);
      }
    }
    // A held concept's objective may only map to held items or its own transfer — nothing held leaks via mapping.
    if (!isConceptHeld(o.concept, { concepts, lessons })) {
      for (const a of o.assessments) if (itemByID.get(a.item)?.held) problems.push(`${at}: open objective mapped to held item ${a.item}`);
    }
  }
  for (const [k, n] of perConcept) if (n > 4) problems.push(`concept ${k}: ${n} objectives (at most 4; 1–3 is usual)`);
  return problems;
}

/** Truthful coverage (Part D17–18). Counts objectives by the strongest real evidence each has. */
export function objectiveCoverage(objectives, { items = assessmentItems(), concepts = CONCEPTS, lessons = LESSONS } = {}) {
  const itemByID = new Map(items.map((i) => [i.id, i]));
  const conceptKeys = concepts.map(conceptKey);
  const withObjective = new Set(objectives.map((o) => o.concept));
  const out = {
    objectives: objectives.length, held: 0, scored: 0, unscoredOnly: 0, recognitionOnly: 0, transfer: 0, transferDelivered: 0,
    selfAssessedOnly: 0, none: 0, byMethod: Object.fromEntries(Object.keys(METHODS).map((m) => [m, 0])),
    byType: Object.fromEntries(Object.keys(OBJECTIVE_TYPES).map((t) => [t, 0])),
    conceptsWithout: conceptKeys.filter((k) => !withObjective.has(k)),
    unmappedItems: [],
  };
  const usedItems = new Set();
  for (const o of objectives) {
    if (isConceptHeld(o.concept, { concepts, lessons })) out.held += 1;
    out.byType[o.type] = (out.byType[o.type] ?? 0) + 1;
    const as = o.assessments.map((a) => ({ ...a, item: itemByID.get(a.item) })).filter((a) => a.item);
    for (const a of as) { usedItems.add(a.item.id); out.byMethod[a.method] += 1; }
    if (as.length === 0) { out.none += 1; continue; }
    if (as.some((a) => a.item.scored)) out.scored += 1; else out.unscoredOnly += 1;
    if (as.every((a) => a.method === 'recognition')) out.recognitionOnly += 1;
    if (as.every((a) => a.method === 'self_assessed')) out.selfAssessedOnly += 1;
    if (as.some((a) => a.method === 'transfer')) out.transfer += 1;
    if (as.some((a) => a.method === 'transfer' && a.item.delivered)) out.transferDelivered += 1;
  }
  out.unmappedItems = items.filter((i) => !usedItems.has(i.id)).map((i) => i.id);
  return out;
}

/**
 * Per concept, the strongest real evidence its objectives have (for the knowledge report's gaps):
 * `scored` — a delivered, scored scenario step checks it; `unscored` — only a retrieval or unscored step;
 * `transfer-only` — only the concept's transfer question (not in the pack yet); `none` — nothing checks it.
 */
export function conceptAssessment(objectives, { items = assessmentItems() } = {}) {
  const itemByID = new Map(items.map((i) => [i.id, i]));
  const out = new Map();
  const rank = { none: 0, 'transfer-only': 1, unscored: 2, scored: 3 };
  for (const o of objectives) {
    let best = 'none';
    for (const a of o.assessments) {
      const item = itemByID.get(a.item);
      if (!item) continue;
      const level = item.kind === 'transfer' ? 'transfer-only' : item.scored ? 'scored' : 'unscored';
      if (rank[level] > rank[best]) best = level;
    }
    const prev = out.get(o.concept) ?? 'none';
    if (rank[best] > rank[prev] || !out.has(o.concept)) out.set(o.concept, rank[best] > rank[prev] ? best : prev);
  }
  return out;
}
