// The REAL server routes (backend/src/routes/{state,sync,devices}.js, lib/{requireAuth,accountDeletion}.js) on an in-memory database.
// Requests go through the routers' own handlers, sign-in check included; only Express's body reading and Postgres are left out.
// ATHLE_BACKEND points at the backend to test (run.sh: origin/master). Needs its node_modules (express).
import path from 'node:path';
import { pathToFileURL } from 'node:url';

export const BACKEND = path.resolve(process.env.ATHLE_BACKEND ?? new URL('../../backend', import.meta.url).pathname);
const load = (file) => import(pathToFileURL(path.join(BACKEND, 'src', file)).href);
const { stateRouter, isSealedEnvelope } = await load('routes/state.js');
const { syncRouter } = await load('routes/sync.js');
const { devicesRouter } = await load('routes/devices.js');
const { startSignIn } = await load('lib/signIns.js');
const { deleteAccount } = await load('lib/accountDeletion.js');
const { forgetAccount } = await load('lib/requireAuth.js');
export { isSealedEnvelope };

const SECRET = 'data-lifecycle';
const copy = (v) => (v == null ? null : structuredClone(v));

/** The Prisma calls these routes make, on plain arrays. An unknown filter fails loudly instead of matching everything. */
function fakePrisma(db) {
  const same = (a, b) => (a instanceof Date || b instanceof Date ? a != null && b != null && +a === +b : a === b);
  const unique = { athleteId_key: true, athleteId_date: true, kind_idHash: true };
  const matches = (row, where = {}) => Object.entries(where).every(([field, want]) => {
    if (unique[field]) return matches(row, want);
    if (field === 'NOT') return !matches(row, want);
    if (field === 'OR') return want.some((w) => matches(row, w));
    const have = row[field] ?? null;
    if (want === null || typeof want !== 'object' || want instanceof Date) return same(have, want ?? null);
    return Object.entries(want).every(([op, v]) => {
      if (op === 'in') return v.includes(have);
      if (op === 'notIn') return !v.includes(have);
      if (op === 'gte') return have >= v;
      if (op === 'gt') return have > v;
      if (op === 'lt') return have < v;
      throw new Error(`fake database: filter ${field}.${op}`);
    });
  });
  const table = (name) => ({
    async findUnique({ where }) { return copy(db[name].find((r) => matches(r, where))); },
    async findMany({ where, include } = {}) {
      return db[name].filter((r) => matches(r, where)).map((r) => ({ ...copy(r), ...(include?.sets ? { sets: copy(db.setLog.filter((s) => s.sessionId === r.id)) } : {}) }));
    },
    async findFirst(args) { return this.findUnique(args); },
    async createMany({ data, skipDuplicates }) {
      const key = { syncedState: ['athleteId', 'key'], setLog: ['clientId'] }[name];
      const fresh = data.filter((d) => !db[name].some((r) => key.every((k) => r[k] === d[k])));
      if (!skipDuplicates && fresh.length < data.length) throw new Error(`fake database: duplicate ${name}`);
      for (const d of fresh) await this.create({ data: d });
      return { count: fresh.length };
    },
    async count({ where } = {}) { return db[name].filter((r) => matches(r, where)).length; },
    async create({ data }) { const row = { id: `${name}-${db.next++}`, ...copy(data) }; db[name].push(row); return copy(row); },
    async upsert({ where, create, update }) {
      const row = db[name].find((r) => matches(r, where));
      if (!row) return this.create({ data: create });
      Object.assign(row, copy(update));
      return copy(row);
    },
    async update({ where, data }) { const row = db[name].find((r) => matches(r, where)); Object.assign(row, copy(data)); return copy(row); },
    async updateMany({ where, data }) { const rows = db[name].filter((r) => matches(r, where)); rows.forEach((r) => Object.assign(r, copy(data))); return { count: rows.length }; },
    async delete({ where }) { await this.deleteMany({ where }); },
    async deleteMany({ where }) {
      const gone = db[name].filter((r) => matches(r, where));
      db[name] = db[name].filter((r) => !gone.includes(r));
      // Postgres's cascades (schema.prisma).
      if (name === 'athlete') for (const t of ['syncedState', 'session', 'checkIn', 'signIn', 'pushDevice']) for (const a of gone) db[t] = db[t].filter((r) => r.athleteId !== a.id);
      if (name === 'session') db.setLog = db.setLog.filter((s) => !gone.some((r) => r.id === s.sessionId));
      return { count: gone.length };
    },
  });
  const prisma = Object.fromEntries(TABLES.map((t) => [t, table(t)]));
  prisma.$queryRaw = async (_sql, athleteId) => [{ n: BigInt(db.syncedState.filter((r) => r.athleteId === athleteId).reduce((n, r) => n + JSON.stringify(r.value).length, 0)) }];
  prisma.$transaction = async (work) => { if (typeof work === 'function') return work(prisma); const out = []; for (const w of work) out.push(await w); return out; };
  return prisma;
}
const TABLES = ['athlete', 'syncedState', 'session', 'setLog', 'checkIn', 'signIn', 'pushDevice', 'webLogin', 'deletionRecord', 'rtpEntry', 'report', 'partnerProgress', 'partnerSession'];

