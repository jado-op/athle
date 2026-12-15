import { createAppleKeyStore, verifyAppleIdentityToken } from './appleIdentity.js';

/**
 * Sign in with Google (owner, 2026-12-15): the app signs in with the `openid` scope only
 * (no email, no name, no profile), takes Google's ID token from the token endpoint and
 * sends it here. The same checks as Sign in with Apple run on it — RS256 pinned, a key
 * Google publishes, issuer, audience (our iOS client), expiry and the nonce — and only
 * `sub` comes back. The account key is `google:<sub>`, so it can never meet an Apple sub.
 */
export const GOOGLE_ISSUERS = ['https://accounts.google.com', 'accounts.google.com'];
export const GOOGLE_KEYS_URL = 'https://www.googleapis.com/oauth2/v3/certs';
/** The iOS OAuth client from the app's project.yml (public, not a secret). */
export const GOOGLE_IOS_CLIENT_ID = '546188124620-h00g1u55qnrr1run7rbls6gamkeopvbs.apps.googleusercontent.com';

export function createGoogleKeyStore(options = {}) {
  return createAppleKeyStore({ ...options, url: GOOGLE_KEYS_URL });
}

export async function verifyGoogleIdToken(idToken, { audience = [GOOGLE_IOS_CLIENT_ID], rawNonce, keyStore, now } = {}) {
  return verifyAppleIdentityToken(idToken, {
    audience, rawNonce, keyStore, issuers: GOOGLE_ISSUERS, ...(now ? { now } : {}),
  });
}

/** The account key the athlete row keeps (in `appleUserId`, the one unique sign-in column). */
export const googleAccountKey = (sub) => `google:${sub}`;
