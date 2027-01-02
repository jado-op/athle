// One phone: the app's storage and sync rules, ported from Swift by hand. Line numbers: app/Shared/Sources at 376c191c.
// A document is { item: value }; the app replaces whole documents, so what an item is makes no difference to the rules.
//
// `rules` switches the corrections on, so both sides can be compared:
//   ownEdit        an edit on top of the copy this phone last synced is always newer, whatever its clock says
//   deletions      a deleted workout is queued until the server confirms it, and deleted again if the server still sends it
//   oneKey         no new backup key while any document on the server is sealed
//   pullFromLast   workouts are fetched back to two weeks before the last fetch, not two weeks before now
//   leftOut        log out knows when a document could not be backed up
//   sending        what was uploaded is noted before it goes, so an upload whose answer got lost is known as this phone's own
//   waitsForKey    what was written while the key was missing is joined with the backup once it can be read
//   guarded        a sync that was still sending a Twin deletion when the athlete logged out writes nothing afterwards
// Proposals, not built:
//   threeWay       the last synced copy is kept on the phone; two phones' changes are joined item by item
//   generation     #24: the server numbers each reset of Campus or Twin, a write must name the current number
import { isSealedEnvelope } from './server.mjs';

export const SHIPPED = {};
export const FIXED = { ownEdit: true, deletions: true, oneKey: true, pullFromLast: true, leftOut: true, guarded: true, sending: true, waitsForKey: true };
export const PROPOSED = { ...FIXED, threeWay: true, generation: true };

export const DAY = 86_400_000;
export const SEALED = new Set(['settings.mindset', 'settings.safety', 'settings.academyTwin', 'settings.campus']); // CloudSeal.swift:16
export const TWIN = 'settings.academyTwin', CAMPUS = 'settings.campus', MARKER = 'deleted.academyTwin'; // CloudSync.swift:603, 618-619
const RESETS = [TWIN, CAMPUS];
export const DOCS = ['profile', 'sports', 'competitions', 'settings.app', 'settings.schedule', 'settings.progress', ...SEALED]; // CloudSync.swift:413
const hash = (doc) => JSON.stringify(Object.entries(doc).sort(([a], [b]) => (a < b ? -1 : 1)));
let keys = 0;

export class Offline extends Error {}

export class Phone {
  /** `keychain`: the athlete's iCloud Keychain, { key }, shared by their phones. `sees: false`: it hasn't arrived here yet. */
  constructor(name, server, { rules = SHIPPED, keychain = { key: null }, skew = 0 } = {}) {
    Object.assign(this, { name, server, rules, keychain, skew, seesKeychain: true, token: null, account: null });
    this.net = async () => 'ok'; // 'ok' | 'lost' (never arrives) | 'answerLost' (arrives, the answer doesn't)
    this.wipeData();
  }
  now() { return this.server.clock() + this.skew; }

  // LocalWipe.swift:95-132: rows, token and every setting.
  wipeData() {
    this.life = {};
    this.docs = Object.fromEntries(DOCS.map((d) => [d, {}]));
    this.meta = {}; this.base = {}; this.generations = {}; this.resets = {};
    this.pendingDeletes = []; this.twinDeletedAt = null; this.twinMarkerDone = 0;
    this.workouts = new Map(); this.checkIns = new Map();
    this.discarded = []; this.workoutDeletes = []; this.lastPull = null; this.leftOut = [];
    this.sending = {}; this.waiting = new Set();
    this.token = null;
  }

  async signIn(account) { this.account = account; this.token = await this.server.signIn(account); }

