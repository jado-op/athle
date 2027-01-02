import { SessionTokenError, verifySessionToken } from './sessionToken.js';
import { noteUse } from './signIns.js';

/**
 * Every route under §3's "sync" responsibility needs this. Reads
 * `Authorization: Bearer <token>`, verifies it against SESSION_SECRET, and
 * sets `req.athleteId` — never trusts an athlete id supplied in the request
 * body, since that would let one athlete read or write another's data by
 * simply changing an id in the payload.
 *
 * With `prisma` the token must also belong to an account that still exists
 * and was made before the token: deleting the account ends every sign-in at
 * once, and an account later made with the same id (a guest keeps their id at
 * sign-up) never inherits an old token. A live account is remembered briefly
 * so this costs one lookup a minute per athlete, not one per request.
 *
 * A token names its sign-in (lib/signIns.js). Logging that device out removes the
 * sign-in, and the token answers 401 `signed_out` from then on.
 */
const LIVE_FOR_MS = 60 * 1000;
const MAX_REMEMBERED = 10000;
const live = new Map(); // athleteId -> { createdAtS, validFromMs, until }
const liveSignIns = new Map(); // signInId -> { athleteId, until }
// Raised by every log-out or deletion. What was read before one is used once, never remembered.
let changes = 0;

/** Called right after an account is deleted, so not even the minute's memory lets a request through. */
export function forgetAccount(athleteId) {
  changes += 1;
  live.delete(athleteId);
}

/** The same for sign-ins that were just logged out. */
export function forgetSignIns(ids) {
  changes += 1;
  for (const id of ids) liveSignIns.delete(id);
}

async function accountFor(prisma, athleteId, nowMs) {
  const hit = live.get(athleteId);
  if (hit && hit.until > nowMs) return hit;
  const before = changes;
  const athlete = await prisma.athlete.findUnique({ where: { id: athleteId }, select: { createdAt: true, signInsValidFrom: true } });
  if (!athlete) {
    live.delete(athleteId);
    return null;
  }
  const account = {
    createdAtS: Math.floor(new Date(athlete.createdAt).getTime() / 1000),
    validFromMs: athlete.signInsValidFrom ? new Date(athlete.signInsValidFrom).getTime() : null,
    until: nowMs + LIVE_FOR_MS,
  };
  if (before !== changes) return account;
  if (live.size >= MAX_REMEMBERED) live.clear();
  live.set(athleteId, account);
  return account;
}

async function signInIsLive(prisma, { signInId, athleteId }, nowMs) {
  const hit = liveSignIns.get(signInId);
  if (hit && hit.until > nowMs) return hit.athleteId === athleteId;
  const before = changes;
  const row = await prisma.signIn.findUnique({ where: { id: signInId } });
  if (!row || row.athleteId !== athleteId) {
    liveSignIns.delete(signInId);
    return false;
  }
  if (before === changes) {
    if (liveSignIns.size >= MAX_REMEMBERED) liveSignIns.clear();
    liveSignIns.set(signInId, { athleteId, until: nowMs + LIVE_FOR_MS });
  }
  await noteUse(prisma, row, nowMs);
  return true;
}

/** Why a verified token no longer counts ('account_gone', 'signed_out'), or null while it does. */
export async function tokenProblem(prisma, token, nowMs = Date.now()) {
  const { athleteId, issuedAt, signInId } = token;
  const account = await accountFor(prisma, athleteId, nowMs);
  if (!account || (typeof issuedAt === 'number' && issuedAt < account.createdAtS - 5)) return 'account_gone';
  if (signInId) return (await signInIsLive(prisma, token, nowMs)) ? null : 'signed_out';
  // From before sign-ins were listed: good until it expires, unless the athlete logged the others out since.
  return account.validFromMs !== null && !(typeof issuedAt === 'number' && issuedAt * 1000 >= account.validFromMs) ? 'signed_out' : null;
}

export function requireAuth({ sessionSecret, prisma, allowDashboard = false, now = () => Date.now() }) {
  return async (req, res, next) => {
    const header = req.get('authorization') ?? '';
    const match = /^Bearer (.+)$/.exec(header);
    if (!match) {
      res.status(401).json({ error: 'missing_authorization' });
      return;
    }
    try {
      const token = verifySessionToken(match[1], { secret: sessionSecret });
      const { athleteId, scope } = token;
      // A coach-dashboard sign-in (approved by QR on the phone) opens the team routes, never sync, state or the account.
      if (scope === 'dashboard' && !allowDashboard) {
        res.status(403).json({ error: 'dashboard_token' });
        return;
      }
      if (prisma) {
        const problem = await tokenProblem(prisma, token, now());
        if (problem) {
          res.status(401).json({ error: problem });
          return;
        }
      }
      req.athleteId = athleteId;
      req.tokenScope = scope;
      req.signInId = token.signInId;
      req.tokenExpiresAt = token.expiresAt;
      next();
    } catch (err) {
      if (err instanceof SessionTokenError) {
        res.status(401).json({ error: err.code });
        return;
      }
      next(err);
    }
  };
}
