import assert from 'node:assert/strict';
import test from 'node:test';
import { opsProblems, createOps } from '../src/routes/adminOps.js';
import { fakePrisma } from './helpers/adminFake.js';

const NOW = Date.parse('2026-12-16T12:00:00Z');
const host = (over = {}) => ({
  backups: { files: [{ at: NOW / 1000 - 3600, size: 36000 }], offsite: true },
  disk: [{ mount: '/', size: 100, used: 50, free: 50 }],
  containers: [{ name: 'student-athlete-api-1', state: 'running' }],
  certs: [{ host: 'api.lejacob.dev', notAfter: 'Aug 30 17:49:00 2041 GMT' }],
  parentMail: { lastRun: { at: NOW / 1000 - 300, status: 'ok' } },
  ...over,
});

test('a healthy server has no problems', () => {
  assert.deepEqual(opsProblems({ uptime: [{ code: 200 }, { code: 200 }], host: host(), hostAt: NOW - 600_000, now: NOW }), []);
});

test('problems: API down twice, old backup, full disk, stopped container, cert ending, silent host', () => {
  const keys = (args) => opsProblems({ now: NOW, ...args }).map((p) => p.key);
  assert.deepEqual(keys({ uptime: [{ code: 502 }, { code: 0 }], host: host(), hostAt: NOW }), ['api-down']);
  assert.deepEqual(keys({ uptime: [{ code: 200 }, { code: 502 }], host: host(), hostAt: NOW }), []);
  assert.ok(keys({ host: host({ backups: { files: [{ at: NOW / 1000 - 30 * 3600, size: 1 }], offsite: true } }), hostAt: NOW }).includes('backup-old'));
  assert.ok(keys({ host: host({ disk: [{ mount: '/', size: 100, used: 95, free: 5 }] }), hostAt: NOW }).includes('disk-/'));
  assert.ok(keys({ host: host({ containers: [{ name: 'db', state: 'exited', status: 'Exited (1)' }] }), hostAt: NOW }).includes('container-db'));
  assert.ok(keys({ host: host({ certs: [{ host: 'x', notAfter: new Date(NOW + 3 * 86_400_000).toUTCString() }] }), hostAt: NOW }).includes('cert-x'));
  assert.ok(keys({ host: host(), hostAt: NOW - 3 * 3_600_000 }).includes('host-silent'));
});

test('tick tells a new problem once, and a finished job once', async () => {
  const prisma = fakePrisma();
  const told = [];
  const ops = createOps({ prisma, now: () => NOW, fetchImpl: async () => ({ ok: false, status: 503, json: async () => ({}) }), notify: async (kind, m) => told.push([kind, m.title]) });
  await prisma.opsSample.create({ data: { kind: 'host', at: new Date(NOW - 60_000), data: host({ disk: [{ mount: '/', size: 100, used: 95, free: 5 }] }) } });
  await ops.tick();
  await ops.tick();
  assert.deepEqual(told.map((t) => t[0]), ['ops']);
  await prisma.adminJob.create({ data: { kind: 'website-deploy', requestedBy: 'Jacob', status: 'done', finishedAt: new Date(NOW - 30_000) } });
  await ops.tick();
  await ops.tick();
  assert.deepEqual(told.map((t) => t[0]), ['ops', 'builds']);
  const report = await ops.report();
  assert.equal(report.problems[0].key, 'disk-/');
  assert.equal(report.jobs[0].label, 'Deploy the website');
});
