import crypto from 'node:crypto';

import QRCode from 'qrcode';

import { checkPassword, hashPassword, MIN_PASSWORD, newToken, tokenHash } from '../lib/adminAuth.js';
import { ACCESS_HEADER, verifyAccessToken } from '../lib/cfAccess.js';
import { clientIp, createLimiter } from '../lib/rateLimit.js';
import {
  newRecoveryCodes, newTotpSecret, otpauthUri, recoveryHash, sealer, verifyTotp,
} from '../lib/totp.js';
import { newChallenge, verifyAssertion, verifyRegistration } from '../lib/webauthn.js';

/**
 * Sign-in and account security for the admin panel (plan items 72–78):
 *   password → (two-factor code | recovery code) → session, or a passkey on its own; with Cloudflare Access set up
 *   (lib/cfAccess.js) also Cloudflare → (code | recovery code | passkey) — never Cloudflare alone. With CF_ACCESS_REQUIRED
 *   Cloudflare is the only way in and every request must carry a valid token for the signed-in person;
 *   every try logged; an address with 20 failures in an hour is blocked for a day; owners can block by hand,
 *   require two-factor for everyone and allow sign-in only from chosen countries (Cloudflare's CF-IPCountry);
 *   each person sees their sessions and devices and signs any of them out; a sign-in from a new browser is
 *   told to the person (activity, toast, push and mail when they gave an address).
 */

export const SESSION_MS = 12 * 3_600_000;
const TICKET_MS = 5 * 60_000;
const AUTO_BLOCK_FAILS = 20;
const AUTO_BLOCK_MS = 24 * 3_600_000;
const DUMMY_HASH = hashPassword('athle-admin-no-such-user');
const DEFAULT_ORIGINS = ['https://athle.lejacob.dev', 'https://api.lejacob.dev', 'https://athleteos.lejacob.dev'];

const countryOf = (req) => {
  const c = req.get?.('cf-ipcountry');
  return typeof c === 'string' && /^[A-Z]{2}$/.test(c) ? c : null;
};

/** "Safari on Mac", "Chrome on iPhone" — enough to recognise a device, nothing more. */
export function deviceLabel(ua = '') {
  const s = String(ua);
  const browser = /Edg\//.test(s) ? 'Edge' : /Firefox\//.test(s) ? 'Firefox' : /CriOS|Chrome\//.test(s) ? 'Chrome' : /Safari\//.test(s) ? 'Safari' : 'A browser';
  const system = /iPhone/.test(s) ? 'iPhone' : /iPad/.test(s) ? 'iPad' : /Android/.test(s) ? 'Android' : /Mac OS X|Macintosh/.test(s) ? 'Mac'
    : /Windows/.test(s) ? 'Windows' : /Linux/.test(s) ? 'Linux' : 'an unknown system';
  return `${browser} on ${system}`;
}

