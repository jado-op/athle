import crypto from 'node:crypto';

// Admin panel passwords and session tokens. Passwords: scrypt with a random salt.
// Tokens: 32 random bytes handed to the browser once; only their sha256 is stored.

const SCRYPT = { N: 16384, r: 8, p: 1 };

export function hashPassword(password) {
  const salt = crypto.randomBytes(16);
  const hash = crypto.scryptSync(String(password), salt, 64, SCRYPT);
  return `scrypt$${salt.toString('hex')}$${hash.toString('hex')}`;
}

export function checkPassword(password, stored) {
  const [kind, saltHex, hashHex] = String(stored ?? '').split('$');
  if (kind !== 'scrypt' || !saltHex || !hashHex) return false;
  const hash = crypto.scryptSync(String(password), Buffer.from(saltHex, 'hex'), 64, SCRYPT);
  const want = Buffer.from(hashHex, 'hex');
  return want.length === hash.length && crypto.timingSafeEqual(hash, want);
}

/** A password handed out once (new person, reset): 15 readable characters. */
export function oneTimePassword() {
  return crypto.randomBytes(12).toString('base64url').replace(/[-_]/g, 'x').slice(0, 15);
}

export function newToken() {
  return crypto.randomBytes(32).toString('base64url');
}

export function tokenHash(token) {
  return crypto.createHash('sha256').update(String(token)).digest('hex');
}

export const ROLES = ['owner', 'admin', 'viewer'];
export const MIN_PASSWORD = 12;
