// Random histories with a fixed seed, what must always hold, and the shortest history that breaks it.
import { Server } from './server.mjs';
import { CAMPUS, DAY, DOCS, Phone, TWIN } from './phone.mjs';

export function random(seed) { // mulberry32
  return () => { seed = (seed + 0x6d2b79f5) | 0; let t = Math.imul(seed ^ (seed >>> 15), 1 | seed); t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t; return ((t ^ (t >>> 14)) >>> 0) / 4294967296; };
}
const GROUPS = ['competitions', 'settings.schedule', 'settings.safety', CAMPUS, TWIN];

/** `phones`, `fail` (share of requests that fail), `clocks` (phones with a wrong clock), `lateKey`, `restore` (server backup put back). */
export function history(seed, { phones = 2, length = 14, clocks = false, lateKey = false, restore = false } = {}) {
  const r = random(seed), pick = (list) => list[Math.floor(r() * list.length)];
  const kinds = ['add', 'add', 'add', 'remove', 'log', 'log', 'deleteWorkout', 'checkIn', 'sync', 'sync', 'sync', 'sync', 'reset', 'wait', 'wait', 'logOut'];
  if (clocks) kinds.push('clock');
  if (lateKey) kinds.push('keyArrives');
  if (restore) kinds.push('snapshot', 'restore');
  return Array.from({ length }, (_, i) => ({ op: pick(kinds), phone: Math.floor(r() * phones), id: `x${i}`, doc: pick(GROUPS), n: Math.floor(r() * 1e9) }));
}

export async function play(ops, rules, { phones = 2, fail = 0.25, lateKey = false } = {}) {
  let t = Date.parse('2027-01-02T10:00:00Z');
  const server = new Server(() => t), account = await server.newAccount(), keychain = { key: null };
  const all = [];
  for (let i = 0; i < phones; i++) {
    const p = new Phone('ABC'[i], server, { rules, keychain });
    await p.signIn(account);
    all.push(p);
  }
  // Everyone starts from one synced account that already has something in every group.
  for (const doc of GROUPS) all[0].set(doc, `start-${doc}`, 1);
  const entered = new Map(GROUPS.map((doc) => [`start-${doc}`, doc])), deleted = new Map(), unclear = new Set();
  await all[0].backUp();
  t += DAY;
  if (phones > 1) { if (lateKey) all[1].seesKeychain = false; await all[1].backUp(); }

  for (const o of ops) {
    t += 60_000;
    const p = all[o.phone], r = random(o.n);
    for (const q of all) q.net = async () => { t += 200; const x = r(); return x < fail / 2 ? 'lost' : x < fail ? 'answerLost' : 'ok'; };
    const mine = (doc) => Object.keys(p.docs[doc]);
    if (o.op === 'add') { p.set(o.doc, o.id, 1); entered.set(o.id, o.doc); }
    if (o.op === 'remove' && (o.doc === 'competitions' || o.doc === 'settings.schedule') && mine(o.doc).length) { const item = mine(o.doc)[o.n % mine(o.doc).length]; p.remove(o.doc, item); deleted.set(item, o.doc); }
    if (o.op === 'log') { p.log(o.id); entered.set(o.id, 'workouts'); }
    if (o.op === 'deleteWorkout' && p.workouts.size) { const id = [...p.workouts.keys()][o.n % p.workouts.size]; deleted.set(id, 'workouts'); await p.deleteWorkout(id); }
    if (o.op === 'checkIn') { const day = new Date(t).toISOString().slice(0, 10); p.checkIn(day, 3); entered.set(day, 'check-ins'); }
    if (o.op === 'sync') await p.backUp();
    if (o.op === 'reset') {
      const doc = o.n % 2 ? CAMPUS : TWIN;
      // What this phone shows is deleted. What another phone has and this one never saw is nobody's promise.
      for (const item of mine(doc)) deleted.set(item, doc);
      for (const [item, d] of entered) if (d === doc && !deleted.has(item)) unclear.add(item);
      await p.reset(doc);
    }
    if (o.op === 'wait') t += (1 + (o.n % 20)) * DAY;
    if (o.op === 'clock') p.skew = [-2 * DAY, -3_600_000, 0, 3_600_000, 2 * DAY][o.n % 5];
    if (o.op === 'keyArrives') p.seesKeychain = true;
    if (o.op === 'snapshot') server.snapshot();
    if (o.op === 'restore') server.restore();
    if (o.op === 'logOut' && await p.logOut()) { p.net = async () => 'ok'; await p.restoreAccount(account); }
  }
  // Calm: right clocks, a good connection, everybody opens the app a few times. Then a new phone.
  for (const p of all) { p.skew = 0; p.seesKeychain = true; p.net = async () => { t += 200; return 'ok'; }; }
  for (let i = 0; i < 5; i++) for (const p of all) { t += 5 * 3_600_000; await p.backUp(); }
  const fresh = new Phone('New', server, { rules, keychain });
  await fresh.restoreAccount(account);
  const has = (p, item, doc) => (doc === 'workouts' ? p.workouts.has(item) : doc === 'check-ins' ? p.checkIns.has(item) : item in p.docs[doc]);
  const broken = [];
  for (const [item, doc] of entered) if (!deleted.has(item) && !unclear.has(item) && !has(fresh, item, doc)) broken.push({ kind: 'lost', doc, item });
  for (const [item, doc] of deleted) {
    if (has(fresh, item, doc)) broken.push({ kind: 'returned', doc, item });
    else if (all.some((p) => has(p, item, doc))) broken.push({ kind: 'stays on the other phone', doc, item });
  }
  return broken;
}

