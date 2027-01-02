// Executable model of "Reset Campus" across phones (#24). Not production code.
// It mirrors the steps of CloudSync.sync (app/Shared/Sources/CloudSync.swift) and the rules of
// backend/src/routes/state.js for the one document that matters, settings.campus, and lets steps of several
// phones interleave, answers get lost, clocks differ, phones be restored from backup or run an old app.
//
//   rule 'today'      the reset deletes the server row (what ships now)
//   rule 'marker'     plus the dated marker "Delete twin" uses
//   rule 'generation' the proposal: the server owns a number per account and scope; a reset raises it, a write
//                     must name the current one, a phone behind it clears its copy first
//
// An item is one finished lesson. Every item is unique, so learning the same lesson again after a reset is new.

export class Server {
  constructor(rule) { this.rule = rule; this.row = null; this.marker = null; this.generation = 0; this.backup = null; }
  get() { return { row: this.row && { ...this.row }, marker: this.marker, generation: this.rule === 'generation' ? this.generation : undefined }; }
  // state.js PUT: newer time wins; the answer is the stored copy.
  put(items, at, generation) {
    if (this.rule === 'generation' && (generation ?? 0) !== this.generation) return this.row && { ...this.row };
    if (!this.row || this.row.at < at) this.row = { items: [...items], at };
    return { ...this.row };
  }
  delete() { this.row = null; }
  mark(at) { this.marker = at; }
  // One transaction. A stale base changes nothing; the answer always names the current generation.
  reset(base) {
    if (base === this.generation) { this.generation += 1; this.row = null; }
    return this.generation;
  }
  snapshot() { this.backup = JSON.stringify([this.row, this.marker, this.generation]); }
  restore() { if (this.backup) [this.row, this.marker, this.generation] = JSON.parse(this.backup); }
}

export class Phone {
  constructor(name, server, { old = false, skew = 0 } = {}) {
    Object.assign(this, { name, server, old, skew, online: true, keyless: false });
    this.wipe();
  }
  wipe() { this.items = new Set(); this.meta = null; this.generation = 0; this.pending = null; this.markerDue = null; }
  // Which rule this app version follows: an old app only ever does what ships today.
  get rule() { return this.old ? 'today' : this.server.rule; }
  learn(item) { this.items.add(item); }
  hash() { return [...this.items].sort().join(); }
  reset(now) {
    const gone = [...this.items];
    if (this.rule === 'generation') this.pending ??= { base: this.generation }; // written before anything is cleared
    else { this.pending = { base: 0 }; if (this.rule === 'marker') this.markerDue = now + this.skew; }
    this.items = new Set(); this.meta = null;
    return gone;
  }
  save() { return JSON.stringify([[...this.items], this.meta, this.generation, this.pending, this.markerDue]); }
  load(s) { const [i, m, g, p, d] = JSON.parse(s); Object.assign(this, { items: new Set(i), meta: m, generation: g, pending: p, markerDue: d }); }
  // Log out: the app wipes everything. The proposal keeps the pending reset (account + number, no content).
  logOut() { const p = this.rule === 'generation' ? this.pending : null; this.wipe(); this.pending = p; }

  // One sync as a generator: every `yield` is an await in the app, where others may act. `net()` decides whether
  // the request reaches the server and whether its answer comes back.
  * sync(clock, net) {
    const s = this.server;
    const call = (f) => { const n = net(this); if (n === 'lost') return { fail: true }; const v = f(); return n === 'answerLost' ? { fail: true } : { v }; };
    const life = this.life = {}; // a new sync (or a wipe) makes an older one stop
    if (this.pending) {
      if (this.rule === 'generation') {
        const r = call(() => s.reset(this.pending.base)); yield;
        if (this.life !== life || r.fail) return;
        // Lessons finished since this reset are kept only when it is the latest one. More than one step ahead means
        // another phone reset later, and those lessons may be among what it deleted.
        if (r.v > this.pending.base + 1) { this.items = new Set(); this.meta = null; }
        this.pending = null; this.generation = r.v;
      } else {
        const r = call(() => s.delete()); yield;
        if (this.life !== life || r.fail) return;
        this.pending = null;
      }
    }
    if (this.markerDue != null) {
      const r = call(() => s.mark(this.markerDue)); yield;
      if (this.life !== life || r.fail) return;
      this.markerDue = null;
    }
    const r = call(() => s.get()); yield;
    if (this.life !== life || r.fail) return;
    const remote = r.v;
    if (this.rule === 'generation') {
      if (this.pending) return; // reset while the answer was on its way: next sync
      if (remote.generation > this.generation) { this.items = new Set(); this.meta = null; this.generation = remote.generation; }
      else if (remote.generation < this.generation) { this.pending = { base: remote.generation }; return; } // server restored from a backup
    }
    if (this.rule === 'marker' && remote.marker != null && !remote.row && (this.meta?.at ?? -1) < remote.marker) { this.items = new Set(); this.meta = null; }
    const now = clock() + this.skew, hash = this.hash();
    if (this.keyless) return; // sealed groups are skipped without the key, the number above still applied
    if (!remote.row && !this.items.size) { this.meta = null; return; }
    const stamp = this.meta ? (this.meta.hash === hash ? this.meta.at : now) : null;
    if (remote.row && (stamp == null || remote.row.at > stamp)) { this.items = new Set(remote.row.items); this.meta = { hash: this.hash(), at: remote.row.at }; return; }
    const at = stamp ?? now;
    if (remote.row && at <= remote.row.at) { this.meta = { hash, at }; return; }
    const sent = [...this.items], generation = this.generation;
    const w = call(() => s.put(sent, at, this.rule === 'generation' ? generation : undefined)); yield;
    if (this.life !== life || w.fail) return;
    if (this.rule === 'generation' && (this.pending || this.generation !== generation)) return;
    if (!w.v) return;
    if (w.v.at > at) { this.items = new Set(w.v.items); this.meta = { hash: this.hash(), at: w.v.at }; }
    else this.meta = { hash: [...sent].sort().join(), at: w.v.at };
  }
}

export const run = (gen) => { for (const _ of gen); };
export const ok = () => 'ok';
/** Everyone online, calm network, a few rounds: what the athlete sees in the end. */
export function settle(phones, tick) { for (let i = 0; i < 5; i++) for (const p of phones) { run(p.sync(tick, ok)); } }
