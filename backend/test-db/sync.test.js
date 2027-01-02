import assert from 'node:assert/strict';
import { after, before, test } from 'node:test';

import { account, phone, prisma, serve, uuid } from './helpers.js';

let server;
before(async () => { server = await serve(); });
after(async () => { await server.close(); await prisma.$disconnect(); });

const set = (setIndex, more = {}) => ({ clientId: uuid(), itemSlug: 'push-up', setIndex, reps: 10, ...more });
const workout = (more = {}) => ({ clientId: uuid(), startedAt: '2027-01-02T10:00:00Z', endedAt: '2027-01-02T10:30:00Z', minutes: 30, sessionRPE: 6, source: 'PHONE', ...more });
const doc = (value, updatedAt) => ({ states: { 'settings.schedule': { value, updatedAt } } });

test('two phones saving the same document at once: the newer one always wins', async () => {
  let wrong = 0;
  for (let round = 0; round < 25; round += 1) {
    const id = await account();
    const [a, b] = [await phone(id), await phone(id)];
    await server.call(a.token, 'PUT', '/sync/state', doc('first', '2027-01-01T08:00:00Z'));
    await Promise.all([
      server.call(a.token, 'PUT', '/sync/state', doc('newer', '2027-01-01T10:00:00Z')),
      server.call(b.token, 'PUT', '/sync/state', doc('older', '2027-01-01T09:00:00Z')),
      server.call(b.token, 'PUT', '/sync/state', doc('older', '2027-01-01T09:00:00Z')),
    ]);
    const row = await prisma.syncedState.findFirst({ where: { athleteId: id } });
    if (row.value !== 'newer') wrong += 1;
  }
  assert.equal(wrong, 0, `${wrong} of 25 rounds kept the older document`);
});

test('two phones creating a document at once: both get an answer and the newer one stays', async () => {
  const bad = [];
  for (let round = 0; round < 25; round += 1) {
    const id = await account();
    const [a, b] = [await phone(id), await phone(id)];
    const answers = await Promise.all([
      server.call(a.token, 'PUT', '/sync/state', doc('newer', '2027-01-01T10:00:00Z')),
      server.call(b.token, 'PUT', '/sync/state', doc('older', '2027-01-01T09:00:00Z')),
    ]);
    const row = await prisma.syncedState.findFirst({ where: { athleteId: id } });
    if (answers.some((r) => r.status !== 200) || row.value !== 'newer') bad.push(`${answers.map((r) => r.status)} ${row.value}`);
  }
  assert.deepEqual(bad, []);
});

test('a workout is saved whole or not at all', async () => {
  const [mine, other] = [await phone(await account()), await phone(await account())];
  const taken = set(0);
  assert.equal((await server.call(other.token, 'POST', '/sync/sessions', { session: workout(), sets: [taken] })).status, 200);
  // The second set carries an id that belongs to someone else, so the write is refused.
  const refused = await server.call(mine.token, 'POST', '/sync/sessions', { session: workout(), sets: [set(0), { ...taken }, set(2)] });
  assert.equal(refused.status, 409);
  const { body } = await server.call(mine.token, 'GET', '/sync/sessions');
  assert.deepEqual(body.sessions.map((s) => s.sets.length), [], 'no half workout for the other phone to restore');
});

test('a phone restoring while a workout is being saved never sees part of it', async () => {
  const id = await account();
  const [a, b] = [await phone(id), await phone(id)];
  const seen = new Set();
  for (let round = 0; round < 5; round += 1) {
    const session = workout();
    const sets = Array.from({ length: 60 }, (_, i) => set(i));
    let done = false;
    const saving = server.call(a.token, 'POST', '/sync/sessions', { session, sets }).finally(() => { done = true; });
    while (!done) {
      const { body } = await server.call(b.token, 'GET', '/sync/sessions');
      const row = body.sessions.find((s) => s.clientId === session.clientId);
      if (row) seen.add(row.sets.length);
    }
    assert.equal((await saving).status, 200);
  }
  seen.delete(60);
  assert.equal(seen.size, 0, `numbers of sets seen in unfinished saves: ${[...seen].slice(0, 8)}`);
});

test('the same workout sent three times at once is one workout, and every one is answered', async () => {
  const bad = [];
  for (let round = 0; round < 15; round += 1) {
    const a = await phone(await account());
    const payload = { session: workout(), sets: [set(0), set(1), set(2)] };
    const answers = await Promise.all([1, 2, 3].map(() => server.call(a.token, 'POST', '/sync/sessions', payload)));
    const { body } = await server.call(a.token, 'GET', '/sync/sessions');
    if (answers.some((r) => r.status !== 200) || body.sessions.length !== 1 || body.sessions[0].sets.length !== 3) bad.push(`${answers.map((r) => r.status)}`);
  }
  assert.deepEqual(bad, []);
});

test('the same check-in sent three times at once is one check-in, and every one is answered', async () => {
  const bad = [];
  for (let round = 0; round < 15; round += 1) {
    const a = await phone(await account());
    const checkIn = { clientId: uuid(), date: '2027-01-02', sleepQuality: 3, soreness: 2, energy: 4, stress: 2 };
    const answers = await Promise.all([1, 2, 3].map(() => server.call(a.token, 'POST', '/sync/checkins', { checkIn })));
    if (answers.some((r) => r.status !== 200)) bad.push(`${answers.map((r) => r.status)}`);
  }
  assert.deepEqual(bad, []);
});

