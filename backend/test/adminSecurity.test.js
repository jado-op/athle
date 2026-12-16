import assert from 'node:assert/strict';
import crypto from 'node:crypto';
import test from 'node:test';

import { base32Decode, base32Encode, hotp, sealer, totpStep, verifyTotp } from '../src/lib/totp.js';
import { cborDecode, verifyAssertion, verifyRegistration } from '../src/lib/webauthn.js';
import { deviceLabel } from '../src/routes/adminSecurity.js';
import { addUser, fakePrisma, serve } from './helpers/adminFake.js';

const login = (call, username, extra = {}, headers = {}) =>
  call('/admin/api/login', { method: 'POST', body: { username, password: 'correct horse battery', ...extra }, headers });

test('TOTP matches RFC 6238 and a code works once', () => {
  // RFC 6238 test secret "12345678901234567890", SHA-1, at 59 s → 94287082 (8 digits) → 287082 (6 digits).
  const secret = base32Encode(Buffer.from('12345678901234567890'));
  assert.equal(hotp(secret, 1), '287082');
  assert.equal(base32Decode(secret).toString(), '12345678901234567890');
  const at = 59_000;
  const step = verifyTotp(secret, '287082', { now: at });
  assert.equal(step, 1);
  assert.equal(verifyTotp(secret, '287082', { now: at, lastStep: step }), null);
  assert.equal(verifyTotp(secret, '000000', { now: at }), null);
});

test('the sealed box opens only with the same secret', () => {
  const a = sealer('one');
  const boxed = a.seal('JBSWY3DPEHPK3PXP');
  assert.equal(a.open(boxed), 'JBSWY3DPEHPK3PXP');
  assert.throws(() => sealer('two').open(boxed));
});

