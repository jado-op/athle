// Run with tools/data-lifecycle/run.sh. What the numbers mean: docs/technical-excellence/DATA-INTEGRITY.md.
// "before" is the app at 376c191c, "after" the corrections on task/data-integrity, "proposal" what is not built.
import assert from 'node:assert/strict';
import test from 'node:test';
import { count, shortest, switching } from './histories.mjs';
import { CAMPUS, DAY, FIXED, PROPOSED, Phone, SHIPPED, TWIN } from './phone.mjs';
import { Server } from './server.mjs';

const RULES = { before: SHIPPED, after: FIXED, proposal: PROPOSED };
let t;
/** One account, two phones that share a Keychain, one game and one lesson on both. */
async function world(rules, { second = true } = {}) {
  t = Date.parse('2027-01-02T10:00:00Z');
  const server = new Server(() => t), account = await server.newAccount(), keychain = { key: null };
  const make = (name, more = {}) => { const p = new Phone(name, server, { rules, keychain, ...more }); p.net = async () => { t += 100; return p.offline ? 'lost' : 'ok'; }; return p; };
  const A = make('A'), B = make('B');
  await A.signIn(account);
  A.set('competitions', 'old', { on: 'Sat' }); A.set(CAMPUS, 'old', 1);
  await A.backUp();
  if (second) { t += 60_000; await B.restoreAccount(account); }
  return { server, account, keychain, make, A, B };
}
const items = (p, doc) => Object.keys(p.docs[doc]).sort();
const later = (ms = 60_000) => { t += ms; };
const settle = async (...phones) => { for (let i = 0; i < 3; i++) for (const p of phones) { later(5 * 3_600_000); await p.backUp(); } };