  // --- what the athlete does
  set(doc, item, value) { this.docs[doc] = { ...this.docs[doc], [item]: value }; }
  remove(doc, item) { const { [item]: _, ...rest } = this.docs[doc]; this.docs[doc] = rest; }
  log(id, sets = ['s1'], startedAt = this.now()) { this.workouts.set(id, { startedAt, sets, syncedAt: null }); }
  editWorkout(id, sets) { Object.assign(this.workouts.get(id), { sets, syncedAt: null }); } // SessionEditView.swift:396
  // SessionHistoryView.swift:107-127
  async deleteWorkout(id) {
    const wasBackedUp = this.workouts.get(id).syncedAt != null;
    this.discarded.push(id); this.workouts.delete(id);
    if (this.rules.deletions) this.workoutDeletes.push(id);
    if (!this.token || (!wasBackedUp && !this.rules.deletions)) return;
    try { await this.request('DELETE', `/sync/sessions/${id}`); this.workoutDeletes = this.workoutDeletes.filter((x) => x !== id); } catch { /* best effort */ }
  }
  checkIn(day, value) { const c = this.checkIns.get(day); this.checkIns.set(day, { clientId: c?.clientId ?? `${this.name}-${day}-${value}`, value, syncedAt: null }); } // CheckInStore.swift:40-50
  // CloudSync.swift:593-643
  async reset(doc) {
    this.docs[doc] = {}; delete this.meta[doc]; delete this.base[doc]; delete this.sending[doc]; this.waiting.delete(doc);
    if (this.rules.generation) { this.resets[doc] ??= this.generations[doc] ?? 0; return; }
    if (doc === TWIN) this.twinDeletedAt = this.now();
    if (!this.pendingDeletes.includes(doc)) this.pendingDeletes.push(doc);
    if (!this.token) return;
    try { await this.request('DELETE', `/sync/state/${doc}`); this.pendingDeletes = this.pendingDeletes.filter((x) => x !== doc); } catch { /* next sync */ }
  }

  // --- the network
  /** `token`: read once when a sync starts, like the app; a log out in between doesn't change it. */
  async request(method, url, body, token = this.token) {
    const fate = await this.net(method, url);
    if (fate === 'lost' || !token) throw new Offline();
    const answer = await this.server.call(token, method, url, body);
    if (fate === 'answerLost') throw new Offline();
    if (answer.status >= 300) throw Object.assign(new Error(`${method} ${url}: ${answer.status} ${answer.body?.error}`), { status: answer.status, code: answer.body?.error });
    return answer.body;
  }

  // --- the key (CloudSeal.swift:68-95). "Sealed" here only names the key; no real encryption is needed to model who can read what.
  key(create) {
    if (this.seesKeychain && this.keychain.key) return (this.ownKey = this.keychain.key);
    if (this.ownKey) return this.ownKey;
    if (!create) return null;
    this.ownKey = `key-${++keys}`;
    // Assumption, needs two devices to prove: a second key under the same Keychain name replaces the first everywhere.
    this.keychain.key = this.ownKey; this.seesKeychain = true;
    return this.ownKey;
  }
  seal(doc, key) { return { sealed: JSON.stringify([key, doc]) }; }
  open(value, key) { const [k, doc] = JSON.parse(value.sealed); return k === key ? doc : null; }

  // MainTabView.swift:393-412
  async backUp() {
    if (!this.token) return false;
    await this.drainWorkouts(); await this.drainCheckIns();
    const reached = await this.sync();
    if (reached) await this.pullRows(false);
    return reached;
  }

