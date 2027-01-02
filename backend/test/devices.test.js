import assert from 'node:assert/strict';
import test from 'node:test';

import { createApp } from '../src/app.js';
import { idHash, parseList } from '../src/lib/deletionList.js';
import { forgetAccount } from '../src/lib/requireAuth.js';
import { signSessionToken, verifySessionToken } from '../src/lib/sessionToken.js';
import { appDevice, startSignIn } from '../src/lib/signIns.js';
import { replay } from '../src/scripts/replayDeletions.js';

const secret = 'test-session-secret';

/** In-memory tables with the few filters these routes use. */
function fakeDb(athletes = ['a', 'b']) {
  const matches = (row, where = {}) => Object.entries(where).every(([k, want]) => {
    if (k === 'NOT') return !matches(row, want);
    if (k === 'OR') return want.some((w) => matches(row, w));
    if (want && typeof want === 'object' && !(want instanceof Date)) {
      if ('in' in want) return want.in.includes(row[k]);
      if ('lt' in want) return row[k] < want.lt;
      if ('gt' in want) return row[k] > want.gt;
      return Object.entries(want).every(([kk, v]) => row[kk] === v); // a compound id
    }
    return row[k] === want;
  });
  const table = (rows) => ({
    rows,
    async findUnique({ where }) { return rows.find((r) => matches(r, where)) ?? null; },
    async findMany({ where } = {}) { return rows.filter((r) => matches(r, where)); },
    async create({ data }) { rows.push(data); return data; },
    async update({ where, data }) { return Object.assign(rows.find((r) => matches(r, where)), data); },
    async updateMany({ where, data }) { const hit = rows.filter((r) => matches(r, where)); hit.forEach((r) => Object.assign(r, data)); return { count: hit.length }; },
    async deleteMany({ where }) { const hit = rows.filter((r) => matches(r, where)); hit.forEach((r) => rows.splice(rows.indexOf(r), 1)); return { count: hit.length }; },
    async upsert({ where, create, update }) { const row = rows.find((r) => matches(r, where)); if (row) return Object.assign(row, update); rows.push(create); return create; },
  });
  const db = { $transaction: (ops) => Promise.all(ops) };
  for (const name of ['signIn', 'pushDevice', 'webLogin', 'deletionRecord', 'rtpEntry', 'report', 'partnerProgress', 'partnerSession']) db[name] = table([]);
  db.athlete = table(athletes.map((id) => ({ id, createdAt: new Date('2026-10-01T00:00:00Z'), signInsValidFrom: null })));
  athletes.forEach(forgetAccount);
  return db;
}

async function withServer(db, run) {
  const server = await new Promise((resolve) => { const s = createApp({ prisma: db, sessionSecret: secret }).listen(0, '127.0.0.1', () => resolve(s)); });
  const call = async (token, path = '/athlete/devices', method = 'GET', body) => {
    const res = await fetch(`http://127.0.0.1:${server.address().port}${path}`, {
      method, headers: { authorization: `Bearer ${token}`, 'content-type': 'application/json' }, body: body && JSON.stringify(body), signal: AbortSignal.timeout(3000),
    });
    return { status: res.status, body: res.status === 204 ? null : await res.json().catch(() => null) };
  };
  try { await run(call); } finally { await new Promise((r) => server.close(r)); }
}
const phone = (db, athleteId, device = 'iPhone', more = {}) => startSignIn(db, { athleteId, kind: 'app', device, secret, ...more });

test('devices: each sign-in is listed once, with nothing but type and dates', async () => {
  const db = fakeDb();
  const one = await phone(db, 'a');
  const two = await phone(db, 'a', 'iPad');
  await phone(db, 'b');
  await withServer(db, async (call) => {
    const { status, body } = await call(one.token);
    assert.equal(status, 200);
    assert.deepEqual(body.devices.map((d) => [d.id, d.device, d.current]).sort(), [[one.id, 'iPhone', true], [two.id, 'iPad', false]].sort());
    assert.deepEqual(Object.keys(body.devices[0]).sort(), ['current', 'device', 'id', 'kind', 'lastUsedOn', 'signedInAt']);
    assert.equal(body.olderSignIns, true);
  });
});

