import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';

import express from 'express';

import {
  checkPassword, hashPassword, MIN_PASSWORD, newToken, oneTimePassword, ROLES, tokenHash,
} from '../lib/adminAuth.js';
import { clientIp, createLimiter } from '../lib/rateLimit.js';
import { currentRelease } from './knowledge.js';

/**
 * The ATHLE admin panel: a static page (web/admin) and its API.
 *
 *   GET  /admin/            the page
 *   POST /admin/api/login   { username, password } → { token, user }
 *   …    /admin/api/*       Authorization: Bearer <token>
 *
 * Privacy (CLAUDE.md, §20): this database holds minors' wellness data. The panel shows athletes only
 * as numbers — never a name, an id, a check-in, a session, a health note or anything synced. What it
 * does show in full is what people sent us on purpose: support messages and reports.
 * Pro and the knowledge release stay shell commands on the server (src/scripts/grantPro.js,
 * knowledge.js), never an HTTP route.
 *
 * Auth: one login per person (src/scripts/adminUser.js makes the first owner), a bearer token kept
 * by the page (no cookie: the API answers on several path prefixes of a shared host), 12-hour
 * sessions, sign-in limited per address and per name.
 */

const SESSION_MS = 12 * 3_600_000;
const DAY = 86_400_000;
// A hash to check against when the name is unknown, so both answers take as long.
const DUMMY_HASH = hashPassword('athle-admin-no-such-user');

// What each role may change; everyone signed in may read, sign out and set their own password.
const CAN = {
  inbox: ['owner', 'admin'],
  people: ['owner'],
  activity: ['owner'],
};

const publicUser = (u) => ({
  id: u.id, username: u.username, name: u.name, role: u.role, mustChange: u.mustChange,
  disabled: u.disabled, lastLoginAt: u.lastLoginAt, createdAt: u.createdAt,
});

const startOfDay = (t) => {
  const d = new Date(t);
  d.setUTCHours(0, 0, 0, 0);
  return d;
};
const dayKey = (d) => new Date(d).toISOString().slice(0, 10);

/** Monday 00:00 UTC of the week holding `t`. */
const weekStart = (t) => {
  const d = startOfDay(t);
  d.setUTCDate(d.getUTCDate() - ((d.getUTCDay() + 6) % 7));
  return d;
};

const readJson = (file) => {
  try { return JSON.parse(fs.readFileSync(file, 'utf8')); } catch { return null; }
};

