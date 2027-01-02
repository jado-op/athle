import assert from 'node:assert/strict';
import { after, before, test } from 'node:test';

import { deleteAccount } from '../src/lib/accountDeletion.js';
import { signSessionToken } from '../src/lib/sessionToken.js';
import { account, phone, prisma, pushToken, secret, serve, uuid } from './helpers.js';

// The contract behind docs/technical-excellence/DEVICES.md, on a real database.
let server;
before(async () => { server = await serve(); });
after(async () => { await server.close(); await prisma.$disconnect(); });

const SIGNED_OUT = { status: 401, body: { error: 'signed_out' } };
const session = (clientId = uuid()) => ({ session: { clientId, startedAt: '2027-01-02T10:00:00Z', minutes: 20, source: 'PHONE' }, sets: [{ clientId: uuid(), itemSlug: 'push-up', setIndex: 0 }] });
const oldToken = (athleteId) => signSessionToken(athleteId, { secret }); // from before sign-ins were listed
const list = async (token) => (await server.call(token, 'GET', '/athlete/devices')).body;
/** A browser signed in by QR, approved on that phone. */
async function browser(phoneToken) {
  const { body: login } = await server.call(null, 'POST', '/web-login');
  assert.equal((await server.call(phoneToken, 'POST', `/web-login/${login.id}/approve`)).status, 200);
  return (await server.call(null, 'GET', `/web-login/${login.id}/poll`, undefined, { 'x-login-secret': login.secret })).body.token;
}

test('log out one phone: it, its pushes and its browsers end; the other phone notices nothing', async () => {
  const id = await account();
  const [mine, lost] = [await phone(id), await phone(id)];
  const tab = await browser(lost.token);
  assert.equal((await server.call(tab, 'GET', '/teams')).status, 200);
  await server.call(lost.token, 'PUT', '/push/device', { token: pushToken() });
  await server.call(mine.token, 'PUT', '/push/device', { token: pushToken() });
  assert.equal((await server.call(mine.token, 'DELETE', `/athlete/devices/${lost.id}`)).status, 204);
  assert.deepEqual(await server.call(lost.token, 'GET', '/sync/state'), SIGNED_OUT);
  assert.deepEqual(await server.call(tab, 'GET', '/teams'), SIGNED_OUT);
  assert.equal((await server.call(mine.token, 'GET', '/sync/state')).status, 200);
  assert.equal(await prisma.pushDevice.count({ where: { athleteId: id } }), 1);
  assert.equal((await server.call(mine.token, 'DELETE', `/athlete/devices/${lost.id}`)).status, 404, 'a second tap finds nothing');
});

test('exactly one device is "current", and it is the one asking', async () => {
  const id = await account();
  const [a, b] = [await phone(id, 'iPhone 16'), await phone(id, 'iPad')];
  for (const me of [a, b]) assert.deepEqual((await list(me.token)).devices.filter((d) => d.current).map((d) => d.id), [me.id]);
});

test('log out all others keeps the caller, and the app can tell a listed from an older sign-in', async () => {
  const id = await account();
  const [mine, other] = [await phone(id), await phone(id)];
  const older = oldToken(id);
  assert.equal((await list(mine.token)).olderSignIns, true);
  const { body } = await server.call(mine.token, 'POST', '/athlete/devices/sign-out-others');
  assert.deepEqual(body, { signedOut: 1 }, 'a listed phone keeps its own token');
  assert.deepEqual(await server.call(other.token, 'GET', '/sync/state'), SIGNED_OUT);
  assert.deepEqual(await server.call(older, 'GET', '/sync/state'), SIGNED_OUT);
  assert.equal((await list(mine.token)).olderSignIns, false);
});

test('an older phone logging the others out gets a new token, and its old one ends', async () => {
  const id = await account();
  const other = await phone(id);
  const mine = oldToken(id);
  assert.equal((await list(mine)).devices.some((d) => d.current), false, 'not in its own list');
  const { body } = await server.call(mine, 'POST', '/athlete/devices/sign-out-others');
  assert.equal(body.signedOut, 1);
  assert.deepEqual(await server.call(mine, 'GET', '/sync/state'), SIGNED_OUT);
  assert.deepEqual(await server.call(other.token, 'GET', '/sync/state'), SIGNED_OUT);
  assert.deepEqual((await list(body.sessionToken)).devices.map((d) => d.current), [true]);
});

test('an expired session says so with its own word, not signed_out', async () => {
  const id = await account();
  const gone = await phone(id, 'iPhone', { ttlSeconds: 1, now: Date.now() - 5000 });
  assert.deepEqual(await server.call(gone.token, 'GET', '/sync/state'), { status: 401, body: { error: 'expired' } });
});

