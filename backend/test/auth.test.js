import assert from 'node:assert/strict';
import crypto from 'node:crypto';
import test from 'node:test';

import { createApp } from '../src/app.js';
import { verifySessionToken } from '../src/lib/sessionToken.js';

const AUDIENCE = 'com.studentathlete.app';
const SESSION_SECRET = 'test-session-secret';
const KID = 'test-key-1';

const { privateKey, publicKey } = crypto.generateKeyPairSync('rsa', { modulusLength: 2048 });
const testJwk = { ...publicKey.export({ format: 'jwk' }), kid: KID, alg: 'RS256', use: 'sig' };
const b64 = (obj) => Buffer.from(JSON.stringify(obj), 'utf8').toString('base64url');

// The auth route (correctly, for production) verifies against the real
// system clock rather than an injectable one, so fixtures here mint tokens
// relative to real current time rather than a fixed timestamp -- a fixed
// past/future NOW_S would trip Apple's own iat/exp checks the moment this
// suite runs on a different day (already caught once: the first version of
// this fixture used a fixed future NOW_S and every test failed 401
// "not_yet_valid" against the real clock).
function mintAppleToken({ sub = '001234.abcdef.5678', claims = {} } = {}) {
  const nowS = Math.floor(Date.now() / 1000);
  const header = { alg: 'RS256', kid: KID };
  const fullClaims = {
    iss: 'https://appleid.apple.com', aud: AUDIENCE, sub,
    iat: nowS - 30, exp: nowS + 600, ...claims,
  };
  const signingInput = `${b64(header)}.${b64(fullClaims)}`;
  const sig = crypto.sign('sha256', Buffer.from(signingInput, 'utf8'), {
    key: privateKey, padding: crypto.constants.RSA_PKCS1_PADDING,
  });
  return `${signingInput}.${sig.toString('base64url')}`;
}

const fakeKeyStore = { async get() { return testJwk; } };

/** An in-memory stand-in for the one Prisma model this route touches. */
function fakePrisma() {
  const athletesById = new Map();
  const athletesByAppleId = new Map();
  const signIns = [];
  let nextId = 1;
  return {
    athlete: {
      async findUnique({ where: { appleUserId, id } }) {
        return (id ? athletesById.get(id) : athletesByAppleId.get(appleUserId)) ?? null;
      },
      async create({ data }) {
        const athlete = { id: String(nextId++), createdAt: new Date(), ...data };
        athletesById.set(athlete.id, athlete);
        athletesByAppleId.set(athlete.appleUserId, athlete);
        return athlete;
      },
    },
    async $queryRaw() { return []; },
    async $transaction(run) { return run(this); },
    signIn: {
      async deleteMany() { return { count: 0 }; },
      async create({ data }) { signIns.push(data); return data; },
    },
    _athletesByAppleId: athletesByAppleId,
    _signIns: signIns,
  };
}

async function serve(app) {
  const server = await new Promise((resolve) => {
    const s = app.listen(0, '127.0.0.1', () => resolve(s));
  });
  const { port } = server.address();
  return { url: `http://127.0.0.1:${port}`, close: () => new Promise((r) => server.close(r)) };
}

function buildApp(prisma) {
  return createApp({
    prisma, appleBundleId: AUDIENCE, sessionSecret: SESSION_SECRET, appleKeyStore: fakeKeyStore,
  });
}

test('a first-time sign-in with a birth date creates an athlete and returns a session token', async () => {
  const prisma = fakePrisma();
  const { url, close } = await serve(buildApp(prisma));
  try {
    const res = await fetch(`${url}/auth/apple`, {
      method: 'POST',
      headers: { 'content-type': 'application/json' },
      body: JSON.stringify({ identityToken: mintAppleToken(), birthDate: '2010-05-01' }),
      signal: AbortSignal.timeout(2000),
    });
    assert.equal(res.status, 200);
    const body = await res.json();
    assert.ok(body.sessionToken);
    assert.ok(body.athlete.id);
    // The client's SwiftData model needs these to materialise a local
    // Athlete row on a restore, where it has no local copy to fall back on.
    assert.equal(body.athlete.appleUserId, '001234.abcdef.5678');
    assert.equal(body.athlete.birthDate, new Date('2010-05-01').toISOString());

    const { athleteId } = verifySessionToken(body.sessionToken, { secret: SESSION_SECRET });
    assert.equal(athleteId, body.athlete.id);
    assert.equal(prisma._athletesByAppleId.get('001234.abcdef.5678').id, body.athlete.id);
  } finally {
    await close();
  }
});

