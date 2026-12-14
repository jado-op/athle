import express from 'express';
import { deleteAccount } from '../lib/accountDeletion.js';

import { forgetAccount, requireAuth } from '../lib/requireAuth.js';

/**
 * §20/§4: "Account deletion must never sit behind the paywall" and must be
 * real, not cosmetic. A single authenticated delete of the athlete's own
 * row — every child table (CheckIn, Session, SyncedState, …) is `onDelete: Cascade` in schema.prisma;
 * the few tables that hold the athlete's id without a relation (RtpEntry,
 * Report, PartnerProgress, PartnerSession, WebLogin) are cleared in the same
 * transaction, so nothing is left behind.
 */
export function athleteRouter({ prisma, sessionSecret, appleRevoker = null }) {
  const router = express.Router();
  router.use(requireAuth({ sessionSecret, prisma, allowDashboard: true }));
  // The coach dashboard may read who is signed in (GET /athlete/me), nothing else here (never delete or change the account).
  router.use((req, res, next) => {
    if (req.tokenScope === 'dashboard' && req.method !== 'GET') {
      res.status(403).json({ error: 'dashboard_token' });
      return;
    }
    next();
  });

  // §18: the app pulls its entitlement from here — the server is the
  // authority; the client never reports or writes its own proUntil.
  router.get('/me', async (req, res) => {
    const athlete = await prisma.athlete.findUnique({ where: { id: req.athleteId } });
    if (!athlete) {
      res.status(404).json({ error: 'not_found' });
      return;
    }
    res.json({
      athlete: {
        id: athlete.id,
        proUntil: athlete.proUntil ? athlete.proUntil.toISOString() : null,
        isPro: Boolean(athlete.proUntil && athlete.proUntil > new Date()),
      },
    });
  });

  router.delete('/me', async (req, res) => {
    const id = req.athleteId;
    await deleteAccount(prisma, id, { appleRevoker });
    // Every sign-in of this account ends now, on every device and the coach dashboard.
    forgetAccount(id);
    res.status(204).end();
  });

  return router;
}