let accounts = 0;
export class Server {
  /** `clock()`: the server's own (right) time in ms. */
  constructor(clock) {
    this.clock = clock;
    this.db = { next: 1, generations: {}, ...Object.fromEntries(TABLES.map((t) => [t, []])) };
    this.prisma = fakePrisma(this.db);
    const deps = { prisma: this.prisma, sessionSecret: SECRET, now: () => new Date(clock()) };
    this.routers = { '/sync#state': stateRouter(deps), '/sync#rows': syncRouter(deps), '/athlete/devices': devicesRouter(deps) };
  }

  async newAccount() {
    const id = `account-${++accounts}`; // never twice: requireAuth remembers accounts for a minute
    await this.prisma.athlete.create({ data: { id, createdAt: new Date(0), signInsValidFrom: null } });
    return id;
  }
  async signIn(athleteId) { return (await startSignIn(this.prisma, { athleteId, kind: 'app', device: 'iPhone', secret: SECRET })).token; }
  async deleteAccount(id) { await deleteAccount(this.prisma, id); forgetAccount(id); }

  /** One request → { status, body }. */
  async call(token, method, url, body) {
    const [pathname, query] = url.split('?');
    const [name, local] = pathname.startsWith('/athlete/devices') ? ['/athlete/devices', pathname.slice('/athlete/devices'.length) || '/']
      : [method === 'GET' || pathname.startsWith('/sync/state') ? '/sync#state' : '/sync#rows', pathname.slice('/sync'.length)];
    const router = this.routers[name];
    const headers = { authorization: `Bearer ${token}` };
    const req = { method, path: local, url: local, body: copy(body), query: Object.fromEntries(new URLSearchParams(query)), params: {}, get: (h) => headers[h.toLowerCase()] };
    return new Promise((resolve, reject) => {
      const res = {
        code: 200, set() { return this; },
        status(code) { this.code = code; return this; },
        json(value) { resolve({ status: this.code, body: JSON.parse(JSON.stringify(value)) }); },
        end() { resolve({ status: this.code, body: null }); },
      };
      // Every layer in order, as Express does: the router's own `use` (requireAuth), then the matching route.
      const layers = [];
      for (const layer of router.stack) {
        if (!layer.route) { layers.push([layer.handle, {}]); continue; }
        if (!layer.route.methods[method.toLowerCase()]) continue;
        const names = [];
        const pattern = new RegExp(`^${layer.route.path.replace(/:(\w+)/g, (_, n) => { names.push(n); return '([^/]+)'; })}$`);
        const found = pattern.exec(local);
        // The JSON body reader has nothing to read here: the body is already an object.
        if (found) for (const h of layer.route.stack.filter((s) => s.name !== 'jsonParser')) layers.push([h.handle, Object.fromEntries(names.map((n, i) => [n, decodeURIComponent(found[i + 1])]))]);
      }
      const next = (err) => {
        if (err) { reject(err); return; }
        const step = layers.shift();
        if (!step) { reject(new Error(`no route: ${method} ${url}`)); return; }
        req.params = step[1];
        Promise.resolve(step[0](req, res, next)).catch(reject);
      };
      next();
    });
  }

  /** Last night's database backup, and putting it back. Sign-ins and deleted accounts are replayed from the deletion list (not modelled). */
  snapshot() { this.saved = structuredClone(this.db); }
  restore() { if (this.saved) { const signIn = this.db.signIn; Object.assign(this.db, structuredClone(this.saved), { signIn, next: this.db.next }); } }

  docs(athleteId) { return Object.fromEntries(this.db.syncedState.filter((r) => r.athleteId === athleteId).map((r) => [r.key, r.value])); }
  workouts(athleteId) { return this.db.session.filter((r) => r.athleteId === athleteId).map((r) => r.clientId); }
}
