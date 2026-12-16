import crypto from 'node:crypto';

/**
 * Web Push without a library: VAPID (RFC 8292) and aes128gcm payload encryption (RFC 8291).
 * Used only for the admin panel's alerts to the people running ATHLE — never to athletes.
 */

const b64u = (buf) => Buffer.from(buf).toString('base64url');
const hmac = (key, data) => crypto.createHmac('sha256', key).update(data).digest();

/** A new VAPID key pair: the public key as the browser wants it (raw P-256 point), the private as JWK. */
export function newVapidKeys() {
  const ecdh = crypto.createECDH('prime256v1');
  ecdh.generateKeys();
  const pub = ecdh.getPublicKey();
  return {
    publicKey: b64u(pub),
    privateJwk: { kty: 'EC', crv: 'P-256', x: b64u(pub.subarray(1, 33)), y: b64u(pub.subarray(33, 65)), d: b64u(ecdh.getPrivateKey()) },
  };
}

/** The Authorization header value for one push service (the endpoint's origin), valid 12 hours. */
export function vapidHeader({ endpoint, vapid, subject = 'https://athle.lejacob.dev', now = Date.now() }) {
  const header = b64u(JSON.stringify({ typ: 'JWT', alg: 'ES256' }));
  const claims = b64u(JSON.stringify({ aud: new URL(endpoint).origin, exp: Math.floor(now / 1000) + 12 * 3600, sub: subject }));
  const key = crypto.createPrivateKey({ key: vapid.privateJwk, format: 'jwk' });
  const sig = crypto.sign('sha256', Buffer.from(`${header}.${claims}`), { key, dsaEncoding: 'ieee-p1363' });
  return `vapid t=${header}.${claims}.${b64u(sig)}, k=${vapid.publicKey}`;
}

/** Encrypts one message for one subscription (keys.p256dh, keys.auth), as a single aes128gcm record. */
export function encryptPayload(payload, { p256dh, auth }, { salt = crypto.randomBytes(16), ecdh = null } = {}) {
  const uaPublic = Buffer.from(p256dh, 'base64url');
  const authSecret = Buffer.from(auth, 'base64url');
  if (uaPublic.length !== 65 || authSecret.length < 16) throw new Error('bad_subscription');
  const as = ecdh ?? crypto.createECDH('prime256v1');
  if (!ecdh) as.generateKeys();
  const asPublic = as.getPublicKey();
  const shared = as.computeSecret(uaPublic);

  const prkKey = hmac(authSecret, shared);
  const ikm = hmac(prkKey, Buffer.concat([Buffer.from('WebPush: info\0'), uaPublic, asPublic, Buffer.from([1])]));
  const prk = hmac(salt, ikm);
  const cek = hmac(prk, Buffer.from('Content-Encoding: aes128gcm\0\x01', 'binary')).subarray(0, 16);
  const nonce = hmac(prk, Buffer.from('Content-Encoding: nonce\0\x01', 'binary')).subarray(0, 12);

  const cipher = crypto.createCipheriv('aes-128-gcm', cek, nonce);
  const body = Buffer.concat([cipher.update(Buffer.concat([Buffer.from(payload), Buffer.from([2])])), cipher.final(), cipher.getAuthTag()]);
  const rs = Buffer.alloc(4);
  rs.writeUInt32BE(4096);
  return Buffer.concat([salt, rs, Buffer.from([asPublic.length]), asPublic, body]);
}

/**
 * Sends one push. Resolves to { ok, gone }: gone = the browser dropped the subscription (404/410), so forget it.
 * `fetchImpl` is for tests.
 */
export async function sendPush(sub, message, { vapid, ttl = 86_400, urgency = 'high', fetchImpl = fetch, now } = {}) {
  const body = encryptPayload(JSON.stringify(message), sub.keys);
  const res = await fetchImpl(sub.endpoint, {
    method: 'POST',
    headers: {
      Authorization: vapidHeader({ endpoint: sub.endpoint, vapid, now }),
      'Content-Encoding': 'aes128gcm',
      'Content-Type': 'application/octet-stream',
      TTL: String(ttl),
      Urgency: urgency,
    },
    body,
  });
  return { ok: res.status >= 200 && res.status < 300, gone: res.status === 404 || res.status === 410, status: res.status };
}

/** The push side of the admin's alerts: keys in AdminSetting, one row per browser in AdminPushSub. */
export function createPush({ prisma, now = () => Date.now(), fetchImpl = fetch }) {
  let cached = null;
  async function vapid() {
    if (cached) return cached;
    const row = await prisma.adminSetting.findUnique({ where: { key: 'vapid' } });
    if (row?.value?.publicKey) {
      cached = row.value;
      return cached;
    }
    const keys = newVapidKeys();
    await prisma.adminSetting.create({ data: { key: 'vapid', value: keys } });
    cached = keys;
    return keys;
  }
  return {
    publicKey: async () => (await vapid()).publicKey,
    async send(userId, message) {
      const subs = await prisma.adminPushSub.findMany({ where: { userId } });
      const keys = await vapid();
      for (const s of subs) {
        try {
          const r = await sendPush({ endpoint: s.endpoint, keys: { p256dh: s.p256dh, auth: s.auth } }, message, { vapid: keys, fetchImpl, now: now() });
          if (r.gone) await prisma.adminPushSub.deleteMany({ where: { endpoint: s.endpoint } });
          else if (r.ok) await prisma.adminPushSub.update({ where: { endpoint: s.endpoint }, data: { lastSentAt: new Date(now()) } });
        } catch {
          // One browser that fails never stops the others.
        }
      }
    },
  };
}