export function createSecurity({ prisma, now, log, publicUser, sessionSecret, notify = async () => {}, origins = DEFAULT_ORIGINS, access = null }) {
  const box = sealer(sessionSecret);
  const tickets = new Map(); // password passed, waiting for the second factor: ticket → { userId, deviceId, exp }
  const challenges = new Map(); // passkey challenges: id → { challenge, userId?, exp }
  const loginByIp = createLimiter({ max: 30, windowMs: 15 * 60_000 });
  const sweep = (m) => { for (const [k, v] of m) if (v.exp < now()) m.delete(k); };

  async function setting(key, fallback) {
    const row = await prisma.adminSetting.findUnique({ where: { key } });
    return row ? row.value : fallback;
  }
  async function setSetting(key, value) {
    const existing = await prisma.adminSetting.findUnique({ where: { key } });
    if (existing) await prisma.adminSetting.update({ where: { key }, data: { value } });
    else await prisma.adminSetting.create({ data: { key, value } });
  }

  async function attempt(req, username, result) {
    await prisma.adminLoginAttempt.create({ data: { username: String(username).slice(0, 64) || '(empty)', ip: clientIp(req), country: countryOf(req), result } });
  }

  /** Blocked address or a country outside the allowed list: the error to answer, else null. */
  async function gate(req) {
    const ip = clientIp(req);
    const block = await prisma.adminBlock.findUnique({ where: { ip } });
    if (block && block.until.getTime() > now()) return 'blocked';
    const allowed = await setting('allowedCountries', []);
    const country = countryOf(req);
    if (Array.isArray(allowed) && allowed.length && country && !allowed.includes(country)) return 'country';
    return null;
  }

  async function failed(req, username, result) {
    await attempt(req, username, result);
    const ip = clientIp(req);
    const recent = await prisma.adminLoginAttempt.count({
      where: { ip, createdAt: { gte: new Date(now() - 3_600_000) }, NOT: { result: 'ok' } },
    });
    if (recent >= AUTO_BLOCK_FAILS) {
      const until = new Date(now() + AUTO_BLOCK_MS);
      const existing = await prisma.adminBlock.findUnique({ where: { ip } });
      if (existing) await prisma.adminBlock.update({ where: { ip }, data: { until, reason: `${recent} failed sign-ins in an hour` } });
      else await prisma.adminBlock.create({ data: { ip, until, reason: `${recent} failed sign-ins in an hour`, createdBy: 'automatic' } });
      if (!existing || existing.until.getTime() < now()) {
        await log(null, `blocked ${ip} for a day after ${recent} failed sign-ins`, 'Security');
        await notify('security', { title: 'An address was blocked', detail: `${recent} failed sign-ins in an hour` });
      }
    }
  }

  async function issueSession(req, user, method, deviceId) {
    const token = newToken();
    const ua = String(req.get('user-agent') ?? '').slice(0, 300);
    await prisma.adminSession.create({
      data: {
        tokenHash: tokenHash(token), userId: user.id, expiresAt: new Date(now() + SESSION_MS), lastSeenAt: new Date(now()),
        ip: clientIp(req), country: countryOf(req), userAgent: ua, method,
      },
    });
    await prisma.adminSession.deleteMany({ where: { expiresAt: { lt: new Date(now()) } } });
    await prisma.adminLoginAttempt.deleteMany({ where: { createdAt: { lt: new Date(now() - 90 * 86_400_000) } } });
    const fresh = await prisma.adminUser.update({ where: { id: user.id }, data: { lastLoginAt: new Date(now()), lastSeenAt: new Date(now()) } });
    await attempt(req, user.username, 'ok');
    // A new browser (the page's own random id): tell the person, unless it is their very first.
    const label = deviceLabel(ua);
    if (typeof deviceId === 'string' && /^[A-Za-z0-9_-]{16,64}$/.test(deviceId)) {
      const deviceHash = crypto.createHash('sha256').update(`${user.id}:${deviceId}`).digest('hex');
      const known = await prisma.adminDevice.findUnique({ where: { userId_deviceHash: { userId: user.id, deviceHash } } });
      if (known) {
        await prisma.adminDevice.update({ where: { userId_deviceHash: { userId: user.id, deviceHash } }, data: { lastSeenAt: new Date(now()), label } });
      } else {
        const before = await prisma.adminDevice.count({ where: { userId: user.id } });
        await prisma.adminDevice.create({ data: { userId: user.id, deviceHash, label } });
        if (before > 0) {
          const where = countryOf(req) ? ` in ${countryOf(req)}` : '';
          await log(user, `signed in from a new device (${label}${where})`);
          await notify('newDevice', {
            title: 'New sign-in', detail: `${user.name} signed in from ${label}${where}. Not you? Sign it out under Security.`,
            onlyUserId: user.id,
            mail: { subject: 'ATHLE Admin: sign-in from a new device', text: `Hi ${user.name},\n\nyour ATHLE admin account was just used from ${label}${where} (${new Date(now()).toUTCString()}).\n\nIf that wasn't you, open the admin panel → Security, sign that session out and change your password.\n\nATHLE` },
          });
        }
      }
    } else {
      await log(user, 'signed in');
    }
    return { token, user: publicUser(fresh), expiresAt: new Date(now() + SESSION_MS) };
  }

  const twoFactorRequired = async () => Boolean(await setting('require2fa', false));
  const cloudflareRequired = Boolean(access?.config?.required);

  // Who Cloudflare says this request is: { email } or { error }. Never trusted without the signature check.
  async function cloudflareIdentity(req) {
    if (!access) return { error: 'not_set_up' };
    const token = req.get(ACCESS_HEADER);
    if (!token) return { error: 'no_access_token' };
    try {
      return await verifyAccessToken(token, { ...access.config, keyStore: access.keyStore, now: () => Math.floor(now() / 1000) });
    } catch (err) {
      return { error: err.code === 'keys_unavailable' ? 'cloudflare_unavailable' : 'wrong_login' };
    }
  }
  const sameEmail = (user, email) => Boolean(user?.email) && String(user.email).trim().toLowerCase() === email;
  const remaining = (u) => (u.recoveryCodes ?? []).length;

  // ---------------- public routes (before the session check) ----------------
  function mountPublic(api) {
    api.post('/login', async (req, res) => {
      sweep(tickets);
      const username = typeof req.body?.username === 'string' ? req.body.username.trim().toLowerCase() : '';
      const password = typeof req.body?.password === 'string' ? req.body.password : '';
      if (loginByIp(clientIp(req))) {
        res.set('Retry-After', '900');
        res.status(429).json({ error: 'too_many' });
        return;
      }
      if (cloudflareRequired) {
        res.status(403).json({ error: 'cloudflare_required' });
        return;
      }
      if (!username || !password || username.length > 64 || password.length > 256) {
        res.status(400).json({ error: 'invalid' });
        return;
      }
      const blocked = await gate(req);
      if (blocked) {
        await attempt(req, username, blocked);
        res.status(blocked === 'blocked' ? 429 : 403).json({ error: blocked });
        return;
      }
      const user = await prisma.adminUser.findUnique({ where: { username } });
      const ok = checkPassword(password, user?.passwordHash ?? DUMMY_HASH);
      if (!user || !ok) {
        await failed(req, username, 'wrong_login');
        res.status(401).json({ error: 'wrong_login' });
        return;
      }
      if (user.disabled) {
        await attempt(req, username, 'disabled');
        res.status(401).json({ error: 'wrong_login' });
        return;
      }
      if (user.totpEnabled) {
        const ticket = newToken();
        tickets.set(ticket, { userId: user.id, deviceId: req.body?.deviceId, exp: now() + TICKET_MS, tries: 0 });
        res.json({ step: 'code', ticket });
        return;
      }
      res.json(await issueSession(req, user, 'password', req.body?.deviceId));
    });

    api.post('/login/code', async (req, res) => {
      sweep(tickets);
      const t = tickets.get(String(req.body?.ticket ?? ''));
      if (!t) {
        res.status(401).json({ error: 'expired' });
        return;
      }
      const user = await prisma.adminUser.findUnique({ where: { id: t.userId } });
      if (!user || user.disabled || !user.totpEnabled) {
        tickets.delete(String(req.body.ticket));
        res.status(401).json({ error: 'expired' });
        return;
      }
      if (cloudflareRequired) {
        const who = await cloudflareIdentity(req);
        if (!t.cloudflare || who.error || who.email !== t.cloudflare || !sameEmail(user, who.email)) {
          tickets.delete(String(req.body.ticket));
          res.status(401).json({ error: 'cloudflare_required' });
          return;
        }
      }
      const code = String(req.body?.code ?? '').trim();
      let okWith = null;
      if (/^\d{6}$/.test(code.replace(/\s/g, ''))) {
        const step = verifyTotp(box.open(user.totpSecret), code, { now: now(), lastStep: user.totpLastStep });
        if (step != null) {
          await prisma.adminUser.update({ where: { id: user.id }, data: { totpLastStep: step } });
          okWith = 'code';
        }
      } else {
        const h = recoveryHash(code);
        if ((user.recoveryCodes ?? []).includes(h)) {
          await prisma.adminUser.update({ where: { id: user.id }, data: { recoveryCodes: user.recoveryCodes.filter((x) => x !== h) } });
          okWith = 'recovery';
        }
      }
      if (!okWith) {
        t.tries += 1;
        if (t.tries >= 5) tickets.delete(String(req.body.ticket));
        await failed(req, user.username, 'wrong_code');
        res.status(401).json({ error: 'wrong_code' });
        return;
      }
      tickets.delete(String(req.body.ticket));
      if (okWith === 'recovery') await log(user, `used a recovery code (${remaining(user) - 1} left)`);
      const first = t.cloudflare ? 'cloudflare' : 'password';
      res.json(await issueSession(req, user, okWith === 'recovery' ? `${first} + recovery code` : `${first} + code`, t.deviceId));
    });

    // Passkey sign-in: options, then the signed assertion.
    // What the sign-in page may offer. Cloudflare only when the server knows its team and application.
    api.get('/login/options', (_req, res) => {
      res.json({ cloudflare: Boolean(access), required: cloudflareRequired });
    });

    // Cloudflare Access (SAML): the person already signed in at Cloudflare; its signed token names them.
    api.post('/login/cloudflare', async (req, res) => {
      if (!access) {
        res.status(404).json({ error: 'not_set_up' });
        return;
      }
      if (loginByIp(clientIp(req))) {
        res.set('Retry-After', '900');
        res.status(429).json({ error: 'too_many' });
        return;
      }
      const blocked = await gate(req);
      if (blocked) {
        await attempt(req, '(cloudflare)', blocked);
        res.status(blocked === 'blocked' ? 429 : 403).json({ error: blocked });
        return;
      }
      const who = await cloudflareIdentity(req);
      if (who.error === 'no_access_token') {
        // Reached around Cloudflare (or a path it doesn't cover): nothing to check, not a failure.
        res.status(401).json({ error: 'no_access_token' });
        return;
      }
      if (who.error === 'cloudflare_unavailable') {
        res.status(503).json({ error: 'cloudflare_unavailable' });
        return;
      }
      if (who.error) {
        await failed(req, '(cloudflare)', 'wrong_login');
        res.status(401).json({ error: 'wrong_login' });
        return;
      }
      const users = await prisma.adminUser.findMany({ where: { email: { not: null } } });
      const matches = users.filter((u) => sameEmail(u, who.email));
      const user = matches.length === 1 ? matches[0] : null;
      if (!user || user.disabled) {
        await failed(req, '(cloudflare)', user ? 'disabled' : 'no_account');
        res.status(401).json({ error: 'no_account' });
        return;
      }
      // Cloudflare names the person; the panel still asks its own second factor every time (owner, 2026-12-16).
      if (!user.totpEnabled) {
        await attempt(req, user.username, 'no_two_factor');
        res.status(403).json({ error: 'two_factor_needed' });
        return;
      }
      const ticket = newToken();
      tickets.set(ticket, { userId: user.id, deviceId: req.body?.deviceId, exp: now() + TICKET_MS, tries: 0, cloudflare: who.email });
      res.json({ step: 'code', ticket, name: user.name });
    });

    api.post('/login/passkey/options', async (req, res) => {
      sweep(challenges);
      const blocked = await gate(req);
      if (blocked) {
        res.status(blocked === 'blocked' ? 429 : 403).json({ error: blocked });
        return;
      }
      const rpId = rpIdOf(req);
      if (!rpId) {
        res.status(400).json({ error: 'origin' });
        return;
      }
      const id = newToken();
      const challenge = newChallenge();
      challenges.set(id, { challenge, exp: now() + TICKET_MS });
      res.json({ id, publicKey: { challenge, rpId, timeout: 60_000, userVerification: 'preferred' } });
    });

    api.post('/login/passkey', async (req, res) => {
      sweep(challenges);
      const c = challenges.get(String(req.body?.id ?? ''));
      challenges.delete(String(req.body?.id ?? ''));
      const cred = req.body?.credential;
      if (!c || !cred?.id || !cred.response) {
        res.status(401).json({ error: 'expired' });
        return;
      }
      const key = await prisma.adminPasskey.findUnique({ where: { id: String(cred.id) }, include: { user: true } });
      if (!key || key.user.disabled) {
        await failed(req, '(passkey)', 'wrong_login');
        res.status(401).json({ error: 'wrong_login' });
        return;
      }
      let viaCloudflare = false;
      if (cloudflareRequired) {
        const who = await cloudflareIdentity(req);
        if (who.error || !sameEmail(key.user, who.email)) {
          await failed(req, key.user.username, 'cloudflare_required');
          res.status(401).json({ error: 'cloudflare_required' });
          return;
        }
        viaCloudflare = true;
      }
      try {
        const out = verifyAssertion({
          response: cred.response, challenge: c.challenge, origins, rpId: key.rpId, jwk: key.publicKey, alg: key.alg, signCount: key.signCount,
        });
        await prisma.adminPasskey.update({ where: { id: key.id }, data: { signCount: out.signCount, lastUsedAt: new Date(now()) } });
      } catch {
        await failed(req, key.user.username, 'wrong_login');
        res.status(401).json({ error: 'wrong_login' });
        return;
      }
      res.json(await issueSession(req, key.user, viaCloudflare ? 'cloudflare + passkey' : 'passkey', req.body?.deviceId));
    });
  }

  function rpIdOf(req) {
    const origin = req.get('origin');
    if (!origin || !origins.includes(origin)) return null;
    return new URL(origin).hostname;
  }

  // ---------------- the session check ----------------
  async function sessionMiddleware(req, res, next) {
    const header = req.get('authorization') ?? '';
    const token = header.startsWith('Bearer ') ? header.slice(7).trim() : '';
    if (!token || token.length > 100) {
      res.status(401).json({ error: 'signed_out' });
      return;
    }
    const session = await prisma.adminSession.findUnique({ where: { tokenHash: tokenHash(token) }, include: { user: true } });
    if (!session || session.expiresAt.getTime() <= now() || session.user.disabled) {
      res.status(401).json({ error: 'signed_out' });
      return;
    }
    // Cloudflare required: every request comes through Cloudflare as this same person, or it gets nothing.
    if (cloudflareRequired) {
      const who = await cloudflareIdentity(req);
      if (who.error || !sameEmail(session.user, who.email)) {
        res.status(401).json({ error: who.error === 'cloudflare_unavailable' ? 'cloudflare_unavailable' : 'cloudflare_required' });
        return;
      }
    }
    // Seen: at most once a minute, so "who is online" works without a write per request.
    if (!session.lastSeenAt || now() - session.lastSeenAt.getTime() > 60_000) {
      await prisma.adminSession.update({ where: { tokenHash: session.tokenHash }, data: { lastSeenAt: new Date(now()) } });
      await prisma.adminUser.update({ where: { id: session.userId }, data: { lastSeenAt: new Date(now()) } });
    }
    req.admin = session.user;
    req.adminSession = session;
    next();
  }

  // ---------------- your own account (any signed-in person, even before the gates) ----------------
  function mountSelf(api) {
    api.get('/me', async (req, res) => {
      const method = req.adminSession.method;
      res.json({
        user: publicUser(req.admin), method,
        needsTwoFactor: !req.admin.totpEnabled && !String(method).includes('passkey') && await twoFactorRequired(),
        needsPassword: Boolean(req.admin.mustChange) && !String(method).startsWith('cloudflare'),
      });
    });

    api.post('/logout', async (req, res) => {
      await prisma.adminSession.deleteMany({ where: { tokenHash: req.adminSession.tokenHash } });
      res.json({ ok: true });
    });

    api.post('/password', async (req, res) => {
      const current = typeof req.body?.current === 'string' ? req.body.current : '';
      const next = typeof req.body?.next === 'string' ? req.body.next : '';
      if (!checkPassword(current, req.admin.passwordHash)) {
        res.status(400).json({ error: 'wrong_password' });
        return;
      }
      if (next.length < MIN_PASSWORD || next.length > 256 || next === current) {
        res.status(400).json({ error: 'weak_password' });
        return;
      }
      const user = await prisma.adminUser.update({ where: { id: req.admin.id }, data: { passwordHash: hashPassword(next), mustChange: false } });
      await prisma.adminSession.deleteMany({ where: { userId: req.admin.id, NOT: { tokenHash: req.adminSession.tokenHash } } });
      await log(req.admin, 'changed their password');
      res.json({ user: publicUser(user) });
    });

    api.get('/me/security', async (req, res) => {
      const [sessions, devices, passkeys] = await Promise.all([
        prisma.adminSession.findMany({ where: { userId: req.admin.id, expiresAt: { gt: new Date(now()) } } }),
        prisma.adminDevice.findMany({ where: { userId: req.admin.id } }),
        prisma.adminPasskey.findMany({ where: { userId: req.admin.id } }),
      ]);
      res.json({
        email: req.admin.email ?? null,
        twoFactor: { enabled: req.admin.totpEnabled, recoveryLeft: remaining(req.admin), required: await twoFactorRequired() },
        sessions: sessions.sort((a, b) => (b.lastSeenAt ?? b.createdAt) - (a.lastSeenAt ?? a.createdAt)).map((s) => ({
          id: s.id, current: s.tokenHash === req.adminSession.tokenHash, device: deviceLabel(s.userAgent ?? ''), country: s.country,
          ip: s.ip, method: s.method, createdAt: s.createdAt, lastSeenAt: s.lastSeenAt, expiresAt: s.expiresAt,
        })),
        devices: devices.sort((a, b) => b.lastSeenAt - a.lastSeenAt).map((d) => ({ label: d.label, firstSeenAt: d.firstSeenAt, lastSeenAt: d.lastSeenAt })),
        passkeys: passkeys.map((p) => ({ id: p.id, label: p.label, createdAt: p.createdAt, lastUsedAt: p.lastUsedAt })),
      });
    });

    api.post('/me/email', async (req, res) => {
      const email = typeof req.body?.email === 'string' ? req.body.email.trim() : '';
      if (email && (!/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email) || email.length > 200)) {
        res.status(400).json({ error: 'invalid' });
        return;
      }
      await prisma.adminUser.update({ where: { id: req.admin.id }, data: { email: email || null } });
      await log(req.admin, email ? 'set their alert email' : 'removed their alert email');
      res.json({ ok: true });
    });

    api.delete('/me/sessions/:id', async (req, res) => {
      const n = await prisma.adminSession.deleteMany({ where: { id: String(req.params.id), userId: req.admin.id } });
      if (n.count) await log(req.admin, 'signed out one of their sessions');
      res.json({ ok: true });
    });

    api.post('/me/sessions/others', async (req, res) => {
      const n = await prisma.adminSession.deleteMany({ where: { userId: req.admin.id, NOT: { tokenHash: req.adminSession.tokenHash } } });
      await log(req.admin, `signed out everywhere else (${n.count})`);
      res.json({ ok: true, count: n.count });
    });

    // Two-factor: setup shows a secret and a QR code; it is on only after one right code.
    api.post('/me/totp/setup', async (req, res) => {
      if (req.admin.totpEnabled) {
        res.status(400).json({ error: 'already_on' });
        return;
      }
      const secret = newTotpSecret();
      await prisma.adminUser.update({ where: { id: req.admin.id }, data: { totpSecret: box.seal(secret), totpLastStep: null } });
      const uri = otpauthUri({ secret, account: req.admin.username });
      const qr = await QRCode.toString(uri, { type: 'svg', margin: 1, color: { dark: '#1a1820', light: '#ffffff' } });
      res.json({ secret, uri, qr });
    });

    api.post('/me/totp/enable', async (req, res) => {
      if (req.admin.totpEnabled || !req.admin.totpSecret) {
        res.status(400).json({ error: 'no_setup' });
        return;
      }
      const step = verifyTotp(box.open(req.admin.totpSecret), req.body?.code, { now: now() });
      if (step == null) {
        res.status(400).json({ error: 'wrong_code' });
        return;
      }
      const codes = newRecoveryCodes();
      await prisma.adminUser.update({ where: { id: req.admin.id }, data: { totpEnabled: true, totpLastStep: step, recoveryCodes: codes.map(recoveryHash) } });
      await log(req.admin, 'turned on two-factor sign-in');
      res.json({ ok: true, recoveryCodes: codes });
    });

    api.post('/me/totp/disable', async (req, res) => {
      if (await twoFactorRequired()) {
        res.status(400).json({ error: 'required' });
        return;
      }
      if (!checkPassword(String(req.body?.password ?? ''), req.admin.passwordHash)) {
        res.status(400).json({ error: 'wrong_password' });
        return;
      }
      await prisma.adminUser.update({ where: { id: req.admin.id }, data: { totpEnabled: false, totpSecret: null, totpLastStep: null, recoveryCodes: [] } });
      await log(req.admin, 'turned off two-factor sign-in');
      res.json({ ok: true });
    });

    api.post('/me/recovery', async (req, res) => {
      if (!req.admin.totpEnabled) {
        res.status(400).json({ error: 'no_two_factor' });
        return;
      }
      const step = verifyTotp(box.open(req.admin.totpSecret), req.body?.code, { now: now(), lastStep: req.admin.totpLastStep });
      if (step == null) {
        res.status(400).json({ error: 'wrong_code' });
        return;
      }
      const codes = newRecoveryCodes();
      await prisma.adminUser.update({ where: { id: req.admin.id }, data: { totpLastStep: step, recoveryCodes: codes.map(recoveryHash) } });
      await log(req.admin, 'made new recovery codes');
      res.json({ recoveryCodes: codes });
    });

    // Passkeys of your own.
    api.post('/me/passkeys/options', async (req, res) => {
      sweep(challenges);
      const rpId = rpIdOf(req);
      if (!rpId) {
        res.status(400).json({ error: 'origin' });
        return;
      }
      const existing = await prisma.adminPasskey.findMany({ where: { userId: req.admin.id } });
      const id = newToken();
      const challenge = newChallenge();
      challenges.set(id, { challenge, userId: req.admin.id, rpId, exp: now() + TICKET_MS });
      res.json({
        id,
        publicKey: {
          challenge,
          rp: { name: 'ATHLE Admin', id: rpId },
          user: { id: Buffer.from(req.admin.id).toString('base64url'), name: req.admin.username, displayName: req.admin.name },
          pubKeyCredParams: [{ type: 'public-key', alg: -7 }, { type: 'public-key', alg: -8 }, { type: 'public-key', alg: -257 }],
          authenticatorSelection: { residentKey: 'required', userVerification: 'preferred' },
          attestation: 'none',
          timeout: 120_000,
          excludeCredentials: existing.filter((p) => p.rpId === rpId).map((p) => ({ type: 'public-key', id: p.id })),
        },
      });
    });

    api.post('/me/passkeys', async (req, res) => {
      const c = challenges.get(String(req.body?.id ?? ''));
      challenges.delete(String(req.body?.id ?? ''));
      if (!c || c.userId !== req.admin.id || !req.body?.credential?.response) {
        res.status(400).json({ error: 'expired' });
        return;
      }
      let reg;
      try {
        reg = verifyRegistration({ response: req.body.credential.response, challenge: c.challenge, origins, rpId: c.rpId });
      } catch {
        res.status(400).json({ error: 'invalid' });
        return;
      }
      const label = (typeof req.body?.label === 'string' && req.body.label.trim().slice(0, 40)) || deviceLabel(req.get('user-agent'));
      await prisma.adminPasskey.create({ data: { id: reg.credentialId, userId: req.admin.id, label, publicKey: reg.jwk, alg: reg.alg, rpId: c.rpId, signCount: reg.signCount } });
      await log(req.admin, `added a passkey (${label})`);
      res.json({ ok: true });
    });

    api.delete('/me/passkeys/:id', async (req, res) => {
      const n = await prisma.adminPasskey.deleteMany({ where: { id: String(req.params.id), userId: req.admin.id } });
      if (n.count) await log(req.admin, 'removed a passkey');
      res.json({ ok: true });
    });
  }

  // ---------------- gates: a one-time password, then two-factor when it is required ----------------
  function mountGates(api) {
    api.use(async (req, res, next) => {
      // A Cloudflare sign-in never used the panel's password, so a pending one-time password doesn't hold it.
      if (req.admin.mustChange && !String(req.adminSession.method).startsWith('cloudflare')) {
        res.status(403).json({ error: 'must_change' });
        return;
      }
      // A passkey counts as two factors; otherwise a required second factor must be set up first.
      if (!req.admin.totpEnabled && !String(req.adminSession.method).includes('passkey') && await twoFactorRequired()) {
        res.status(403).json({ error: 'must_two_factor' });
        return;
      }
      next();
    });
  }

  // ---------------- owners: the security page ----------------
  function mountOwner(api, only) {
    api.get('/security', only(['owner']), async (req, res) => {
      const [attempts, blocks, users] = await Promise.all([
        prisma.adminLoginAttempt.findMany({ orderBy: { createdAt: 'desc' }, take: 150 }),
        prisma.adminBlock.findMany({ where: { until: { gt: new Date(now()) } } }),
        prisma.adminUser.findMany({ select: { name: true, totpEnabled: true, disabled: true, passkeys: { select: { id: true } } } }),
      ]);
      const day = new Date(now() - 86_400_000);
      res.json({
        settings: { require2fa: await twoFactorRequired(), allowedCountries: await setting('allowedCountries', []) },
        yourCountry: countryOf(req),
        failedToday: attempts.filter((a) => a.result !== 'ok' && a.createdAt >= day).length,
        attempts: attempts.map((a) => ({ username: a.username, ip: a.ip, country: a.country, result: a.result, at: a.createdAt })),
        blocks: blocks.map((b) => ({ ip: b.ip, until: b.until, reason: b.reason, by: b.createdBy })),
        people: users.filter((u) => !u.disabled).map((u) => ({ name: u.name, twoFactor: u.totpEnabled, passkeys: (u.passkeys ?? []).length })),
      });
    });

    api.post('/security/settings', only(['owner']), async (req, res) => {
      const changes = [];
      if (typeof req.body?.require2fa === 'boolean') {
        if (req.body.require2fa && !req.admin.totpEnabled && !String(req.adminSession.method).includes('passkey')) {
          res.status(400).json({ error: 'turn_on_yours_first' });
          return;
        }
        await setSetting('require2fa', req.body.require2fa);
        changes.push(req.body.require2fa ? 'two-factor required for everyone' : 'two-factor optional');
      }
      if (Array.isArray(req.body?.allowedCountries)) {
        const list = [...new Set(req.body.allowedCountries.map((c) => String(c).trim().toUpperCase()).filter((c) => /^[A-Z]{2}$/.test(c)))].sort();
        const mine = countryOf(req);
        if (list.length && mine && !list.includes(mine)) {
          res.status(400).json({ error: 'would_lock_you_out', country: mine });
          return;
        }
        await setSetting('allowedCountries', list);
        changes.push(list.length ? `sign-in only from ${list.join(', ')}` : 'sign-in from any country');
      }
      if (changes.length) await log(req.admin, changes.join('; '));
      res.json({ ok: true });
    });

    api.post('/security/blocks', only(['owner']), async (req, res) => {
      const ip = String(req.body?.ip ?? '').trim();
      const hours = Math.min(24 * 365, Math.max(1, Number(req.body?.hours) || 24));
      if (!/^[0-9a-fA-F:.]{3,45}$/.test(ip) || ip === clientIp(req)) {
        res.status(400).json({ error: ip === clientIp(req) ? 'own_address' : 'invalid' });
        return;
      }
      const until = new Date(now() + hours * 3_600_000);
      const reason = String(req.body?.reason ?? 'blocked by hand').slice(0, 120);
      const existing = await prisma.adminBlock.findUnique({ where: { ip } });
      if (existing) await prisma.adminBlock.update({ where: { ip }, data: { until, reason, createdBy: req.admin.name } });
      else await prisma.adminBlock.create({ data: { ip, until, reason, createdBy: req.admin.name } });
      await log(req.admin, `blocked ${ip} for ${hours} h`);
      res.json({ ok: true });
    });

    api.delete('/security/blocks/:ip', only(['owner']), async (req, res) => {
      await prisma.adminBlock.deleteMany({ where: { ip: String(req.params.ip) } });
      await log(req.admin, `unblocked ${req.params.ip}`);
      res.json({ ok: true });
    });
  }

  return { mountPublic, sessionMiddleware, mountSelf, mountGates, mountOwner, setting, setSetting };
}
