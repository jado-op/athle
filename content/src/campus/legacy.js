/**
 * The 125 old Swift lessons and what each one may still do (Project 3, Phase 3.0 §6–§7).
 *
 * One rule, read by the content build, the app (through the pack's `eligibility` block) and the docs:
 * an old lesson is never a second road to content that is held for expert review.
 *
 *   superseded    a published full lesson replaces it (same id or `replaces`) — the app shows the new one
 *   held-concept  its concept (or its replacement) is held for review → not shown, not recommended, not reviewed
 *   needs-review  sits in a high-stakes topic (nutrition, supplements, substances) with no reviewed concept → not shown
 *   duplicate     another concept's published full lesson already teaches the same idea; shown until migrated
 *   migrate       mapped to a concept that has no full lesson yet; shown, to be rewritten
 *   unmapped      no concept names it yet; shown, waiting for a curriculum decision (docs/CAMPUS-INTEGRITY-3.0.md)
 *
 * The class is derived, never typed by hand, so publishing a lesson moves its old version on its own.
 * Only the topic table below is hand-kept: a content test checks it against the Swift sources.
 */
import { LESSONS } from './all.js';
import { CONCEPTS } from './curriculum.js';
import { LEGACY_DECISIONS } from './legacy-decisions.js';

/** Old lesson id → the Campus topic it is shown in (mirrors CampusLibrary.swift's composition). */
export const LEGACY_TOPICS = {
  // training-science
  'adaptation': 'training-science',
  'qualities': 'training-science',
  'tr-how-fitness-fades': 'training-science',
  'tr-more-than-one-sport': 'training-science',
  'ts-acceleration': 'training-science',
  'ts-conditioning': 'training-science',
  'ts-fatigue': 'training-science',
  'ts-frequency': 'training-science',
  'ts-in-season': 'training-science',
  'ts-more-less': 'training-science',
  'ts-off-season': 'training-science',
  'ts-power': 'training-science',
  'ts-relative-strength': 'training-science',
  'ts-sets-reps': 'training-science',
  'ts-soreness': 'training-science',
  'ts-specificity': 'training-science',
  'warm-up': 'training-science',
  // injury-anatomy
  'am-coordination': 'injury-anatomy',
  'am-deceleration': 'injury-anatomy',
  'am-joints': 'injury-anatomy',
  'am-locomotion': 'injury-anatomy',
  'am-mobility-stability': 'injury-anatomy',
  'am-muscles': 'injury-anatomy',
  'am-patterns': 'injury-anatomy',
  'am-push-pull': 'injury-anatomy',
  'am-squat-hinge': 'injury-anatomy',
  'body-basics': 'injury-anatomy',
  'force': 'injury-anatomy',
  'landing': 'injury-anatomy',
  'pain': 'injury-anatomy',
  'technique-load': 'injury-anatomy',
  'tr-growth-spurts': 'injury-anatomy',
  'tr-prevention-programs': 'injury-anatomy',
  // long-term
  'balance': 'long-term',
  'check-ins': 'long-term',
  'healthy-data': 'long-term',
  'sc-adjusting': 'long-term',
  'sc-own-session': 'long-term',
  'sc-reading-body': 'long-term',
  'sc-season-plan': 'long-term',
  'specialise': 'long-term',
  'what-matters': 'long-term',
  'years': 'long-term',
  // body-signals
  'bs-hrv': 'body-signals',
  'bs-recovery-strain': 'body-signals',
  'bs-resting-hr': 'body-signals',
  'bs-trends': 'body-signals',
  // psychology
  'coach': 'psychology',
  'confidence': 'psychology',
  'feedback': 'psychology',
  'leadership': 'psychology',
  'mistakes': 'psychology',
  'pressure': 'psychology',
  'ps-bad-games': 'psychology',
  'ps-emotions': 'psychology',
  'ps-focus': 'psychology',
  'ps-goals': 'psychology',
  'ps-identity': 'psychology',
  'ps-imagery': 'psychology',
  'ps-keep-it-fun': 'psychology',
  'ps-mental-health': 'psychology',
  'ps-motivation': 'psychology',
  'ps-nerves-excitement': 'psychology',
  'ps-perfectionism': 'psychology',
  'ps-reset': 'psychology',
  'ps-routines': 'psychology',
  'ps-self-talk': 'psychology',
  'teammates': 'psychology',
  // digital
  'dg-attention': 'digital',
  'dg-before-games': 'digital',
  'dg-comparison': 'digital',
  'dg-intentional': 'digital',
  'dg-notifications': 'digital',
  'dg-recovery-time': 'digital',
  'dg-sleep': 'digital',
  // nutrition
  'fuel-basics': 'nutrition',
  'hydration': 'nutrition',
  'nu-carbs': 'nutrition',
  'nu-electrolytes': 'nutrition',
  'nu-energy-availability': 'nutrition',
  'nu-fats': 'nutrition',
  'nu-food-worries': 'nutrition',
  'nu-game-day': 'nutrition',
  'nu-growth': 'nutrition',
  'nu-hydration-check': 'nutrition',
  'nu-iron': 'nutrition',
  'nu-pre-practice': 'nutrition',
  'nu-protein': 'nutrition',
  'nu-timing': 'nutrition',
  'recovery-eating': 'nutrition',
  // tactics
  'game-plan': 'tactics',
  'positioning': 'tactics',
  'reading': 'tactics',
  // sleep
  'overtraining': 'sleep',
  'rc-caffeine-sleep': 'sleep',
  'rc-cold-water': 'sleep',
  'rc-sick-return': 'sleep',
  'rc-sleep-bank': 'sleep',
  'rest-days': 'sleep',
  'sleep-power': 'sleep',
  'sr-after-games': 'sleep',
  'sr-consistency': 'sleep',
  'sr-downshift': 'sleep',
  'sr-how-much': 'sleep',
  'sr-naps': 'sleep',
  'sr-routine': 'sleep',
  'sr-school-stress': 'sleep',
  'sr-travel': 'sleep',
  // supplements
  'su-caffeine': 'supplements',
  'su-checklist': 'supplements',
  'su-creatine': 'supplements',
  'su-evidence': 'supplements',
  'su-food-first': 'supplements',
  'su-marketing': 'supplements',
  'su-preworkout': 'supplements',
  'su-protein': 'supplements',
  'su-risks': 'supplements',
  'su-sports-drinks': 'supplements',
  'su-vitamins': 'supplements',
  'su-what': 'supplements',
  // substances
  'sub-alcohol': 'substances',
  'sub-alcohol-recovery': 'substances',
  'sub-cannabis': 'substances',
  'sub-nicotine': 'substances',
  'sub-saying-no': 'substances',
};