  // SyncQueue.swift:29-79
  async drainWorkouts() {
    let failed = 0;
    const token = this.token, life = this.life;
    for (const [id, w] of [...this.workouts]) {
      if (w.syncedAt != null || this.workouts.get(id) !== w) continue;
      const sent = JSON.stringify(w.sets);
      try {
        await this.request('POST', '/sync/sessions', {
          session: { clientId: id, startedAt: new Date(w.startedAt).toISOString(), endedAt: new Date(w.startedAt + 3_600_000).toISOString(), minutes: 60, source: 'PHONE' },
          sets: w.sets.map((s, i) => ({ clientId: `${id}/${s}`, itemSlug: 'squat', setIndex: i })),
        }, token);
        if (this.life === life && this.workouts.get(id) === w && JSON.stringify(w.sets) === sent) w.syncedAt = this.now();
      } catch { failed++; }
    }
    return failed;
  }
  // SyncQueue.swift:81-121
  async drainCheckIns() {
    let failed = 0;
    const token = this.token, life = this.life;
    for (const [day, c] of [...this.checkIns]) {
      if (c.syncedAt != null || this.life !== life) continue;
      const sent = c.value;
      try { await this.request('POST', '/sync/checkins', { checkIn: { clientId: c.clientId, date: day, sleepQuality: 3, soreness: 1, energy: c.value, stress: 2 } }, token); if (c.value === sent) c.syncedAt = this.now(); } catch { failed++; }
    }
    return failed;
  }

