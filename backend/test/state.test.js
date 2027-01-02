import { signedUp } from './helpers/signedUp.js';
import assert from 'node:assert/strict';
import test from 'node:test';

import { createApp } from '../src/app.js';
import { signSessionToken } from '../src/lib/sessionToken.js';

const SESSION_SECRET = 'test-session-secret';

function fakePrisma() {
  const states = new Map(); // `${athleteId}|${key}` → row
  const resets = new Map(); // the same, StateReset
  const athletes = new Map([['athlete-1', { id: 'athlete-1', appleRefreshToken: 'refresh-1' }]]);
  return {
    // The one raw query: what an athlete's documents take up (JSON length stands in for Postgres's size).
    async $queryRaw(_strings, athleteId) {
      const n = [...states.values()].filter((r) => r.athleteId === athleteId).reduce((sum, r) => sum + JSON.stringify(r.value).length, 0);
      return [{ n: BigInt(n) }];
    },
    syncedState: {
      async findMany({ where: { athleteId } }) {
        return [...states.values()].filter((r) => r.athleteId === athleteId);
      },
      async findUnique({ where: { athleteId_key: { athleteId, key } } }) {
        return states.get(`${athleteId}|${key}`) ?? null;
      },
      async updateMany({ where: { athleteId, key, OR }, data }) {
        const row = states.get(`${athleteId}|${key}`);
        const fits = row && OR.some(({ updatedAt: t }) => (t.lt ? row.updatedAt < t.lt : row.updatedAt > t.gt));
        if (fits) states.set(`${athleteId}|${key}`, { ...row, ...data });
        return { count: fits ? 1 : 0 };
      },
      async createMany({ data: [row] }) {
        const id = `${row.athleteId}|${row.key}`;
        if (states.has(id)) return { count: 0 };
        states.set(id, { ...row });
        return { count: 1 };
      },
      async deleteMany({ where: { athleteId, key } }) {
        const existed = states.delete(`${athleteId}|${key}`);
        return { count: existed ? 1 : 0 };
      },
    },
    stateReset: {
      async findMany({ where: { athleteId } }) { return [...resets.values()].filter((r) => r.athleteId === athleteId); },
      async findUnique({ where: { athleteId_key: { athleteId, key } } }) { return resets.get(`${athleteId}|${key}`) ?? null; },
      async upsert({ create }) { resets.set(`${create.athleteId}|${create.key}`, create); return create; },
    },
    checkIn: {
      async findMany({ where: { athleteId, date } }) {
        if (date?.gte && date.gte > new Date('2026-09-20T00:00:00Z')) return [];
        return athleteId === 'athlete-1'
          ? [{ clientId: 'c1', date: new Date('2026-09-20T00:00:00Z'), sleepQuality: 4, sleepHours: 8.5, soreness: 2, sorenessAreas: [], energy: 4, stress: 2, readinessBand: 'GREEN', readinessZ: 0.4 }]
          : [];
      },
    },
    session: {
      async findMany({ where: { athleteId } }) {
        return athleteId === 'athlete-1'
          ? [{ clientId: 's1', startedAt: new Date('2026-09-20T16:00:00Z'), endedAt: null, sessionRPE: 7, minutes: 45, source: 'PHONE', healthKitWorkoutId: null, notes: null,
            sets: [{ clientId: 'x1', itemSlug: 'split-squat', setIndex: 0, reps: 8, weightKg: null, seconds: null, distanceM: null, contacts: null, side: null }] }]
          : [];
      },
    },
    athlete: {
      async findUnique({ where: { id } }) { return athletes.get(id) ?? null; },
      async delete({ where: { id } }) {
        if (!athletes.has(id)) { const e = new Error('gone'); e.code = 'P2025'; throw e; }
        athletes.delete(id);
        return { id };
      },
      deleteMany({ where: { id } }) { return async () => ({ count: athletes.delete(id) ? 1 : 0 }); },
    },
    rtpEntry: { deleteMany() { return async () => ({ count: 0 }); } },
    report: { deleteMany() { return async () => ({ count: 0 }); } },
    partnerProgress: { deleteMany() { return async () => ({ count: 0 }); } },
    partnerSession: { deleteMany() { return async () => ({ count: 0 }); } },
    webLogin: { deleteMany() { return async () => ({ count: 0 }); } },
    deletionRecord: { upsert({ create }) { return async () => create; } },
    $queryRaw() { return async () => []; },
    async $transaction(work) {
      if (typeof work === 'function') return work(this);
      const out = [];
      for (const op of work) out.push(await (typeof op === 'function' ? op() : op));
      return out;
    },
    _states: states,
    _athletes: athletes,
  };
}

