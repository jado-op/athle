import { metricsSnapshot, takeFinishedHour } from '../lib/metrics.js';

/**
 * The Server page's operations (plan items 57–71): uptime history, the host's report (backups, restore test,
 * cron runs, parent email delivery, disk, containers, certificates, the deployed commit), requests and slow
 * routes, server errors as codes, rate-limit hits, Cloudflare, the outside check and newest commit on GitHub,
 * and the website deploy button (a job the host's cron runs). Problems become 'ops' alerts, once each.
 */

const HOUR = 3_600_000;
const DAY = 24 * HOUR;
const REPO = process.env.GITHUB_REPO || 'jado-op/athle';
export const JOB_KINDS = { 'website-deploy': 'Deploy the website' };

const median = (xs) => {
  if (!xs.length) return null;
  const s = [...xs].sort((a, b) => a - b);
  return s[Math.floor(s.length / 2)];
};

/** What is wrong right now, each with a key so it is told once. Pure: easy to test. */
export function opsProblems({ uptime = [], host = null, hostAt = null, outside = null, now }) {
  const out = [];
  const last = uptime.slice(-2);
  if (last.length === 2 && last.every((u) => u.code !== 200)) out.push({ key: 'api-down', title: 'The API is not answering', detail: `Health check answered ${last[1].code || 'nothing'} twice in a row.` });
  if (!hostAt || now - hostAt > 2 * HOUR) out.push({ key: 'host-silent', title: 'No report from the server', detail: hostAt ? `The last one is ${Math.round((now - hostAt) / HOUR)} h old. Is the uptime cron running?` : 'The host has not reported yet.' });
  if (host) {
    const newest = host.backups?.files?.[0]?.at;
    if (!newest || now / 1000 - newest > 26 * 3600) out.push({ key: 'backup-old', title: 'The nightly backup is missing', detail: newest ? `The newest is ${Math.round((now / 1000 - newest) / 3600)} h old.` : 'No backup file found.' });
    if (host.backups && !host.backups.offsite) out.push({ key: 'backup-local', title: 'Backups are only on this server', detail: 'The offsite copy (rclone) is not set up.' });
    for (const d of host.disk ?? []) {
      const pct = d.used / d.size;
      if (pct >= 0.9) out.push({ key: `disk-${d.mount}`, title: `Disk ${d.mount} is ${Math.round(pct * 100)} % full`, detail: `${Math.round(d.free / 1e9)} GB left.` });
    }
    for (const c of host.containers ?? []) {
      if (c.state !== 'running') out.push({ key: `container-${c.name}`, title: `${c.name} is ${c.state}`, detail: c.status });
    }
    for (const c of host.certs ?? []) {
      const end = Date.parse(c.notAfter ?? '');
      if (Number.isFinite(end) && end - now < 14 * DAY) out.push({ key: `cert-${c.host}`, title: `The certificate for ${c.host} ends soon`, detail: new Date(end).toDateString() });
    }
    const pe = host.parentMail?.lastRun;
    if (pe && pe.status === 'failed') out.push({ key: 'parent-mail', title: 'Parent emails failed', detail: 'The last run could not reach the API.' });
    if (pe && now / 1000 - pe.at > 2 * 3600) out.push({ key: 'parent-mail-silent', title: 'Parent emails have not run for 2 hours', detail: 'Check the cron job.' });
  }
  if (outside?.runs?.length && outside.runs[0].conclusion === 'failure') out.push({ key: 'outside', title: 'The outside check failed', detail: 'GitHub could not reach the API or the website.' });
  return out;
}

