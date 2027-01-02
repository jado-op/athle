// node --test docs/project-zero/issue-24/reset.test.mjs
import assert from 'node:assert/strict';
import test from 'node:test';
import { Phone, Server, ok, run, settle } from './reset-model.mjs';

let t = 0; const tick = () => ++t;
const offline = () => 'lost', answerLost = () => 'answerLost';
function two(rule, a = {}, b = {}) {
  t = 0; const s = new Server(rule), A = new Phone('A', s, a), B = new Phone('B', s, b);
  A.learn('old1'); run(A.sync(tick, ok)); run(B.sync(tick, ok));
  assert.deepEqual([...B.items], ['old1']);
  return { s, A, B };
}
/** Old lessons are nowhere: not on the server, not on a phone that runs this app version. */
function gone(s, phones, items = ['old1']) {
  for (const i of items) {
    if (s.row?.items.includes(i)) return `server has ${i}`;
    for (const p of phones) if (!p.old && p.items.has(i)) return `${p.name} has ${i}`;
  }
  return null;
}
const scenarios = {
  'two online phones': (r) => { const x = two(r); x.A.reset(tick()); settle([x.A, x.B], tick); return gone(x.s, [x.A, x.B]); },
  'second phone has an unsynced lesson': (r) => { const x = two(r); x.B.learn('b'); x.A.reset(tick()); run(x.A.sync(tick, ok)); x.A.learn('new'); run(x.A.sync(tick, ok)); settle([x.B, x.A], tick); return gone(x.s, [x.A, x.B]); },
  'two offline phones, both reset, then new progress': (r) => {
    const x = two(r); x.A.reset(tick()); x.B.reset(tick()); run(x.A.sync(tick, ok)); x.A.learn('new'); run(x.A.sync(tick, ok)); settle([x.B, x.A], tick);
    return gone(x.s, [x.A, x.B]) ?? (x.A.items.has('new') && x.B.items.has('new') ? null : 'new progress lost'); },
  'old app version reconnects': (r) => { const x = two(r, {}, { old: true }); x.A.reset(tick()); run(x.A.sync(tick, ok)); settle([x.B, x.A], tick); return gone(x.s, [x.A, x.B]); },
  'reinstalled or new phone': (r) => { const x = two(r); x.A.reset(tick()); run(x.A.sync(tick, ok)); const C = new Phone('C', x.s); settle([C, x.B, x.A], tick); return gone(x.s, [x.A, x.B, C]); },
  'phone restored from its own backup': (r) => { const x = two(r); const saved = x.A.save(); x.A.reset(tick()); settle([x.A, x.B], tick); x.A.load(saved); settle([x.A, x.B], tick); return gone(x.s, [x.A, x.B]); },
  'log out while the deletion is pending, sign in again': (r) => { const x = two(r); x.A.reset(tick()); run(x.A.sync(tick, offline)); x.A.logOut(); settle([x.A, x.B], tick); return gone(x.s, [x.A, x.B]); },
  'reset while an upload is on its way': (r) => { const x = two(r); x.A.learn('old2'); const g = x.A.sync(tick, ok); g.next(); x.A.reset(tick()); run(g); settle([x.A, x.B], tick); return gone(x.s, [x.A, x.B], ['old1', 'old2']); },
  'other phone uploads between two steps of the reset': (r) => { const x = two(r); x.B.learn('old2'); const g = x.B.sync(tick, ok); g.next(); x.A.reset(tick()); run(x.A.sync(tick, ok)); run(g); settle([x.A, x.B], tick); return gone(x.s, [x.A, x.B]); },
  'encryption key missing on the second phone': (r) => { const x = two(r); x.B.keyless = true; x.A.reset(tick()); run(x.A.sync(tick, ok)); run(x.B.sync(tick, ok)); x.B.keyless = false; settle([x.B, x.A], tick); return gone(x.s, [x.A, x.B]); },
  'answer lost, reset sent twice after new progress elsewhere': (r) => {
    const x = two(r); x.A.reset(tick()); run(x.A.sync(tick, answerLost)); run(x.B.sync(tick, ok)); x.B.learn('new'); run(x.B.sync(tick, ok)); settle([x.A, x.B], tick);
    return gone(x.s, [x.A, x.B]) ?? (x.A.items.has('new') ? null : 'new progress deleted by the retry'); },
  'second phone\'s clock is a day ahead': (r) => { const x = two(r, {}, { skew: 1e6 }); x.B.learn('b'); run(x.B.sync(tick, ok)); run(x.A.sync(tick, ok)); x.A.reset(tick()); settle([x.A, x.B], tick); return gone(x.s, [x.A, x.B], ['old1', 'b']); },
  'server restored from last night\'s backup': (r) => { const x = two(r); x.s.snapshot(); x.A.reset(tick()); settle([x.A, x.B], tick); x.s.restore(); settle([x.A, x.B], tick); return gone(x.s, [x.A, x.B]); },
};
const results = {};
for (const rule of ['today', 'marker', 'generation']) for (const [name, f] of Object.entries(scenarios)) (results[name] ??= {})[rule] = f(rule);
console.log('\nscenario'.padEnd(66), 'today'.padEnd(20), 'marker'.padEnd(20), 'generation');
for (const [n, r] of Object.entries(results)) console.log(n.padEnd(65), ...['today', 'marker', 'generation'].map((k) => (r[k] ?? 'ok').padEnd(20)));

