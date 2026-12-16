import assert from 'node:assert/strict';
import crypto from 'node:crypto';
import test from 'node:test';

import { cfAccessConfig, verifyAccessToken } from '../src/lib/cfAccess.js';
import { base32Encode, hotp, sealer, totpStep } from '../src/lib/totp.js';
import { addUser, fakePrisma, serve } from './helpers/adminFake.js';

// A stand-in Cloudflare team: our own RSA key, published under a kid, tokens signed like Access signs them.
const TEAM = 'example-team.cloudflareaccess.com';
const AUD = 'aud-tag-for-the-admin-app';
const config = cfAccessConfig({ CF_ACCESS_TEAM_DOMAIN: TEAM, CF_ACCESS_AUD: AUD });
const { privateKey, publicKey } = crypto.generateKeyPairSync('rsa', { modulusLength: 2048 });
const other = crypto.generateKeyPairSync('rsa', { modulusLength: 2048 });
const jwk = { ...publicKey.export({ format: 'jwk' }), kid: 'kid-1', alg: 'RS256', use: 'sig' };
const keyStore = {
  async get(kid) {
    if (kid !== 'kid-1') throw Object.assign(new Error('unknown'), { code: 'unknown_key' });
    return jwk;
  },
};
const NOW = 1_800_000_000;
const b64 = (o) => Buffer.from(JSON.stringify(o)).toString('base64url');
function sign(claims = {}, { key = privateKey, kid = 'kid-1', alg = 'RS256' } = {}) {
  const body = { iss: `https://${TEAM}`, aud: [AUD], email: 'Jacob@Example.com', exp: NOW + 600, iat: NOW, type: 'app', ...claims };
  const head = b64({ alg, kid, typ: 'JWT' });
  const payload = b64(body);
  const sig = crypto.sign('sha256', Buffer.from(`${head}.${payload}`), key).toString('base64url');
  return `${head}.${payload}.${sig}`;
}
const verify = (token) => verifyAccessToken(token, { ...config, keyStore, now: () => NOW });

test('config needs a cloudflareaccess.com team and an audience tag, else it is off', () => {
  assert.deepEqual(cfAccessConfig({ CF_ACCESS_TEAM_DOMAIN: `https://${TEAM}/`, CF_ACCESS_AUD: `${AUD}, second` }),
    { issuer: `https://${TEAM}`, certsUrl: `https://${TEAM}/cdn-cgi/access/certs`, audience: [AUD, 'second'], required: false });
  assert.equal(cfAccessConfig({ CF_ACCESS_TEAM_DOMAIN: TEAM, CF_ACCESS_AUD: AUD, CF_ACCESS_REQUIRED: '1' }).required, true);
  assert.equal(cfAccessConfig({ CF_ACCESS_TEAM_DOMAIN: TEAM }), null);
  assert.equal(cfAccessConfig({ CF_ACCESS_AUD: AUD }), null);
  assert.equal(cfAccessConfig({ CF_ACCESS_TEAM_DOMAIN: 'evil.example.com', CF_ACCESS_AUD: AUD }), null);
  assert.equal(cfAccessConfig({}), null);
});

test('a token verifies only when signed by the team, for our app, in time, naming a person', async () => {
  assert.deepEqual(await verify(sign()), { email: 'jacob@example.com' });
  const code = async (token) => { try { await verify(token); return 'ok'; } catch (e) { return e.code; } };
  assert.equal(await code(sign({ exp: NOW - 120 })), 'expired');
  assert.equal(await code(sign({ nbf: NOW + 600 })), 'not_yet_valid');
  assert.equal(await code(sign({ aud: ['someone-elses-app'] })), 'bad_audience');
  assert.equal(await code(sign({ iss: 'https://other-team.cloudflareaccess.com' })), 'bad_issuer');
  assert.equal(await code(sign({}, { key: other.privateKey })), 'bad_signature');
  assert.equal(await code(sign({}, { kid: 'kid-unknown' })), 'unknown_key');
  assert.equal(await code(sign({}, { alg: 'HS256' })), 'bad_algorithm');
  assert.equal(await code(sign({ email: undefined, common_name: 'service-token' })), 'no_email');
  const [h, p] = sign().split('.');
  assert.equal(await code(`${h}.${p}.`), 'malformed');
  assert.equal(await code(''), 'missing');
});

const SECRET = base32Encode(Buffer.from('athle-admin-test-secret!'));
async function people(prisma) {
  const jacob = await addUser(prisma, { username: 'jacob', mustChange: true });
  Object.assign(jacob, { email: 'jacob@example.com', totpEnabled: true, totpSecret: sealer('test-secret').seal(SECRET), recoveryCodes: [] });
  const dominik = await addUser(prisma, { username: 'dominik', role: 'admin' });
  Object.assign(dominik, { email: 'dominik@example.com', disabled: true });
  const nik = await addUser(prisma, { username: 'nik', role: 'viewer' });
  nik.email = 'nik@example.com';
  return { jacob };
}

