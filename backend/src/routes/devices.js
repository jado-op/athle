import express from 'express';

import { recordDeletion } from '../lib/deletionList.js';
import { forgetAccount, forgetSignIns, requireAuth } from '../lib/requireAuth.js';
import { startSignIn } from '../lib/signIns.js';

const ID = /^[0-9a-f]{8}-[0-9a-f]{4}-[1-8][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/;

/**
 * Where an account is signed in (mounted at /athlete/devices).
 *
 *   GET    /                  → { devices: [{ id, kind, device, signedInAt, lastUsedOn, current }], olderSignIns }
 *                               olderSignIns: phones from before this list may still be signed in, without an entry
 *   DELETE /:id               log one out ('current' = this one)
 *   POST   /sign-out-others   log every other one out → { signedOut, sessionToken? }; a new token only for a caller
 *                               from before the list, whose own would stop working too (same end date)
 *
 * Logging out ends the access to the server and the pushes. What is stored on that phone stays there.
 * A coach-dashboard session may only log itself out.
 */
export function devicesRouter({ prisma, sessionSecret }) {
  const router = express.Router();
  router.use(requireAuth({ sessionSecret, prisma, allowDashboard: true }));
  router.use((req, res, next) => {
    res.set('Cache-Control', 'no-store');
    if (req.tokenScope === 'dashboard' && !(req.method === 'DELETE' && req.path === '/current')) {
      res.status(403).json({ error: 'dashboard_token' });
      return;
    }
    next();
  });

  async function signOut(athleteId, ids) {
    await prisma.$transaction([
      prisma.signIn.deleteMany({ where: { athleteId, id: { in: ids } } }),
      prisma.pushDevice.deleteMany({ where: { athleteId, signInId: { in: ids } } }),
      ...ids.map((id) => recordDeletion(prisma, 'sign_in', id)),
    ]);
    forgetSignIns(ids);
  }

  router.get('/', async (req, res) => {
    const [rows, athlete] = await Promise.all([
      prisma.signIn.findMany({ where: { athleteId: req.athleteId, expiresAt: { gt: new Date() } }, orderBy: { createdAt: 'desc' } }),
      prisma.athlete.findUnique({ where: { id: req.athleteId } }),
    ]);
    res.json({
      devices: rows.map((r) => ({
        id: r.id,
        kind: r.kind,
        device: r.device,
        signedInAt: r.createdAt.toISOString(),
        lastUsedOn: r.lastUsedOn.toISOString().slice(0, 10),
        current: r.id === req.signInId,
      })),
      // Those tokens run out 90 days after this list went live; the field can go then.
      olderSignIns: !athlete?.signInsValidFrom,
    });
  });

  router.delete('/:id', async (req, res) => {
    const id = req.params.id === 'current' ? req.signInId : req.params.id;
    if (id === null) {
      // A token from before the list can't be ended alone; the app forgets it.
      res.status(204).end();
      return;
    }
    const row = ID.test(id) ? await prisma.signIn.findUnique({ where: { id } }) : null;
    if (!row || row.athleteId !== req.athleteId) {
      res.status(404).json({ error: 'not_found' });
      return;
    }
    await signOut(req.athleteId, [id]);
    res.status(204).end();
  });

  router.post('/sign-out-others', async (req, res) => {
    const athleteId = req.athleteId;
    const now = new Date();
    let keep = req.signInId;
    let sessionToken;
    if (!keep) {
      ({ id: keep, token: sessionToken } = await startSignIn(prisma, {
        athleteId, kind: 'app', device: 'iPhone', secret: sessionSecret, now: now.getTime(),
        ttlSeconds: Math.max(1, req.tokenExpiresAt - Math.floor(now.getTime() / 1000)),
      }));
    }
    const others = (await prisma.signIn.findMany({ where: { athleteId, NOT: { id: keep } } })).map((r) => r.id);
    await signOut(athleteId, others);
    await prisma.$transaction([
      // Pushes registered without a sign-in belong to older ones; this phone registers again with its token.
      prisma.pushDevice.deleteMany({ where: { athleteId, OR: [{ signInId: null }, { NOT: { signInId: keep } }] } }),
      // A browser approved but not yet signed in.
      prisma.webLogin.deleteMany({ where: { athleteId } }),
      prisma.athlete.update({ where: { id: athleteId }, data: { signInsValidFrom: now } }),
      recordDeletion(prisma, 'older_sign_ins', athleteId, now),
    ]);
    forgetAccount(athleteId);
    res.json({ signedOut: others.length, ...(sessionToken ? { sessionToken } : {}) });
  });

  return router;
}