test('devices: logging one out ends it at once, with its pushes, and leaves the others', async () => {
  const db = fakeDb();
  const mine = await phone(db, 'a');
  const lost = await phone(db, 'a');
  await withServer(db, async (call) => {
    assert.equal((await call(lost.token, '/push/device', 'PUT', { token: 'ab'.repeat(32) })).status, 204);
    assert.equal((await call(mine.token, '/push/device', 'PUT', { token: 'cd'.repeat(32) })).status, 204);
    assert.equal((await call(mine.token, `/athlete/devices/${lost.id}`, 'DELETE')).status, 204);
    assert.deepEqual(await call(lost.token), { status: 401, body: { error: 'signed_out' } });
    assert.equal((await call(lost.token, '/athlete/me')).status, 401, 'on every route');
    assert.equal((await call(mine.token)).body.devices.length, 1);
    assert.deepEqual(db.pushDevice.rows.map((p) => p.token), ['cd'.repeat(32)]);
    assert.deepEqual(db.deletionRecord.rows.map((r) => [r.kind, r.idHash]), [['sign_in', idHash(lost.id)]]);
    assert.equal((await call(mine.token, '/athlete/devices/current', 'DELETE')).status, 204);
    assert.equal((await call(mine.token)).status, 401);
  });
});

test('devices: nobody can log out someone else, and a token only works for its own account', async () => {
  const db = fakeDb();
  const mine = await phone(db, 'a');
  const theirs = await phone(db, 'b');
  const swapped = signSessionToken('a', { secret, signInId: theirs.id });
  await withServer(db, async (call) => {
    assert.equal((await call(mine.token, `/athlete/devices/${theirs.id}`, 'DELETE')).status, 404);
    assert.equal((await call(mine.token, '/athlete/devices/nonsense', 'DELETE')).status, 404);
    assert.equal((await call(theirs.token)).status, 200);
    assert.equal((await call(swapped)).status, 401);
  });
});

test('devices: a dashboard session can only log itself out', async () => {
  const db = fakeDb();
  const mine = await phone(db, 'a');
  const browser = await startSignIn(db, { athleteId: 'a', kind: 'dashboard', device: 'Chrome on Mac', secret, ttlSeconds: 3600 });
  await withServer(db, async (call) => {
    assert.equal((await call(browser.token, '/athlete/me')).status, 200);
    assert.equal((await call(browser.token)).status, 403);
    assert.equal((await call(browser.token, `/athlete/devices/${mine.id}`, 'DELETE')).status, 403);
    assert.equal((await call(browser.token, '/athlete/devices/sign-out-others', 'POST')).status, 403);
    assert.equal((await call(browser.token, '/athlete/devices/current', 'DELETE')).status, 204);
    assert.equal((await call(browser.token, '/athlete/me')).status, 401);
    assert.equal((await call(mine.token)).status, 200);
  });
});

test('devices: an older token keeps working until the others are logged out', async () => {
  const db = fakeDb();
  const hourAgo = Math.floor(Date.now() / 1000) - 3600;
  const old = signSessionToken('a', { secret, now: () => hourAgo });
  const mine = await phone(db, 'a');
  db.webLogin.rows.push({ id: 'approved-not-claimed', athleteId: 'a' });
  db.pushDevice.rows.push({ token: 'old', athleteId: 'a', signInId: null }, { token: 'b', athleteId: 'b', signInId: null });
  await withServer(db, async (call) => {
    assert.equal((await call(old)).status, 200);
    const res = await call(mine.token, '/athlete/devices/sign-out-others', 'POST');
    assert.deepEqual(res, { status: 200, body: { signedOut: 0 } });
    assert.deepEqual(await call(old), { status: 401, body: { error: 'signed_out' } });
    const list = await call(mine.token);
    assert.equal(list.status, 200);
    assert.equal(list.body.olderSignIns, false);
    assert.equal(db.webLogin.rows.length, 0);
    assert.deepEqual(db.pushDevice.rows.map((p) => p.token), ['b']);
  });
});