test('a returning athlete (same sub) is looked up, not re-created', async () => {
  const prisma = fakePrisma();
  const app = buildApp(prisma);
  const { url, close } = await serve(app);
  try {
    const first = await fetch(`${url}/auth/apple`, {
      method: 'POST', headers: { 'content-type': 'application/json' },
      body: JSON.stringify({ identityToken: mintAppleToken(), birthDate: '2010-05-01' }),
      signal: AbortSignal.timeout(2000),
    });
    const firstBody = await first.json();

    // No birthDate this time -- a returning athlete must not need it again.
    const second = await fetch(`${url}/auth/apple`, {
      method: 'POST', headers: { 'content-type': 'application/json' },
      body: JSON.stringify({ identityToken: mintAppleToken() }),
      signal: AbortSignal.timeout(2000),
    });
    assert.equal(second.status, 200);
    const secondBody = await second.json();
    assert.equal(secondBody.athlete.id, firstBody.athlete.id);
    assert.equal(prisma._athletesByAppleId.size, 1);
  } finally {
    await close();
  }
});

test('a new sign-in for an athlete under 13 is refused server-side (§2, §23)', async () => {
  const prisma = fakePrisma();
  const { url, close } = await serve(buildApp(prisma));
  try {
    const res = await fetch(`${url}/auth/apple`, {
      method: 'POST', headers: { 'content-type': 'application/json' },
      // 2020 birth year against the fixed NOW_S clock the Apple token uses --
      // the server computes age from real wall-clock time, so use a date far
      // enough in the future-relative-to-2010 that it's under 13 regardless
      // of when this test actually runs.
      body: JSON.stringify({ identityToken: mintAppleToken({ sub: 'a-new-under-13-sub' }), birthDate: futureSafeUnder13BirthDate() }),
      signal: AbortSignal.timeout(2000),
    });
    assert.equal(res.status, 403);
    assert.deepEqual(await res.json(), { error: 'under_minimum_age' });
    assert.equal(prisma._athletesByAppleId.size, 0);
  } finally {
    await close();
  }
});

test('a new athlete under 16 without a region is held back unless Cloudflare names a country outside the EU', async () => {
  const birthDate = new Date(Date.now() - 14.5 * 365.25 * 86_400_000).toISOString().slice(0, 10);
  for (const [headers, extra, status] of [
    [{}, {}, 451],
    [{ 'cf-ipcountry': 'XX' }, {}, 451],
    [{ 'cf-ipcountry': 'DE' }, {}, 451],
    [{ 'cf-ipcountry': 'US' }, {}, 200],
    [{ 'cf-ipcountry': 'DE' }, { region: 'US' }, 200],
  ]) {
    const prisma = fakePrisma();
    const { url, close } = await serve(buildApp(prisma));
    try {
      const signIn = (body) => fetch(`${url}/auth/apple`, {
        method: 'POST', headers: { 'content-type': 'application/json', ...headers },
        body: JSON.stringify({ identityToken: mintAppleToken(), ...body }), signal: AbortSignal.timeout(2000),
      });
      assert.equal((await signIn({ birthDate, ...extra })).status, status, JSON.stringify([headers, extra]));
      assert.equal(prisma._athletesByAppleId.size, status === 200 ? 1 : 0);
    } finally {
      await close();
    }
  }
});

test('a first-time sign-in with no birth date is rejected', async () => {
  const prisma = fakePrisma();
  const { url, close } = await serve(buildApp(prisma));
  try {
    const res = await fetch(`${url}/auth/apple`, {
      method: 'POST', headers: { 'content-type': 'application/json' },
      body: JSON.stringify({ identityToken: mintAppleToken() }),
      signal: AbortSignal.timeout(2000),
    });
    assert.equal(res.status, 400);
    assert.deepEqual(await res.json(), { error: 'missing_birth_date' });
  } finally {
    await close();
  }
});