  // CloudSync.swift:66-239
  async sync() {
    if (!this.token) return false;
    const life = this.life;
    const gone = () => this.life !== life;
    const token = this.token, ask = (method, url, body) => this.request(method, url, body, token);
    try {
      if (this.rules.deletions) for (const id of [...this.workoutDeletes]) { try { await ask('DELETE', `/sync/sessions/${id}`); } catch { break; } if (gone()) return false; this.workoutDeletes = this.workoutDeletes.filter((x) => x !== id); } // never holds up the backup
      for (const doc of [...this.pendingDeletes]) { await ask('DELETE', `/sync/state/${doc}`); this.pendingDeletes = this.pendingDeletes.filter((x) => x !== doc); } // :74-85
      if (this.twinDeletedAt != null) { // :88-97
        const at = this.twinDeletedAt;
        await ask('PUT', '/sync/state', { states: { [MARKER]: { value: { at }, updatedAt: new Date(at).toISOString() } } });
        if (this.rules.guarded && gone()) return false;
        this.twinDeletedAt = null; this.twinMarkerDone = Math.max(this.twinMarkerDone, at);
      }
      // Proposal #24. The endpoint doesn't exist yet: it is modelled on the same stored rows.
      if (this.rules.generation) for (const doc of Object.keys(this.resets)) {
        if (await this.net('POST', '/sync/reset') !== 'ok') throw new Offline();
        const n = proposalReset(this.server, this.account, doc, this.resets[doc]);
        if (n > this.resets[doc] + 1) { this.docs[doc] = {}; delete this.meta[doc]; delete this.base[doc]; }
        delete this.resets[doc]; this.generations[doc] = n;
      }
      const remote = Object.fromEntries(Object.entries((await ask('GET', '/sync/state')).states).map(([k, d]) => [k, { value: d.value, at: Date.parse(d.updatedAt) }]));
      if (gone()) return false;
      if (this.rules.generation) for (const doc of RESETS) {
        const theirs = generation(this.server, this.account, doc), mine = this.generations[doc] ?? 0;
        if (theirs > mine && this.resets[doc] == null) { this.docs[doc] = {}; delete this.meta[doc]; delete this.base[doc]; this.generations[doc] = theirs; }
        else if (theirs < mine && this.resets[doc] == null) { this.resets[doc] = theirs; } // the server came back from a backup
      }
      if (!this.rules.generation && remote[MARKER] && remote[MARKER].at - this.twinMarkerDone > 10) { // :109-116
        if ((this.meta[TWIN]?.at ?? 0) < remote[MARKER].at) { this.docs[TWIN] = {}; delete this.meta[TWIN]; delete this.base[TWIN]; }
        this.twinMarkerDone = remote[MARKER].at;
      }
      const twinGone = Math.max(this.twinDeletedAt ?? 0, this.twinMarkerDone);
      const anySealed = Object.values(remote).some((d) => isSealedEnvelope(d.value));
      const push = {}, leftOut = this.workoutDeletes.length ? ['workouts'] : [], now = this.now();
      for (const doc of DOCS) { // :121-172
        if (this.resets[doc] != null) continue;
        const local = this.docs[doc], empty = Object.keys(local).length === 0;
        let stored = remote[doc], key = null;
        if (SEALED.has(doc)) {
          key = this.key(!(this.rules.oneKey ? anySealed : stored && isSealedEnvelope(stored.value)));
          const plain = key && stored ? this.open(stored.value, key) : null;
          if (!key || (stored && !plain)) { if (!this.meta[doc]) this.waiting.add(doc); if (!empty && this.meta[doc]?.hash !== hash(local)) leftOut.push(doc); continue; }
          if (stored) stored = { value: plain, at: stored.at };
        }
        if (doc === TWIN && stored && stored.at <= twinGone) stored = null; // :143
        if (key && !stored && empty) { delete this.meta[doc]; continue; } // :145
        if (this.rules.waitsForKey && stored && this.waiting.has(doc) && !empty) { // GuestMerge.merged: both, the account's first
          this.docs[doc] = { ...local, ...stored.value };
          push[doc] = { doc: this.docs[doc], at: Math.max(now, stored.at + 10), key };
          continue;
        }
        const own = this.sending[doc];
        if (this.rules.sending && own && stored && Math.abs(stored.at - own.at) <= 1) { this.meta[doc] = { hash: hash(own.doc), at: stored.at }; this.base[doc] = own.doc; delete this.sending[doc]; }
        const known = this.meta[doc], mine = hash(local), edited = known && known.hash !== mine;
        if (this.rules.threeWay && stored && known && edited && stored.at > known.at) {
          this.docs[doc] = threeWay(this.base[doc] ?? {}, local, stored.value);
          push[doc] = { doc: this.docs[doc], at: Math.max(now, stored.at + 10), key };
          continue;
        }
        let stamp = known ? (edited ? now : known.at) : null; // :157 — the time of this sync, not of the edit
        if (this.rules.ownEdit && edited && stored && stored.at <= known.at) stamp = Math.max(now, stored.at + 10);
        if (stored && (stamp == null || stored.at > stamp)) this.take(doc, stored); // :158-161
        else if (stamp != null ? !stored || stamp > stored.at : !stored) push[doc] = { doc: local, at: stamp ?? now, key }; // :162
        else if (stamp != null) this.meta[doc] = { hash: mine, at: stamp };
      }
      this.leftOut = leftOut;
      if (Object.keys(push).length === 0) return true;
      const sent = Object.fromEntries(Object.entries(push).map(([doc, p]) => [doc, { value: p.key ? this.seal(p.doc, p.key) : p.doc, updatedAt: new Date(p.at).toISOString() }]));
      const numbers = { ...this.generations };
      if (this.rules.generation) for (const doc of RESETS) if (sent[doc] && (this.generations[doc] ?? 0) !== generation(this.server, this.account, doc)) delete sent[doc];
      if (Object.keys(sent).length === 0) return true;
      for (const doc of Object.keys(sent)) this.sending[doc] = { at: Date.parse(sent[doc].updatedAt), doc: push[doc].doc };
      const answer = (await ask('PUT', '/sync/state', { states: sent })).states;
      if (gone()) return false;
      for (const [doc, p] of Object.entries(push)) { // :205-228
        if (this.rules.generation && RESETS.includes(doc) && (this.resets[doc] != null || (numbers[doc] ?? 0) !== (this.generations[doc] ?? 0))) continue;
        if (!answer[doc]) { this.leftOut.push(doc); continue; }
        if (doc === TWIN && p.at <= Math.max(this.twinDeletedAt ?? 0, this.twinMarkerDone)) { delete this.meta[doc]; if (!this.pendingDeletes.includes(doc)) this.pendingDeletes.push(doc); continue; }
        const at = Date.parse(answer[doc].updatedAt);
        delete this.sending[doc]; this.waiting.delete(doc);
        if (at - p.at > 1) { const value = p.key ? this.open(answer[doc].value, p.key) : answer[doc].value; if (value) this.take(doc, { value, at }); } else { this.meta[doc] = { hash: hash(p.doc), at }; this.base[doc] = p.doc; }
      }
      return true;
    } catch (err) {
      if (err instanceof Offline || err.status) return false;
      throw err;
    }
  }
  take(doc, stored) { this.docs[doc] = structuredClone(stored.value); this.meta[doc] = { hash: hash(this.docs[doc]), at: stored.at }; this.base[doc] = structuredClone(stored.value); }