/** Leaves out steps while the same kind of break is still there. */
export async function shortest(ops, rules, setup, { kind, doc }) {
  const fails = async (list) => (await play(list, rules, setup)).some((b) => b.kind === kind && b.doc === doc);
  for (let again = true; again;) {
    again = false;
    for (let i = 0; i < ops.length; i++) {
      const less = ops.filter((_, j) => j !== i);
      if (await fails(less)) { ops = less; again = true; i--; }
    }
  }
  return ops.map((o) => `${'ABC'[o.phone]}:${o.op}${o.op === 'add' ? ` ${o.doc}` : ''}`).join(' → ');
}

/** How many of `count` histories break, by kind and group. */
export async function count(n, rules, setup, seed = 1) {
  const table = {}, example = {};
  let histories = 0;
  for (let i = 0; i < n; i++) {
    const ops = history(seed * 1e6 + i, setup), broken = await play(ops, rules, setup);
    if (broken.length) histories++;
    for (const key of new Set(broken.map((b) => `${b.kind}: ${b.doc}`))) { table[key] = (table[key] ?? 0) + 1; if (!example[key] || ops.length < example[key].length) example[key] = ops; }
  }
  return { histories, table, example };
}

/** One phone, two accounts after each other, log outs in the middle of a sync. Returns what crossed over or vanished. */
export async function switching(seed, rules) {
  let t = Date.parse('2027-01-02T10:00:00Z');
  const server = new Server(() => t), r = random(seed), keychain = { key: null };
  const p = new Phone('A', server, { rules, keychain });
  const X = await server.newAccount(), Y = await server.newAccount();
  const owner = new Map(), kept = new Set();
  // Both accounts have a twin from before.
  for (const a of [X, Y]) { await p.restoreAccount(a); t += 60_000; p.set(TWIN, `twin-${a}`, 1); await p.backUp(); owner.set(`twin-${a}`, a); await p.logOut(); t += 60_000; }
  kept.add(`twin-${Y}`);
  p.net = async () => 'ok';
  await p.restoreAccount(X);
  const act = [];
  for (let i = 0; i < 4; i++) { const x = r(); act.push(x); if (x < 0.4) { p.set(GROUPS[i], `x${i}`, 1); owner.set(`x${i}`, X); } else if (x < 0.7) { p.log(`x${i}`); owner.set(`x${i}`, X); } else { p.net = async () => 'lost'; await p.reset(TWIN); } }
  // "Log out anyway" at a random point of a running sync; that sync goes on.
  const at = Math.floor(r() * 7);
  let step = 0, left = null;
  p.net = async () => { t += 200; if (step++ === at) { await p.logOut({ anyway: true }); left = true; } return 'ok'; };
  await p.backUp();
  p.net = async () => { t += 200; return 'ok'; };
  if (!left) await p.logOut({ anyway: true });
  await p.restoreAccount(Y);
  await p.backUp();
  const wrong = [];
  const see = (where, item, a) => { if (owner.has(item) && owner.get(item) !== a) wrong.push(`${item} of ${owner.get(item) === X ? 'X' : 'Y'} on ${where}`); };
  for (const doc of DOCS) for (const item of Object.keys(p.docs[doc])) see('the phone of Y', item, Y);
  for (const id of p.workouts.keys()) see('the phone of Y', id, Y);
  for (const id of server.workouts(Y)) see('the server for Y', id, Y);
  for (const item of kept) if (!(item in p.docs[TWIN])) wrong.push("Y's twin is not restored");
  return wrong;
}