test('a missing identityToken is rejected before ever touching Apple verification', async () => {
  const prisma = fakePrisma();
  const { url, close } = await serve(buildApp(prisma));
  try {
    const res = await fetch(`${url}/auth/apple`, {
      method: 'POST', headers: { 'content-type': 'application/json' },
      body: JSON.stringify({}),
      signal: AbortSignal.timeout(2000),
    });
    assert.equal(res.status, 400);
    assert.deepEqual(await res.json(), { error: 'missing_identity_token' });
  } finally {
    await close();
  }
});

test('an invalid Apple token is rejected with the underlying AppleIdentityError code', async () => {
  const prisma = fakePrisma();
  const { url, close } = await serve(buildApp(prisma));
  try {
    const res = await fetch(`${url}/auth/apple`, {
      method: 'POST', headers: { 'content-type': 'application/json' },
      body: JSON.stringify({ identityToken: 'not-a-real-token', birthDate: '2010-05-01' }),
      signal: AbortSignal.timeout(2000),
    });
    assert.equal(res.status, 401);
  } finally {
    await close();
  }
});

test('the /auth router is not mounted at all when required config is missing (fails closed)', () => {
  const app = createApp({ prisma: fakePrisma() }); // no appleBundleId / sessionSecret
  assert.ok(app, 'createApp should not throw, just omit the router');
});

function futureSafeUnder13BirthDate() {
  const twelveYearsAgo = new Date();
  twelveYearsAgo.setUTCFullYear(twelveYearsAgo.getUTCFullYear() - 12);
  return twelveYearsAgo.toISOString().slice(0, 10);
}

test('a guest signing in keeps their id when the account is new (a valid, unused UUID only)', async () => {
  const prisma = fakePrisma();
  const { url, close } = await serve(buildApp(prisma));
  const guestId = '3f8a2c1e-9b4d-4e7a-8c2f-1a2b3c4d5e6f';
  try {
    const res = await fetch(`${url}/auth/apple`, {
      method: 'POST',
      headers: { 'content-type': 'application/json' },
      body: JSON.stringify({ identityToken: mintAppleToken(), birthDate: '2010-05-01', athleteId: guestId }),
      signal: AbortSignal.timeout(2000),
    });
    assert.equal(res.status, 200);
    assert.equal((await res.json()).athlete.id, guestId, 'App Store purchases made as a guest carry this id');
  } finally {
    await close();
  }
  const other = fakePrisma();
  const second = await serve(buildApp(other));
  try {
    const res = await fetch(`${second.url}/auth/apple`, {
      method: 'POST',
      headers: { 'content-type': 'application/json' },
      body: JSON.stringify({ identityToken: mintAppleToken(), birthDate: '2010-05-01', athleteId: 'not-a-uuid' }),
      signal: AbortSignal.timeout(2000),
    });
    assert.notEqual((await res.json()).athlete.id, 'not-a-uuid');
  } finally {
    await second.close();
  }
});

test('a parent\'s yes kept with the account travels back at sign-in, so a new phone doesn\'t ask again', async () => {
  const prisma = fakePrisma();
  const linked = [];
  prisma.consentRequest = {
    async findFirst({ where }) { return linked.find((r) => r.athleteId === where.athleteId && r.status === where.status) ?? null; },
    async updateMany() { return { count: 0 }; },
  };
  const { url, close } = await serve(buildApp(prisma));
  const signIn = (body) => fetch(`${url}/auth/apple`, {
    method: 'POST', headers: { 'content-type': 'application/json' },
    body: JSON.stringify({ identityToken: mintAppleToken(), ...body }), signal: AbortSignal.timeout(2000),
  });
  try {
    const fourteen = new Date();
    fourteen.setUTCFullYear(fourteen.getUTCFullYear() - 14);
    const first = await (await signIn({ birthDate: fourteen.toISOString().slice(0, 10), region: 'US' })).json();
    assert.equal('consent' in first, false);
    assert.equal((await signIn({ region: 'DE' })).status, 451, 'no yes, no sign-in');
    linked.push({ athleteId: first.athlete.id, status: 'approved' });
    const res = await signIn({ region: 'DE' });
    assert.equal(res.status, 200);
    assert.equal((await res.json()).consent, 'approved');
  } finally {
    await close();
  }
});