test('deleting a workout twice at once, and somebody else\'s, is always answered', async () => {
  const [a, other] = [await phone(await account()), await phone(await account())];
  const setIds = [];
  for (let round = 0; round < 10; round += 1) {
    const session = workout();
    const sets = [set(0), set(1)];
    setIds.push(...sets.map((s) => s.clientId));
    await server.call(a.token, 'POST', '/sync/sessions', { session, sets });
    assert.equal((await server.call(other.token, 'DELETE', `/sync/sessions/${session.clientId}`)).status, 204);
    assert.equal((await server.call(a.token, 'GET', '/sync/sessions')).body.sessions.length, 1, 'not theirs to delete');
    const answers = await Promise.all([1, 2, 3].map(() => server.call(a.token, 'DELETE', `/sync/sessions/${session.clientId}`)));
    assert.deepEqual(answers.map((r) => r.status), [204, 204, 204]);
    assert.equal((await server.call(a.token, 'GET', '/sync/sessions')).body.sessions.length, 0);
  }
  assert.equal(setIds.length, 20);
  assert.equal(await prisma.setLog.count({ where: { clientId: { in: setIds } } }), 0, 'the sets went with their workout');
});

test('a check-in sent again under another day moves, and never blocks the queue', async () => {
  const a = await phone(await account());
  const checkIn = { clientId: uuid(), date: '2027-01-02', sleepQuality: 3, soreness: 2, energy: 4, stress: 2 };
  for (const date of ['2027-01-02', '2027-01-03', '2027-01-03']) assert.equal((await server.call(a.token, 'POST', '/sync/checkins', { checkIn: { ...checkIn, date } })).status, 200);
  assert.deepEqual((await server.call(a.token, 'GET', '/sync/checkins')).body.checkIns.map((c) => c.date), ['2027-01-03']);
});

test('two workouts naming the same Watch workout in one account: both are kept, one is linked', async () => {
  const a = await phone(await account());
  const healthKitWorkoutId = uuid();
  for (let i = 0; i < 2; i += 1) assert.equal((await server.call(a.token, 'POST', '/sync/sessions', { session: workout({ healthKitWorkoutId }), sets: [set(0)] })).status, 200);
  const { body } = await server.call(a.token, 'GET', '/sync/sessions');
  assert.deepEqual(body.sessions.map((s) => s.healthKitWorkoutId).sort(), [healthKitWorkoutId, null].sort());
});

test('two uploads meeting on one id at the same moment: kept without the link, or refused, never an error', async () => {
  const a = await phone(await account());
  for (let round = 0; round < 10; round += 1) {
    const healthKitWorkoutId = uuid();
    const linked = await Promise.all([1, 2].map(() => server.call(a.token, 'POST', '/sync/sessions', { session: workout({ healthKitWorkoutId }), sets: [set(0)] })));
    assert.deepEqual(linked.map((r) => r.status), [200, 200]);
    const rows = (await server.call(a.token, 'GET', '/sync/sessions')).body.sessions;
    assert.equal(rows.filter((r) => r.healthKitWorkoutId === healthKitWorkoutId).length, 1, 'linked once');
    assert.equal(rows.length, round * 3 + 2, 'both workouts kept');
    const shared = set(0);
    const both = await Promise.all([1, 2].map(() => server.call(a.token, 'POST', '/sync/sessions', { session: workout(), sets: [shared] })));
    assert.deepEqual(both.map((r) => r.status).sort(), [200, 409]);
  }
});

test('two workouts with the same set ids in opposite order never block each other', async () => {
  const a = await phone(await account());
  for (let round = 0; round < 15; round += 1) {
    const shared = Array.from({ length: 60 }, (_, i) => set(i));
    const both = await Promise.all([shared, [...shared].reverse()].map((sets) => server.call(a.token, 'POST', '/sync/sessions', { session: workout(), sets })));
    assert.deepEqual(both.map((r) => r.status).sort(), [200, 409]);
  }
});

test('one Watch workout in two accounts (a shared phone, a new account beside the old): both are saved', async () => {
  const healthKitWorkoutId = uuid();
  const [one, two] = [await phone(await account()), await phone(await account())];
  assert.equal((await server.call(one.token, 'POST', '/sync/sessions', { session: workout({ healthKitWorkoutId }), sets: [set(0)] })).status, 200);
  const second = await server.call(two.token, 'POST', '/sync/sessions', { session: workout({ healthKitWorkoutId }), sets: [set(0)] });
  assert.equal(second.status, 200, 'an error here comes back at every retry, and the workout is never backed up');
  assert.equal((await server.call(two.token, 'GET', '/sync/sessions')).body.sessions.length, 1);
  assert.equal((await server.call(one.token, 'GET', '/sync/sessions')).body.sessions[0].healthKitWorkoutId, healthKitWorkoutId, 'the first one keeps its link');
});
