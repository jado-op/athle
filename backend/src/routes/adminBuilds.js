import { createAsc } from '../lib/ascClient.js';

/**
 * The Builds page (plan items 29–37): GitHub Actions on master, TestFlight runs, the next free build number
 * and the Mac one-liner, the What's new sheet as the next build shows it, and — with a read-only App Store
 * Connect key — TestFlight builds, the App Store submission, crashes testers sent and App Store reviews.
 * The "Build TestFlight" button needs a GitHub token and only runs on a green check of master's newest commit
 * (a failed Watch job alone doesn't hold it back, owner 2026-12-02). Crash reports and reviews never show who
 * sent them: no email, no tester comment, no nickname.
 */

const REPO = process.env.GITHUB_REPO || 'jado-op/athle';
const RAW = `https://raw.githubusercontent.com/${REPO}/master`;

/** The releases in WhatsNew.swift, newest first. */
export function parseWhatsNew(src) {
  const out = [];
  const releaseRe = /WhatsNewRelease\(build:\s*(\d+),\s*items:\s*\[([\s\S]*?)\]\s*\)/g;
  const str = '"((?:[^"\\\\]|\\\\.)*)"';
  const itemRe = new RegExp(`WhatsNewItem\\(symbol:\\s*${str},\\s*title:\\s*${str},\\s*detail:\\s*${str}\\s*\\)`, 'g');
  for (const r of src.matchAll(releaseRe)) {
    const items = [...r[2].matchAll(itemRe)].map((m) => ({ symbol: m[1], title: m[2].replace(/\\"/g, '"'), detail: m[3].replace(/\\"/g, '"') }));
    out.push({ build: Number(r[1]), items });
  }
  return out.sort((a, b) => b.build - a.build);
}

/** The newest run of each workflow. */
export function latestPerWorkflow(runs) {
  const seen = new Map();
  for (const r of runs) if (!seen.has(r.name)) seen.set(r.name, r);
  return [...seen.values()].map((r) => ({
    name: r.name, status: r.status, conclusion: r.conclusion, sha: r.head_sha?.slice(0, 7), title: r.display_title?.split('\n')[0]?.slice(0, 120),
    number: r.run_number, at: r.created_at, url: r.html_url,
    seconds: r.updated_at && r.run_started_at ? Math.max(0, (Date.parse(r.updated_at) - Date.parse(r.run_started_at)) / 1000) : null,
  })).sort((a, b) => a.name.localeCompare(b.name));
}

/** One above the highest build number anything knows about. */
export function nextBuildNumber({ ascBuilds = [], testflightRuns = [], handover = null, whatsNew = [], marked = 0 }) {
  const sources = [
    ['a build marked as used here', Number(marked) || 0],
    ['App Store Connect', Math.max(0, ...ascBuilds.map((b) => Number(b.version) || 0))],
    ['GitHub TestFlight runs', Math.max(0, ...testflightRuns.map((r) => r.run_number || 0))],
    ['the handover', Number(handover?.match(/Last verified upload (\d+)/)?.[1] ?? 0)],
    ['What\'s new', Math.max(0, ...whatsNew.map((r) => r.build))],
  ];
  const [from, high] = sources.reduce((best, s) => (s[1] > best[1] ? s : best), ['', 0]);
  return { next: high + 1, highest: high, from };
}

/** May TestFlight be built from this check run? Green, or red only because of the Watch job. */
export function checkAllowsBuild(run, jobs = []) {
  if (!run) return { ok: false, why: 'No check has run on master\'s newest commit yet.' };
  if (run.status !== 'completed') return { ok: false, why: 'The check is still running.' };
  if (run.conclusion === 'success') return { ok: true };
  const failed = jobs.filter((j) => j.conclusion && !['success', 'skipped'].includes(j.conclusion));
  if (run.conclusion === 'failure' && failed.length && failed.every((j) => /watch/i.test(j.name))) return { ok: true, note: 'Only the Watch build failed.' };
  return { ok: false, why: `The check ${run.conclusion === 'failure' ? 'failed' : `ended as ${run.conclusion}`}${failed.length ? `: ${failed.map((j) => j.name).join(', ')}` : ''}.` };
}

export function createBuilds({ prisma, now, fetchImpl = fetch, notify, env = process.env }) {
  const asc = createAsc({ env, now, fetchImpl });
  const cache = new Map();
  async function cached(key, ms, fn) {
    const hit = cache.get(key);
    if (hit && now() - hit.at < ms) return hit.value;
    try {
      const value = await fn();
      cache.set(key, { at: now(), value });
      return value;
    } catch (err) {
      return hit?.value ?? { error: err.message };
    }
  }
  const ghHeaders = () => ({ Accept: 'application/vnd.github+json', 'User-Agent': 'athle-admin', ...(env.GITHUB_TOKEN ? { Authorization: `Bearer ${env.GITHUB_TOKEN}` } : {}) });
  async function gh(path) {
    const res = await fetchImpl(`https://api.github.com/repos/${REPO}${path}`, { headers: ghHeaders() });
    if (!res.ok) throw new Error(`github ${res.status}`);
    return res.json();
  }
  async function raw(file) {
    const res = await fetchImpl(`${RAW}/${file}`, { headers: { 'User-Agent': 'athle-admin' } });
    if (!res.ok) throw new Error(`raw ${res.status}`);
    return res.text();
  }

  const github = () => cached('github', 3 * 60_000, async () => {
    const [runs, tf, head] = await Promise.all([
      gh('/actions/runs?branch=master&per_page=60'),
      gh('/actions/workflows/testflight.yml/runs?per_page=8'),
      gh('/commits/master'),
    ]);
    const workflows = latestPerWorkflow(runs.workflow_runs ?? []);
    const check = (runs.workflow_runs ?? []).find((r) => r.name === 'check' && r.head_sha === head.sha) ?? null;
    let failedJobs = [];
    if (check?.conclusion === 'failure') failedJobs = ((await gh(`/actions/runs/${check.id}/jobs?per_page=50`)).jobs ?? []).map((j) => ({ name: j.name, conclusion: j.conclusion }));
    return {
      workflows,
      testflight: (tf.workflow_runs ?? []).map((r) => ({ number: r.run_number, status: r.status, conclusion: r.conclusion, sha: r.head_sha?.slice(0, 7), at: r.created_at, url: r.html_url })),
      head: { sha: head.sha?.slice(0, 7), fullSha: head.sha, subject: head.commit?.message?.split('\n')[0]?.slice(0, 120), at: head.commit?.committer?.date },
      gate: checkAllowsBuild(check, failedJobs),
      failedJobs,
    };
  });

  const repoFiles = () => cached('repo', 10 * 60_000, async () => {
    const [whats, handover] = await Promise.all([raw('app/Shared/Sources/WhatsNew.swift'), raw('docs/HANDOVER.md').catch(() => '')]);
    return { whatsNew: parseWhatsNew(whats), handover };
  });

  const ascPart = (key, fn) => (asc ? cached(`asc-${key}`, 5 * 60_000, async () => {
    const app = await asc.app();
    if (!app) throw new Error('app not found');
    return fn(app);
  }) : Promise.resolve(null));

  const ascBuilds = () => ascPart('builds', async (app) => {
    const r = await asc.get(`/v1/builds?filter[app]=${app}&sort=-uploadedDate&limit=12&include=buildBetaDetail&fields[builds]=version,uploadedDate,processingState,expired,buildBetaDetail&fields[buildBetaDetails]=internalBuildState,externalBuildState`);
    const beta = new Map((r?.included ?? []).filter((x) => x.type === 'buildBetaDetails').map((x) => [x.id, x.attributes]));
    return (r?.data ?? []).map((b) => {
      const d = beta.get(b.relationships?.buildBetaDetail?.data?.id) ?? {};
      return { version: b.attributes.version, uploadedAt: b.attributes.uploadedDate, processing: b.attributes.processingState, expired: b.attributes.expired, internal: d.internalBuildState ?? null, external: d.externalBuildState ?? null };
    });
  });
  const ascVersions = () => ascPart('versions', async (app) => {
    const r = await asc.get(`/v1/apps/${app}/appStoreVersions?limit=3&fields[appStoreVersions]=versionString,appStoreState,appVersionState,createdDate`);
    return (r?.data ?? []).map((v) => ({ version: v.attributes.versionString, state: v.attributes.appVersionState ?? v.attributes.appStoreState, at: v.attributes.createdDate }));
  });
  const ascReviews = () => ascPart('reviews', async (app) => {
    const r = await asc.get(`/v1/apps/${app}/customerReviews?sort=-createdDate&limit=20`);
    // The nickname stays out: reviewers may be young athletes.
    return (r?.data ?? []).map((x) => ({ id: x.id, rating: x.attributes.rating, title: x.attributes.title, body: x.attributes.body, territory: x.attributes.territory, at: x.attributes.createdDate }));
  });
  const ascCrashes = () => ascPart('crashes', async (app) => {
    const r = await asc.get(`/v1/apps/${app}/betaFeedbackCrashSubmissions?sort=-createdDate&limit=20&include=build&fields[builds]=version`);
    const builds = new Map((r?.included ?? []).filter((x) => x.type === 'builds').map((x) => [x.id, x.attributes.version]));
    // No email and no comment: only the device, the system and the build.
    return (r?.data ?? []).map((x) => ({
      id: x.id, at: x.attributes.createdDate, device: x.attributes.deviceModel, os: x.attributes.osVersion,
      build: builds.get(x.relationships?.build?.data?.id) ?? null, uptimeSec: x.attributes.appUptimeInMilliseconds ? Math.round(x.attributes.appUptimeInMilliseconds / 1000) : null,
    }));
  });

  async function report() {
    const [gh_, repo, builds, versions, reviews, crashes] = await Promise.all([github(), repoFiles(), ascBuilds(), ascVersions(), ascReviews(), ascCrashes()]);
    const okList = (x) => (Array.isArray(x) ? x : []);
    const next = nextBuildNumber({
      ascBuilds: okList(builds), testflightRuns: okList(gh_?.testflight).map((r) => ({ run_number: r.number })),
      handover: repo?.handover ?? null, whatsNew: okList(repo?.whatsNew),
      marked: (await prisma.adminSetting.findUnique({ where: { key: 'buildUsed' } }))?.value?.build ?? 0,
    });
    return {
      repo: REPO,
      github: gh_?.error ? { error: gh_.error } : gh_,
      next,
      oneLiner: `cd "$HOME/athle" && git pull --rebase origin master && sh tools/local-check.sh && BUILD=${next.next} sh tools/local-testflight.sh`,
      whatsNew: okList(repo?.whatsNew),
      asc: asc ? {
        builds: builds?.error ? { error: builds.error } : builds,
        versions: versions?.error ? { error: versions.error } : versions,
        reviews: reviews?.error ? { error: reviews.error } : reviews,
        crashes: crashes?.error ? { error: crashes.error } : crashes,
      } : null,
      canDispatch: Boolean(env.GITHUB_TOKEN),
    };
  }

  /** New crashes, new reviews and a red check on master become 'builds' alerts, once each. */
  async function tick() {
    const [gh_, reviews, crashes] = await Promise.all([github(), ascReviews(), ascCrashes()]);
    const row = await prisma.adminSetting.findUnique({ where: { key: 'buildsSeen' } });
    const first = !row;
    const seen = { crashes: [], reviews: [], runs: [], ...(row?.value && typeof row.value === 'object' ? row.value : {}) };
    const fresh = [];
    for (const c of Array.isArray(crashes) ? crashes : []) {
      if (seen.crashes.includes(c.id)) continue;
      seen.crashes.push(c.id);
      fresh.push({ title: `A tester's app crashed${c.build ? ` (build ${c.build})` : ''}`, detail: [c.device, c.os].filter(Boolean).join(' · '), href: '#builds' });
    }
    for (const r of Array.isArray(reviews) ? reviews : []) {
      if (seen.reviews.includes(r.id)) continue;
      seen.reviews.push(r.id);
      fresh.push({ title: `New App Store review: ${'★'.repeat(r.rating ?? 0)}`, detail: r.title ?? '', href: '#builds' });
    }
    const check = gh_?.workflows?.find((w) => w.name === 'check');
    if (check?.conclusion === 'failure' && !seen.runs.includes(check.number)) {
      seen.runs.push(check.number);
      fresh.push({ title: 'The check failed on master', detail: `${check.sha} ${check.title ?? ''}`.trim(), href: '#builds' });
    }
    if (!first) for (const f of fresh) await notify('builds', f);
    const value = { crashes: seen.crashes.slice(-200), reviews: seen.reviews.slice(-200), runs: seen.runs.slice(-50) };
    if (row) await prisma.adminSetting.update({ where: { key: 'buildsSeen' }, data: { value } });
    else await prisma.adminSetting.create({ data: { key: 'buildsSeen', value } });
  }

  function mount(api, { only, log }) {
    api.get('/builds', only(['owner', 'admin']), async (_req, res) => res.json(await report()));

    api.get('/builds/crash/:id', only(['owner', 'admin']), async (req, res) => {
      if (!asc || !/^[\w-]{1,80}$/.test(req.params.id)) {
        res.status(404).json({ error: 'not_found' });
        return;
      }
      const r = await asc.get(`/v1/betaFeedbackCrashSubmissions/${req.params.id}/crashLog`);
      const text = r?.data?.attributes?.logText ?? '';
      res.json({ log: text.slice(0, 60_000) });
    });

    // A build uploaded from the Mac is invisible here without an App Store Connect key: say it was used.
    api.post('/builds/used', only(['owner', 'admin']), async (req, res) => {
      const build = Number(req.body?.build);
      if (!Number.isInteger(build) || build < 1 || build > 100_000) {
        res.status(400).json({ error: 'invalid' });
        return;
      }
      const row = await prisma.adminSetting.findUnique({ where: { key: 'buildUsed' } });
      const value = { build: Math.max(build, row?.value?.build ?? 0), by: req.admin.name, at: new Date(now()).toISOString() };
      if (row) await prisma.adminSetting.update({ where: { key: 'buildUsed' }, data: { value } });
      else await prisma.adminSetting.create({ data: { key: 'buildUsed', value } });
      await log(req.admin, `marked build ${build} as used`);
      res.json({ ok: true, next: value.build + 1 });
    });

    api.post('/builds/testflight', only(['owner']), async (req, res) => {
      if (!env.GITHUB_TOKEN) {
        res.status(409).json({ error: 'no_token' });
        return;
      }
      cache.delete('github');
      const g = await github();
      if (g?.error) {
        res.status(502).json({ error: 'github' });
        return;
      }
      if (!g.gate.ok) {
        res.status(409).json({ error: 'not_green', why: g.gate.why });
        return;
      }
      const notes = String(req.body?.notes ?? '').slice(0, 300) || g.head.subject;
      const r = await fetchImpl(`https://api.github.com/repos/${REPO}/actions/workflows/testflight.yml/dispatches`, {
        method: 'POST', headers: { ...ghHeaders(), 'Content-Type': 'application/json' }, body: JSON.stringify({ ref: 'master', inputs: { notes } }),
      });
      if (r.status !== 204) {
        res.status(502).json({ error: 'dispatch_failed', status: r.status });
        return;
      }
      await log(req.admin, `started a TestFlight build of ${g.head.sha}`);
      cache.delete('github');
      res.json({ ok: true, sha: g.head.sha });
    });
  }

  return { report, tick, mount };
}
