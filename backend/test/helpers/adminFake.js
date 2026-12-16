import express from 'express';

import { hashPassword } from '../../src/lib/adminAuth.js';
import { adminRouter } from '../../src/routes/admin.js';

// A small in-memory stand-in for the Prisma calls the admin router makes.
export function fakePrisma() {
  const db = { users: [], sessions: [], activity: [], reports: [], support: [], shared: [], athletes: [], attempts: [], blocks: [], settings: [], devices: [], passkeys: [], mail: [], pushSubs: [], consent: [], notes: [], teams: [], announcements: [], ops: [], jobs: [], billing: [] };
  let n = 0;
  const id = () => `id-${(n += 1)}`;
  const match = (row, where = {}) => Object.entries(where).every(([k, v]) => {
    if (k === 'OR') return v.some((w) => match(row, w));
    if (k === 'NOT') return !match(row, v);
    if (v && typeof v === 'object' && !(v instanceof Date)) {
      if ('lt' in v) return row[k] < v.lt;
      if ('gt' in v) return row[k] != null && row[k] > v.gt;
      if ('gte' in v) return row[k] >= v.gte;
      if ('lte' in v) return row[k] <= v.lte;
      if ('in' in v) return v.in.includes(row[k]);
      if ('not' in v) return v.not === null ? row[k] != null : row[k] !== v.not;
    }
    return row[k] === v;
  });
  const table = (rows, defaults = () => ({})) => ({
    findUnique: async ({ where, include }) => {
      const row = rows().find((r) => match(r, where));
      if (row && include?.user) return { ...row, user: db.users.find((u) => u.id === row.userId) };
      return row ?? null;
    },
    findMany: async ({ where, orderBy, take } = {}) => {
      let out = rows().filter((r) => match(r, where));
      const [k, dir] = orderBy ? Object.entries(Array.isArray(orderBy) ? orderBy[0] : orderBy)[0] : [];
      if (k) out = [...out].sort((a, b) => (a[k] < b[k] ? -1 : a[k] > b[k] ? 1 : 0) * (dir === 'desc' ? -1 : 1));
      return take ? out.slice(0, take) : out;
    },
    count: async ({ where } = {}) => rows().filter((r) => match(r, where)).length,
    create: async ({ data }) => { const row = { ...defaults(), ...data }; rows().push(row); return row; },
    update: async ({ where, data }) => { const row = rows().find((r) => match(r, where)); Object.assign(row, data); return row; },
    updateMany: async ({ where, data }) => { const hit = rows().filter((r) => match(r, where)); hit.forEach((r) => Object.assign(r, data)); return { count: hit.length }; },
    deleteMany: async ({ where }) => {
      const keep = rows().filter((r) => !match(r, where));
      const removed = rows().length - keep.length;
      rows().splice(0, rows().length, ...keep);
      return { count: removed };
    },
    groupBy: async () => [],
  });
  const prisma = {
    db,
    adminUser: table(() => db.users, () => ({ id: id(), mustChange: true, disabled: false, createdAt: new Date(), lastLoginAt: null })),
    adminSession: table(() => db.sessions, () => ({ id: id(), createdAt: new Date() })),
    adminLoginAttempt: table(() => db.attempts, () => ({ id: id(), createdAt: new Date() })),
    adminBlock: table(() => db.blocks, () => ({ createdAt: new Date() })),
    adminSetting: table(() => db.settings),
    adminDevice: table(() => db.devices, () => ({ firstSeenAt: new Date(), lastSeenAt: new Date() })),
    adminPasskey: table(() => db.passkeys, () => ({ createdAt: new Date(), signCount: 0 })),
    adminMail: table(() => db.mail, () => ({ id: id(), createdAt: new Date() })),
    adminNote: table(() => db.notes, () => ({ id: id(), createdAt: new Date(), kind: 'note' })),
    announcement: table(() => db.announcements),
    opsSample: table(() => db.ops, () => ({ id: id(), at: new Date() })),
    billingEvent: table(() => db.billing, () => ({ id: id(), at: new Date() })),
    adminJob: table(() => db.jobs, () => ({ id: id(), status: 'queued', createdAt: new Date(), startedAt: null, finishedAt: null, output: null })),
    adminPushSub: table(() => db.pushSubs, () => ({ createdAt: new Date(), lastSentAt: null })),
    adminActivity: table(() => db.activity, () => ({ id: id(), createdAt: new Date() })),
    report: table(() => db.reports),
    supportMessage: table(() => db.support),
    sharedWorkout: table(() => db.shared),
    athlete: table(() => db.athletes),
    team: table(() => db.teams),
    teamMember: table(() => []),
    teamStaff: table(() => []),
    pushDevice: table(() => []),
    consentRequest: table(() => db.consent),
    session: table(() => []),
    checkIn: table(() => []),
    knowledgeAction: table(() => []),
  };
  return prisma;
}

export async function serve(prisma, webDir, opts = {}) {
  const app = express();
  app.use(express.json());
  app.use(adminRouter({ prisma, webDir, sessionSecret: 'test-secret', now: opts.now, fetchImpl: opts.fetchImpl, drafter: opts.drafter ?? null, access: opts.access ?? null }));
  const server = await new Promise((resolve) => { const s = app.listen(0, '127.0.0.1', () => resolve(s)); });
  const base = `http://127.0.0.1:${server.address().port}`;
  const call = async (p, { method = 'GET', body, token, headers = {} } = {}) => {
    const res = await fetch(`${base}${p}`, {
      method, headers: { 'content-type': 'application/json', ...(token ? { authorization: `Bearer ${token}` } : {}), ...headers },
      body: body ? JSON.stringify(body) : undefined, redirect: 'manual',
    });
    return { status: res.status, headers: res.headers, body: await res.json().catch(() => null) };
  };
  return { call, close: () => new Promise((r) => server.close(r)) };
}

export const addUser = (prisma, { username, role = 'owner', password = 'correct horse battery', mustChange = false }) =>
  prisma.adminUser.create({ data: { username, name: username[0].toUpperCase() + username.slice(1), role, passwordHash: hashPassword(password), mustChange } });