test('a phone logged out while offline: nothing it sends is taken, and after signing in again all of it is, once', async () => {
  const id = await account();
  const [mine, away] = [await phone(id), await phone(id)];
  const waiting = [session(), session(), session()];
  assert.equal((await server.call(away.token, 'POST', '/sync/sessions', waiting[0])).status, 200);
  await server.call(mine.token, 'POST', '/athlete/devices/sign-out-others');
  for (const s of waiting) assert.deepEqual(await server.call(away.token, 'POST', '/sync/sessions', s), SIGNED_OUT);
  const back = await phone(id);
  for (const s of waiting) assert.equal((await server.call(back.token, 'POST', '/sync/sessions', s)).status, 200);
  assert.equal((await server.call(mine.token, 'GET', '/sync/sessions')).body.sessions.length, 3);
});

test('logged out in the middle of a sync: each request is wholly taken or wholly refused', async () => {
  for (let round = 0; round < 8; round += 1) {
    const id = await account();
    const [mine, lost] = [await phone(id), await phone(id)];
    const sent = Array.from({ length: 12 }, () => session());
    const answers = sent.map((s) => server.call(lost.token, 'POST', '/sync/sessions', s));
    await server.call(mine.token, 'DELETE', `/athlete/devices/${lost.id}`);
    const ok = (await Promise.all(answers)).map((r, i) => [r, sent[i].session.clientId]);
    for (const [r] of ok) assert.ok(r.status === 200 || r.body.error === 'signed_out', `${r.status} ${JSON.stringify(r.body)}`);
    const stored = (await server.call(mine.token, 'GET', '/sync/sessions')).body.sessions.map((s) => s.clientId).sort();
    assert.deepEqual(stored, ok.filter(([r]) => r.status === 200).map(([, c]) => c).sort(), 'what was answered 200 is stored, nothing else');
  }
});

test('another account on the same phone: pushes move with it, data does not', async () => {
  const [one, two] = [await account(), await account()];
  const first = await phone(one);
  const token = pushToken();
  await server.call(first.token, 'PUT', '/push/device', { token });
  await server.call(first.token, 'POST', '/sync/sessions', session());
  const second = await phone(two);
  assert.equal((await server.call(second.token, 'PUT', '/push/device', { token })).status, 204);
  assert.deepEqual((await prisma.pushDevice.findMany({ where: { token } })).map((p) => p.athleteId), [two]);
  // The first account's late "stop pushes" must not silence the second.
  await server.call(first.token, 'DELETE', '/push/device', { token });
  await server.call(first.token, 'DELETE', '/athlete/devices/current');
  assert.equal(await prisma.pushDevice.count({ where: { token, athleteId: two } }), 1);
  assert.deepEqual((await server.call(second.token, 'GET', '/sync/sessions')).body.sessions, []);
  assert.equal((await list(second.token)).devices.length, 1);
});

test('a browser can log itself out and nothing else, and never outlives its phone', async () => {
  const id = await account();
  const mine = await phone(id);
  const tab = await browser(mine.token);
  for (const [method, path] of [['GET', '/athlete/devices'], ['DELETE', `/athlete/devices/${mine.id}`], ['POST', '/athlete/devices/sign-out-others'], ['GET', '/sync/state']]) {
    assert.equal((await server.call(tab, method, path)).status, 403, `${method} ${path}`);
  }
  assert.equal((await server.call(tab, 'DELETE', '/athlete/devices/current')).status, 204);
  assert.deepEqual(await server.call(tab, 'GET', '/teams'), SIGNED_OUT);
  assert.equal((await server.call(mine.token, 'GET', '/sync/state')).status, 200);
});

test('a deleted account answers account_gone, and its devices are gone', async () => {
  const id = await account();
  const [a, b] = [await phone(id), await phone(id)];
  assert.equal((await server.call(a.token, 'DELETE', '/athlete/me')).status, 204);
  assert.deepEqual(await server.call(b.token, 'GET', '/sync/state'), { status: 401, body: { error: 'account_gone' } });
  assert.equal(await prisma.signIn.count({ where: { athleteId: id } }), 0);
});

test('deleting the account while its phones sync: no error, nothing left behind', async () => {
  for (let round = 0; round < 6; round += 1) {
    const id = await account();
    const [a, b] = [await phone(id), await phone(id)];
    const work = Array.from({ length: 10 }, () => server.call(b.token, 'POST', '/sync/sessions', session()));
    const docs = Array.from({ length: 6 }, (_, i) => server.call(b.token, 'PUT', '/sync/state', { states: { [`settings.k${i}`]: { value: i, updatedAt: '2027-01-01T00:00:00Z' } } }));
    await Promise.all([deleteAccount(prisma, id), ...work, ...docs]).then(([, ...r]) => {
      assert.deepEqual([...new Set(r.map((x) => x.status))].filter((s) => s !== 200 && s !== 401), [], 'the phone hears "account gone", never a server error');
    });
    assert.equal(await prisma.session.count({ where: { athleteId: id } }) + await prisma.syncedState.count({ where: { athleteId: id } }), 0);
    assert.ok(a);
  }
});