async function serve(app) {
  const server = await new Promise((resolve) => { const s = app.listen(0, '127.0.0.1', () => resolve(s)); });
  const { port } = server.address();
  return { url: `http://127.0.0.1:${port}`, close: () => new Promise((r) => server.close(r)) };
}

const auth = (id) => ({ authorization: `Bearer ${signSessionToken(id, { secret: SESSION_SECRET })}`, 'content-type': 'application/json' });

test('state: newer writes win, older ones get the server copy back', async () => {
  const prisma = signedUp(fakePrisma());
  const { url, close } = await serve(createApp({ prisma, sessionSecret: SESSION_SECRET }));
  try {
    const put = (body) => fetch(`${url}/sync/state`, { method: 'PUT', headers: auth('athlete-1'), body: JSON.stringify(body) }).then((r) => r.json());
    let res = await put({ states: { campus: { value: { xp: 30 }, updatedAt: '2026-09-25T10:00:00.000Z' } } });
    assert.deepEqual(res.states.campus.value, { xp: 30 });
    // An older copy from another phone does not overwrite it…
    res = await put({ states: { campus: { value: { xp: 5 }, updatedAt: '2026-09-24T10:00:00.000Z' } } });
    assert.deepEqual(res.states.campus.value, { xp: 30 }, 'the stale write lost and got the winner back');
    // …a newer one does.
    res = await put({ states: { campus: { value: { xp: 45 }, updatedAt: '2026-09-25T11:00:00.000Z' } } });
    assert.deepEqual(res.states.campus.value, { xp: 45 });
    const all = await fetch(`${url}/sync/state`, { headers: auth('athlete-1') }).then((r) => r.json());
    assert.deepEqual(all.states.campus.value, { xp: 45 });
    // Another athlete sees nothing of it.
    const other = await fetch(`${url}/sync/state`, { headers: auth('athlete-2') }).then((r) => r.json());
    assert.deepEqual(other.states, {});
  } finally {
    await close();
  }
});

test('state: an account keeps at most 200 documents; replacing one always works', async () => {
  const prisma = signedUp(fakePrisma());
  const { url, close } = await serve(createApp({ prisma, sessionSecret: SESSION_SECRET }));
  try {
    const put = (states) => fetch(`${url}/sync/state`, { method: 'PUT', headers: auth('athlete-1'), body: JSON.stringify({ states }) });
    const batch = (from) => Object.fromEntries(Array.from({ length: 50 }, (_, i) => [`doc${from + i}`, { value: { n: i }, updatedAt: '2026-09-25T10:00:00.000Z' }]));
    for (const from of [0, 50, 100, 150]) assert.equal((await put(batch(from))).status, 200);
    const full = await put({ extra: { value: 1, updatedAt: '2026-09-25T10:00:00.000Z' } });
    assert.equal(full.status, 409);
    assert.deepEqual(await full.json(), { error: 'limit_reached', limit: 'stateKeys' });
    assert.equal((await put({ doc7: { value: 2, updatedAt: '2026-09-26T10:00:00.000Z' } })).status, 200, 'an existing document still updates');
  } finally {
    await close();
  }
});

