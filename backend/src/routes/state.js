import express from 'express';

import { LIMITS, overLimit } from '../lib/limits.js';
import { requireAuth } from '../lib/requireAuth.js';
import { RESET_GROUPS, isResetGroup, resetGroup, resetNumber, withResetLock } from '../lib/stateResets.js';

/** A state key: short, lower-camel or dotted (e.g. "sports", "campus", "mindset.goals"). */
const KEY = /^[a-z][a-zA-Z0-9.-]{0,63}$/;
const MAX_KEYS_PER_WRITE = 50;
const MAX_VALUE_BYTES = 512 * 1024;
/** One write may carry a whole account's changed documents; the general 1 MB body limit would refuse all of them. */
const MAX_BODY = '8mb';
/** A phone clock this far ahead is still taken as it is. */
const CLOCK_SLACK_MS = 2 * 60_000;

/**
 * Backup groups the app seals on the phone (CloudSeal.sealedGroups; Campus since Project 3, Phase 3.0). The
 * server never stores one of these in plain text: a plain value (an older build, or a bug) is not saved and the
 * reply carries the stored copy, so the rest of the write still succeeds. Keep in step with CloudSeal.swift.
 */
export const SEALED_KEYS = new Set(['settings.mindset', 'settings.safety', 'settings.academyTwin', 'settings.campus']);

export function isSealedEnvelope(value) {
  return Boolean(value) && typeof value === 'object' && !Array.isArray(value)
    && Object.keys(value).length === 1 && typeof value.sealed === 'string' && value.sealed.length > 0;
}

/**
 * Everything the athlete builds up in the app, backed up and shared across
 * their devices, so a new phone (or a reinstall) restores it all.
 *
 *   GET  /sync/state     every stored document, { states: { key: { value, updatedAt } } }
 *   PUT  /sync/state     { states: { key: { value, updatedAt } } } — each one is stored only
 *                        if it is newer than what the server has (last write wins); the
 *                        reply is the server's current copy of every key sent, so a device
 *                        that lost the race gets the winning version straight back.
 *                        A document that can't be stored (too large, bad key…) is left out and
 *                        named in `errors: { key: code }`; the others are saved. Only when none
 *                        is valid is the whole write a 400.
 *                        A time in the future is stored as the server's now, so a phone whose
 *                        clock runs ahead can't lock out the athlete's other devices.
 *   DELETE /sync/state/:key  deletes that document for real (e.g. "Delete twin") — the row is
 *                        removed, not overwritten; 204 whether or not it existed.
 *   GET  /sync/checkins  the athlete's check-ins (restore; ?since=YYYY-MM-DD for just the recent ones)
 *   GET  /sync/sessions  the athlete's logged sessions with their sets (same ?since=)
 *
 * Resets that last (#24), for settings.campus and settings.academyTwin (lib/stateResets.js):
 *   GET also answers `resets: { key: number }`, 0 until the first reset.
 *   DELETE /sync/state/:key?reset=<number + 1>  raises the number and deletes the document, in one step; sent again it
 *                        changes nothing. 200 { reset: the number now }. A phone that finds the server's number below its
 *                        own (a restored backup) sends its own number the same way.
 *   PUT documents of these groups name it: { value, updatedAt, reset }. Not the current one → `errors: { key:
 *                        "reset_outdated" }`, the others are saved. Left out means 0, so a build that knows nothing of this
 *                        works until the first reset; after it, its copy stays on that phone.
 *   DELETE without a number never raises it: it would end the backup of the very phone that asked, and a repeated one
 *                        would delete what another phone made since.
 */
