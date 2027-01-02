import crypto from 'node:crypto';

/**
 * The deletion list: what a restored backup must not bring back.
 *
 *   account          an account that was deleted
 *   sign_in          one device that was logged out
 *   older_sign_ins   "log out all others", for tokens without a sign-in id
 *   reset_campus     a reset of Campus or the twin (lib/stateResets.js), one entry per number
 *   reset_twin
 *
 * It holds a hash of the random id (with the number, for a reset) and the time, nothing else. deploy/deletion-list.sh
 * copies it out of the database every few minutes, deploy/restore-backup.sh replays it (scripts/replayDeletions.js)
 * before a restored database goes live. Kept longer than any backup (backups: 30 days at most), then dropped.
 */
export const KEEP_DAYS = 90;
export const KINDS = ['account', 'sign_in', 'older_sign_ins', 'reset_campus', 'reset_twin'];

export function idHash(id) {
  return crypto.createHash('sha256').update(id, 'utf8').digest('hex');
}

/** Returns the Prisma call itself, so it can go into the transaction that deletes. */
export function recordDeletion(prisma, kind, id, at = new Date()) {
  const hash = idHash(id);
  return prisma.deletionRecord.upsert({
    where: { kind_idHash: { kind, idHash: hash } },
    create: { kind, idHash: hash, at },
    update: { at },
  });
}

const LINE = /^(account|sign_in|older_sign_ins|reset_campus|reset_twin) ([0-9a-f]{64}) (\d{4}-\d\d-\d\dT\d\d:\d\d:\d\d\.\d{3}Z)$/;

/** The first line deploy/deletion-list.sh writes: since when the list is complete. The restore script reads it. */
const SINCE = /^complete_since - \d{4}-\d\d-\d\dT\d\d:\d\d:\d\d\.\d{3}Z$/;

/** The copied list ("kind hash time" a line), the newest time per entry. A damaged line stops everything. */
export function parseList(text) {
  const entries = new Map();
  text.split('\n').forEach((line, i) => {
    if (!line || SINCE.test(line)) return;
    const m = LINE.exec(line);
    const at = m ? new Date(m[3]) : null;
    if (!m || Number.isNaN(at.getTime())) throw new Error(`deletion list: line ${i + 1} is damaged`);
    const key = `${m[1]} ${m[2]}`;
    if (!entries.has(key) || entries.get(key).at < at) entries.set(key, { kind: m[1], idHash: m[2], at });
  });
  return [...entries.values()];
}