test('state: bad keys, missing timestamps and anonymous requests are refused', async () => {
  const { url, close } = await serve(createApp({ prisma: fakePrisma(), sessionSecret: SESSION_SECRET }));
  try {
    const put = (body, headers = auth('athlete-1')) => fetch(`${url}/sync/state`, { method: 'PUT', headers, body: JSON.stringify(body) });
    assert.equal((await put({ states: { 'Bad Key!': { value: 1, updatedAt: '2026-09-25T10:00:00Z' } } })).status, 400);
    assert.equal((await put({ states: { campus: { value: 1 } } })).status, 400);
    assert.equal((await put({})).status, 400);
    assert.equal((await put({ states: { campus: { value: 1, updatedAt: '2026-09-25T10:00:00Z' } } }, { 'content-type': 'application/json' })).status, 401);
  } finally {
    await close();
  }
});

test('state: one document that is too large leaves the others alone', async () => {
  const prisma = signedUp(fakePrisma());
  const { url, close } = await serve(createApp({ prisma, sessionSecret: SESSION_SECRET }));
  try {
    const put = (states) => fetch(`${url}/sync/state`, { method: 'PUT', headers: auth('athlete-1'), body: JSON.stringify({ states }) });
    const updatedAt = '2026-09-25T10:00:00.000Z';
    const big = { value: 'x'.repeat(600 * 1024), updatedAt };
    const res = await put({ sports: { value: 1, updatedAt }, campus: big });
    assert.equal(res.status, 200);
    const body = await res.json();
    assert.deepEqual(body.errors, { campus: 'value_too_large' });
    assert.deepEqual(Object.keys(body.states), ['sports']);
    assert.equal(prisma._states.has('athlete-1|campus'), false);
    assert.equal((await put({ campus: big })).status, 400, 'nothing valid in it');
    // More than 1 MB together, each within its own limit.
    const doc = { value: 'x'.repeat(400 * 1024), updatedAt };
    assert.equal((await put({ a: doc, b: doc, c: doc, d: doc })).status, 200);
    assert.equal((await fetch(`${url}/sync/state`, { method: 'PUT', headers: { 'content-type': 'application/json' }, body: '{' })).status, 401, 'signed in before the body is read');
  } finally {
    await close();
  }
});

test('state: a phone clock in the future is stored as now and locks nobody out', async () => {
  const prisma = signedUp(fakePrisma());
  const { url, close } = await serve(createApp({ prisma, sessionSecret: SESSION_SECRET }));
  try {
    const put = (value, at) => fetch(`${url}/sync/state`, { method: 'PUT', headers: auth('athlete-1'), body: JSON.stringify({ states: { campus: { value, updatedAt: new Date(at).toISOString() } } }) }).then((r) => r.json());
    const first = await put('ahead', Date.now() + 86_400_000);
    assert.ok(Date.parse(first.states.campus.updatedAt) <= Date.now());
    const second = await put('right clock', Date.now() + 1000);
    assert.equal(second.states.campus.value, 'right clock');
    // A row stored in the future before the clamp existed.
    for (const at of [Date.now(), Date.now() + 86_460_000]) {
      prisma._states.set('athlete-1|campus', { athleteId: 'athlete-1', key: 'campus', value: 'old', updatedAt: new Date(Date.now() + 86_400_000) });
      const healed = await put('new edit', at);
      assert.equal(healed.states.campus.value, 'new edit');
      assert.ok(Date.parse(healed.states.campus.updatedAt) <= Date.now());
    }
  } finally {
    await close();
  }
});

test('state: deleting a document removes it for real, only the owner\'s', async () => {
  const prisma = signedUp(fakePrisma());
  const { url, close } = await serve(createApp({ prisma, sessionSecret: SESSION_SECRET }));
  try {
    const put = (id) => fetch(`${url}/sync/state`, { method: 'PUT', headers: auth(id), body: JSON.stringify({ states: { 'settings.academyTwin': { value: { sealed: 'x' }, updatedAt: '2026-09-25T10:00:00.000Z' } } }) });
    await put('athlete-1');
    await put('athlete-2');
    const del = await fetch(`${url}/sync/state/settings.academyTwin`, { method: 'DELETE', headers: auth('athlete-1') });
    assert.equal(del.status, 204);
    assert.equal(prisma._states.has('athlete-1|settings.academyTwin'), false, 'the row is gone, not overwritten');
    assert.equal(prisma._states.has('athlete-2|settings.academyTwin'), true, 'another athlete keeps theirs');
    assert.equal((await fetch(`${url}/sync/state/Bad Key!`, { method: 'DELETE', headers: auth('athlete-1') })).status, 400);
    assert.equal((await fetch(`${url}/sync/state/x`, { method: 'DELETE' })).status, 401);
  } finally {
    await close();
  }
});

