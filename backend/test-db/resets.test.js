import assert from 'node:assert/strict';
import { after, before, test } from 'node:test';

import { deleteAccount } from '../src/lib/accountDeletion.js';
import { idHash } from '../src/lib/deletionList.js';
import { resetGroup } from '../src/lib/stateResets.js';
import { replay } from '../src/scripts/replayDeletions.js';
import { account, phone, prisma, serve } from './helpers.js';

const CAMPUS = 'settings.campus';
const DAY = Date.parse('2027-01-01T00:00:00Z');
let server;
before(async () => { server = await serve(); });
after(async () => { await server.close(); await prisma.$disconnect(); });

/** One upload. `at` counts in milliseconds; `reset` left out is an app of today. */
const put = (token, items, at, reset) => server.call(token, 'PUT', '/sync/state', {
  states: { [CAMPUS]: { value: { sealed: JSON.stringify(items) }, updatedAt: new Date(DAY + at).toISOString(), ...(reset === undefined ? {} : { reset }) } },
});
const doReset = (token, number) => server.call(token, 'DELETE', `/sync/state/${CAMPUS}?reset=${number}`);
const open = (doc) => (doc ? { items: JSON.parse(doc.value.sealed), at: Date.parse(doc.updatedAt) - DAY } : null);
const load = async (token) => { const { body } = await server.call(token, 'GET', '/sync/state'); return { number: body.resets[CAMPUS], doc: open(body.states[CAMPUS]) }; };

test('a reset and uploads at the same moment: the old copy never stays', async () => {
  const bad = [];
  for (let round = 0; round < 60; round += 1) {
    const { token } = await phone(await account());
    if (round % 2) await put(token, ['old'], 1, 0); // with and without a document there already
    const answers = await Promise.all([put(token, ['old', 'a'], 2, 0), doReset(token, 1), put(token, ['old', 'b'], 3), put(token, ['old', 'c'], 4, 0)]);
    const now = await load(token);
    if (answers.some((r) => r.status !== 200) || now.number !== 1 || now.doc) bad.push(`${answers.map((r) => r.status)} ${JSON.stringify(now)}`);
  }
  assert.deepEqual(bad, []);
});

test('reading during resets never hands out a copy with another number than its own', async () => {
  const { token } = await phone(await account());
  let done = false;
  const wrong = [];
  const reading = Array.from({ length: 6 }, async () => {
    while (!done) {
      const seen = await load(token);
      if (seen.doc && seen.doc.items[0] !== seen.number) wrong.push(JSON.stringify(seen));
    }
  });
  for (let number = 0; number < 120; number += 1) {
    await put(token, [number], number + 1, number);
    await doReset(token, number + 1);
  }
  done = true;
  await Promise.all(reading);
  assert.deepEqual(wrong, []);
});

test('the same reset several times, at once and after a lost answer, counts once and keeps what came after', async () => {
  const { token } = await phone(await account());
  await put(token, ['old'], 1);
  assert.deepEqual((await Promise.all([1, 2, 3, 4].map(() => doReset(token, 1)))).map((r) => r.body), Array(4).fill({ reset: 1 }));
  await put(token, ['new'], 2, 1);
  assert.deepEqual((await doReset(token, 1)).body, { reset: 1 });
  assert.deepEqual(await load(token), { number: 1, doc: { items: ['new'], at: 2 } });
});

test('an app of today: everything works until the first reset, afterwards only its Campus stays behind', async () => {
  const id = await account();
  const [old, other] = [await phone(id), await phone(await account())];
  await put(other.token, ['theirs'], 1);
  assert.equal((await put(old.token, ['a'], 1)).body.errors, undefined);
  assert.equal((await server.call(old.token, 'DELETE', `/sync/state/${CAMPUS}`)).status, 204);
  assert.equal((await put(old.token, ['b'], 2)).body.errors, undefined, 'its own reset does not end its backup');
  await doReset(old.token, 1);
  const refused = await server.call(old.token, 'PUT', '/sync/state', { states: {
    [CAMPUS]: { value: { sealed: 'x' }, updatedAt: '2027-01-01T05:00:00Z' }, 'settings.schedule': { value: 1, updatedAt: '2027-01-01T05:00:00Z' } } });
  assert.equal(refused.status, 200);
  assert.deepEqual([refused.body.errors, Object.keys(refused.body.states)], [{ [CAMPUS]: 'reset_outdated' }, ['settings.schedule']]);
  assert.deepEqual(await load(other.token), { number: 0, doc: { items: ['theirs'], at: 1 } }, 'another account is untouched');
});

