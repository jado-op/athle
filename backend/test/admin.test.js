import assert from 'node:assert/strict';
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import test from 'node:test';

import { checkPassword, hashPassword } from '../src/lib/adminAuth.js';
import { addUser, fakePrisma, serve } from './helpers/adminFake.js';


test('passwords hash with scrypt and check', () => {
  const stored = hashPassword('a long admin password');
  assert.ok(stored.startsWith('scrypt$'));
  assert.equal(checkPassword('a long admin password', stored), true);
  assert.equal(checkPassword('wrong', stored), false);
  assert.equal(checkPassword('x', 'garbage'), false);
});

test('sign-in: wrong password is refused, the right one gives a token that works', async () => {
  const prisma = fakePrisma();
  await addUser(prisma, { username: 'jacob' });
  const { call, close } = await serve(prisma);
  try {
    assert.equal((await call('/admin/api/me')).status, 401);
    assert.equal((await call('/admin/api/login', { method: 'POST', body: { username: 'jacob', password: 'nope' } })).status, 401);
    assert.equal((await call('/admin/api/login', { method: 'POST', body: { username: 'nobody', password: 'nope' } })).status, 401);
    const ok = await call('/admin/api/login', { method: 'POST', body: { username: 'Jacob', password: 'correct horse battery' } });
    assert.equal(ok.status, 200);
    assert.equal(ok.body.user.username, 'jacob');
    assert.equal(ok.body.user.passwordHash, undefined);
    // Only the token's hash is stored.
    assert.notEqual(prisma.db.sessions[0].tokenHash, ok.body.token);
    const me = await call('/admin/api/me', { token: ok.body.token });
    assert.equal(me.body.user.name, 'Jacob');
    await call('/admin/api/logout', { method: 'POST', token: ok.body.token });
    assert.equal((await call('/admin/api/me', { token: ok.body.token })).status, 401);
  } finally { await close(); }
});

test('a one-time password must be replaced before anything else', async () => {
  const prisma = fakePrisma();
  await addUser(prisma, { username: 'dominik', role: 'admin', password: 'temporary-pass-1', mustChange: true });
  const { call, close } = await serve(prisma);
  try {
    const { body } = await call('/admin/api/login', { method: 'POST', body: { username: 'dominik', password: 'temporary-pass-1' } });
    assert.equal(body.user.mustChange, true);
    assert.equal((await call('/admin/api/inbox', { token: body.token })).body.error, 'must_change');
    assert.equal((await call('/admin/api/password', { method: 'POST', token: body.token, body: { current: 'temporary-pass-1', next: 'short' } })).status, 400);
    const changed = await call('/admin/api/password', { method: 'POST', token: body.token, body: { current: 'temporary-pass-1', next: 'a much longer password' } });
    assert.equal(changed.body.user.mustChange, false);
    assert.equal((await call('/admin/api/inbox', { token: body.token })).status, 200);
  } finally { await close(); }
});

test('people: only an owner, the last owner stays, new logins get a one-time password', async () => {
  const prisma = fakePrisma();
  const owner = await addUser(prisma, { username: 'jacob' });
  await addUser(prisma, { username: 'viewer', role: 'viewer' });
  const { call, close } = await serve(prisma);
  try {
    const v = (await call('/admin/api/login', { method: 'POST', body: { username: 'viewer', password: 'correct horse battery' } })).body.token;
    assert.equal((await call('/admin/api/people', { token: v })).status, 403);
    const o = (await call('/admin/api/login', { method: 'POST', body: { username: 'jacob', password: 'correct horse battery' } })).body.token;
    const made = await call('/admin/api/people', { method: 'POST', token: o, body: { username: 'dominik', name: 'Dominik', role: 'admin' } });
    assert.equal(made.status, 200);
    assert.ok(made.body.password.length >= 12);
    assert.equal(made.body.user.mustChange, true);
    assert.equal((await call('/admin/api/people', { method: 'POST', token: o, body: { username: 'dominik', name: 'Again' } })).status, 409);
    const self = await call(`/admin/api/people/${owner.id}`, { method: 'PATCH', token: o, body: { role: 'viewer' } });
    assert.equal(self.body.error, 'last_owner');
    assert.ok(prisma.db.activity.some((a) => a.action === 'added Dominik as admin'));
  } finally { await close(); }
});