export function stateRouter({ prisma, sessionSecret, now = () => new Date() }) {
  const router = express.Router();
  router.use(requireAuth({ sessionSecret, prisma }));

  router.get('/state', async (req, res) => {
    const where = { athleteId: req.athleteId };
    // One moment for both: a deleted document must never be handed out with the number after its reset.
    const [rows, numbers] = await prisma.$transaction(
      [prisma.syncedState.findMany({ where }), prisma.stateReset.findMany({ where })],
      { isolationLevel: 'RepeatableRead' },
    );
    const resets = Object.fromEntries(Object.keys(RESET_GROUPS).map((key) => [key, numbers.find((n) => n.key === key)?.number ?? 0]));
    res.json({ resets, states: Object.fromEntries(rows.map((r) => [r.key, { value: r.value, updatedAt: r.updatedAt.toISOString() }])) });
  });

  router.put('/state', express.json({ limit: MAX_BODY }), async (req, res) => {
    const states = req.body?.states;
    if (!states || typeof states !== 'object' || Array.isArray(states)) {
      res.status(400).json({ error: 'missing_states' });
      return;
    }
    const sent = Object.entries(states);
    if (sent.length > MAX_KEYS_PER_WRITE) {
      res.status(400).json({ error: 'too_many_keys' });
      return;
    }
    const invalid = sent.map(([key, doc]) => [key, validateDoc(key, doc)]).filter(([, error]) => error);
    if (invalid.length > 0 && invalid.length === sent.length) {
      const [key, error] = invalid[0];
      res.status(400).json({ error, key });
      return;
    }
    const errors = Object.fromEntries(invalid);
    const all = sent.filter(([key]) => !Object.hasOwn(errors, key));
    // Plain copies of sealed groups are answered with what is stored, never saved.
    const refused = all.filter(([key, doc]) => SEALED_KEYS.has(key) && !isSealedEnvelope(doc.value)).map(([key]) => key);
    const entries = all.filter(([key]) => !refused.includes(key));

    // New documents only count against the account's room; replacing one never fails on it.
    const known = new Set((await prisma.syncedState.findMany({ where: { athleteId: req.athleteId }, select: { key: true } })).map((r) => r.key));
    const added = entries.filter(([key]) => !known.has(key)).length;
    if (added > 0 && known.size + added > LIMITS.stateKeys) {
      overLimit(res, 'stateKeys');
      return;
    }
    const incoming = entries.reduce((sum, [, doc]) => sum + Buffer.byteLength(JSON.stringify(doc.value), 'utf8'), 0);
    if (incoming > 0 && (await storedBytes(prisma, req.athleteId)) + incoming > LIMITS.stateBytes) {
      overLimit(res, 'stateBytes');
      return;
    }

    const result = {};
    const at = now();
    const latest = at.getTime() + CLOCK_SLACK_MS;
    for (const [key, doc] of entries) {
      const claimed = new Date(doc.updatedAt);
      const updatedAt = claimed.getTime() > latest ? at : claimed;
      const row = { athleteId: req.athleteId, key, value: doc.value, updatedAt };
      const save = (db) => saveOrWinner(db, row, new Date(latest));
      const saved = isResetGroup(key)
        ? await withResetLock(prisma, req.athleteId, async (tx) => ((doc.reset ?? 0) === await resetNumber(tx, req.athleteId, key) ? save(tx) : 'outdated'))
        : await save(prisma);
      if (saved === 'outdated') errors[key] = 'reset_outdated';
      else if (saved) result[key] = { value: saved.value, updatedAt: saved.updatedAt.toISOString() };
    }
    for (const key of refused) {
      const existing = await prisma.syncedState.findUnique({ where: { athleteId_key: { athleteId: req.athleteId, key } } });
      if (existing) result[key] = { value: existing.value, updatedAt: existing.updatedAt.toISOString() };
    }
    res.json({ states: result, ...(Object.keys(errors).length > 0 ? { errors } : {}) });
  });

  router.delete('/state/:key', async (req, res) => {
    const key = req.params.key;
    if (!KEY.test(key)) {
      res.status(400).json({ error: 'invalid_key' });
      return;
    }
    if (req.query.reset !== undefined) {
      const number = /^[1-9]\d{0,8}$/.test(req.query.reset) ? Number(req.query.reset) : null;
      const reset = number && isResetGroup(key) ? await resetGroup(prisma, { athleteId: req.athleteId, key, number }) : null;
      if (reset === null) res.status(400).json({ error: 'invalid_reset' });
      else res.json({ reset });
      return;
    }
    await prisma.syncedState.deleteMany({ where: { athleteId: req.athleteId, key } });
    res.status(204).end();
  });

  router.get('/checkins', async (req, res) => {
    const since = sinceDate(req.query.since);
    const where = since ? { athleteId: req.athleteId, date: { gte: since } } : { athleteId: req.athleteId };
    const rows = await prisma.checkIn.findMany({ where, orderBy: { date: 'asc' } });
    res.json({
      checkIns: rows.map((c) => ({
        clientId: c.clientId,
        date: c.date.toISOString().slice(0, 10),
        sleepQuality: c.sleepQuality,
        sleepHours: c.sleepHours,
        soreness: c.soreness,
        sorenessAreas: c.sorenessAreas,
        energy: c.energy,
        stress: c.stress,
        readinessBand: c.readinessBand,
        readinessZ: c.readinessZ,
      })),
    });
  });

  router.get('/sessions', async (req, res) => {
    const since = sinceDate(req.query.since);
    const rows = await prisma.session.findMany({
      where: since ? { athleteId: req.athleteId, startedAt: { gte: since } } : { athleteId: req.athleteId },
      include: { sets: true },
      orderBy: { startedAt: 'asc' },
    });
    res.json({
      sessions: rows.map((s) => ({
        clientId: s.clientId,
        startedAt: s.startedAt.toISOString(),
        endedAt: s.endedAt ? s.endedAt.toISOString() : null,
        sessionRPE: s.sessionRPE,
        minutes: s.minutes,
        source: s.source,
        healthKitWorkoutId: s.healthKitWorkoutId,
        notes: s.notes,
        sets: s.sets.map((x) => ({
          clientId: x.clientId,
          itemSlug: x.itemSlug,
          setIndex: x.setIndex,
          reps: x.reps,
          weightKg: x.weightKg,
          seconds: x.seconds,
          distanceM: x.distanceM,
          contacts: x.contacts,
          side: x.side,
        })),
      })),
    });
  });

  return router;
}