test('deleting the account takes its numbers along', async () => {
  const id = await account();
  await resetGroup(prisma, { athleteId: id, key: CAMPUS, number: 1 });
  assert.equal(await prisma.stateReset.count({ where: { athleteId: id } }), 1);
  await deleteAccount(prisma, id);
  assert.equal(await prisma.stateReset.count({ where: { athleteId: id } }), 0);
});

/** replay() for this account only: other accounts are in use beside it. */
function replayOnly(id, entries) {
  const athlete = { findMany: (q) => prisma.athlete.findMany({ ...q, where: { id } }) };
  return replay(new Proxy(prisma, { get: (db, name) => (name === 'athlete' ? athlete : db[name]) }), entries);
}

/** The server as its backup had it, then the deletion list. */
async function restore(id, number, doc, entries) {
  await prisma.$transaction([
    prisma.stateReset.deleteMany({ where: { athleteId: id } }),
    prisma.syncedState.deleteMany({ where: { athleteId: id } }),
    ...(number ? [prisma.stateReset.create({ data: { athleteId: id, key: CAMPUS, number } })] : []),
    ...(doc ? [prisma.syncedState.create({ data: doc })] : []),
  ]);
  return replayOnly(id, entries);
}
const resetEntries = (id) => prisma.deletionRecord.findMany({
  where: { kind: 'reset_campus', idHash: { in: Array.from({ length: 40 }, (_, n) => idHash(`${id}:${n + 1}`)) } },
});

test('a restored backup from before the resets: the list does them again, and nothing twice', async () => {
  const id = await account();
  const { token } = await phone(id);
  await put(token, ['old'], 1);
  const backup = await prisma.syncedState.findFirst({ where: { athleteId: id } });
  for (const number of [1, 2, 3]) await doReset(token, number);
  await put(token, ['new'], 2, 3);
  const entries = await resetEntries(id);
  assert.equal((await restore(id, 0, backup, entries)).resets, 3);
  assert.deepEqual(await load(token), { number: 3, doc: null });
  await put(token, ['new'], 2, 3); // the phone sends its own again
  assert.equal((await replayOnly(id, entries)).resets, 0);
  assert.deepEqual((await load(token)).doc.items, ['new']);
  // Without the list, a phone that knows the number brings the server up to it in one request.
  await restore(id, 0, backup, []);
  assert.deepEqual((await doReset(token, 3)).body, { reset: 3 });
  assert.deepEqual(await load(token), { number: 3, doc: null });
  // The same guest id signed up again after deleting: resets from before are not theirs.
  await prisma.athlete.update({ where: { id }, data: { createdAt: new Date(Date.now() + 60_000) } });
  assert.equal((await restore(id, 0, backup, entries)).resets, 0);
});

// ---- random histories, the same ones every time. Thousands of them (about five minutes):
//   HISTORIES=3000 npm run test:db -- --test-timeout=900000
const HISTORIES = Number(process.env.HISTORIES ?? 150);

/** The steps of CloudSync.sync for this one document. `today`: the app as it is, without the number. */
class Phone {
  constructor(token, today) { Object.assign(this, { token, today }); this.wipe(); }
  wipe() { this.items = []; this.meta = null; this.number = 0; this.pending = null; this.step = null; }
  save() { return structuredClone({ items: this.items, meta: this.meta, number: this.number }); }
  restore(saved) { this.wipe(); Object.assign(this, structuredClone(saved)); }
  reset() {
    const gone = this.items;
    this.items = []; this.meta = null;
    this.pending ??= this.number + 1;
    return gone;
  }
  /** One request and what the app does with its answer; `lost`: 'request' never arrives, 'answer' never comes back. */
  async next(lost, now) {
    const send = async (f) => { if (lost === 'request') return null; const r = await f(); return lost === 'answer' ? null : r; };
    if (this.step) { // the upload decided at the last step; others may have acted since
      const { at, items, number } = this.step;
      this.step = null;
      const r = await send(() => put(this.token, items, at, this.today ? undefined : number));
      if (!r || this.pending || this.number !== number) return;
      assert.equal(r.status, 200);
      const winner = open(r.body.states[CAMPUS]);
      if (!winner) return;
      if (winner.at > at) this.items = winner.items;
      this.meta = { hash: String(winner.at > at ? winner.items : items), at: winner.at };
      return;
    }
    if (this.pending) {
      const asked = this.pending;
      const r = await send(() => (this.today ? server.call(this.token, 'DELETE', `/sync/state/${CAMPUS}`) : doReset(this.token, asked)));
      if (!r) return;
      if (!this.today) {
        if (r.body.reset !== asked) { this.items = []; this.meta = null; }
        this.number = r.body.reset;
      }
      this.pending = null;
      return;
    }
    const seen = await send(() => load(this.token));
    if (!seen) return;
    if (!this.today && seen.number > this.number) { this.items = []; this.meta = null; this.number = seen.number; }
    if (!this.today && seen.number < this.number) { this.pending = this.number; return; }
    const hash = String(this.items);
    const at = this.meta ? (this.meta.hash === hash ? this.meta.at : now) : null;
    if (seen.doc && (at === null || seen.doc.at > at)) { this.items = seen.doc.items; this.meta = { hash: String(this.items), at: seen.doc.at }; return; }
    if (!seen.doc && !this.items.length) { this.meta = null; return; }
    if (!seen.doc || (at ?? now) > seen.doc.at) this.step = { at: at ?? now, items: [...this.items], number: this.number };
  }
}

