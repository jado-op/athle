import express from 'express';

import { LIMITS, overLimit } from '../lib/limits.js';
import { requireAuth } from '../lib/requireAuth.js';

const SOURCES = new Set(['PHONE', 'WATCH']);

/**
 * §3's sync responsibility: logged sessions with their sets, and daily
 * check-ins.
 * §14: "clientId on every writable row is the idempotency key that makes the
 * offline queue safe to retry — without it a flaky reconnect duplicates a
 * whole session." Every write here is an upsert keyed on clientId, so
 * draining the same queued session twice produces one row, not two (§21's
 * sync idempotency test), and re-syncing a session that finished offline
 * after an earlier partial sync (e.g. RPE/endedAt added later) naturally
 * updates the same row — "last-write-wins," per §3.
 */
export function syncRouter({ prisma, sessionSecret }) {
  const router = express.Router();
  router.use(requireAuth({ sessionSecret, prisma }));

  // The athlete deleted a logged workout: remove it (and its sets, by
  // cascade) so a restore on a new phone doesn't bring it back. Idempotent,
  // and someone else's clientId is answered the same way without touching it.
  router.delete('/sessions/:clientId', async (req, res) => {
    // Its sets go with it. Gone already, or another athlete's: the same answer, and nothing happens.
    await prisma.session.deleteMany({ where: { clientId: req.params.clientId, athleteId: req.athleteId } });
    res.status(204).end();
  });

  router.post('/sessions', async (req, res) => {
    const { session, sets } = req.body ?? {};
    const sessionError = validateSession(session);
    if (sessionError) {
      res.status(400).json({ error: sessionError });
      return;
    }
    const setList = Array.isArray(sets) ? sets : [];
    if (setList.length > MAX_SETS_PER_SESSION) {
      res.status(400).json({ error: 'too_many_sets' });
      return;
    }
    for (const set of setList) {
      const setError = validateSet(set);
      if (setError) {
        res.status(400).json({ error: setError });
        return;
      }
    }

    // clientId is a client-generated UUID, not scoped per-athlete in the
    // schema — astronomically unlikely to collide, but a malicious or buggy
    // client replaying someone else's clientId must never be allowed to
    // overwrite their session, so ownership is checked before every upsert
    // rather than trusting the unique constraint alone.
    const existingSession = await prisma.session.findUnique({ where: { clientId: session.clientId } });
    if (existingSession && existingSession.athleteId !== req.athleteId) {
      res.status(409).json({ error: 'client_id_conflict' });
      return;
    }
    if (!existingSession && await prisma.session.count({ where: { athleteId: req.athleteId } }) >= LIMITS.sessions) {
      overLimit(res, 'sessions');
      return;
    }
    const sessionFields = {
      startedAt: new Date(session.startedAt),
      endedAt: session.endedAt ? new Date(session.endedAt) : null,
      sessionRPE: session.sessionRPE ?? null,
      minutes: session.minutes ?? 0,
      source: session.source,
      healthKitWorkoutId: session.healthKitWorkoutId ?? null,
      notes: session.notes ?? null,
    };
    try {
      const save = () => saveSession(prisma, { athleteId: req.athleteId, clientId: session.clientId, fields: sessionFields, sets: setList });
      // Two uploads met on one id (a Watch workout, a set): the second time the other one is there to be seen.
      res.json(await save().catch((err) => {
        if (err?.code !== 'P2002') throw err;
        return save();
      }));
    } catch (err) {
      if (!(err instanceof ClientIdConflict)) throw err;
      res.status(409).json({ error: 'client_id_conflict' });
    }
  });

  router.post('/checkins', async (req, res) => {
    const checkIn = req.body?.checkIn;
    const error = validateCheckIn(checkIn);
    if (error) {
      res.status(400).json({ error });
      return;
    }

    const existingByClientId = await prisma.checkIn.findUnique({ where: { clientId: checkIn.clientId } });
    if (existingByClientId && existingByClientId.athleteId !== req.athleteId) {
      res.status(409).json({ error: 'client_id_conflict' });
      return;
    }

    // §14: unique per athlete per DAY — a second check-in the same day
    // (edited, or made on a second device) updates that day's row rather
    // than creating a duplicate that would corrupt every rolling baseline.
    const date = new Date(`${checkIn.date}T00:00:00.000Z`);
    const sameDay = await prisma.checkIn.findUnique({ where: { athleteId_date: { athleteId: req.athleteId, date } } });
    if (!sameDay && await prisma.checkIn.count({ where: { athleteId: req.athleteId } }) >= LIMITS.checkIns) {
      overLimit(res, 'checkIns');
      return;
    }
    const fields = {
      sleepQuality: checkIn.sleepQuality,
      sleepHours: checkIn.sleepHours ?? null,
      soreness: checkIn.soreness,
      sorenessAreas: Array.isArray(checkIn.sorenessAreas) ? checkIn.sorenessAreas.filter((a) => typeof a === 'string' && a.length <= 40).slice(0, 30) : [],
      energy: checkIn.energy,
      stress: checkIn.stress,
      readinessBand: checkIn.readinessBand ?? null,
      readinessZ: typeof checkIn.readinessZ === 'number' ? checkIn.readinessZ : null,
    };
    const save = () => prisma.checkIn.upsert({
      where: { athleteId_date: { athleteId: req.athleteId, date } },
      create: { ...fields, date, clientId: checkIn.clientId, athleteId: req.athleteId },
      update: fields,
    });
    let saved;
    if (existingByClientId && !sameDay) {
      // The same check-in under another day: it moves, a second row with its id can't exist.
      saved = await prisma.checkIn.update({ where: { clientId: checkIn.clientId }, data: { ...fields, date } });
    } else {
      saved = await save().catch((err) => {
        if (err?.code !== 'P2002') throw err;
        return save(); // the same one arrived twice at once: now it is there, and gets updated
      });
    }
    res.json({ checkIn: { id: saved.id, clientId: saved.clientId } });
  });

  return router;
}