export function createOps({ prisma, now, fetchImpl = fetch, notify }) {
  const cache = new Map();
  async function cached(key, ms, fn) {
    const hit = cache.get(key);
    if (hit && now() - hit.at < ms) return hit.value;
    try {
      const value = await fn();
      cache.set(key, { at: now(), value });
      return value;
    } catch {
      return hit?.value ?? null;
    }
  }
  const gh = (path) => fetchImpl(`https://api.github.com/repos/${REPO}${path}`, {
    headers: { Accept: 'application/vnd.github+json', 'User-Agent': 'athle-admin', ...(process.env.GITHUB_TOKEN ? { Authorization: `Bearer ${process.env.GITHUB_TOKEN}` } : {}) },
  }).then((r) => (r.ok ? r.json() : Promise.reject(new Error(String(r.status)))));

  const outside = () => cached('outside', 10 * 60_000, async () => {
    const d = await gh('/actions/workflows/uptime.yml/runs?per_page=30');
    return { runs: (d.workflow_runs ?? []).map((r) => ({ at: r.created_at, status: r.status, conclusion: r.conclusion, url: r.html_url })) };
  });
  const master = () => cached('master', 5 * 60_000, async () => {
    const c = await gh('/commits/master');
    return { sha: c.sha, at: c.commit?.committer?.date, subject: String(c.commit?.message ?? '').split('\n')[0].slice(0, 120), url: c.html_url };
  });
  const cloudflare = () => cached('cloudflare', 15 * 60_000, async () => {
    const token = process.env.CLOUDFLARE_API_TOKEN;
    const zone = process.env.CLOUDFLARE_ZONE_ID;
    if (!token || !zone) return null;
    const since = new Date(now() - 7 * DAY).toISOString().slice(0, 10);
    const query = `query { viewer { zones(filter: { zoneTag: "${zone.replace(/[^a-f0-9]/gi, '')}" }) { httpRequests1dGroups(limit: 7, filter: { date_geq: "${since}" }, orderBy: [date_ASC]) { dimensions { date } sum { requests cachedRequests bytes threats } } } } }`;
    const r = await fetchImpl('https://api.cloudflare.com/client/v4/graphql', { method: 'POST', headers: { Authorization: `Bearer ${token}`, 'Content-Type': 'application/json' }, body: JSON.stringify({ query }) });
    const d = await r.json();
    const days = d?.data?.viewer?.zones?.[0]?.httpRequests1dGroups ?? [];
    return days.map((x) => ({ day: x.dimensions.date, requests: x.sum.requests, cached: x.sum.cachedRequests, bytes: x.sum.bytes, threats: x.sum.threats }));
  });

  async function latestHost() {
    const rows = await prisma.opsSample.findMany({ where: { kind: 'host' }, orderBy: { at: 'desc' }, take: 1 });
    return rows[0] ?? null;
  }
  async function uptimeSince(ms) {
    return prisma.opsSample.findMany({ where: { kind: 'uptime', at: { gte: new Date(now() - ms) } }, orderBy: { at: 'asc' } });
  }

  async function report() {
    const [host, up30, reqRows, jobs, out, head, cf] = await Promise.all([
      latestHost(), uptimeSince(30 * DAY),
      prisma.opsSample.findMany({ where: { kind: 'requests', at: { gte: new Date(now() - 7 * DAY) } }, orderBy: { at: 'asc' } }),
      prisma.adminJob.findMany({ orderBy: { createdAt: 'desc' }, take: 10 }),
      outside(), master(), cloudflare(),
    ]);
    // Uptime: per day for 30 days, per hour for the last 24.
    const days = [];
    for (let i = 29; i >= 0; i -= 1) {
      const start = Math.floor((now() - i * DAY) / DAY) * DAY;
      const rows = up30.filter((u) => u.at.getTime() >= start && u.at.getTime() < start + DAY);
      days.push({ day: new Date(start).toISOString().slice(0, 10), checks: rows.length, up: rows.filter((u) => u.data.code === 200).length, ms: median(rows.map((u) => u.data.ms).filter(Number.isFinite)) });
    }
    const hours = [];
    for (let i = 23; i >= 0; i -= 1) {
      const start = Math.floor((now() - i * HOUR) / HOUR) * HOUR;
      const rows = up30.filter((u) => u.at.getTime() >= start && u.at.getTime() < start + HOUR);
      hours.push({ hour: new Date(start).toISOString(), checks: rows.length, up: rows.filter((u) => u.data.code === 200).length, ms: median(rows.map((u) => u.data.ms).filter(Number.isFinite)) });
    }
    const downs = up30.filter((u) => u.data.code !== 200);
    const checks = up30.length;
    const uptime = {
      days, hours, checks,
      percent: checks ? up30.filter((u) => u.data.code === 200).length / checks : null,
      lastDown: downs.at(-1)?.at ?? null,
      lastCheck: up30.at(-1) ? { at: up30.at(-1).at, ...up30.at(-1).data } : null,
    };
    const problems = opsProblems({ uptime: up30.slice(-2).map((u) => u.data), host: host?.data ?? null, hostAt: host?.at?.getTime() ?? null, outside: out, now: now() });
    return {
      uptime,
      host: host ? { at: host.at, ...host.data } : null,
      requests: { ...metricsSnapshot(), history: reqRows.map((r) => ({ at: r.at, total: r.data.total, errors: r.data.byStatus?.['5xx'] ?? 0, limits: Object.values(r.data.limits ?? {}).reduce((a, b) => a + b, 0) })) },
      github: { repo: REPO, outside: out, master: head, behind: head && host?.data?.deployed?.commit ? head.sha !== host.data.deployed.commit : null },
      cloudflare: cf,
      jobs: jobs.map((j) => ({ id: j.id, kind: j.kind, label: JOB_KINDS[j.kind] ?? j.kind, status: j.status, by: j.requestedBy, createdAt: j.createdAt, startedAt: j.startedAt, finishedAt: j.finishedAt, output: j.output })),
      problems,
    };
  }

  /** Run by the watcher every minute: keep the finished hour, tell new problems once, tell finished jobs. */
  async function tick() {
    const hour = takeFinishedHour();
    if (hour) await prisma.opsSample.create({ data: { kind: 'requests', data: hour } });
    const [host, last2, out] = await Promise.all([
      latestHost(),
      prisma.opsSample.findMany({ where: { kind: 'uptime' }, orderBy: { at: 'desc' }, take: 2 }),
      outside(),
    ]);
    const problems = opsProblems({ uptime: last2.reverse().map((u) => u.data), host: host?.data ?? null, hostAt: host?.at?.getTime() ?? null, outside: out, now: now() });
    const row = await prisma.adminSetting.findUnique({ where: { key: 'opsAlerted' } });
    const told = new Set(Array.isArray(row?.value) ? row.value : []);
    // Before the host's first report there is nothing to judge.
    const fresh = problems.filter((p) => !told.has(p.key) && !(p.key === 'host-silent' && !host));
    for (const p of fresh) await notify('ops', { title: p.title, detail: p.detail, href: '#server' });
    const value = problems.map((p) => p.key);
    if (row) await prisma.adminSetting.update({ where: { key: 'opsAlerted' }, data: { value } });
    else await prisma.adminSetting.create({ data: { key: 'opsAlerted', value } });

    const finished = await prisma.adminJob.findMany({ where: { finishedAt: { gte: new Date(now() - 2 * 60_000) } } });
    const seen = await prisma.adminSetting.findUnique({ where: { key: 'jobsTold' } });
    const toldJobs = new Set(Array.isArray(seen?.value) ? seen.value : []);
    for (const j of finished.filter((x) => !toldJobs.has(x.id))) {
      await notify('builds', { title: `${JOB_KINDS[j.kind] ?? j.kind}: ${j.status === 'done' ? 'done' : 'failed'}`, detail: `Asked by ${j.requestedBy}.`, href: '#server' });
      toldJobs.add(j.id);
    }
    const keep = [...toldJobs].slice(-50);
    if (seen) await prisma.adminSetting.update({ where: { key: 'jobsTold' }, data: { value: keep } });
    else if (keep.length) await prisma.adminSetting.create({ data: { key: 'jobsTold', value: keep } });
  }

  function mount(api, { only, log }) {
    api.get('/ops', async (_req, res) => res.json(await report()));
    api.post('/ops/jobs', only(['owner']), async (req, res) => {
      const kind = String(req.body?.kind ?? '');
      if (!JOB_KINDS[kind]) {
        res.status(400).json({ error: 'invalid' });
        return;
      }
      const busy = await prisma.adminJob.count({ where: { kind, status: { in: ['queued', 'running'] } } });
      if (busy) {
        res.status(409).json({ error: 'busy' });
        return;
      }
      const job = await prisma.adminJob.create({ data: { kind, requestedBy: req.admin.name } });
      await log(req.admin, `asked for: ${JOB_KINDS[kind]}`);
      res.json({ job: { id: job.id, status: job.status } });
    });
  }

  return { report, tick, mount };
}