/** Topics where an old lesson needs a reviewed concept before it may be shown. */
export const REVIEW_REQUIRED_TOPICS = new Set(['nutrition', 'supplements', 'substances']);

/** Lesson ids withdrawn after release (a revocation travels in the signed pack; §18). Empty today. */
export const REVOKED_LESSON_IDS = [];

const isPublished = (l) => (l.publish ?? 'published') === 'published';
const conceptKey = (c) => c.id.replace(/^athle\.concept\./, '');

export function classifyLegacy({ lessons = LESSONS, concepts = CONCEPTS, topics = LEGACY_TOPICS, decisions = LEGACY_DECISIONS } = {}) {
  const full = new Map(lessons.map((l) => [l.id, l]));
  const replacedBy = new Map();
  for (const l of lessons) if (l.replaces) replacedBy.set(l.replaces, [...(replacedBy.get(l.replaces) ?? []), l]);
  const conceptsOf = new Map();
  for (const c of concepts) for (const id of c.lessons ?? []) conceptsOf.set(id, [...(conceptsOf.get(id) ?? []), c]);
  const fullFor = (k) => lessons.filter((l) => (l.concepts ?? []).includes(k));
  return Object.keys(topics).sort().map((id) => {
    const topic = topics[id];
    if (full.has(id)) {
      const l = full.get(id);
      return { id, topic, class: isPublished(l) ? 'superseded' : 'held-concept', by: id };
    }
    const rb = replacedBy.get(id) ?? [];
    if (rb.some(isPublished)) return { id, topic, class: 'superseded', by: rb.find(isPublished).id };
    if (rb.length) return { id, topic, class: 'held-concept', by: rb[0].id };
    const cs = conceptsOf.get(id) ?? [];
    const held = cs.filter((c) => { const f = fullFor(conceptKey(c)); return f.length > 0 && !f.some(isPublished); });
    if (held.length) return { id, topic, class: 'held-concept', concepts: held.map(conceptKey) };
    if (REVIEW_REQUIRED_TOPICS.has(topic)) return { id, topic, class: 'needs-review', concepts: cs.map(conceptKey) };
    const covered = cs.filter((c) => fullFor(conceptKey(c)).some(isPublished));
    const row = covered.length ? { id, topic, class: 'duplicate', concepts: covered.map(conceptKey) }
      : cs.length ? { id, topic, class: 'migrate', concepts: cs.map(conceptKey) }
        : { id, topic, class: 'unmapped' };
    // Phase 3.1B legacy decisions (legacy-decisions.js; originals archived in docs/CAMPUS-LEGACY-ARCHIVE.md):
    // retire = nothing unique left (the id maps to the lesson that covers it); hold = medical or food lines, hidden
    // until an outside review. A merge stays shown until its unique lines are carried into the target lesson.
    const d = (row.class === 'duplicate' || row.class === 'unmapped') ? decisions[id] : undefined;
    if (d?.decision === 'retire') return { ...row, class: 'retire', by: d.target, decision: d };
    if (d?.decision === 'hold') return { ...row, class: 'hold', decision: d };
    return d ? { ...row, decision: d } : row;
  });
}

/** Classes whose old lesson may not be shown, opened, recommended or reviewed anywhere. */
export const RESTRICTED_CLASSES = new Set(['held-concept', 'needs-review', 'retire', 'hold']);

/**
 * The block the pack carries: the app hides every id in `restricted` (old lessons) and `revoked`
 * (any lesson), and lists `heldConcepts` as "being reviewed". Ids are code keys: never translated.
 */
export function eligibility(opts = {}) {
  const rows = classifyLegacy(opts);
  const lessons = opts.lessons ?? LESSONS;
  const concepts = opts.concepts ?? CONCEPTS;
  const heldConcepts = concepts.map(conceptKey).filter((k) => {
    const f = lessons.filter((l) => (l.concepts ?? []).includes(k));
    return f.length > 0 && !f.some(isPublished);
  }).sort();
  return {
    restricted: rows.filter((r) => RESTRICTED_CLASSES.has(r.class)).map((r) => r.id).sort(),
    revoked: [...REVOKED_LESSON_IDS].sort(),
    heldConcepts,
  };
}