/** kinds: one letter a phone, n = sends the number, t = an app of today. Which deleted lessons are where at the end. */
async function history(seed, kinds) {
  let x = seed * 7919 + 1;
  const rnd = (n) => { x = (Math.imul(x, 1103515245) + 12345) & 0x7fffffff; return (x >> 8) % n; };
  const id = await account();
  const { token } = await phone(id);
  const phones = [...kinds].map((k) => new Phone(token, k === 't'));
  const resetters = phones.filter((p) => !p.today || kinds === 'ttt');
  const gone = new Set();
  const saved = new Map();
  let clock = 0; let made = 0; let backup = null;
  for (let i = 0; i < 28; i += 1) {
    const p = phones[rnd(3)];
    clock += 10;
    const what = rnd(20);
    if (what < 4) p.items = [...p.items, `l${made++}`];
    else if (what < 15) await p.next(['', '', '', '', 'request', 'answer'][rnd(6)], clock);
    else if (what < 17) { const r = resetters[rnd(resetters.length)]; for (const item of r.reset()) gone.add(item); }
    else if (what === 17) { if (saved.has(p) && !p.pending) p.restore(saved.get(p)); else if (!p.pending) saved.set(p, p.save()); }
    else if (what === 18) { const { pending } = p; p.wipe(); p.pending = pending; } // log out, in again
    else if (kinds === 'ttt') continue;
    else if (!backup) backup = { number: (await load(token)).number, doc: await prisma.syncedState.findFirst({ where: { athleteId: id } }) };
    else if (rnd(3) === 0) await restore(id, backup.number, backup.doc, await resetEntries(id));
  }
  // Everyone online in the end: each phone syncs until it has nothing left to send, twice round.
  for (let round = 0; round < 2; round += 1) for (const p of phones) do await p.next('', clock += 10); while (p.step || p.pending);
  const { doc } = await load(token);
  const has = (items) => items.some((item) => gone.has(item));
  return { resets: gone.size > 0, server: has(doc?.items ?? []), number: phones.some((p) => !p.today && has(p.items)), today: phones.some((p) => p.today && has(p.items)) };
}

async function histories(kinds, count = HISTORIES) {
  const out = { resets: 0, server: 0, number: 0, today: 0, seeds: [] };
  let seed = 0;
  await Promise.all(Array.from({ length: 16 }, async () => {
    while (seed < count) {
      const mine = seed += 1;
      const r = await history(mine, kinds);
      for (const k of ['resets', 'server', 'number', 'today']) out[k] += r[k] ? 1 : 0;
      if (r.server || r.number) out.seeds.push(mine);
    }
  }));
  return out;
}

test('random histories, phones that send the number: nothing deleted returns', async (t) => {
  const r = await histories('nnn');
  t.diagnostic(`${HISTORIES} histories, ${r.resets} deleted something; back on the server ${r.server}, on a phone ${r.number}`);
  assert.deepEqual([r.server, r.number], [0, 0], `seeds ${r.seeds.slice(0, 10)}`);
  assert.ok(r.resets > HISTORIES / 3);
});

test('random histories with an app of today among them: nothing returns outside that phone', async (t) => {
  const r = await histories('nnt');
  t.diagnostic(`${HISTORIES} histories, ${r.resets} deleted something; back on the server ${r.server}, on a phone that sends the number ${r.number}; the app of today still shows it itself in ${r.today}`);
  assert.deepEqual([r.server, r.number], [0, 0], `seeds ${r.seeds.slice(0, 10)}`);
});

test('random histories, only apps of today: deleted lessons do return (why the number exists)', async (t) => {
  const r = await histories('ttt');
  t.diagnostic(`${HISTORIES} histories, ${r.resets} deleted something; back on the server ${r.server}`);
  assert.ok(r.server > 0);
});
