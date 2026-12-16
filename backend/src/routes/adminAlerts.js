import { ALERT_KINDS, prefsOf } from './adminNotify.js';

/**
 * Alerts that reach people with the panel closed (plan items 2, 3, 5, 6, 7, 8):
 *   a watcher in the API notices new reports, support messages, parent decisions, athletes (a count) and a report
 *   nearing its 24-hour answer time, and hands each to notify() — which pushes and mails per person;
 *   each person picks per kind (push / mail), quiet hours and sound; who is online now is kept in memory.
 */

const DEADLINE_WARN_MS = 20 * 3_600_000; // reports must be looked at within 24 h; warn 4 h before
const ONLINE_MS = 40_000;

export function createWatcher({ prisma, now, notify }) {
  let running = false;
  return async function tick() {
    if (running) return;
    running = true;
    try {
      const t = now();
      const row = await prisma.adminSetting.findUnique({ where: { key: 'watchCursor' } });
      const since = row ? new Date(Math.max(Date.parse(row.value), t - 3_600_000)) : null;
      if (since) {
        const [reports, support, consent, athletes, activity] = await Promise.all([
          prisma.report.findMany({ where: { createdAt: { gt: since } }, select: { kind: true } }),
          prisma.supportMessage.count({ where: { createdAt: { gt: since } } }),
          prisma.consentRequest.findMany({ where: { decidedAt: { gt: since } }, select: { status: true } }),
          prisma.athlete.count({ where: { createdAt: { gt: since } } }),
          prisma.adminActivity.findMany({ where: { createdAt: { gt: since } }, select: { userId: true, name: true, action: true } }),
        ]);
        for (const r of reports) {
          await notify('report', { title: `New report: a ${r.kind === 'team' ? 'team' : 'shared workout'}`, detail: 'Look at it within 24 hours.', href: '#inbox' });
        }
        if (support) await notify('support', { title: support === 1 ? 'New support message' : `${support} new support messages`, detail: 'Open the inbox to answer.', href: '#inbox' });
        for (const c of consent) {
          await notify('consent', { title: c.status === 'approved' ? 'A parent said yes' : 'A parent said no', detail: c.status === 'approved' ? 'An athlete under 16 can sync now.' : 'The request was declined.', href: '#overview' });
        }
        if (athletes) await notify('athletes', { title: athletes === 1 ? 'A new athlete' : `${athletes} new athletes`, detail: 'Signed up since the last check.', href: '#athletes' });
        for (const a of activity) {
          await notify('admin', { title: a.name, detail: a.action, href: '#activity', exceptUserId: a.userId });
        }
      }
      // A report close to its 24 hours: warn once.
      const due = await prisma.report.findMany({
        where: { handledAt: null, deadlineAlertAt: null, createdAt: { lte: new Date(t - DEADLINE_WARN_MS) } },
        select: { id: true, createdAt: true, kind: true },
      });
      for (const r of due) {
        const left = Math.max(0, Math.round((r.createdAt.getTime() + 24 * 3_600_000 - t) / 3_600_000));
        await notify('deadline', {
          title: left > 0 ? `A report needs an answer within ${left} h` : 'A report is past 24 hours',
          detail: `A ${r.kind === 'team' ? 'team' : 'shared workout'} report is still open.`,
          href: '#inbox',
        });
        await prisma.report.update({ where: { id: r.id }, data: { deadlineAlertAt: new Date(t) } });
      }
      const value = new Date(t).toISOString();
      if (row) await prisma.adminSetting.update({ where: { key: 'watchCursor' }, data: { value } });
      else await prisma.adminSetting.create({ data: { key: 'watchCursor', value } });
    } catch (err) {
      console.error('admin watcher:', err.message);
    } finally {
      running = false;
    }
  };
}

/** Who has the panel open, and on which page. In memory: it only means something for the next minute. */
export function createPresence(now) {
  const seen = new Map();
  return {
    mark(user, view) {
      seen.set(user.id, { name: user.name, view: typeof view === 'string' ? view.slice(0, 20) : null, at: now() });
    },
    online(exceptId) {
      const out = [];
      for (const [id, p] of seen) {
        if (now() - p.at > ONLINE_MS) seen.delete(id);
        else if (id !== exceptId) out.push({ name: p.name, view: p.view });
      }
      return out.sort((a, b) => a.name.localeCompare(b.name));
    },
    leave(userId) { seen.delete(userId); },
  };
}