  // CloudSync.swift:254-306
  async pullRows(full) {
    const now = this.now();
    if (!full && this.lastPull != null && now - this.lastPull < 4 * 3_600_000) return;
    const from = this.rules.pullFromLast ? Math.min(this.lastPull ?? 0, now) - 14 * DAY : now - 14 * DAY;
    const since = full || this.lastPull == null ? '' : `?since=${new Date(from).toISOString().slice(0, 10)}`;
    const life = this.life, token = this.token;
    try {
      const { checkIns } = await this.request('GET', `/sync/checkins${since}`, undefined, token);
      const { sessions } = await this.request('GET', `/sync/sessions${since}`, undefined, token);
      if (this.life !== life) return;
      for (const c of checkIns) if (!this.checkIns.has(c.date)) this.checkIns.set(c.date, { clientId: c.clientId, value: c.energy, syncedAt: now });
      for (const s of sessions) {
        if (this.discarded.includes(s.clientId)) { if (this.rules.deletions && !this.workoutDeletes.includes(s.clientId)) this.workoutDeletes.push(s.clientId); continue; }
        if (!this.workouts.has(s.clientId)) this.workouts.set(s.clientId, { startedAt: Date.parse(s.startedAt), sets: s.sets.map((x) => x.clientId.split('/')[1]), syncedAt: now });
      }
      this.lastPull = now;
    } catch (err) { if (!(err instanceof Offline) && !err.status) throw err; }
  }

  // MeSettingsView.swift:374-397 and TwinDeletionKept.swift. Returns false when the phone says "Not everything is backed up".
  async logOut({ anyway = false } = {}) {
    if (!anyway) {
      const failed = (await this.drainWorkouts()) + (await this.drainCheckIns());
      if (!(await this.sync()) || failed > 0 || (this.rules.leftOut && this.leftOut.length > 0)) return false;
    }
    if (this.twinDeletedAt != null) this.kept = { account: this.account, at: this.twinDeletedAt };
    this.wipeData();
    return true;
  }
  /** Sign in on an empty phone: everything comes down (AccountRestore.swift:27-47). */
  async restoreAccount(account) {
    await this.signIn(account);
    if (this.kept?.account === account) { this.twinDeletedAt = this.kept.at; this.pendingDeletes.push(TWIN); this.kept = null; }
    if (await this.sync()) await this.pullRows(true);
  }
}

/** Both phones' changes since the copy both started from, item by item. The same item changed on both: this phone's. */
export function threeWay(base, mine, theirs) {
  const out = { ...theirs };
  for (const item of new Set([...Object.keys(base), ...Object.keys(mine)])) {
    if (JSON.stringify(base[item]) === JSON.stringify(mine[item])) continue;
    if (item in mine) out[item] = mine[item]; else delete out[item];
  }
  return out;
}

// Proposal #24 on the server: one number per account and group, raised together with deleting the row.
const numbers = (server) => server.db.generations;
export const generation = (server, account, doc) => numbers(server)[`${account}|${doc}`] ?? 0;
function proposalReset(server, account, doc, base) {
  const now = generation(server, account, doc);
  if (base === now) {
    numbers(server)[`${account}|${doc}`] = now + 1;
    server.db.syncedState = server.db.syncedState.filter((r) => !(r.athleteId === account && r.key === doc));
  }
  return generation(server, account, doc);
}
