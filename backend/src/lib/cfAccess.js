import crypto from 'node:crypto';

import { createAppleKeyStore } from './appleIdentity.js';

/**
 * Admin sign-in through Cloudflare Access (owner, 2026-12-16: the same SAML sign-in as the team's
 * Claude organisation). Cloudflare puts its own login in front of the admin paths and, once a person
 * is through, adds a signed JWT to every request (`Cf-Access-Jwt-Assertion`). We trust nothing about the
 * request itself: only a token that verifies here — RS256 pinned, a key the team publishes, our team as
 * issuer, our application's audience tag, not expired — gives back an email, and only an email that
 * belongs to an admin account signs in. A request that reaches the server around Cloudflare carries no
 * valid token and gets the usual password sign-in.
 *
 * Config (server .env only, never in the repo): CF_ACCESS_TEAM_DOMAIN (e.g. <team>.cloudflareaccess.com)
 * and CF_ACCESS_AUD (the application's audience tag; several separated by commas). Without both it is off.
 * CF_ACCESS_REQUIRED=1 (owner, 2026-12-16) makes it the only way in: every sign-in and every request needs a valid
 * token for the signed-in person, and a second factor (code or passkey) is still asked each time. Removing it is
 * the break-glass back to password sign-in.
 */
export const ACCESS_HEADER = 'cf-access-jwt-assertion';
const CLOCK_SKEW_S = 60;

export class AccessError extends Error {
  constructor(code, message) {
    super(message);
    this.code = code;
  }
}

export function cfAccessConfig(env = process.env) {
  const team = String(env.CF_ACCESS_TEAM_DOMAIN ?? '').trim().replace(/^https?:\/\//, '').replace(/\/+$/, '').toLowerCase();
  const audience = String(env.CF_ACCESS_AUD ?? '').split(',').map((s) => s.trim()).filter(Boolean);
  if (!/^[a-z0-9-]+\.cloudflareaccess\.com$/.test(team) || audience.length === 0) return null;
  const required = /^(1|true|yes)$/i.test(String(env.CF_ACCESS_REQUIRED ?? '').trim());
  return { issuer: `https://${team}`, certsUrl: `https://${team}/cdn-cgi/access/certs`, audience, required };
}

export function createAccessKeyStore(config, options = {}) {
  return createAppleKeyStore({ ...options, url: config.certsUrl });
}

const b64 = (s) => Buffer.from(s.replace(/-/g, '+').replace(/_/g, '/'), 'base64');
const segment = (s, what) => {
  try {
    const value = JSON.parse(b64(s).toString('utf8'));
    if (value && typeof value === 'object') return value;
  } catch { /* fall through */ }
  throw new AccessError('malformed', `token ${what} is not JSON`);
};

/** → { email } (lowercase) or throws AccessError. Nothing else from the token leaves this function. */
export async function verifyAccessToken(token, { issuer, audience, keyStore, now = () => Math.floor(Date.now() / 1000) }) {
  if (typeof token !== 'string' || token.length === 0 || token.length > 8192) throw new AccessError('missing', 'no access token');
  const parts = token.split('.');
  if (parts.length !== 3 || !parts[2]) throw new AccessError('malformed', 'not a signed JWT');
  const header = segment(parts[0], 'header');
  if (header.alg !== 'RS256') throw new AccessError('bad_algorithm', 'token is not RS256');
  if (typeof header.kid !== 'string' || !header.kid) throw new AccessError('malformed', 'token has no kid');

  let key;
  try {
    key = crypto.createPublicKey({ key: await keyStore.get(header.kid), format: 'jwk' });
  } catch (err) {
    throw new AccessError(err?.code === 'keys_unavailable' ? 'keys_unavailable' : 'unknown_key', 'signing key not published by the team');
  }
  const ok = crypto.verify('sha256', Buffer.from(`${parts[0]}.${parts[1]}`), { key, padding: crypto.constants.RSA_PKCS1_PADDING }, b64(parts[2]));
  if (!ok) throw new AccessError('bad_signature', 'signature does not verify');

  const claims = segment(parts[1], 'payload');
  if (claims.iss !== issuer) throw new AccessError('bad_issuer', 'token is from another team');
  const auds = Array.isArray(claims.aud) ? claims.aud : [claims.aud];
  if (!auds.some((a) => audience.includes(a))) throw new AccessError('bad_audience', 'token is for another application');
  if (typeof claims.exp !== 'number' || claims.exp + CLOCK_SKEW_S <= now()) throw new AccessError('expired', 'token has expired');
  if (typeof claims.nbf === 'number' && claims.nbf - CLOCK_SKEW_S > now()) throw new AccessError('not_yet_valid', 'token is not valid yet');
  // A service token (machine) carries no email: never an admin.
  const email = typeof claims.email === 'string' ? claims.email.trim().toLowerCase() : '';
  if (!/^[^@\s]+@[^@\s]+$/.test(email)) throw new AccessError('no_email', 'token carries no person');
  return { email };
}