test('state: a reset outlasts a phone that still has the old copy', async () => {
  const prisma = signedUp(fakePrisma());
  const { url, close } = await serve(createApp({ prisma, sessionSecret: SESSION_SECRET }));
  const call = async (method, path, body) => {
    const res = await fetch(`${url}/sync/state${path}`, { method, headers: auth('athlete-1'), body: body && JSON.stringify(body) });
    return { status: res.status, body: res.status === 204 ? null : await res.json() };
  };
  const put = (sealed, more = {}) => call('PUT', '', { states: {
    'settings.campus': { value: { sealed }, updatedAt: '2026-12-15T10:00:00.000Z', ...more }, 'settings.ui': { value: sealed, updatedAt: '2026-12-15T10:00:00.000Z' } } });
  const stored = () => prisma._states.get('athlete-1|settings.campus')?.value.sealed;
  try {
    assert.equal((await put('old')).body.errors, undefined, 'nothing is asked of a phone before the first reset');
    assert.deepEqual((await call('GET', '')).body.resets, { 'settings.campus': 0, 'settings.academyTwin': 0 });
    assert.deepEqual(await call('DELETE', '/settings.campus?reset=1'), { status: 200, body: { reset: 1 } });
    assert.equal(stored(), undefined);
    for (const more of [{}, { reset: 0 }, { reset: 2 }, { reset: '1' }, { reset: null }]) {
      const res = await put('old', more);
      assert.equal(res.status, 200, 'an error for the whole write would stop the rest of the backup');
      assert.deepEqual(res.body.errors, { 'settings.campus': 'reset_outdated' });
      assert.deepEqual(Object.keys(res.body.states), ['settings.ui']);
      assert.equal(stored(), undefined, JSON.stringify(more));
    }
    assert.deepEqual((await put('new', { reset: 1 })).body.states['settings.campus'].value, { sealed: 'new' });
    assert.deepEqual((await call('DELETE', '/settings.campus?reset=1')).body, { reset: 1 }, 'sent again after a lost answer');
    assert.equal(stored(), 'new');
    assert.deepEqual((await call('GET', '')).body.resets, { 'settings.campus': 1, 'settings.academyTwin': 0 });
    // Today's reset deletes, as ever, and leaves the number alone.
    assert.equal((await call('DELETE', '/settings.campus')).status, 204);
    assert.deepEqual((await call('GET', '')).body, { resets: { 'settings.campus': 1, 'settings.academyTwin': 0 }, states: { 'settings.ui': { value: 'old', updatedAt: '2026-12-15T10:00:00.000Z' } } });
    await put('new', { reset: 1 });
    for (const bad of ['settings.campus?reset=', 'settings.campus?reset=0', 'settings.campus?reset=-1', 'settings.campus?reset=x', 'settings.campus?reset=52', 'settings.campus?reset=2&reset=3', 'settings.ui?reset=1']) {
      assert.deepEqual(await call('DELETE', `/${bad}`), { status: 400, body: { error: 'invalid_reset' } }, bad);
    }
    assert.equal(stored(), 'new', 'a request it does not understand deletes nothing');
  } finally {
    await close();
  }
});