/** An id that belongs to another athlete or another workout: nothing of the write is kept. */
class ClientIdConflict extends Error {}

/**
 * The workout and its sets in one transaction, so another phone never restores half of one and a refused write leaves
 * nothing behind. Writing the workout first holds its row: the same one arriving twice at once waits its turn.
 */
function saveSession(prisma, { athleteId, clientId, fields, sets }) {
  return prisma.$transaction(async (tx) => {
    // One Watch workout is linked once in an account. A second one is kept without the link rather than refused for good.
    const linked = fields.healthKitWorkoutId
      ? await tx.session.findFirst({ where: { athleteId, healthKitWorkoutId: fields.healthKitWorkoutId, NOT: { clientId } }, select: { id: true } })
      : null;
    const data = linked ? { ...fields, healthKitWorkoutId: null } : fields;
    const session = await tx.session.upsert({ where: { clientId }, create: { ...data, clientId, athleteId }, update: data });
    if (session.athleteId !== athleteId) throw new ClientIdConflict();

    // The same id twice in one list is the later one, as before.
    const byId = new Map(sets.map((set) => [set.clientId, setFields(set)]));
    const known = new Map((await tx.setLog.findMany({ where: { clientId: { in: [...byId.keys()] } } })).map((row) => [row.clientId, row]));
    if ([...known.values()].some((row) => row.sessionId !== session.id)) throw new ClientIdConflict();
    // Always in one order: two workouts that carry the same set ids must never wait for each other.
    const added = [...byId].filter(([id]) => !known.has(id)).sort(([a], [b]) => (a < b ? -1 : 1));
    if (added.length > 0) await tx.setLog.createMany({ data: added.map(([id, set]) => ({ ...set, clientId: id, sessionId: session.id })) });
    for (const [id, set] of byId) {
      const row = known.get(id);
      if (row && Object.keys(set).some((k) => row[k] !== set[k])) await tx.setLog.update({ where: { clientId: id }, data: set });
    }
    // The app always sends the whole session: a set it no longer has was removed (the edit pencil, owner
    // 2026-12-03), so the backup drops it too and a restore can't bring it back. An empty list never wipes sets.
    if (byId.size > 0) await tx.setLog.deleteMany({ where: { sessionId: session.id, clientId: { notIn: [...byId.keys()] } } });
    const ids = new Map((byId.size > 0 ? await tx.setLog.findMany({ where: { sessionId: session.id } }) : []).map((row) => [row.clientId, row.id]));
    return {
      session: { id: session.id, clientId: session.clientId },
      sets: sets.map((set) => ({ id: ids.get(set.clientId), clientId: set.clientId })),
    };
  }, { timeout: 15_000, maxWait: 10_000 });
}

