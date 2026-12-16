/**
 * Alerts from the admin panel to the people behind it, beyond the live toasts in an open tab:
 * mail (queued in AdminMail; the host's cron sends it) and web push (adminPush.js), each person choosing per kind.
 */

/** Every kind of alert, who gets it by default, and whether push / mail start on. */
export const ALERT_KINDS = {
  report: { label: 'New report', roles: ['owner', 'admin'], push: true, mail: false },
  deadline: { label: 'A report is close to 24 hours', roles: ['owner', 'admin'], push: true, mail: true },
  support: { label: 'New support message', roles: ['owner', 'admin'], push: true, mail: false },
  assigned: { label: 'Someone gave you an inbox item', roles: ['owner', 'admin'], push: true, mail: false },
  athletes: { label: 'New athletes', roles: ['owner', 'admin', 'viewer'], push: false, mail: false },
  consent: { label: 'A parent decided', roles: ['owner', 'admin'], push: false, mail: false },
  admin: { label: 'What other admins do', roles: ['owner'], push: false, mail: false },
  newDevice: { label: 'Your account signed in on a new device', roles: ['owner', 'admin', 'viewer'], push: true, mail: true },
  security: { label: 'Blocked addresses and security changes', roles: ['owner'], push: true, mail: true },
  ops: { label: 'Server, backup or website trouble', roles: ['owner'], push: true, mail: true },
  builds: { label: 'Builds and CI', roles: ['owner', 'admin'], push: false, mail: false },
};

export function prefsOf(user) {
  const p = (user.prefs && typeof user.prefs === 'object') ? user.prefs : {};
  const kinds = {};
  for (const [k, d] of Object.entries(ALERT_KINDS)) {
    const own = p.kinds?.[k] ?? {};
    kinds[k] = { push: typeof own.push === 'boolean' ? own.push : d.push, mail: typeof own.mail === 'boolean' ? own.mail : d.mail };
  }
  return {
    kinds,
    // Quiet hours in the person's own time zone: no pushes then (mail still goes, it doesn't ring).
    quiet: p.quiet && Number.isInteger(p.quiet.from) && Number.isInteger(p.quiet.to) ? { from: p.quiet.from, to: p.quiet.to, tz: p.quiet.tz || 'UTC' } : null,
    sound: p.sound !== false,
  };
}

export function inQuietHours(quiet, nowMs) {
  if (!quiet) return false;
  let hour;
  try {
    hour = Number(new Intl.DateTimeFormat('en-GB', { hour: 'numeric', hourCycle: 'h23', timeZone: quiet.tz }).format(new Date(nowMs)));
  } catch {
    hour = new Date(nowMs).getUTCHours();
  }
  return quiet.from <= quiet.to ? hour >= quiet.from && hour < quiet.to : hour >= quiet.from || hour < quiet.to;
}

export function createNotify({ prisma, now, push = null }) {
  return async function notify(kind, { title, detail = '', href = null, onlyUserId = null, exceptUserId = null, mail = null } = {}) {
    const def = ALERT_KINDS[kind];
    if (!def) return;
    const users = await prisma.adminUser.findMany({ where: onlyUserId ? { id: onlyUserId, disabled: false } : { disabled: false } });
    for (const u of users) {
      if (!onlyUserId && !def.roles.includes(u.role)) continue;
      if (exceptUserId && u.id === exceptUserId) continue;
      const prefs = prefsOf(u);
      const want = prefs.kinds[kind];
      if (want.mail && u.email) {
        await prisma.adminMail.create({
          data: {
            to: u.email,
            subject: mail?.subject ?? `ATHLE Admin: ${title}`,
            text: mail?.text ?? `${title}\n\n${detail}\n\nOpen the admin: https://athle.lejacob.dev/admin${href ? `/${href}` : ''}\n`,
            kind: 'alert',
          },
        });
      }
      if (want.push && push && !inQuietHours(prefs.quiet, now())) {
        await push.send(u.id, { title, body: detail, href, kind, sound: prefs.sound, tag: kind });
      }
    }
  };
}