for (const name of Object.keys(scenarios)) test(`generation: ${name}`, () => assert.equal(results[name].generation, null));
test('generation: lessons finished after an unsent reset go when another phone has reset later', () => {
  const x = two('generation'); x.A.reset(tick()); run(x.A.sync(tick, answerLost)); x.A.learn('mid'); // server: 1
  run(x.B.sync(tick, ok)); x.B.reset(tick()); run(x.B.sync(tick, ok)); // server: 2
  settle([x.A, x.B], tick); assert.equal(x.A.generation, 2); assert.ok(!x.A.items.has('mid'));
});
test('today and the marker both let deleted lessons back (the reason for this proposal)', () => {
  assert.ok(Object.values(results).filter((r) => r.today).length > 0);
  assert.ok(Object.values(results).filter((r) => r.marker).length > 0);
});
test('an account on this phone never receives another account\'s pending reset', () => {
  // The pending entry names its account; the app sends it only for that account. Modelled as two servers.
  const s1 = new Server('generation'), s2 = new Server('generation'), p = new Phone('P', s1);
  p.learn('x'); run(p.sync(tick, ok)); p.reset(tick()); const mine = p.pending; p.logOut();
  p.server = s2; p.pending = null; p.learn('y'); run(p.sync(tick, ok));
  assert.deepEqual(s2.row.items, ['y']); assert.equal(s2.generation, 0);
  p.wipe(); p.server = s1; p.pending = mine; run(p.sync(tick, ok)); assert.equal(s1.row, null);
});

function fuzz(rule, seed) {
  let x = seed; const rnd = (n) => { x = (x * 1103515245 + 12345) & 0x7fffffff; return (x >> 8) % n; };
  t = 0; const s = new Server(rule);
  const phones = [new Phone('A', s), new Phone('B', s, { skew: rnd(3) * 500 }), new Phone('C', s, { old: rnd(2) === 0 })];
  const deleted = new Set(), running = new Map(), saved = new Map(); let n = 0;
  const net = () => ['ok', 'ok', 'ok', 'lost', 'answerLost'][rnd(5)];
  for (let i = 0; i < 60; i++) {
    const p = phones[rnd(3)], g = running.get(p);
    switch (rnd(9)) {
      case 0: p.learn('i' + n++); break;
      case 1: case 2: case 3: case 4: if (g) { if (g.next().done) running.delete(p); } else running.set(p, p.sync(tick, net)); break;
      case 5: if (rnd(4) === 0 && !p.old) for (const d of p.reset(tick())) deleted.add(d); break;
      case 6: if (rnd(4) === 0 && !p.pending) saved.set(p, p.save()); break;
      // Not modelled: phone backups made or restored while a reset is still unsent. The server knows nothing of that
      // reset, so nothing outside the phone can honour it (a limit named in the proposal).
      case 7: if (rnd(6) === 0 && saved.has(p) && !p.pending) { p.life = null; running.delete(p); p.load(saved.get(p)); } break;
      case 8: if (rnd(8) === 0) { p.life = null; running.delete(p); p.logOut(); } break;
    }
  }
  for (const g of running.values()) run(g);
  settle(phones, tick);
  return gone(s, phones, [...deleted]);
}
test('generation: 20,000 random histories never bring a deleted lesson back', () => {
  for (let i = 1; i <= 20000; i++) assert.equal(fuzz('generation', i), null, `seed ${i}`);
});
test('the same histories do catch today\'s rule and the marker', () => {
  const bad = (r) => { let c = 0; for (let i = 1; i <= 2000; i++) if (fuzz(r, i)) c++; return c; };
  const a = bad('today'), b = bad('marker'); console.log(`of 2,000 random histories, deleted lessons came back: today ${a}, marker ${b}`);
  assert.ok(a > 0 && b > 0);
});