function setFields(set) {
  return {
    itemSlug: set.itemSlug,
    setIndex: set.setIndex,
    reps: set.reps ?? null,
    weightKg: set.weightKg ?? null,
    seconds: set.seconds ?? null,
    distanceM: set.distanceM ?? null,
    contacts: set.contacts ?? null,
    side: set.side ?? null,
  };
}

const READINESS_BANDS = new Set(['GREEN', 'AMBER', 'RED']);

function isScale(value) {
  return Number.isInteger(value) && value >= 1 && value <= 5;
}

function validateCheckIn(checkIn) {
  if (!checkIn || typeof checkIn !== 'object') return 'missing_check_in';
  if (typeof checkIn.clientId !== 'string' || checkIn.clientId.length === 0) return 'missing_client_id';
  if (typeof checkIn.date !== 'string' || !/^\d{4}-\d{2}-\d{2}$/.test(checkIn.date)
    || Number.isNaN(Date.parse(`${checkIn.date}T00:00:00.000Z`))) return 'invalid_date';
  for (const field of ['sleepQuality', 'soreness', 'energy', 'stress']) {
    if (!isScale(checkIn[field])) return `invalid_${field}`;
  }
  if (checkIn.sleepHours !== undefined && checkIn.sleepHours !== null) {
    if (typeof checkIn.sleepHours !== 'number' || checkIn.sleepHours < 0 || checkIn.sleepHours > 24) return 'invalid_sleep_hours';
  }
  if (checkIn.readinessBand !== undefined && checkIn.readinessBand !== null && !READINESS_BANDS.has(checkIn.readinessBand)) {
    return 'invalid_readiness_band';
  }
  return null;
}

function validateSession(session) {
  if (!session || typeof session !== 'object') return 'missing_session';
  if (typeof session.clientId !== 'string' || session.clientId.length === 0) return 'missing_client_id';
  if (typeof session.startedAt !== 'string' || Number.isNaN(Date.parse(session.startedAt))) return 'invalid_started_at';
  if (session.endedAt !== undefined && session.endedAt !== null) {
    if (typeof session.endedAt !== 'string' || Number.isNaN(Date.parse(session.endedAt))) return 'invalid_ended_at';
  }
  if (session.sessionRPE !== undefined && session.sessionRPE !== null) {
    if (!Number.isInteger(session.sessionRPE) || session.sessionRPE < 1 || session.sessionRPE > 10) {
      return 'invalid_session_rpe';
    }
  }
  if (session.minutes !== undefined && (!Number.isInteger(session.minutes) || session.minutes < 0 || session.minutes > 1440)) {
    return 'invalid_minutes';
  }
  if (!SOURCES.has(session.source)) return 'invalid_source';
  if (session.clientId.length > 64) return 'missing_client_id';
  if (!optionalString(session.notes, 4000)) return 'invalid_notes';
  if (!optionalString(session.healthKitWorkoutId, 64)) return 'invalid_health_kit_workout_id';
  return null;
}

/** A logged session holds at most this many sets (a long day of training is well under 200). */
const MAX_SETS_PER_SESSION = 400;

function optionalString(value, max) {
  return value === undefined || value === null || (typeof value === 'string' && value.length <= max);
}

/** Absent/null, or a finite number of the right kind inside a plausible range (never negative, never absurd). */
function inRange(value, max, { integer = true } = {}) {
  if (value === undefined || value === null) return true;
  if (typeof value !== 'number' || !Number.isFinite(value)) return false;
  if (integer && !Number.isInteger(value)) return false;
  return value >= 0 && value <= max;
}

function validateSet(set) {
  if (!set || typeof set !== 'object') return 'missing_set';
  if (typeof set.clientId !== 'string' || set.clientId.length === 0) return 'missing_set_client_id';
  if (typeof set.itemSlug !== 'string' || set.itemSlug.length === 0) return 'missing_item_slug';
  if (!Number.isInteger(set.setIndex) || set.setIndex < 0 || set.setIndex > 1000) return 'invalid_set_index';
  if (set.clientId.length > 64 || set.itemSlug.length > 120) return 'invalid_set';
  if (!inRange(set.reps, 10000)) return 'invalid_reps';
  if (!inRange(set.weightKg, 1000, { integer: false })) return 'invalid_weight';
  if (!inRange(set.seconds, 86400)) return 'invalid_seconds';
  if (!inRange(set.distanceM, 1000000, { integer: false })) return 'invalid_distance';
  if (!inRange(set.contacts, 10000)) return 'invalid_contacts';
  if (!optionalString(set.side, 16)) return 'invalid_side';
  return null;
}