/**
 * Stores the document unless the server holds a newer one; true when it was stored. The comparison is part of the
 * write: reading first and writing after let two phones saving at the same moment end with the older copy.
 */
async function saveIfNewer(prisma, { athleteId, key, value, updatedAt }, latest) {
  const replace = () => prisma.syncedState.updateMany({
    // A stored time in the future is from before the clamp: any write replaces it, or it would win until that day.
    where: { athleteId, key, OR: [{ updatedAt: { lt: updatedAt } }, { updatedAt: { gt: latest } }] },
    data: { value, updatedAt },
  });
  if ((await replace()).count > 0) return true;
  // Nothing replaced: the stored one is newer, or there is none yet.
  const added = await prisma.syncedState.createMany({ data: [{ athleteId, key, value, updatedAt }], skipDuplicates: true });
  // Another phone may have added an older one in between.
  return added.count > 0 || (await replace()).count > 0;
}

/** What the server holds for this document afterwards: this copy, or the newer one that was there. */
async function saveOrWinner(db, row, latest) {
  if (await saveIfNewer(db, row, latest)) return row;
  return db.syncedState.findUnique({ where: { athleteId_key: { athleteId: row.athleteId, key: row.key } } });
}

/** `?since=YYYY-MM-DD` → that day at 00:00 UTC; anything else → no filter. */
function sinceDate(value) {
  if (typeof value !== 'string' || !/^\d{4}-\d{2}-\d{2}$/.test(value)) return null;
  const date = new Date(`${value}T00:00:00.000Z`);
  return Number.isNaN(date.getTime()) ? null : date;
}

function validateDoc(key, doc) {
  if (!KEY.test(key)) return 'invalid_key';
  // Health data never goes to the server (product rule): the app keeps `health.` keys on the phone, and the server refuses them.
  if (key.startsWith('health.')) return 'invalid_key';
  if (!doc || typeof doc !== 'object') return 'invalid_document';
  if (typeof doc.updatedAt !== 'string' || Number.isNaN(Date.parse(doc.updatedAt))) return 'invalid_updated_at';
  if (!('value' in doc)) return 'missing_value';
  if (Buffer.byteLength(JSON.stringify(doc.value) ?? 'null', 'utf8') > MAX_VALUE_BYTES) return 'value_too_large';
  return null;
}

/** What the account's backup documents take up now (Postgres's own size of each value). */
async function storedBytes(prisma, athleteId) {
  const rows = await prisma.$queryRaw`SELECT COALESCE(SUM(pg_column_size("value")), 0)::bigint AS n FROM "SyncedState" WHERE "athleteId" = ${athleteId}`;
  return Number(rows?.[0]?.n ?? 0);
}