test('restore: check-ins and sessions with their sets come back for the owner', async () => {
  const { url, close } = await serve(createApp({ prisma: fakePrisma(), sessionSecret: SESSION_SECRET }));
  try {
    const checkIns = await fetch(`${url}/sync/checkins`, { headers: auth('athlete-1') }).then((r) => r.json());
    assert.equal(checkIns.checkIns[0].date, '2026-09-20');
    assert.equal(checkIns.checkIns[0].sleepHours, 8.5);
    const sessions = await fetch(`${url}/sync/sessions`, { headers: auth('athlete-1') }).then((r) => r.json());
    assert.equal(sessions.sessions[0].sets[0].itemSlug, 'split-squat');
    const recent = await fetch(`${url}/sync/checkins?since=2026-09-22`, { headers: auth('athlete-1') }).then((r) => r.json());
    assert.deepEqual(recent.checkIns, [], 'only check-ins on or after ?since=');
  } finally {
    await close();
  }
});

test('account deletion revokes Sign in with Apple first, then deletes', async () => {
  const prisma = signedUp(fakePrisma());
  const revoked = [];
  const appleRevoker = { async revoke(token) { revoked.push(token); return true; }, async refreshTokenFor() { return null; } };
  const { url, close } = await serve(createApp({ prisma, sessionSecret: SESSION_SECRET, appleRevoker }));
  try {
    const res = await fetch(`${url}/athlete/me`, { method: 'DELETE', headers: auth('athlete-1') });
    assert.equal(res.status, 204);
    assert.deepEqual(revoked, ['refresh-1']);
    assert.equal(prisma._athletes.has('athlete-1'), false);
  } finally {
    await close();
  }
});

test('state: sealed groups are never stored in plain text; the rest of the write still goes through', async () => {
  const prisma = signedUp(fakePrisma());
  const { url, close } = await serve(createApp({ prisma, sessionSecret: SESSION_SECRET }));
  try {
    const put = (states) => fetch(`${url}/sync/state`, { method: 'PUT', headers: auth('athlete-1'), body: JSON.stringify({ states }) });
    // An older build pushing Campus progress in plain text: refused, nothing stored, the other key saved.
    let res = await put({
      'settings.campus': { value: { 'campus.learned': ['sleep'] }, updatedAt: '2026-12-15T10:00:00.000Z' },
      'settings.ui': { value: { 'ui.darkMode': true }, updatedAt: '2026-12-15T10:00:00.000Z' },
    });
    assert.equal(res.status, 200);
    let body = await res.json();
    assert.equal(body.states['settings.campus'], undefined, 'nothing stored, nothing to hand back');
    assert.deepEqual(body.states['settings.ui'].value, { 'ui.darkMode': true });
    assert.equal(prisma._states.has('athlete-1|settings.campus'), false);
    // A sealed copy is stored…
    res = await put({ 'settings.campus': { value: { sealed: 'abc' }, updatedAt: '2026-12-15T11:00:00.000Z' } });
    assert.deepEqual((await res.json()).states['settings.campus'].value, { sealed: 'abc' });
    // …and a later plain copy never overwrites it: the sealed one comes back.
    res = await put({ 'settings.campus': { value: { 'campus.learned': [] }, updatedAt: '2026-12-15T12:00:00.000Z' } });
    body = await res.json();
    assert.deepEqual(body.states['settings.campus'].value, { sealed: 'abc' });
    assert.deepEqual(prisma._states.get('athlete-1|settings.campus').value, { sealed: 'abc' });
    // The same holds for the older sealed groups.
    for (const key of ['settings.mindset', 'settings.safety', 'settings.academyTwin']) {
      await put({ [key]: { value: { plain: 1 }, updatedAt: '2026-12-15T10:00:00.000Z' } });
      assert.equal(prisma._states.has(`athlete-1|${key}`), false, key);
    }
  } finally {
    await close();
  }
});