test('Cloudflare names the person, the code is still asked: never signed in by Cloudflare alone', async () => {
  const prisma = fakePrisma();
  await people(prisma);
  const { call, close } = await serve(prisma, null, { now: () => NOW * 1000, access: { config, keyStore } });
  const cf = (token) => call('/admin/api/login/cloudflare', { method: 'POST', body: {}, headers: token ? { 'cf-access-jwt-assertion': token } : {} });
  try {
    assert.deepEqual((await call('/admin/api/login/options')).body, { cloudflare: true, required: false });
    assert.equal((await cf(null)).body.error, 'no_access_token');
    assert.equal((await cf(sign({ aud: ['other'] }))).status, 401);
    assert.equal((await cf(sign({ email: 'stranger@example.com' }))).body.error, 'no_account');
    assert.equal((await cf(sign({ email: 'dominik@example.com' }))).body.error, 'no_account');
    assert.equal((await cf(sign({ email: 'nik@example.com' }))).body.error, 'two_factor_needed');

    const step = await cf(sign());
    assert.equal(step.body.step, 'code');
    assert.equal(step.body.token, undefined);
    assert.equal(step.body.name, 'Jacob');
    assert.equal(prisma.db.sessions.length, 0);
    assert.equal((await call('/admin/api/login/code', { method: 'POST', body: { ticket: step.body.ticket, code: '000000' } })).status, 401);
    const ok = await call('/admin/api/login/code', { method: 'POST', body: { ticket: step.body.ticket, code: hotp(SECRET, totpStep(NOW * 1000)) } });
    assert.ok(ok.body.token);
    assert.equal(prisma.db.sessions.at(-1).method, 'cloudflare + code');
    // A pending one-time password doesn't hold a Cloudflare session at the gate.
    const me = await call('/admin/api/me', { token: ok.body.token });
    assert.equal(me.body.needsPassword, false);
    assert.equal((await call('/admin/api/overview', { token: ok.body.token })).status, 200);
    assert.ok(prisma.db.attempts.some((a) => a.username === '(cloudflare)' && a.result === 'no_account'));
  } finally {
    await close();
  }
});

test('Cloudflare required: no password sign-in, every request must come through Cloudflare as the same person', async () => {
  const prisma = fakePrisma();
  await people(prisma);
  let clock = NOW * 1000;
  const required = { ...config, required: true };
  const { call, close } = await serve(prisma, null, { now: () => clock, access: { config: required, keyStore } });
  const as = (email) => ({ 'cf-access-jwt-assertion': sign({ email }) });
  try {
    assert.deepEqual((await call('/admin/api/login/options')).body, { cloudflare: true, required: true });
    assert.equal((await call('/admin/api/login', { method: 'POST', body: { username: 'jacob', password: 'correct horse battery' } })).body.error, 'cloudflare_required');

    const step = await call('/admin/api/login/cloudflare', { method: 'POST', body: {}, headers: as('jacob@example.com') });
    // The code step must come through Cloudflare as the same person too.
    const code = () => hotp(SECRET, totpStep(clock));
    assert.equal((await call('/admin/api/login/code', { method: 'POST', body: { ticket: step.body.ticket, code: code() } })).body.error, 'cloudflare_required');
    const again = await call('/admin/api/login/cloudflare', { method: 'POST', body: {}, headers: as('jacob@example.com') });
    clock += 31_000;
    const ok = await call('/admin/api/login/code', { method: 'POST', body: { ticket: again.body.ticket, code: code() }, headers: as('jacob@example.com') });
    assert.ok(ok.body.token);

    const token = ok.body.token;
    assert.equal((await call('/admin/api/overview', { token, headers: as('jacob@example.com') })).status, 200);
    // Around Cloudflare (an old alias path) or as someone else, the session is worth nothing.
    assert.equal((await call('/admin/api/overview', { token })).body.error, 'cloudflare_required');
    assert.equal((await call('/admin/api/overview', { token, headers: as('nik@example.com') })).body.error, 'cloudflare_required');
    assert.equal((await call('/admin/api/overview', { token, headers: { 'cf-access-jwt-assertion': sign({ exp: NOW - 600 }) } })).status, 401);
  } finally {
    await close();
  }
});

test('without the server set up, Cloudflare is not offered and its route says so', async () => {
  const { call, close } = await serve(fakePrisma(), null);
  try {
    assert.deepEqual((await call('/admin/api/login/options')).body, { cloudflare: false, required: false });
    assert.equal((await call('/admin/api/login/cloudflare', { method: 'POST', body: {} })).status, 404);
  } finally {
    await close();
  }
});