test('devices: an older phone logging the others out gets a token with the same end date', async () => {
  const db = fakeDb();
  const hourAgo = Math.floor(Date.now() / 1000) - 3600;
  const old = signSessionToken('a', { secret, now: () => hourAgo });
  const other = await phone(db, 'a');
  await withServer(db, async (call) => {
    const { status, body } = await call(old, '/athlete/devices/sign-out-others', 'POST');
    assert.equal(status, 200);
    assert.equal(body.signedOut, 1);
    assert.ok(Math.abs(verifySessionToken(body.sessionToken, { secret }).expiresAt - verifySessionToken(old, { secret }).expiresAt) <= 1);
    assert.equal((await call(body.sessionToken)).status, 200);
    assert.equal((await call(old)).status, 401);
    assert.equal((await call(other.token)).status, 401);
  });
});

test('devices: the day of use is written once a day; the device name is plain text', async () => {
  const db = fakeDb();
  const mine = await phone(db, 'a', 'iPhone', { now: Date.now() - 3 * 86_400_000 });
  await withServer(db, async (call) => {
    assert.equal((await call(mine.token)).body.devices[0].lastUsedOn, new Date().toISOString().slice(0, 10));
  });
  assert.equal(appDevice('<b>iPad</b>\n Pro'), 'biPadb Pro');
  assert.equal(appDevice(undefined), 'iPhone');
  assert.equal(appDevice('x'.repeat(100)).length, 40);
});

test('deletion list: the newest time counts, a damaged line stops it', () => {
  const h = idHash('a');
  const list = parseList(`account ${h} 2027-01-01T00:00:00.000Z\naccount ${h} 2027-01-02T00:00:00.000Z\n`);
  assert.deepEqual(list, [{ kind: 'account', idHash: h, at: new Date('2027-01-02T00:00:00.000Z') }]);
  assert.throws(() => parseList(`account ${h} 2027-01-01T00:00:00.000Z\naccount ${h.slice(0, 20)}`), /line 2/);
  assert.throws(() => parseList(`account ${h} 2027-13-41T00:00:00.000Z`), /line 1/);
});

test('deletion list: replaying deletes again what was deleted, and nothing made later', async () => {
  const db = fakeDb(['gone', 'again', 'stays']);
  db.athlete.rows[1].createdAt = new Date('2027-01-05T00:00:00Z'); // the same guest id, signed up again after deleting
  const lost = await phone(db, 'stays');
  const kept = await phone(db, 'stays');
  const at = new Date('2027-01-02T00:00:00.000Z');
  const entries = [
    { kind: 'account', idHash: idHash('gone'), at }, { kind: 'account', idHash: idHash('again'), at },
    { kind: 'sign_in', idHash: idHash(lost.id), at }, { kind: 'older_sign_ins', idHash: idHash('stays'), at },
  ];
  assert.deepEqual(await replay(db, entries), { accounts: 1, signIns: 1, olderSignIns: 1 });
  assert.deepEqual(db.athlete.rows.map((a) => a.id), ['again', 'stays']);
  assert.deepEqual(db.signIn.rows.map((s) => s.id), [kept.id]);
  assert.deepEqual(db.athlete.rows[1].signInsValidFrom, at);
  assert.equal(db.deletionRecord.rows.length, 4);
  assert.deepEqual(db.deletionRecord.rows.find((r) => r.idHash === idHash('gone')).at, at, 'the original time');
  assert.deepEqual(await replay(db, entries), { accounts: 0, signIns: 0, olderSignIns: 0 }, 'twice changes nothing');
});
