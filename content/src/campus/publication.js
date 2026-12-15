/**
 * One definition of every publication word Campus uses (Phase 3.1B §12). The content pipeline, the generated
 * docs, the shipped graph and the app's eligibility door all read these; nothing else decides them.
 *
 *   authored    a modern lesson exists in content/src/campus for it (any state). Says nothing about whether
 *               anyone can read it.
 *   published   a modern lesson whose `publish` is 'published' (the default) and that is not revoked.
 *   held        a lesson whose `publish` is 'held_domain_review' (waiting for an outside review that has not
 *               happened). A concept is held when it sits in a held domain (nutrition, supplements, substances),
 *               or when it has authored lessons and none of them is published — its only teaching is held.
 *   revoked     a lesson id withdrawn after release (REVOKED_LESSON_IDS); travels in the signed pack.
 *   eligible    a lesson the app may show, open, recommend or review: a published modern lesson, or an old
 *               Swift lesson whose legacy class isn't restricted — never revoked. The app's one door
 *               (CampusCatalog) enforces this from the pack's eligibility block.
 *   shipped     a concept that is not held and has at least one eligible lesson the app can show; only shipped
 *               concepts reach the app's graph.
 *   unshipped   a concept that is not held yet has no eligible lesson (a gap to fill, not a restriction).
 *
 * Held is never lifted by editing these lists: only an outside review that really happened may change a lesson's
 * `publish`, and nothing here marks anything reviewed.
 */
import { LESSONS } from './all.js';
import { CONCEPTS } from './curriculum.js';
import { eligibility, REVOKED_LESSON_IDS } from './legacy.js';

export const HELD_DOMAINS = new Set(['nutrition', 'supplements', 'substances']);
/** Concepts held by name whatever their lessons say (pain stays on the safety path; Project 3 §8). */
export const HELD_BY_NAME = new Set(['injury-anatomy.pain-is-a-separate-signal']);
export const conceptKey = (c) => c.id.replace(/^athle\.concept\./, '');

export const isPublished = (l) => (l.publish ?? 'published') === 'published' && !REVOKED_LESSON_IDS.includes(l.id);
export const isLessonHeld = (l) => (l.publish ?? 'published') === 'held_domain_review';

/** Why a concept is held, or null when it isn't. */
export function heldReason(key, { concepts = CONCEPTS, lessons = LESSONS } = {}) {
  const c = concepts.find((x) => conceptKey(x) === key);
  if (!c) return 'unknown concept';
  if (HELD_DOMAINS.has(c.subcategory)) return `held domain: ${c.subcategory}`;
  if (HELD_BY_NAME.has(key)) return 'held by name: pain stays on the safety path';
  const authored = lessons.filter((l) => (l.concepts ?? []).includes(key));
  if (authored.length && !authored.some(isPublished)) {
    return `only taught by held lesson${authored.length > 1 ? 's' : ''}: ${authored.map((l) => l.id).join(', ')}`;
  }
  return null;
}

export function isConceptHeld(key, opts) { return heldReason(key, opts) !== null; }

/**
 * Every concept's state: 'held', 'shipped' or 'unshipped', with its reason and its eligible lessons.
 * `appLessonIDs` = the old Swift lessons the app has (null = assume all known ones).
 */
export function conceptStates({ concepts = CONCEPTS, lessons = LESSONS, appLessonIDs = null, elig = eligibility() } = {}) {
  const hidden = new Set([...elig.restricted, ...elig.revoked]);
  const rich = new Map(lessons.map((l) => [l.id, l]));
  const out = {};
  for (const c of concepts) {
    const key = conceptKey(c);
    const reason = heldReason(key, { concepts, lessons });
    const eligible = lessons.filter((l) => isPublished(l) && (l.concepts ?? []).includes(key)).map((l) => l.id);
    for (const id of c.lessons ?? []) {
      if (hidden.has(id)) continue;
      const r = rich.get(id);
      if (r ? isPublished(r) : (!appLessonIDs || appLessonIDs.has(id))) eligible.push(id);
    }
    const lessonsOK = reason ? [] : [...new Set(eligible)];
    out[key] = { state: reason ? 'held' : lessonsOK.length ? 'shipped' : 'unshipped', reason, eligible: lessonsOK };
  }
  return out;
}
