import crypto from 'node:crypto';

import { DEFAULT_TTL_S, signSessionToken } from './sessionToken.js';

/**
 * One row per signed-in phone or browser, so an athlete can see them and log out a single one (routes/devices.js).
 * The token stays self-verifying; it also names its row and opens nothing once the row is gone.
 */
export async function startSignIn(prisma, { athleteId, kind, device, secret, ttlSeconds = DEFAULT_TTL_S, now = Date.now() }) {
  const id = crypto.randomUUID();
  await prisma.signIn.deleteMany({ where: { athleteId, expiresAt: { lt: new Date(now) } } });
  await prisma.signIn.create({
    data: { id, athleteId, kind, device, createdAt: new Date(now), lastUsedOn: day(now), expiresAt: new Date(now + ttlSeconds * 1000) },
  });
  const token = signSessionToken(athleteId, {
    secret, ttlSeconds, signInId: id, now: () => Math.floor(now / 1000), ...(kind === 'dashboard' ? { scope: 'dashboard' } : {}),
  });
  return { id, token };
}

/** What the app calls the phone ("iPhone"), plain characters only. Builds that don't say are a phone with the app. */
export function appDevice(name) {
  const clean = typeof name === 'string' ? name.replace(/[^\p{L}\p{N} .,'()-]/gu, '').replace(/\s+/g, ' ').trim().slice(0, 40).trim() : '';
  return clean || 'iPhone';
}

/** The day it was last used, written once a day. Never fails a request. */
export async function noteUse(prisma, row, nowMs) {
  const today = day(nowMs);
  if (new Date(row.lastUsedOn) >= today) return;
  try {
    await prisma.signIn.updateMany({ where: { id: row.id }, data: { lastUsedOn: today } });
  } catch (err) {
    console.error('[sign-in] day of use', err?.code ?? err?.name ?? '');
  }
}

function day(ms) {
  return new Date(new Date(ms).toISOString().slice(0, 10));
}