/** [name, { before, after, proposal }, play]: what the athlete finds in the end, under each set of rules. */
const scenarios = [
  ['two phones offline, a game added on each', { before: ['from B', 'old'], after: ['from B', 'old'], proposal: ['from A', 'from B', 'old'] }, async ({ A, B }) => {
    A.offline = B.offline = true; A.set('competitions', 'from A', 1); B.set('competitions', 'from B', 1); await A.backUp(); await B.backUp();
    A.offline = B.offline = false; await A.backUp(); later(); await B.backUp(); await settle(A, B); return items(A, 'competitions'); }],
  ['an older offline edit of the same game comes online last', { before: 'Sun (older)', after: 'Sun (older)', proposal: 'Sun (older)' }, async ({ A, B }) => {
    A.offline = true; A.set('competitions', 'old', { on: 'Sun (older)' }); await A.backUp();
    later(DAY); B.set('competitions', 'old', { on: 'Mon (newer)' }); await B.backUp();
    later(DAY); A.offline = false; await A.backUp(); await settle(A, B); return B.docs.competitions.old.on; }],
  ['a game removed on one phone, another added on the other', { before: ['new', 'old'], after: ['new', 'old'], proposal: ['new'] }, async ({ A, B }) => {
    A.remove('competitions', 'old'); B.set('competitions', 'new', 1); await A.backUp(); later(); await B.backUp(); await settle(A, B); return items(A, 'competitions'); }],
  ['Campus reset, the other phone online', { before: ['old'], after: ['old'], proposal: [] }, async ({ A, B }) => { await A.reset(CAMPUS); await settle(B, A); return items(A, CAMPUS); }],
  ['Twin deleted, the other phone online', { before: [], after: [], proposal: [] }, async ({ A, B }) => {
    A.set(TWIN, 'answers', 1); await settle(A, B); await A.reset(TWIN); await settle(B, A); return items(B, TWIN); }],
  ['Twin deleted, the other phone had an unsent answer', { before: [], after: [], proposal: [] }, async ({ A, B }) => {
    A.set(TWIN, 'answers', 1); await settle(A, B); B.offline = true; B.set(TWIN, 'more', 1); await A.reset(TWIN); await A.backUp(); B.offline = false; await settle(B, A); return items(A, TWIN); }],
  ['a workout deleted offline, then a new phone', { before: ['w'], after: [], proposal: [] }, async ({ A, B, account }) => {
    A.log('w'); await A.backUp(); A.offline = true; await A.deleteWorkout('w'); A.offline = false; await settle(A); B.wipeData(); await B.restoreAccount(account); return [...B.workouts.keys()]; }],
  ['a workout edited and deleted before the edit went up', { before: ['w'], after: [], proposal: [] }, async ({ A, server, account }) => {
    A.log('w'); await A.backUp(); A.editWorkout('w', ['s1', 's2']); await A.deleteWorkout('w'); await settle(A); return server.workouts(account); }],
  ['a workout deleted on one phone stays on the other', { before: ['w'], after: ['w'], proposal: ['w'] }, async ({ A, B }) => {
    A.log('w'); await settle(A, B); await A.deleteWorkout('w'); await settle(A, B); return [...B.workouts.keys()]; }],
  ['a workout edited on one phone: what the other shows', { before: ['s1'], after: ['s1'], proposal: ['s1'] }, async ({ A, B }) => {
    A.log('w'); await settle(A, B); A.editWorkout('w', ['s1', 's2']); await settle(A, B); return B.workouts.get('w').sets; }],
  ['the phone\'s clock is two days behind, one game added', { before: ['old'], after: ['new', 'old'], proposal: ['new', 'old'] }, async ({ A }) => {
    A.skew = -2 * DAY; A.set('competitions', 'new', 1); await A.backUp(); return items(A, 'competitions'); }],
  ['the phone\'s clock was two days ahead and is right again', { before: ['new', 'newer', 'old'], after: ['new', 'newer', 'old'], proposal: ['new', 'newer', 'old'] }, async ({ A }) => {
    A.skew = 2 * DAY; A.set('competitions', 'new', 1); await A.backUp(); A.skew = 0; later(); A.set('competitions', 'newer', 1); await A.backUp(); return items(A, 'competitions'); }],
  ['a phone unused for 60 days', { before: [], after: ['missed'], proposal: ['missed'] }, async ({ A, B }) => {
    await B.backUp(); later(20 * DAY); A.log('missed'); await A.backUp(); later(40 * DAY); await B.backUp(); return [...B.workouts.keys()]; }],
  ['a new phone before iCloud Keychain: how many keys there are', { before: 2, after: 1, proposal: 1 }, async ({ make, keychain, account }) => {
    const first = keychain.key, C = make('C'); C.seesKeychain = false; await C.restoreAccount(account); return first === keychain.key ? 1 : 2; }],
  ['pain told on a new phone before the key arrives', { before: ['yesterday'], after: ['today', 'yesterday'], proposal: ['today', 'yesterday'] }, async ({ A, make, keychain, account }) => {
    for (const doc of ['settings.safety', 'settings.mindset', TWIN]) A.set(doc, 'yesterday', 1); // every private group is sealed already, so no phone makes a second key
    await A.backUp(); const first = keychain.key, C = make('C'); C.seesKeychain = false; await C.restoreAccount(account);
    C.set('settings.safety', 'today', 1); await C.backUp(); assert.equal(keychain.key, first); C.seesKeychain = true; await settle(C); return items(C, 'settings.safety'); }],
  ['log out on a phone without the key: does it ask first?', { before: 'deleted without a word', after: 'asks', proposal: 'asks' }, async ({ A, make, account }) => {
    for (const doc of ['settings.safety', 'settings.mindset', TWIN]) A.set(doc, 'yesterday', 1);
    await A.backUp(); const C = make('C'); C.seesKeychain = false; await C.restoreAccount(account); C.set('settings.safety', 'today', 1); return (await C.logOut()) ? 'deleted without a word' : 'asks'; }],
  ['a document over 512 KB, then log out', { before: 'deleted without a word', after: 'asks', proposal: 'asks' }, async ({ A }) => {
    A.set('settings.progress', 'logs', 'x'.repeat(600 * 1024)); A.set('competitions', 'new', 1); return (await A.logOut()) ? 'deleted without a word' : 'asks'; }],
  ['the server is restored from last night: today\'s game', { before: ['new', 'old'], after: ['new', 'old'], proposal: ['new', 'old'] }, async ({ A, B, server }) => {
    server.snapshot(); A.set('competitions', 'new', 1); await settle(A, B); server.restore(); await settle(A, B); return items(B, 'competitions'); }],
  ['the server is restored from last night: today\'s workout on a new phone', { before: [], after: [], proposal: [] }, async ({ A, make, server, account }) => {
    server.snapshot(); A.log('w'); await A.backUp(); server.restore(); await settle(A); const C = make('C'); await C.restoreAccount(account); return [...C.workouts.keys()]; }],
  ['the server is restored from last night: a workout deleted today', { before: ['w'], after: [], proposal: [] }, async ({ A, server, account }) => {
    A.log('w'); await A.backUp(); server.snapshot(); await A.deleteWorkout('w'); server.restore(); await settle(A); return server.workouts(account); }],
];
for (const [name, wanted, play] of scenarios) for (const [label, rules] of Object.entries(RULES)) {
  test(`${label}: ${name}`, async () => assert.deepEqual(await play(await world(rules)), wanted[label]));
}

test('the same workout sent five times is there once', async () => {
  const { A, server, account } = await world(SHIPPED);
  A.log('w', ['s1', 's2']); A.net = async () => 'answerLost';
  for (let i = 0; i < 4; i++) await A.backUp();
  A.net = async () => 'ok'; await A.backUp();
  assert.deepEqual(server.workouts(account), ['w']); assert.equal(server.db.setLog.length, 2);
});