test('inbox: a viewer reads, an admin stops sharing a reported workout and closes every report about it', async () => {
  const prisma = fakePrisma();
  await addUser(prisma, { username: 'jacob', role: 'admin' });
  await addUser(prisma, { username: 'viewer', role: 'viewer' });
  const t = new Date();
  prisma.db.shared.push({ code: 'ABC123', title: 'Leg day', sportSlug: 'soccer', items: [{}, {}], createdAt: t });
  prisma.db.reports.push(
    { id: 'r1', kind: 'workout', target: 'abc123', reason: 'spam', reporterId: 'a', createdAt: t, handledAt: null },
    { id: 'r2', kind: 'workout', target: 'abc123', reason: null, reporterId: null, createdAt: t, handledAt: null },
  );
  prisma.db.support.push({ id: 's1', email: 'x@example.com', message: 'Hi', createdAt: t, handledAt: null });
  const { call, close } = await serve(prisma);
  try {
    const v = (await call('/admin/api/login', { method: 'POST', body: { username: 'viewer', password: 'correct horse battery' } })).body.token;
    const seen = await call('/admin/api/inbox', { token: v });
    assert.equal(seen.body.reports[0].workout.title, 'Leg day');
    assert.equal(seen.body.reports[0].reporterId, undefined);
    assert.equal((await call('/admin/api/inbox/reports/r1', { method: 'POST', token: v, body: { action: 'remove' } })).status, 403);
    const a = (await call('/admin/api/login', { method: 'POST', body: { username: 'jacob', password: 'correct horse battery' } })).body.token;
    assert.equal((await call('/admin/api/inbox/reports/r1', { method: 'POST', token: a, body: { action: 'remove' } })).status, 200);
    assert.equal(prisma.db.shared.length, 0);
    assert.deepEqual(prisma.db.reports.map((r) => r.outcome), ['removed', 'removed']);
    await call('/admin/api/inbox/support/s1', { method: 'POST', token: a, body: { action: 'done' } });
    assert.equal(prisma.db.support[0].handledBy, 'Jacob');
  } finally { await close(); }
});

test('the page is served with a strict CSP and no indexing', async () => {
  const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'admin-web-'));
  fs.mkdirSync(path.join(dir, 'admin'));
  fs.writeFileSync(path.join(dir, 'admin', 'index.html'), '<!doctype html><title>ATHLE Admin</title>');
  const { call, close } = await serve(fakePrisma(), dir);
  try {
    const redirect = await call('/admin');
    assert.equal(redirect.status, 301);
    assert.equal(redirect.headers.get('location'), 'admin/');
    const res = await call('/admin/');
    assert.match(res.headers.get('content-security-policy'), /default-src 'self'/);
    assert.doesNotMatch(res.headers.get('content-security-policy'), /unsafe-inline/);
    assert.equal(res.headers.get('x-robots-tag'), 'noindex, nofollow');
    assert.equal((await call('/admin/api/nothing')).status, 401);
  } finally { await close(); fs.rmSync(dir, { recursive: true }); }
});

test('pulse: nothing on the first ask, then only what came after, never an athlete id', async () => {
  const prisma = fakePrisma();
  const viewer = await addUser(prisma, { username: 'jacob', role: 'owner' });
  const { call, close } = await serve(prisma);
  try {
    const token = (await call('/admin/api/login', { method: 'POST', body: { username: 'jacob', password: 'correct horse battery' } })).body.token;
    const first = await call('/admin/api/pulse', { token });
    assert.deepEqual(first.body.events, []);
    await new Promise((r) => setTimeout(r, 5));
    const later = new Date();
    prisma.db.athletes.push({ id: 'secret-athlete', createdAt: later });
    prisma.db.reports.push({ id: 'r9', kind: 'workout', target: 'X', createdAt: later, handledAt: null });
    prisma.db.support.push({ id: 's9', email: 'p@example.com', message: 'private', createdAt: later, handledAt: null });
    prisma.db.activity.push({ id: 'a1', userId: 'someone-else', name: 'Dominik', action: 'closed a support message', createdAt: later });
    prisma.db.activity.push({ id: 'a2', userId: viewer.id, name: 'Jacob', action: 'own action', createdAt: later });
    const next = await call(`/admin/api/pulse?after=${encodeURIComponent(first.body.now)}`, { token });
    assert.deepEqual(next.body.events.map((e) => e.type).sort(), ['admin', 'athletes', 'report', 'support']);
    const text = JSON.stringify(next.body);
    assert.doesNotMatch(text, /secret-athlete|p@example\.com|private|own action/);
    assert.deepEqual(next.body.open, { reports: 1, support: 1 });
  } finally { await close(); }
});
