import { recordDeletion } from './deletionList.js';
import { lockSignIns } from './signIns.js';

/**
 * Deletes an account and everything kept for it. Used by Me → Delete account
 * (DELETE /athlete/me) and by a parent withdrawing their permission (routes/consent.js).
 * Revokes the Sign in with Apple grant first, while the refresh token still exists;
 * a failure is logged, never blocks deletion. Rows that point at the athlete without a
 * cascading relation go in the same transaction; the athlete row last (deleteMany, so a
 * retry is not an error). The same transaction notes it in the deletion list, so a restored
 * backup can't bring the account back; `at` is the original time when that list is replayed.
 */
export async function deleteAccount(prisma, id, { appleRevoker = null, at = new Date() } = {}) {
  if (appleRevoker) {
    const athlete = await prisma.athlete.findUnique({ where: { id } });
    if (athlete?.appleRefreshToken) {
      try {
        const ok = await appleRevoker.revoke(athlete.appleRefreshToken);
        if (!ok) console.error('[siwa] revoke was refused');
      } catch (err) {
        console.error('[siwa] revoke failed', err?.message ?? '');
      }
    }
  }
  await prisma.$transaction([
    // First, like every log-out: taking the rows in another order could block both.
    lockSignIns(prisma, id),
    prisma.rtpEntry.deleteMany({ where: { athleteId: id } }),
    prisma.report.deleteMany({ where: { reporterId: id } }),
    prisma.partnerProgress.deleteMany({ where: { athleteId: id } }),
    prisma.partnerSession.deleteMany({ where: { createdBy: id } }),
    prisma.webLogin.deleteMany({ where: { athleteId: id } }),
    prisma.athlete.deleteMany({ where: { id } }),
    recordDeletion(prisma, 'account', id, at),
  ]);
}