const TZ_OK = (tz) => {
  try {
    new Intl.DateTimeFormat('en', { timeZone: tz });
    return true;
  } catch {
    return false;
  }
};

export function mountAlerts(api, { prisma, push, now, log }) {
  api.get('/me/alerts', async (req, res) => {
    const subs = await prisma.adminPushSub.findMany({ where: { userId: req.admin.id } });
    res.json({
      kinds: Object.entries(ALERT_KINDS).filter(([, d]) => d.roles.includes(req.admin.role)).map(([id, d]) => ({ id, label: d.label })),
      prefs: prefsOf(req.admin),
      email: req.admin.email ?? null,
      push: { publicKey: push ? await push.publicKey() : null, devices: subs.map((s) => ({ endpoint: s.endpoint, label: s.label, createdAt: s.createdAt, lastSentAt: s.lastSentAt })) },
    });
  });

  api.post('/me/alerts', async (req, res) => {
    const current = prefsOf(req.admin);
    const body = req.body ?? {};
    const kinds = { ...current.kinds };
    if (body.kinds && typeof body.kinds === 'object') {
      for (const [k, v] of Object.entries(body.kinds)) {
        if (!ALERT_KINDS[k] || !v || typeof v !== 'object') continue;
        kinds[k] = { push: typeof v.push === 'boolean' ? v.push : kinds[k].push, mail: typeof v.mail === 'boolean' ? v.mail : kinds[k].mail };
      }
    }
    let quiet = current.quiet;
    if (body.quiet === null) quiet = null;
    else if (body.quiet && typeof body.quiet === 'object') {
      const from = Number(body.quiet.from);
      const to = Number(body.quiet.to);
      const tz = String(body.quiet.tz ?? 'UTC');
      if (!Number.isInteger(from) || !Number.isInteger(to) || from < 0 || from > 23 || to < 0 || to > 23 || from === to || !TZ_OK(tz)) {
        res.status(400).json({ error: 'invalid' });
        return;
      }
      quiet = { from, to, tz };
    }
    const sound = typeof body.sound === 'boolean' ? body.sound : current.sound;
    const user = await prisma.adminUser.update({ where: { id: req.admin.id }, data: { prefs: { kinds, quiet, sound } } });
    res.json({ prefs: prefsOf(user) });
  });

  api.post('/me/push', async (req, res) => {
    const s = req.body?.subscription;
    const ok = s && typeof s.endpoint === 'string' && /^https:\/\//.test(s.endpoint) && s.endpoint.length < 1000
      && typeof s.keys?.p256dh === 'string' && typeof s.keys?.auth === 'string';
    if (!ok) {
      res.status(400).json({ error: 'invalid' });
      return;
    }
    const label = String(req.body?.label ?? 'A browser').slice(0, 60);
    const data = { userId: req.admin.id, p256dh: s.keys.p256dh, auth: s.keys.auth, label };
    const existing = await prisma.adminPushSub.findUnique({ where: { endpoint: s.endpoint } });
    if (existing) await prisma.adminPushSub.update({ where: { endpoint: s.endpoint }, data });
    else {
      await prisma.adminPushSub.create({ data: { endpoint: s.endpoint, ...data } });
      await log(req.admin, `turned on push alerts on ${label}`);
    }
    res.json({ ok: true });
  });

  api.post('/me/push/remove', async (req, res) => {
    await prisma.adminPushSub.deleteMany({ where: { endpoint: String(req.body?.endpoint ?? ''), userId: req.admin.id } });
    res.json({ ok: true });
  });

  api.post('/me/push/test', async (req, res) => {
    const n = await prisma.adminPushSub.count({ where: { userId: req.admin.id } });
    if (!n || !push) {
      res.status(400).json({ error: 'no_device' });
      return;
    }
    await push.send(req.admin.id, { title: 'ATHLE Admin', body: 'Push alerts work on this device.', href: '#alerts', kind: 'test', sound: prefsOf(req.admin).sound });
    res.json({ ok: true, devices: n, at: new Date(now()) });
  });
}