export function adminRouter({ prisma, webDir, packsDir, campusDir, now = () => Date.now() }) {
  const router = express.Router();
  const loginByIp = createLimiter({ max: 10, windowMs: 15 * 60_000 });
  const loginByName = createLimiter({ max: 8, windowMs: 15 * 60_000 });

  // ---- the API ----
  const api = express.Router();
  api.use((_req, res, next) => {
    res.set('Cache-Control', 'no-store');
    res.set('X-Robots-Tag', 'noindex, nofollow');
    next();
  });

  const log = (user, action) => prisma.adminActivity.create({
    data: { userId: user?.id ?? null, name: user?.name ?? 'unknown', action: String(action).slice(0, 300) },
  });

  api.post('/login', async (req, res) => {
    const username = typeof req.body?.username === 'string' ? req.body.username.trim().toLowerCase() : '';
    const password = typeof req.body?.password === 'string' ? req.body.password : '';
    if (loginByIp(clientIp(req)) || (username && loginByName(username))) {
      res.set('Retry-After', '900');
      res.status(429).json({ error: 'too_many' });
      return;
    }
    if (!username || !password || username.length > 64 || password.length > 256) {
      res.status(400).json({ error: 'invalid' });
      return;
    }
    const user = await prisma.adminUser.findUnique({ where: { username } });
    const ok = checkPassword(password, user?.passwordHash ?? DUMMY_HASH);
    if (!user || !ok || user.disabled) {
      res.status(401).json({ error: 'wrong_login' });
      return;
    }
    const token = newToken();
    await prisma.adminSession.create({
      data: { tokenHash: tokenHash(token), userId: user.id, expiresAt: new Date(now() + SESSION_MS) },
    });
    await prisma.adminSession.deleteMany({ where: { expiresAt: { lt: new Date(now()) } } });
    const fresh = await prisma.adminUser.update({ where: { id: user.id }, data: { lastLoginAt: new Date(now()) } });
    await log(user, 'signed in');
    res.json({ token, user: publicUser(fresh), expiresAt: new Date(now() + SESSION_MS) });
  });

  // Everything below needs a session.
  api.use(async (req, res, next) => {
    const header = req.get('authorization') ?? '';
    const token = header.startsWith('Bearer ') ? header.slice(7).trim() : '';
    if (!token || token.length > 100) {
      res.status(401).json({ error: 'signed_out' });
      return;
    }
    const session = await prisma.adminSession.findUnique({ where: { tokenHash: tokenHash(token) }, include: { user: true } });
    if (!session || session.expiresAt.getTime() <= now() || session.user.disabled) {
      res.status(401).json({ error: 'signed_out' });
      return;
    }
    req.admin = session.user;
    req.adminSession = session.tokenHash;
    next();
  });

  api.get('/me', (req, res) => res.json({ user: publicUser(req.admin) }));

  api.post('/logout', async (req, res) => {
    await prisma.adminSession.deleteMany({ where: { tokenHash: req.adminSession } });
    res.json({ ok: true });
  });

  api.post('/password', async (req, res) => {
    const current = typeof req.body?.current === 'string' ? req.body.current : '';
    const next = typeof req.body?.next === 'string' ? req.body.next : '';
    if (!checkPassword(current, req.admin.passwordHash)) {
      res.status(400).json({ error: 'wrong_password' });
      return;
    }
    if (next.length < MIN_PASSWORD || next.length > 256 || next === current) {
      res.status(400).json({ error: 'weak_password' });
      return;
    }
    const user = await prisma.adminUser.update({
      where: { id: req.admin.id }, data: { passwordHash: hashPassword(next), mustChange: false },
    });
    // Every other browser of this person signs out.
    await prisma.adminSession.deleteMany({ where: { userId: req.admin.id, NOT: { tokenHash: req.adminSession } } });
    await log(req.admin, 'changed their password');
    res.json({ user: publicUser(user) });
  });

  // A one-time password must be replaced before anything else.
  api.use((req, res, next) => {
    if (req.admin.mustChange) {
      res.status(403).json({ error: 'must_change' });
      return;
    }
    next();
  });
  const only = (roles) => (req, res, next) => {
    if (!roles.includes(req.admin.role)) {
      res.status(403).json({ error: 'not_allowed' });
      return;
    }
    next();
  };

  // ---- pulse: what happened since the page last asked (for live toasts) ----
  // Never a name or an id of an athlete: a new account is a count, a support message says only that it came.
  api.get('/pulse', async (req, res) => {
    const t = now();
    const asked = Date.parse(String(req.query.after ?? ''));
    if (!Number.isFinite(asked)) {
      res.json({ now: new Date(t), events: [] });
      return;
    }
    const after = new Date(Math.max(asked, t - 3_600_000));
    const [athletes, reports, support, consent, activity, openReports, openSupport] = await Promise.all([
      prisma.athlete.count({ where: { createdAt: { gt: after } } }),
      prisma.report.findMany({ where: { createdAt: { gt: after } }, select: { id: true, kind: true, createdAt: true } }),
      prisma.supportMessage.findMany({ where: { createdAt: { gt: after } }, select: { id: true, createdAt: true } }),
      prisma.consentRequest.findMany({ where: { decidedAt: { gt: after } }, select: { status: true, decidedAt: true } }),
      prisma.adminActivity.findMany({ where: { createdAt: { gt: after }, NOT: { userId: req.admin.id } }, select: { name: true, action: true, createdAt: true } }),
      prisma.report.count({ where: { handledAt: null } }),
      prisma.supportMessage.count({ where: { handledAt: null } }),
    ]);
    const events = [
      ...(athletes ? [{ type: 'athletes', n: athletes, at: new Date(t) }] : []),
      ...reports.map((r) => ({ type: 'report', kind: r.kind, at: r.createdAt })),
      ...support.map((m) => ({ type: 'support', at: m.createdAt })),
      ...consent.map((c) => ({ type: 'consent', status: c.status, at: c.decidedAt })),
      ...activity.map((a) => ({ type: 'admin', name: a.name, action: a.action, at: a.createdAt })),
    ].sort((a, b) => new Date(a.at) - new Date(b.at)).slice(-20);
    res.json({ now: new Date(t), events, open: { reports: openReports, support: openSupport } });
  });

  // ---- numbers ----
  async function weeklyActive(weeks) {
    const from = weekStart(now() - (weeks - 1) * 7 * DAY);
    const sessions = await prisma.session.findMany({ where: { startedAt: { gte: from } }, select: { athleteId: true, startedAt: true } });
    const checkIns = await prisma.checkIn.findMany({ where: { date: { gte: from } }, select: { athleteId: true, date: true } });
    const buckets = new Map();
    for (let i = 0; i < weeks; i += 1) buckets.set(dayKey(from.getTime() + i * 7 * DAY), new Set());
    for (const r of [...sessions.map((s) => [s.athleteId, s.startedAt]), ...checkIns.map((c) => [c.athleteId, c.date])]) {
      buckets.get(dayKey(weekStart(r[1])))?.add(r[0]);
    }
    return [...buckets].map(([week, ids]) => ({ week, n: ids.size }));
  }

  async function signupsByDay(days) {
    const from = startOfDay(now() - (days - 1) * DAY);
    const rows = await prisma.athlete.findMany({ where: { createdAt: { gte: from } }, select: { createdAt: true } });
    const counts = new Map();
    for (let i = 0; i < days; i += 1) counts.set(dayKey(from.getTime() + i * DAY), 0);
    for (const r of rows) {
      const k = dayKey(r.createdAt);
      if (counts.has(k)) counts.set(k, counts.get(k) + 1);
    }
    return [...counts].map(([day, n]) => ({ day, n }));
  }

  api.get('/overview', async (_req, res) => {
    const t = new Date(now());
    const [total, new7, new30, pro, teams, openReports, openSupport, pendingConsent, signups, active] = await Promise.all([
      prisma.athlete.count(),
      prisma.athlete.count({ where: { createdAt: { gte: new Date(now() - 7 * DAY) } } }),
      prisma.athlete.count({ where: { createdAt: { gte: new Date(now() - 30 * DAY) } } }),
      prisma.athlete.count({ where: { proUntil: { gt: t } } }),
      prisma.team.count(),
      prisma.report.count({ where: { handledAt: null } }),
      prisma.supportMessage.count({ where: { handledAt: null } }),
      prisma.consentRequest.count({ where: { status: 'pending', expiresAt: { gt: t } } }),
      signupsByDay(30),
      weeklyActive(8),
    ]);
    res.json({
      athletes: { total, new7, new30, pro, active7: active.at(-1)?.n ?? 0 },
      teams,
      inbox: { reports: openReports, support: openSupport },
      consent: { pending: pendingConsent },
      signups,
      active,
    });
  });

  api.get('/athletes', async (_req, res) => {
    const t = new Date(now());
    const year = 365.2425 * DAY;
    const people = await prisma.athlete.findMany({
      select: { birthDate: true, appleUserId: true, unitSystem: true, trainsUnderCoach: true, proUntil: true, createdAt: true },
    });
    const bands = [['13–15', 13, 16], ['16–17', 16, 18], ['18–22', 18, 23], ['23+', 23, 200]];
    const ages = Object.fromEntries(bands.map(([k]) => [k, 0]));
    let google = 0; let metric = 0; let coached = 0; let pro = 0;
    for (const p of people) {
      const age = (now() - p.birthDate.getTime()) / year;
      const band = bands.find(([, lo, hi]) => age >= lo && age < hi);
      if (band) ages[band[0]] += 1;
      if (p.appleUserId.startsWith('google:')) google += 1;
      if (p.unitSystem === 'METRIC') metric += 1;
      if (p.trainsUnderCoach) coached += 1;
      if (p.proUntil && p.proUntil > t) pro += 1;
    }
    const [teams, members, staff, shared, push, consent, weeks] = await Promise.all([
      prisma.team.count(),
      prisma.teamMember.count(),
      prisma.teamStaff.count(),
      prisma.sharedWorkout.count(),
      prisma.pushDevice.count(),
      prisma.consentRequest.groupBy({ by: ['status'], _count: { _all: true } }),
      weeklyActive(12),
    ]);
    // New accounts per week, the same 12 weeks as the active line.
    const from = weekStart(now() - 11 * 7 * DAY);
    const perWeek = new Map(weeks.map((w) => [w.week, 0]));
    for (const p of people) {
      if (p.createdAt >= from) {
        const k = dayKey(weekStart(p.createdAt));
        if (perWeek.has(k)) perWeek.set(k, perWeek.get(k) + 1);
      }
    }
    res.json({
      total: people.length,
      pro,
      signIn: { apple: people.length - google, google },
      units: { metric, imperial: people.length - metric },
      coached,
      ages,
      teams: { count: teams, members, staff, avgSize: teams ? Math.round((members / teams) * 10) / 10 : 0 },
      sharedWorkouts: shared,
      pushDevices: push,
      consent: Object.fromEntries(consent.map((c) => [c.status, c._count._all])),
      weeks: weeks.map((w) => ({ week: w.week, active: w.n, joined: perWeek.get(w.week) ?? 0 })),
    });
  });

  // ---- inbox: reports and support messages ----
  api.get('/inbox', async (_req, res) => {
    const since = new Date(now() - 60 * DAY);
    const [reports, support] = await Promise.all([
      prisma.report.findMany({ where: { OR: [{ handledAt: null }, { createdAt: { gte: since } }] }, orderBy: { createdAt: 'desc' }, take: 200 }),
      prisma.supportMessage.findMany({ where: { OR: [{ handledAt: null }, { createdAt: { gte: since } }] }, orderBy: { createdAt: 'desc' }, take: 200 }),
    ]);
    // The reported workout, when it is still shared, so it can be judged here.
    const codes = [...new Set(reports.filter((r) => r.kind === 'workout').map((r) => r.target.toUpperCase()))];
    const workouts = codes.length
      ? await prisma.sharedWorkout.findMany({ where: { code: { in: codes } }, select: { code: true, title: true, sportSlug: true, items: true, createdAt: true } })
      : [];
    const byCode = new Map(workouts.map((w) => [w.code, w]));
    // A reported team: its name (what people saw) and size, never its members.
    const teamIds = [...new Set(reports.filter((r) => r.kind === 'team').map((r) => r.target))];
    const teams = teamIds.length
      ? await prisma.team.findMany({ where: { id: { in: teamIds } }, select: { id: true, name: true, _count: { select: { members: true } } } })
      : [];
    const byTeam = new Map(teams.map((t) => [t.id, t]));
    res.json({
      reports: reports.map((r) => {
        const w = r.kind === 'workout' ? byCode.get(r.target.toUpperCase()) : null;
        return {
          id: r.id, kind: r.kind, target: r.target, reason: r.reason, signedIn: Boolean(r.reporterId),
          createdAt: r.createdAt, handledAt: r.handledAt, handledBy: r.handledBy, outcome: r.outcome,
          workout: w ? { title: w.title, sport: w.sportSlug, items: Array.isArray(w.items) ? w.items.length : 0, sharedAt: w.createdAt } : null,
          team: r.kind === 'team' && byTeam.has(r.target) ? { name: byTeam.get(r.target).name, members: byTeam.get(r.target)._count?.members ?? 0 } : null,
        };
      }),
      support: support.map((m) => ({
        id: m.id, email: m.email, message: m.message, createdAt: m.createdAt, handledAt: m.handledAt, handledBy: m.handledBy,
      })),
    });
  });

  api.post('/inbox/reports/:id', only(CAN.inbox), async (req, res) => {
    const action = req.body?.action;
    const report = await prisma.report.findUnique({ where: { id: String(req.params.id) } });
    if (!report || !['keep', 'remove', 'reopen'].includes(action)) {
      res.status(404).json({ error: 'not_found' });
      return;
    }
    if (action === 'reopen') {
      await prisma.report.update({ where: { id: report.id }, data: { handledAt: null, handledBy: null, outcome: null } });
      await log(req.admin, `reopened a ${report.kind} report`);
      res.json({ ok: true });
      return;
    }
    if (action === 'remove') {
      if (report.kind !== 'workout') {
        res.status(400).json({ error: 'cannot_remove' });
        return;
      }
      await prisma.sharedWorkout.deleteMany({ where: { code: report.target.toUpperCase() } });
    }
    // One decision closes every open report about the same thing.
    const outcome = action === 'remove' ? 'removed' : 'kept';
    await prisma.report.updateMany({
      where: { kind: report.kind, target: report.target, handledAt: null },
      data: { handledAt: new Date(now()), handledBy: req.admin.name, outcome },
    });
    await log(req.admin, `${outcome} ${report.kind} ${report.target}`);
    res.json({ ok: true });
  });

  api.post('/inbox/support/:id', only(CAN.inbox), async (req, res) => {
    const action = req.body?.action;
    const msg = await prisma.supportMessage.findUnique({ where: { id: String(req.params.id) } });
    if (!msg || !['done', 'reopen'].includes(action)) {
      res.status(404).json({ error: 'not_found' });
      return;
    }
    await prisma.supportMessage.update({
      where: { id: msg.id },
      data: action === 'done' ? { handledAt: new Date(now()), handledBy: req.admin.name } : { handledAt: null, handledBy: null },
    });
    await log(req.admin, action === 'done' ? 'closed a support message' : 'reopened a support message');
    res.json({ ok: true });
  });

  // ---- content: what the app downloads ----
  api.get('/content', async (_req, res) => {
    const animations = packsDir ? readJson(path.join(packsDir, 'animations.json')) : null;
    const lexicon = packsDir ? readJson(path.join(packsDir, 'tell-lexicon.json')) : null;
    const manifest = packsDir ? readJson(path.join(packsDir, 'manifest.json')) : null;
    const campus = campusDir ? readJson(path.join(campusDir, 'manifest.json')) : null;
    const knowledge = await currentRelease(prisma);
    res.json({
      animations: animations ? {
        release: animations.release, poseModelVersion: animations.poseModelVersion,
        patterns: Object.keys(animations.patterns ?? {}).length, items: Object.keys(animations.itemPoses ?? {}).length,
      } : null,
      tellLexicon: lexicon ? { version: lexicon.version, languages: Object.keys(lexicon.languages ?? {}).length } : null,
      packs: manifest ? {
        generatedAt: manifest.generatedAt,
        count: (manifest.packs ?? []).length,
        bytes: (manifest.packs ?? []).reduce((a, p) => a + (p.sizeBytes ?? 0), 0),
      } : null,
      campus: campus ? {
        release: campus.release, lessons: campus.lessons, held: campus.held, concepts: campus.concepts,
        sources: campus.sources, claims: campus.claims,
      } : null,
      knowledge: {
        release: knowledge.release,
        disabledRules: knowledge.disabledRules,
        quarantinedItems: knowledge.quarantinedItems,
        reviewedItems: knowledge.reviewedItems.length,
        reviewedSports: knowledge.reviewedSports.length,
      },
    });
  });

  // ---- server ----
  api.get('/server', async (_req, res) => {
    const [size] = await prisma.$queryRaw`SELECT pg_database_size(current_database())::bigint AS bytes`;
    const migrations = await prisma.$queryRaw`SELECT migration_name, finished_at FROM _prisma_migrations ORDER BY finished_at DESC NULLS LAST LIMIT 1`;
    const [athletes, sessions, sets, checkIns, states] = await Promise.all([
      prisma.athlete.count(), prisma.session.count(), prisma.setLog.count(), prisma.checkIn.count(), prisma.syncedState.count(),
    ]);
    const mem = process.memoryUsage();
    res.json({
      version: process.env.APP_VERSION ?? 'dev',
      node: process.version,
      uptimeSec: Math.round(process.uptime()),
      memoryMb: Math.round(mem.rss / 1048576),
      heapMb: Math.round(mem.heapUsed / 1048576),
      load: os.loadavg().map((l) => Math.round(l * 100) / 100),
      cpus: os.cpus().length,
      database: {
        bytes: Number(size?.bytes ?? 0),
        lastMigration: migrations[0]?.migration_name ?? null,
        rows: { athletes, sessions, sets, checkIns, syncedStates: states },
      },
    });
  });

  // ---- people (owner) ----
  api.get('/people', only(CAN.people), async (req, res) => {
    const users = await prisma.adminUser.findMany({ orderBy: { createdAt: 'asc' } });
    res.json({ people: users.map(publicUser), roles: ROLES, you: req.admin.id });
  });

  api.post('/people', only(CAN.people), async (req, res) => {
    const username = typeof req.body?.username === 'string' ? req.body.username.trim().toLowerCase() : '';
    const name = typeof req.body?.name === 'string' ? req.body.name.trim().slice(0, 60) : '';
    const role = ROLES.includes(req.body?.role) ? req.body.role : 'viewer';
    if (!/^[a-z0-9._-]{2,32}$/.test(username) || !name) {
      res.status(400).json({ error: 'invalid' });
      return;
    }
    if (await prisma.adminUser.findUnique({ where: { username } })) {
      res.status(409).json({ error: 'taken' });
      return;
    }
    const password = oneTimePassword();
    const user = await prisma.adminUser.create({ data: { username, name, role, passwordHash: hashPassword(password), mustChange: true } });
    await log(req.admin, `added ${name} as ${role}`);
    res.json({ user: publicUser(user), password });
  });

  api.patch('/people/:id', only(CAN.people), async (req, res) => {
    const user = await prisma.adminUser.findUnique({ where: { id: String(req.params.id) } });
    if (!user) {
      res.status(404).json({ error: 'not_found' });
      return;
    }
    const data = {};
    const changes = [];
    if (ROLES.includes(req.body?.role) && req.body.role !== user.role) { data.role = req.body.role; changes.push(`role ${req.body.role}`); }
    if (typeof req.body?.disabled === 'boolean' && req.body.disabled !== user.disabled) {
      data.disabled = req.body.disabled; changes.push(req.body.disabled ? 'turned off' : 'turned on');
    }
    let password = null;
    if (req.body?.resetPassword === true) {
      password = oneTimePassword();
      data.passwordHash = hashPassword(password);
      data.mustChange = true;
      changes.push('new one-time password');
    }
    // There is always an owner who can sign in, and nobody locks themselves out.
    const losesOwner = user.role === 'owner' && ((data.role && data.role !== 'owner') || data.disabled === true);
    if (losesOwner) {
      const owners = await prisma.adminUser.count({ where: { role: 'owner', disabled: false } });
      if (owners <= 1 || user.id === req.admin.id) {
        res.status(400).json({ error: 'last_owner' });
        return;
      }
    }
    if (!changes.length) {
      res.json({ user: publicUser(user) });
      return;
    }
    const updated = await prisma.adminUser.update({ where: { id: user.id }, data });
    if (data.disabled || data.passwordHash) await prisma.adminSession.deleteMany({ where: { userId: user.id } });
    await log(req.admin, `${user.name}: ${changes.join(', ')}`);
    res.json({ user: publicUser(updated), password });
  });

  api.get('/activity', only(CAN.activity), async (_req, res) => {
    const rows = await prisma.adminActivity.findMany({ orderBy: { createdAt: 'desc' }, take: 200 });
    res.json({ activity: rows.map((r) => ({ at: r.createdAt, name: r.name, action: r.action })) });
  });

  api.use((_req, res) => res.status(404).json({ error: 'not_found' }));

  router.use('/admin/api', api);

  // ---- the page ----
  const pageDir = webDir ? path.join(webDir, 'admin') : null;
  if (pageDir && fs.existsSync(pageDir)) {
    router.get('/admin', (req, res, next) => (req.path.endsWith('/') ? next() : res.redirect(301, 'admin/')));
    router.use('/admin', express.static(pageDir, {
      etag: true,
      index: 'index.html',
      setHeaders: (res) => {
        res.set('Cache-Control', 'no-cache');
        res.set('X-Robots-Tag', 'noindex, nofollow');
        res.set('Content-Security-Policy', "default-src 'self'; img-src 'self' data:; style-src 'self'; font-src 'self'; connect-src 'self'; manifest-src 'self'; object-src 'none'; base-uri 'self'; form-action 'self'; frame-ancestors 'none'");
      },
    }));
  }

  return router;
}