test('logged out from another device in the middle of a sync: nothing on the phone is lost, nothing more goes up', async () => {
  for (const rules of Object.values(RULES)) for (let at = 0; at < 6; at++) {
    const { A, B, server, account } = await world(rules);
    A.set('competitions', 'new', 1); A.log('w'); A.checkIn('2027-01-02', 3);
    let n = 0;
    A.net = async () => {
      if (n++ === at) { const { devices } = (await B.request('GET', '/athlete/devices')); await B.request('DELETE', `/athlete/devices/${devices.find((d) => !d.current).id}`); }
      return 'ok';
    };
    await A.backUp(); await A.backUp();
    await assert.rejects(A.request('GET', '/sync/state'), { status: 401, code: 'signed_out' });
    assert.deepEqual(items(A, 'competitions'), ['new', 'old']); assert.ok(A.workouts.has('w')); assert.ok(A.checkIns.has('2027-01-02'));
    assert.equal(await A.logOut(), false, 'log out asks: not everything may be backed up');
    // The same phone signs in again without being emptied (the app has no such way today): everything arrives.
    A.net = async () => { t += 100; return 'ok'; }; await A.signIn(account); await settle(A);
    assert.ok(server.workouts(account).includes('w')); assert.ok('new' in server.docs(account).competitions);
  }
});

test('a deleted account answers 401 and takes nothing', async () => {
  const { A, server, account } = await world(SHIPPED);
  await server.deleteAccount(account); A.log('w');
  assert.equal(await A.backUp(), false); assert.deepEqual(server.workouts(account), []); assert.ok(A.workouts.has('w'));
});

test('a phone unpacks an old app\'s copy: a name it doesn\'t know in a settings group survives, a new field of a game would not', async () => {
  // settings: every name travels (CloudSync.swift applySettings). Games, sports, profile: fixed fields, rewritten by whoever edits (CompetitionDoc).
  const { A, B } = await world(SHIPPED);
  A.set('settings.schedule', 'schedule.fromANewerApp', 1); A.set('competitions', 'old', { on: 'Sat', fieldOfANewerApp: 1 }); await settle(A, B);
  const oldApp = (game) => ({ on: game.on }); // what an older build decodes and writes again
  B.set('competitions', 'old', oldApp(B.docs.competitions.old)); B.set('settings.schedule', 'x', 1); await settle(B, A);
  assert.ok('schedule.fromANewerApp' in A.docs['settings.schedule']); assert.ok(!('fieldOfANewerApp' in A.docs.competitions.old));
});

const N = Number(process.env.HISTORIES ?? 300);
const setups = {
  'one phone, bad network': { phones: 1 },
  'one phone, wrong clock': { phones: 1, clocks: true },
  'two phones': { phones: 2 },
  'two phones, key arrives late': { phones: 2, lateKey: true },
  'one phone, server restored from a backup': { phones: 1, restore: true },
};
const broken = {};
for (const [setup, options] of Object.entries(setups)) test(`random histories: ${setup}`, async () => {
  for (const [label, rules] of Object.entries(RULES)) {
    const result = await count(N, rules, options);
    (broken[setup] ??= {})[label] = result;
    console.log(`\n${setup}, ${label}: ${result.histories} of ${N} histories break`);
    for (const [key, n] of Object.entries(result.table).sort((a, b) => b[1] - a[1])) {
      const [kind, doc] = key.split(': ');
      console.log(`  ${String(n).padStart(5)}  ${key.padEnd(44)} ${await shortest(result.example[key], rules, options, { kind, doc })}`);
    }
  }
  const { before, after, proposal } = broken[setup];
  assert.ok(before.histories > 0, 'the problem is there');
  assert.ok(after.histories <= before.histories);
  assert.ok(proposal.histories <= after.histories);
  // One phone never loses or brings back anything. With a wrong clock two rare cases are left (about 1 in 1,000): an edit after
  // a lost answer while the clock was ahead, and a new twin written with a clock from before the old one was deleted.
  if (options.phones === 1 && !options.restore) assert.ok(after.histories <= (options.clocks ? N / 100 : 0));
});
test('random log outs in the middle of a sync, another account signs in', async () => {
  const wrong = { before: 0, after: 0 };
  for (const label of ['before', 'after']) for (let i = 0; i < N; i++) if ((await switching(i, RULES[label])).length) wrong[label]++;
  console.log(`\naccount switch: before ${wrong.before}, after ${wrong.after} of ${N}`);
  assert.ok(wrong.before > 0); assert.equal(wrong.after, 0);
});