test('state: the plaintext → sealed migration, step by step, never brings plain text back', async () => {
  const prisma = signedUp(fakePrisma());
  // Backed up before sealing existed for Campus (before Phase 3.0): a plain row is already stored.
  prisma._states.set('athlete-1|settings.campus', {
    athleteId: 'athlete-1', key: 'settings.campus', value: { 'campus.learned': ['sleep'] }, updatedAt: new Date('2026-12-01T10:00:00Z'),
  });
  const { url, close } = await serve(createApp({ prisma, sessionSecret: SESSION_SECRET }));
  const put = (states) => fetch(`${url}/sync/state`, { method: 'PUT', headers: auth('athlete-1'), body: JSON.stringify({ states }) });
  const stored = () => prisma._states.get('athlete-1|settings.campus');
  try {
    // 1. An old client (no sealing) changes its plain copy later: refused, the old plain row is handed back untouched.
    let res = await put({ 'settings.campus': { value: { 'campus.learned': ['sleep', 'hrv'] }, updatedAt: '2026-12-10T10:00:00.000Z' } });
    assert.deepEqual((await res.json()).states['settings.campus'].value, { 'campus.learned': ['sleep'] });
    assert.deepEqual(stored().value, { 'campus.learned': ['sleep'] }, 'a plain write never refreshes a plain row either');
    // 2. A new client finds the plain copy and replaces it with a sealed one, stamped just after it (CloudSync: serverIsPlain).
    res = await put({ 'settings.campus': { value: { sealed: 'env-1' }, updatedAt: '2026-12-01T10:00:00.010Z' } });
    assert.deepEqual((await res.json()).states['settings.campus'].value, { sealed: 'env-1' });
    assert.deepEqual(stored().value, { sealed: 'env-1' }, 'the plain row is gone, replaced');
    // 3. The old client again, with a newer timestamp: still refused; it gets the envelope back, the envelope stays.
    res = await put({ 'settings.campus': { value: { 'campus.learned': [] }, updatedAt: '2026-12-20T10:00:00.000Z' } });
    assert.deepEqual((await res.json()).states['settings.campus'].value, { sealed: 'env-1' });
    assert.deepEqual(stored().value, { sealed: 'env-1' });
    // 4. Two sealed writes arriving out of order (an interrupted sync retried late): the newer one wins.
    await put({ 'settings.campus': { value: { sealed: 'env-3' }, updatedAt: '2026-12-15T12:00:00.000Z' } });
    res = await put({ 'settings.campus': { value: { sealed: 'env-2' }, updatedAt: '2026-12-15T11:00:00.000Z' } });
    assert.deepEqual((await res.json()).states['settings.campus'].value, { sealed: 'env-3' });
    // 5. A malformed envelope (extra fields, empty) counts as plain text: refused.
    for (const value of [{ sealed: 'x', learned: ['sleep'] }, { sealed: '' }, { sealed: 1 }]) {
      await put({ 'settings.campus': { value, updatedAt: '2026-12-30T10:00:00.000Z' } });
      assert.deepEqual(stored().value, { sealed: 'env-3' }, JSON.stringify(value));
    }
    // 6. Reset (Delete twin / reset Campus): the row is deleted for real…
    res = await fetch(`${url}/sync/state/settings.campus`, { method: 'DELETE', headers: auth('athlete-1') });
    assert.ok(res.status < 300);
    assert.equal(stored(), undefined);
    // …and an old or offline device pushing its plain copy afterwards resurrects nothing.
    res = await put({ 'settings.campus': { value: { 'campus.learned': ['sleep'] }, updatedAt: '2026-12-31T10:00:00.000Z' } });
    assert.equal((await res.json()).states['settings.campus'], undefined);
    assert.equal(stored(), undefined, 'no plain text comes back after a reset');
    // GET hands back nothing for it either.
    res = await fetch(`${url}/sync/state`, { headers: auth('athlete-1') });
    assert.equal((await res.json()).states['settings.campus'], undefined);
  } finally {
    await close();
  }
});

test('state: deleting the account deletes every backed-up document with it (cascade in the schema)', async () => {
  const { readFile } = await import('node:fs/promises');
  const schema = await readFile(new URL('../prisma/schema.prisma', import.meta.url), 'utf8');
  for (const name of ['SyncedState', 'StateReset']) {
    const model = schema.match(new RegExp(`model ${name} \\{[\\s\\S]*?\\n\\}`))?.[0] ?? '';
    assert.match(model, /athlete\s+Athlete\s+@relation\([^)]*onDelete:\s*Cascade\)/, name);
  }
});
