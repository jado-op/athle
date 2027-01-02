import express from 'express';

import { AppleIdentityError, verifyAppleIdentityToken } from '../lib/appleIdentity.js';
import { googleAccountKey, verifyGoogleIdToken } from '../lib/googleIdentity.js';
import { appDevice, startSignIn } from '../lib/signIns.js';
import { AGE_OF_CONSENT, CONSENT_REGIONS, hashSecret } from './consent.js';

/**
 * Sign in with Apple, end to end (§3, §14, M4). The only account creation
 * path in the whole app — no email, no password (§23). A returning athlete
 * (same Apple `sub`) is looked up, not re-created, so a reinstall or a new
 * phone restores the same account.
 */
const UUID = /^[0-9a-f]{8}-[0-9a-f]{4}-[1-8][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i;

export function authRouter({
  prisma, keyStore, appleBundleId, sessionSecret, appleRevoker = null,
  googleKeyStore = null, googleClientId = undefined,
}) {
  const router = express.Router();

  router.post('/apple', async (req, res) => {
    const { identityToken, rawNonce } = req.body ?? {};
    if (typeof identityToken !== 'string' || identityToken.length === 0) {
      res.status(400).json({ error: 'missing_identity_token' });
      return;
    }

    let sub;
    try {
      ({ sub } = await verifyAppleIdentityToken(identityToken, {
        audience: appleBundleId,
        rawNonce,
        keyStore,
      }));
    } catch (err) {
      if (err instanceof AppleIdentityError) {
        res.status(401).json({ error: err.code });
        return;
      }
      throw err;
    }
    await finishSignIn(req, res, sub, { apple: true });
  });

  // Sign in with Google (owner, 2026-12-15): `openid` only, the ID token's `sub` and nothing
  // else. The same account rules as Apple; the key is `google:<sub>`.
  router.post('/google', async (req, res) => {
    const { idToken, rawNonce } = req.body ?? {};
    if (!googleKeyStore) {
      res.status(404).json({ error: 'not_found' });
      return;
    }
    if (typeof idToken !== 'string' || idToken.length === 0) {
      res.status(400).json({ error: 'missing_identity_token' });
      return;
    }
    // A nonce is required: without it a token taken from another sign-in could be replayed.
    if (typeof rawNonce !== 'string' || rawNonce.length < 16) {
      res.status(400).json({ error: 'missing_nonce' });
      return;
    }
    let sub;
    try {
      ({ sub } = await verifyGoogleIdToken(idToken, {
        ...(googleClientId ? { audience: googleClientId } : {}), rawNonce, keyStore: googleKeyStore,
      }));
    } catch (err) {
      if (err instanceof AppleIdentityError) {
        res.status(401).json({ error: err.code });
        return;
      }
      throw err;
    }
    await finishSignIn(req, res, googleAccountKey(sub), { apple: false });
  });

  /** Everything after the identity check, the same for every provider. */
  async function finishSignIn(req, res, sub, { apple }) {
    const { birthDate, authorizationCode, athleteId: proposedId, consent, region, device } = req.body ?? {};
    let athlete = await prisma.athlete.findUnique({ where: { appleUserId: sub } });

    let parsedBirthDate = null;
    if (!athlete) {
      // §2: the age gate happens client-side before an account is ever
      // created, so a first sign-in always carries the athlete's birth date.
      // A returning athlete's birth date is already on file and never
      // re-sent, so this branch is the only place it is required.
      if (typeof birthDate !== 'string' || Number.isNaN(Date.parse(birthDate))) {
        res.status(400).json({ error: 'missing_birth_date' });
        return;
      }
      parsedBirthDate = new Date(birthDate);
      const age = ageInYears(parsedBirthDate);
      if (age < 13) {
        // §2/§23: under-13 has no account path in this app at all. The
        // client's own age gate should never let this request happen; this
        // is the server refusing to trust the client on a compliance-critical
        // check, not the primary enforcement point.
        res.status(403).json({ error: 'under_minimum_age' });
        return;
      }
    }

    // Under 16 in the EU/EEA/CH (the phone's region, which the app sends): no account and
    // no sign-in without a parent's yes (GDPR Art. 8). The app already holds everything
    // back until then; this is the server not trusting the client on it. Same answer
    // as the app's own hold-back (451 parent_consent_needed).
    const knownBirth = athlete?.birthDate ?? parsedBirthDate;
    // An app that sends no region: Cloudflare's country for this request (read here, never stored). A new account
    // with neither is held back too, so leaving the region out is no way around the question. An existing account
    // was checked when it was made and isn't locked out over it.
    const where = typeof region === 'string' && region ? region : (athlete ? null : requestCountry(req));
    if (knownBirth && needsParentConsent(knownBirth, where, { unknownNeedsConsent: !athlete })
      && !(await hasParentConsent(prisma, consent, athlete?.id ?? null))) {
      res.status(451).json({ error: 'parent_consent_needed' });
      return;
    }

    if (!athlete) {
      // Someone who used the app without an account keeps their id, so what
      // they bought as a guest (App Store purchases carry it) stays theirs.
      const keepId = typeof proposedId === 'string' && UUID.test(proposedId)
        && !(await prisma.athlete.findUnique({ where: { id: proposedId } }));
      athlete = await prisma.athlete.create({
        data: { ...(keepId ? { id: proposedId } : {}), appleUserId: sub, birthDate: parsedBirthDate },
      });
    }

    // Keep Apple's refresh token so deleting the account can revoke the
    // Sign in with Apple grant. Best effort: sign-in never fails over it.
    if (apple && appleRevoker && typeof authorizationCode === 'string' && authorizationCode.length > 0) {
      try {
        const refreshToken = await appleRevoker.refreshTokenFor(authorizationCode);
        if (refreshToken) {
          athlete = await prisma.athlete.update({ where: { id: athlete.id }, data: { appleRefreshToken: refreshToken } });
        }
      } catch (err) {
        console.error('[siwa] token exchange failed', err?.message ?? '');
      }
    }

    await linkConsent(prisma, consent, athlete.id);
    const consentApproved = await hasLinkedConsent(prisma, athlete.id);

    const { token } = await startSignIn(prisma, { athleteId: athlete.id, kind: 'app', device: appDevice(device), secret: sessionSecret });
    res.json({
      sessionToken: token,
      // appleUserId + birthDate travel back too, not just id/createdAt: a
      // restore onto a brand-new device (§3) has no local Athlete row yet,
      // and both are required, non-optional fields on the client's SwiftData
      // model (AthleteModels.swift) -- the client cannot materialise that
      // row from `id`/`createdAt` alone.
      athlete: {
        id: athlete.id,
        appleUserId: athlete.appleUserId,
        birthDate: athlete.birthDate,
        createdAt: athlete.createdAt,
      },
      // A parent's yes kept with the account: a new phone doesn't know it, and would ask the parent again.
      ...(consentApproved ? { consent: 'approved' } : {}),
    });
  }

  return router;
}

/**
 * A parent's yes from before the account existed (GDPR Art. 8,
 * routes/consent.js) is kept with the account, so it is deleted with it.
 * Only an approved request the app holds the secret for, and only once.
 * Best effort: sign-in never fails over it.
 */
export async function linkConsent(prisma, consent, athleteId) {
  if (!consent || typeof consent.id !== 'string' || typeof consent.secret !== 'string' || !UUID.test(consent.id)) return false;
  try {
    const { count } = await prisma.consentRequest.updateMany({
      where: { id: consent.id, pollSecretHash: hashSecret(consent.secret), status: 'approved', athleteId: null },
      data: { athleteId },
    });
    return count > 0;
  } catch (err) {
    console.error('[consent] link failed', err?.code ?? err?.name ?? '');
    return false;
  }
}

/** Whether a parent's yes is kept with this account. Best effort: sign-in never fails over it. */
async function hasLinkedConsent(prisma, athleteId) {
  try {
    return Boolean(await prisma.consentRequest.findFirst({ where: { athleteId, status: 'approved' } }));
  } catch (err) {
    console.error('[consent] lookup failed', err?.code ?? err?.name ?? '');
    return false;
  }
}

/** Under 16 where the region asks for a parent's yes; `unknownNeedsConsent` decides when the region isn't known. */
export function needsParentConsent(birthDate, region, { now = new Date(), unknownNeedsConsent = false } = {}) {
  const known = typeof region === 'string' && /^([A-Z]{2}|[0-9]{3})$/i.test(region);
  if (known ? !CONSENT_REGIONS.has(region.toUpperCase()) : !unknownNeedsConsent) return false;
  return ageInYears(birthDate, now) < AGE_OF_CONSENT;
}

/** The country Cloudflare saw the request from; null without one (XX = unknown, T1 = Tor). */
function requestCountry(req) {
  const country = req.get('cf-ipcountry');
  return typeof country === 'string' && /^[A-Z]{2}$/.test(country) && country !== 'XX' ? country : null;
}

/** A yes already linked to this account, or the approved, not yet linked request the app holds. */
async function hasParentConsent(prisma, consent, athleteId) {
  if (athleteId && await prisma.consentRequest.findFirst({ where: { athleteId, status: 'approved' } })) return true;
  if (!consent || typeof consent.id !== 'string' || typeof consent.secret !== 'string' || !UUID.test(consent.id)) return false;
  const row = await prisma.consentRequest.findFirst({
    where: {
      id: consent.id, pollSecretHash: hashSecret(consent.secret), status: 'approved',
      OR: athleteId ? [{ athleteId: null }, { athleteId }] : [{ athleteId: null }],
    },
  });
  return Boolean(row);
}

function ageInYears(birthDate, now = new Date()) {
  let age = now.getUTCFullYear() - birthDate.getUTCFullYear();
  const hasHadBirthdayThisYear = (
    now.getUTCMonth() > birthDate.getUTCMonth()
    || (now.getUTCMonth() === birthDate.getUTCMonth() && now.getUTCDate() >= birthDate.getUTCDate())
  );
  if (!hasHadBirthdayThisYear) age -= 1;
  return age;
}
