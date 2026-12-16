import assert from 'node:assert/strict';
import test from 'node:test';
import { checkAllowsBuild, createBuilds, latestPerWorkflow, nextBuildNumber, parseWhatsNew } from '../src/routes/adminBuilds.js';
import { fakePrisma } from './helpers/adminFake.js';

const SWIFT = `
    public static let releases: [WhatsNewRelease] = [
        WhatsNewRelease(build: 282, items: [
            WhatsNewItem(symbol: "globe", title: "ATHLE in your language",
                         detail: "English, German. Change it in Me → Settings → Language."),
            WhatsNewItem(symbol: "book", title: "Say \\"hi\\"", detail: "Two."),
        ]),
        WhatsNewRelease(build: 284, items: [
            WhatsNewItem(symbol: "star", title: "Newer", detail: "Three."),
        ]),
    ]`;

test("What's new is read from the Swift file, newest first", () => {
  const r = parseWhatsNew(SWIFT);
  assert.deepEqual(r.map((x) => x.build), [284, 282]);
  assert.equal(r[1].items.length, 2);
  assert.equal(r[1].items[0].detail, 'English, German. Change it in Me → Settings → Language.');
  assert.equal(r[1].items[1].title, 'Say "hi"');
});

test('the next build number is one above anything known', () => {
  assert.deepEqual(nextBuildNumber({ ascBuilds: [{ version: '283' }], testflightRuns: [{ run_number: 279 }], handover: 'Last verified upload 282.', whatsNew: [{ build: 282 }] }), { next: 284, highest: 283, from: 'App Store Connect' });
  assert.equal(nextBuildNumber({ handover: 'Last verified upload 282.' }).next, 283);
  assert.deepEqual(nextBuildNumber({ handover: 'Last verified upload 282.', marked: 283 }), { next: 284, highest: 283, from: 'a build marked as used here' });
});

test('TestFlight builds only from a green check, or one where only the Watch failed', () => {
  assert.equal(checkAllowsBuild(null).ok, false);
  assert.equal(checkAllowsBuild({ status: 'in_progress' }).ok, false);
  assert.equal(checkAllowsBuild({ status: 'completed', conclusion: 'success' }).ok, true);
  assert.equal(checkAllowsBuild({ status: 'completed', conclusion: 'failure' }, [{ name: 'Watch app build', conclusion: 'failure' }, { name: 'iPhone', conclusion: 'success' }]).ok, true);
  const red = checkAllowsBuild({ status: 'completed', conclusion: 'failure' }, [{ name: 'Unit tests', conclusion: 'failure' }]);
  assert.equal(red.ok, false);
  assert.match(red.why, /Unit tests/);
});

test('latest run per workflow', () => {
  const r = latestPerWorkflow([
    { name: 'check', status: 'completed', conclusion: 'success', run_number: 9, head_sha: 'abcdef123', display_title: 'B' },
    { name: 'check', status: 'completed', conclusion: 'failure', run_number: 8, head_sha: '1234567aa', display_title: 'A' },
    { name: 'uptime', status: 'completed', conclusion: 'success', run_number: 3, head_sha: 'abcdef123' },
  ]);
  assert.deepEqual(r.map((x) => [x.name, x.number]), [['check', 9], ['uptime', 3]]);
});

const fakeFetch = (checkConclusion) => async (url, opts = {}) => {
  const json = (body, status = 200) => ({ ok: status < 300, status, json: async () => body, text: async () => (typeof body === 'string' ? body : JSON.stringify(body)) });
  if (url.includes('/dispatches')) return { ok: true, status: 204, json: async () => ({}) };
  if (url.includes('raw.githubusercontent.com') && url.endsWith('WhatsNew.swift')) return json(SWIFT);
  if (url.includes('raw.githubusercontent.com')) return json('Last verified upload 282.');
  if (url.includes('/commits/master')) return json({ sha: 'abcdef1234', commit: { message: 'Fix things\nbody', committer: { date: '2026-12-16T00:00:00Z' } } });
  if (url.includes('/actions/workflows/testflight.yml/runs')) return json({ workflow_runs: [{ run_number: 280, status: 'completed', conclusion: 'success', head_sha: 'x' }] });
  if (url.includes('/jobs')) return json({ jobs: [{ name: 'Unit tests', conclusion: 'failure' }] });
  if (url.includes('/actions/runs')) return json({ workflow_runs: [{ id: 1, name: 'check', status: 'completed', conclusion: checkConclusion, run_number: 50, head_sha: 'abcdef1234', display_title: 'Fix things' }] });
  return json({}, 404);
};

test('report and the build button: refused on red, logged on green, never without a token', async () => {
  const prisma = fakePrisma();
  const told = [];
  const red = createBuilds({ prisma, now: () => Date.now(), fetchImpl: fakeFetch('failure'), notify: async (k, m) => told.push(m.title), env: {} });
  const r = await red.report();
  assert.equal(r.next.next, 285);
  assert.equal(r.asc, null);
  assert.equal(r.canDispatch, false);
  assert.equal(r.github.gate.ok, false);
  assert.match(r.oneLiner, /BUILD=285 sh tools\/local-testflight\.sh$/);

  // First tick only remembers what is there; a later new red run is told.
  await red.tick();
  assert.deepEqual(told, []);

  const routes = {};
  const api = { get: (p, ...h) => { routes[`GET ${p}`] = h.at(-1); }, post: (p, ...h) => { routes[`POST ${p}`] = h.at(-1); } };
  const logged = [];
  const call = async (builds, env) => {
    builds.mount(api, { only: () => (_q, _s, n) => n(), log: async (_a, what) => logged.push(what) });
    let out;
    const res = { status(c) { this.code = c; return this; }, json(b) { out = { code: this.code ?? 200, ...b }; } };
    await routes['POST /builds/testflight']({ admin: { name: 'Jacob' }, body: {} }, res);
    return out;
  };
  assert.equal((await call(red, {})).error, 'no_token');
  const redTok = createBuilds({ prisma, now: () => Date.now(), fetchImpl: fakeFetch('failure'), notify: async () => {}, env: { GITHUB_TOKEN: 't' } });
  assert.equal((await call(redTok)).error, 'not_green');
  const green = createBuilds({ prisma, now: () => Date.now(), fetchImpl: fakeFetch('success'), notify: async () => {}, env: { GITHUB_TOKEN: 't' } });
  assert.equal((await call(green)).ok, true);
  assert.deepEqual(logged, ['started a TestFlight build of abcdef1']);
});
