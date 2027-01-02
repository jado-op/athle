import { idHash, recordDeletion } from './deletionList.js';
import { lockSignIns } from './signIns.js';

/**
 * "Reset Campus" and "Delete twin" that stay that way (#24). Each of these groups has a number per account, 0 until the
 * first reset. A reset raises it and deletes the document; an upload has to name the current one, so a phone that
 * still holds the deleted copy can't bring it back. key → its kind in the deletion list.
 */
export const RESET_GROUPS = { 'settings.campus': 'reset_campus', 'settings.academyTwin': 'reset_twin' };
export const isResetGroup = (key) => Object.hasOwn(RESET_GROUPS, key);

/** How far one request may raise the number. More than one step only happens after a restored backup. */
export const MAX_STEP = 50;

const entryId = (athleteId, number) => `${athleteId}:${number}`;

export async function resetNumber(db, athleteId, key) {
  const row = await db.stateReset.findUnique({ where: { athleteId_key: { athleteId, key } } });
  return row?.number ?? 0;
}

/** A reset and an upload of one account never run at the same time: both take the account's row first. */
export function withResetLock(prisma, athleteId, work) {
  return prisma.$transaction(async (tx) => {
    await lockSignIns(tx, athleteId);
    return work(tx);
  });
}

/**
 * Raises the number to `number` and deletes the document, unless it is there already: the same request sent again
 * after a lost answer deletes nothing made since. Returns the number now, or null when `number` is too far ahead.
 */
export function resetGroup(prisma, { athleteId, key, number, at = new Date() }) {
  return withResetLock(prisma, athleteId, async (tx) => {
    const current = await resetNumber(tx, athleteId, key);
    if (number <= current) return current;
    if (number > current + MAX_STEP) return null;
    await tx.stateReset.upsert({
      where: { athleteId_key: { athleteId, key } }, create: { athleteId, key, number }, update: { number },
    });
    await tx.syncedState.deleteMany({ where: { athleteId, key } });
    await recordDeletion(tx, RESET_GROUPS[key], entryId(athleteId, number), at);
    return number;
  });
}

/** After a restore: does the resets of this account again that the backup doesn't know. `entries`: kind → Map(hash → time). */
export async function replayResets(db, { id, createdAt }, entries) {
  let done = 0;
  for (const [key, kind] of Object.entries(RESET_GROUPS)) {
    const known = entries[kind];
    if (known.size === 0) continue;
    let current = await resetNumber(db, id, key);
    for (let number = current + 1; number <= current + MAX_STEP; number += 1) {
      const at = known.get(idHash(entryId(id, number)));
      // From before this account was made: the same guest id, deleted and signed up again.
      if (!at || at < createdAt) continue;
      current = await resetGroup(db, { athleteId: id, key, number, at });
      done += 1;
    }
  }
  return done;
}