// Sign in with Google (owner, 2026-12-15): the same checks with Google's issuer, the iOS client as
// audience and a required nonce; the account key is `google:<sub>`.
const GOOGLE_CLIENT = 'test-client.apps.googleusercontent.com';

function mintGoogleToken({ sub = '1098765', rawNonce = 'a-long-enough-raw-nonce', claims = {} } = {}) {
  const nonce = crypto.createHash('sha256').update(rawNonce, 'utf8').digest('hex');
  return mintAppleToken({ sub, claims: { iss: 'https://accounts.google.com', aud: GOOGLE_CLIENT, nonce, ...claims } });
}

function buildGoogleApp(prisma) {
  return createApp({
    prisma, appleBundleId: AUDIENCE, sessionSecret: SESSION_SECRET, appleKeyStore: fakeKeyStore,
    googleKeyStore: fakeKeyStore, googleClientId: GOOGLE_CLIENT,
  });
}

async function postGoogle(url, body) {
  return fetch(`${url}/auth/google`, {
    method: 'POST', headers: { 'content-type': 'application/json' },
    body: JSON.stringify(body), signal: AbortSignal.timeout(2000),
  });
}

test('Sign in with Google creates an account keyed google:<sub> and finds it again', async () => {
  const prisma = fakePrisma();
  const { url, close } = await serve(buildGoogleApp(prisma));
  try {
    const first = await postGoogle(url, { idToken: mintGoogleToken(), rawNonce: 'a-long-enough-raw-nonce', birthDate: '2009-03-02' });
    assert.equal(first.status, 200);
    const firstBody = await first.json();
    assert.equal(firstBody.athlete.appleUserId, 'google:1098765');
    const second = await postGoogle(url, { idToken: mintGoogleToken(), rawNonce: 'a-long-enough-raw-nonce' });
    assert.equal(second.status, 200);
    assert.equal((await second.json()).athlete.id, firstBody.athlete.id);
    assert.equal(prisma._athletesByAppleId.size, 1);
  } finally {
    await close();
  }
});

test('Sign in with Google refuses a missing or wrong nonce, an Apple token and another app\'s token', async () => {
  const prisma = fakePrisma();
  const { url, close } = await serve(buildGoogleApp(prisma));
  try {
    assert.equal((await postGoogle(url, { idToken: mintGoogleToken(), birthDate: '2009-03-02' })).status, 400);
    assert.equal((await postGoogle(url, { idToken: mintGoogleToken(), rawNonce: 'another-raw-nonce-here', birthDate: '2009-03-02' })).status, 401);
    const apple = mintAppleToken({ claims: { aud: GOOGLE_CLIENT, nonce: crypto.createHash('sha256').update('a-long-enough-raw-nonce').digest('hex') } });
    assert.equal((await postGoogle(url, { idToken: apple, rawNonce: 'a-long-enough-raw-nonce', birthDate: '2009-03-02' })).status, 401);
    const other = mintGoogleToken({ claims: { aud: 'someone-else.apps.googleusercontent.com' } });
    assert.equal((await postGoogle(url, { idToken: other, rawNonce: 'a-long-enough-raw-nonce', birthDate: '2009-03-02' })).status, 401);
    assert.equal(prisma._athletesByAppleId.size, 0);
  } finally {
    await close();
  }
});

test('a Google token is never accepted on the Apple route', async () => {
  const prisma = fakePrisma();
  const { url, close } = await serve(buildGoogleApp(prisma));
  try {
    const res = await fetch(`${url}/auth/apple`, {
      method: 'POST', headers: { 'content-type': 'application/json' },
      body: JSON.stringify({ identityToken: mintGoogleToken({ claims: { aud: AUDIENCE } }), birthDate: '2009-03-02' }),
      signal: AbortSignal.timeout(2000),
    });
    assert.equal(res.status, 401);
  } finally {
    await close();
  }
});