test('two-factor: setup, a code at sign-in, a recovery code once', async () => {
  const prisma = fakePrisma();
  await addUser(prisma, { username: 'jacob' });
  let clock = Date.parse('2026-12-16T12:00:00Z');
  const { call, close } = await serve(prisma, null, { now: () => clock });
  try {
    const token = (await login(call, 'jacob')).body.token;
    const setup = await call('/admin/api/me/totp/setup', { method: 'POST', token });
    assert.match(setup.body.uri, /^otpauth:\/\/totp\//);
    assert.match(setup.body.qr, /^<svg/);
    assert.equal((await call('/admin/api/me/totp/enable', { method: 'POST', token, body: { code: '000000' } })).body.error, 'wrong_code');
    const on = await call('/admin/api/me/totp/enable', { method: 'POST', token, body: { code: hotp(setup.body.secret, totpStep(clock)) } });
    assert.equal(on.body.recoveryCodes.length, 10);
    // The secret is never stored in the clear.
    assert.ok(!JSON.stringify(prisma.db.users).includes(setup.body.secret));

    clock += 60_000;
    const first = await login(call, 'jacob');
    assert.equal(first.body.step, 'code');
    assert.equal(first.body.token, undefined);
    assert.equal((await call('/admin/api/login/code', { method: 'POST', body: { ticket: first.body.ticket, code: '123456' } })).status, 401);
    const ok = await call('/admin/api/login/code', { method: 'POST', body: { ticket: first.body.ticket, code: hotp(setup.body.secret, totpStep(clock)) } });
    assert.ok(ok.body.token);

    const again = await login(call, 'jacob');
    const viaRecovery = await call('/admin/api/login/code', { method: 'POST', body: { ticket: again.body.ticket, code: on.body.recoveryCodes[0] } });
    assert.ok(viaRecovery.body.token);
    const third = await login(call, 'jacob');
    assert.equal((await call('/admin/api/login/code', { method: 'POST', body: { ticket: third.body.ticket, code: on.body.recoveryCodes[0] } })).status, 401);
  } finally { await close(); }
});

test('required two-factor holds everyone without it at the gate', async () => {
  const prisma = fakePrisma();
  await addUser(prisma, { username: 'jacob' });
  await addUser(prisma, { username: 'dominik', role: 'admin' });
  prisma.db.settings.push({ key: 'require2fa', value: true });
  const { call, close } = await serve(prisma);
  try {
    const t = (await login(call, 'dominik')).body.token;
    assert.equal((await call('/admin/api/me', { token: t })).body.needsTwoFactor, true);
    assert.equal((await call('/admin/api/inbox', { token: t })).body.error, 'must_two_factor');
    assert.equal((await call('/admin/api/me/security', { token: t })).status, 200);
  } finally { await close(); }
});

test('failed sign-ins are logged and 20 in an hour block the address for a day', async () => {
  const prisma = fakePrisma();
  await addUser(prisma, { username: 'jacob' });
  const { call, close } = await serve(prisma);
  try {
    const from = { 'cf-connecting-ip': '203.0.113.7', 'cf-ipcountry': 'US' };
    for (let i = 0; i < 20; i += 1) {
      await call('/admin/api/login', { method: 'POST', body: { username: 'jacob', password: `wrong-${i}` }, headers: from });
    }
    assert.equal(prisma.db.attempts.filter((a) => a.result === 'wrong_login').length, 20);
    assert.equal(prisma.db.blocks[0].ip, '203.0.113.7');
    const blocked = await login(call, 'jacob', {}, from);
    assert.equal(blocked.body.error, 'blocked');
    // Another address still signs in.
    assert.ok((await login(call, 'jacob', {}, { 'cf-connecting-ip': '198.51.100.1' })).body.token);
  } finally { await close(); }
});

test('allowed countries: others are turned away, and an owner cannot lock themselves out', async () => {
  const prisma = fakePrisma();
  await addUser(prisma, { username: 'jacob' });
  const { call, close } = await serve(prisma);
  try {
    const de = { 'cf-ipcountry': 'DE', 'cf-connecting-ip': '198.51.100.2' };
    const t = (await login(call, 'jacob', {}, de)).body.token;
    const refused = await call('/admin/api/security/settings', { method: 'POST', token: t, headers: de, body: { allowedCountries: ['US'] } });
    assert.equal(refused.body.error, 'would_lock_you_out');
    await call('/admin/api/security/settings', { method: 'POST', token: t, headers: de, body: { allowedCountries: ['de', 'us'] } });
    assert.deepEqual(prisma.db.settings.find((x) => x.key === 'allowedCountries').value, ['DE', 'US']);
    assert.equal((await login(call, 'jacob', {}, { 'cf-ipcountry': 'FR', 'cf-connecting-ip': '198.51.100.3' })).body.error, 'country');
  } finally { await close(); }
});

test('sessions: listed with device, one signed out, all others signed out; a new device is told by mail', async () => {
  const prisma = fakePrisma();
  const jacob = await addUser(prisma, { username: 'jacob' });
  jacob.email = 'jacob@example.com';
  const { call, close } = await serve(prisma);
  try {
    const mac = { 'user-agent': 'Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/18.0 Safari/605.1.15' };
    const phone = { 'user-agent': 'Mozilla/5.0 (iPhone; CPU iPhone OS 18_0 like Mac OS X) AppleWebKit/605.1.15 CriOS/120 Mobile Safari/604.1' };
    const a = (await login(call, 'jacob', { deviceId: 'a'.repeat(24) }, mac)).body.token;
    assert.equal(prisma.db.mail.length, 0); // the first device is not news
    const b = (await login(call, 'jacob', { deviceId: 'b'.repeat(24) }, phone)).body.token;
    assert.equal(prisma.db.mail.length, 1);
    assert.match(prisma.db.mail[0].text, /Chrome on iPhone/);
    const list = (await call('/admin/api/me/security', { token: a })).body.sessions;
    assert.equal(list.length, 2);
    const other = list.find((s) => !s.current);
    await call(`/admin/api/me/sessions/${other.id}`, { method: 'DELETE', token: a });
    assert.equal((await call('/admin/api/me', { token: b })).status, 401);
    await login(call, 'jacob', { deviceId: 'b'.repeat(24) }, phone);
    const out = await call('/admin/api/me/sessions/others', { method: 'POST', token: a });
    assert.equal(out.body.count, 1);
  } finally { await close(); }
});

test('device labels are coarse', () => {
  assert.equal(deviceLabel('Mozilla/5.0 (Windows NT 10.0) Chrome/120 Safari/537'), 'Chrome on Windows');
  assert.equal(deviceLabel(''), 'A browser on an unknown system');
});

// ---- a software authenticator for the passkey tests ----
function cbor(v) {
  const head = (major, n) => (n < 24 ? Buffer.from([major << 5 | n]) : n < 256 ? Buffer.from([major << 5 | 24, n])
    : Buffer.from([major << 5 | 25, n >> 8, n & 255]));
  if (typeof v === 'number') return v >= 0 ? head(0, v) : head(1, -1 - v);
  if (Buffer.isBuffer(v)) return Buffer.concat([head(2, v.length), v]);
  if (typeof v === 'string') return Buffer.concat([head(3, Buffer.byteLength(v)), Buffer.from(v)]);
  if (v instanceof Map) return Buffer.concat([head(5, v.size), ...[...v].flatMap(([k, x]) => [cbor(k), cbor(x)])]);
  throw new Error('cbor test encoder');
}

test('passkeys: a registered key signs in, a wrong challenge or origin does not', () => {
  const { privateKey, publicKey } = crypto.generateKeyPairSync('ec', { namedCurve: 'P-256' });
  const jwk = publicKey.export({ format: 'jwk' });
  const rpId = 'athle.lejacob.dev';
  const origin = 'https://athle.lejacob.dev';
  const rpHash = crypto.createHash('sha256').update(rpId).digest();
  const credId = crypto.randomBytes(16);
  const cose = cbor(new Map([[1, 2], [3, -7], [-1, 1], [-2, Buffer.from(jwk.x, 'base64url')], [-3, Buffer.from(jwk.y, 'base64url')]]));
  const len = Buffer.alloc(2); len.writeUInt16BE(credId.length);
  const regAuth = Buffer.concat([rpHash, Buffer.from([0x45]), Buffer.alloc(4), Buffer.alloc(16), len, credId, cose]);
  const client = (type, challenge, o = origin) => Buffer.from(JSON.stringify({ type, challenge, origin: o })).toString('base64url');
  const attestationObject = cbor(new Map([['fmt', 'none'], ['attStmt', new Map()], ['authData', regAuth]])).toString('base64url');
  assert.equal(cborDecode(Buffer.from(attestationObject, 'base64url')).value.get('fmt'), 'none');

  const reg = verifyRegistration({ response: { clientDataJSON: client('webauthn.create', 'c1'), attestationObject }, challenge: 'c1', origins: [origin], rpId });
  assert.equal(reg.credentialId, credId.toString('base64url'));

  const sign = (challenge, o = origin) => {
    const authenticatorData = Buffer.concat([rpHash, Buffer.from([0x05]), Buffer.from([0, 0, 0, 1])]);
    const clientDataJSON = client('webauthn.get', challenge, o);
    const signature = crypto.sign('sha256', Buffer.concat([authenticatorData, crypto.createHash('sha256').update(Buffer.from(clientDataJSON, 'base64url')).digest()]), privateKey);
    return { authenticatorData: authenticatorData.toString('base64url'), clientDataJSON, signature: signature.toString('base64url') };
  };
  const ok = verifyAssertion({ response: sign('c2'), challenge: 'c2', origins: [origin], rpId, jwk: reg.jwk, alg: reg.alg, signCount: 0 });
  assert.equal(ok.signCount, 1);
  assert.throws(() => verifyAssertion({ response: sign('c2'), challenge: 'c3', origins: [origin], rpId, jwk: reg.jwk, alg: reg.alg, signCount: 0 }));
  assert.throws(() => verifyAssertion({ response: sign('c4', 'https://evil.example'), challenge: 'c4', origins: [origin], rpId, jwk: reg.jwk, alg: reg.alg, signCount: 0 }));
  assert.throws(() => verifyAssertion({ response: sign('c5'), challenge: 'c5', origins: [origin], rpId, jwk: reg.jwk, alg: reg.alg, signCount: 5 }));
});
