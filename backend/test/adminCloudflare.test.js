import assert from 'node:assert/strict';
import crypto from 'node:crypto';
import test from 'node:test';

import { cfAccessConfig, verifyAccessToken } from '../src/lib/cfAccess.js';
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
    { issuer: `https://${TEAM}`, certsUrl: `https://${TEAM}/cdn-cgi/access/certs`, audience: [AUD, 'second'] });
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

test('signing in through Cloudflare: only a verified token whose email is an admin account', async () => {
  const prisma = fakePrisma();
  const jacob = await addUser(prisma, { username: 'jacob', mustChange: true });
  jacob.email = 'jacob@example.com';
  const dominik = await addUser(prisma, { username: 'dominik', role: 'admin' });
  dominik.email = 'dominik@example.com';
  dominik.disabled = true;
  const { call, close } = await serve(prisma, null, { now: () => NOW * 1000, access: { config, keyStore } });
  const cf = (token) => call('/admin/api/login/cloudflare', { method: 'POST', body: {}, headers: token ? { 'cf-access-jwt-assertion': token } : {} });
  try {
    assert.deepEqual((await call('/admin/api/login/options')).body, { cloudflare: true });
    // Around Cloudflare there is no token: nothing to check, the password sign-in stays.
    assert.equal((await cf(null)).body.error, 'no_access_token');
    assert.equal((await cf(sign({ aud: ['other'] }))).status, 401);
    assert.equal((await cf(sign({ email: 'stranger@example.com' }))).body.error, 'no_account');
    assert.equal((await cf(sign({ email: 'dominik@example.com' }))).body.error, 'no_account');

    const ok = await cf(sign());
    assert.equal(ok.status, 200);
    assert.ok(ok.body.token);
    // A pending one-time password doesn't hold a Cloudflare session at the gate.
    const me = await call('/admin/api/me', { token: ok.body.token });
    assert.equal(me.body.method, 'cloudflare');
    assert.equal(me.body.needsPassword, false);
    assert.equal((await call('/admin/api/overview', { token: ok.body.token })).status, 200);
    assert.equal(prisma.db.sessions.at(-1).method, 'cloudflare');
    assert.ok(prisma.db.attempts.some((a) => a.username === '(cloudflare)' && a.result === 'no_account'));
    // The same person signing in with the password still has to pick their own.
    const pw = await call('/admin/api/login', { method: 'POST', body: { username: 'jacob', password: 'correct horse battery' } });
    assert.equal((await call('/admin/api/overview', { token: pw.body.token })).body.error, 'must_change');
  } finally {
    await close();
  }
});

test('without the server set up, Cloudflare is not offered and its route says so', async () => {
  const { call, close } = await serve(fakePrisma(), null);
  try {
    assert.deepEqual((await call('/admin/api/login/options')).body, { cloudflare: false });
    assert.equal((await call('/admin/api/login/cloudflare', { method: 'POST', body: {} })).status, 404);
  } finally {
    await close();
  }
});
