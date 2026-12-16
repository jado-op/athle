import assert from 'node:assert/strict';
import test from 'node:test';

import { isObjectionable, setExtraWords } from '../src/lib/moderation.js';
import { addUser, fakePrisma, serve } from './helpers/adminFake.js';

async function setup(opts = {}) {
  const prisma = fakePrisma();
  await addUser(prisma, { username: 'jacob' });
  await addUser(prisma, { username: 'dominik', role: 'admin' });
  await addUser(prisma, { username: 'sam', role: 'viewer' });
  const t = Date.now();
  prisma.db.support.push({ id: 's1', email: 'parent@example.com', message: 'How do I delete my account?', createdAt: new Date(t - 3600e3), handledAt: null });
  prisma.db.support.push({ id: 's2', email: null, message: 'Love the app', createdAt: new Date(t - 7200e3), handledAt: null });
  prisma.db.reports.push({ id: 'r1', kind: 'workout', target: 'ABC123', reason: 'spam', reporterId: null, createdAt: new Date(t - 30 * 3600e3), handledAt: null });
  prisma.db.shared.push({ code: 'ABC123', ownerId: 'x', title: 'Leg day', sportSlug: 'soccer', items: [{ itemSlug: 'squat', dose: { sets: 3, reps: 8 } }], createdAt: new Date(t) });
  const server = await serve(prisma, null, opts);
  const login = async (u) => (await server.call('/admin/api/login', { method: 'POST', body: { username: u, password: 'correct horse battery' } })).body.token;
  return { prisma, ...server, j: await login('jacob'), d: await login('dominik'), v: await login('sam') };
}

test('search, notes, assigning (with an alert to the person) and the mine filter', async () => {
  const s = await setup();
  try {
    const dom = s.prisma.db.users.find((u) => u.username === 'dominik');
    assert.equal((await s.call('/admin/api/inbox?q=delete', { token: s.j })).body.support.length, 1);
    await s.call('/admin/api/inbox/support/s1/notes', { method: 'POST', token: s.j, body: { text: 'Parent, wants the kid gone' } });
    assert.equal((await s.call('/admin/api/inbox?q=kid%20gone', { token: s.j })).body.support[0].id, 's1');
    assert.equal((await s.call('/admin/api/inbox/support/s1/notes', { method: 'POST', token: s.v, body: { text: 'x' } })).status, 403);

    dom.email = 'd@example.com';
    dom.prefs = { kinds: { assigned: { mail: true } } };
    await s.call('/admin/api/inbox/support/s1/assign', { method: 'POST', token: s.j, body: { userId: dom.id } });
    assert.equal(s.prisma.db.support[0].assignedTo, dom.id);
    assert.equal(s.prisma.db.mail.at(-1).to, 'd@example.com');
    const mine = await s.call('/admin/api/inbox?mine=1', { token: s.d });
    assert.deepEqual(mine.body.support.map((m) => m.id), ['s1']);
    assert.equal(mine.body.reports.length, 0);
    // A viewer can't be given an item.
    const sam = s.prisma.db.users.find((u) => u.username === 'sam');
    assert.equal((await s.call('/admin/api/inbox/report/r1/assign', { method: 'POST', token: s.j, body: { userId: sam.id } })).status, 400);
  } finally { await s.close(); }
});

test('a reply is queued as mail, quoted, kept as a reply note and closes the message', async () => {
  const s = await setup();
  try {
    assert.equal((await s.call('/admin/api/inbox/support/s2/reply', { method: 'POST', token: s.j, body: { text: 'Thank you very much.' } })).body.error, 'no_email');
    const r = await s.call('/admin/api/inbox/support/s1/reply', { method: 'POST', token: s.j, body: { text: 'Me → Settings → Delete account.' } });
    assert.equal(r.body.queued, true);
    const mail = s.prisma.db.mail.at(-1);
    assert.equal(mail.to, 'parent@example.com');
    assert.equal(mail.kind, 'reply');
    assert.match(mail.text, /> How do I delete my account\?/);
    assert.ok(s.prisma.db.support[0].handledAt);
    assert.equal(s.prisma.db.notes.at(-1).kind, 'reply');
  } finally { await s.close(); }
});

test('drafts: off without a key; with one, only the message text goes out', async () => {
  const off = await setup();
  try {
    assert.equal((await off.call('/admin/api/inbox/support/s1/draft', { method: 'POST', token: off.j, body: {} })).body.error, 'no_key');
  } finally { await off.close(); }
  const seen = [];
  const on = await setup({ drafter: async (input) => { seen.push(input); return 'Hi, here is how.'; } });
  try {
    const r = await on.call('/admin/api/inbox/support/s1/draft', { method: 'POST', token: on.j, body: { templateId: 'delete', hint: 'be brief' } });
    assert.equal(r.body.text, 'Hi, here is how.');
    assert.equal(seen[0].message, 'How do I delete my account?');
    assert.match(seen[0].template, /Delete account/);
    assert.ok(!JSON.stringify(seen).includes('parent@example.com'));
  } finally { await on.close(); }
});

test('templates can be replaced; stats count weeks, outcomes and open reports past 24 h', async () => {
  const s = await setup();
  try {
    const saved = await s.call('/admin/api/inbox/templates', { method: 'POST', token: s.d, body: { templates: [{ id: 'a b', title: 'Hi', text: 'Hello there' }, { title: '', text: 'dropped' }] } });
    assert.deepEqual(saved.body.templates, [{ id: 'ab', title: 'Hi', text: 'Hello there' }]);
    assert.equal((await s.call('/admin/api/inbox', { token: s.j })).body.templates.length, 1);
    const st = await s.call('/admin/api/inbox/stats', { token: s.v });
    assert.equal(st.body.weeks.length, 12);
    assert.equal(st.body.reports.openOver24h, 1);
    assert.equal(st.body.support.total, 2);
  } finally { await s.close(); }
});

test('shared workouts list without the owner; stopping one closes its reports', async () => {
  const s = await setup();
  try {
    const list = await s.call('/admin/api/shared?q=leg', { token: s.v });
    assert.equal(list.body.workouts[0].reports, 1);
    assert.equal(list.body.workouts[0].ownerId, undefined);
    assert.equal((await s.call('/admin/api/shared/ABC123/remove', { method: 'POST', token: s.v })).status, 403);
    await s.call('/admin/api/shared/abc123/remove', { method: 'POST', token: s.d });
    assert.equal(s.prisma.db.shared.length, 0);
    assert.equal(s.prisma.db.reports[0].outcome, 'removed');
  } finally { await s.close(); }
});

test('extra blocked words join the filter everywhere, and matches can be fixed', async () => {
  const s = await setup();
  try {
    s.prisma.db.teams.push({ id: 't1', name: 'Bananarama FC', code: 'QWE', createdAt: new Date() });
    s.prisma.db.announcements.push({ id: 'a1', teamId: 't1', text: 'bring bananarama snacks', createdAt: new Date() });
    assert.equal(isObjectionable('Bananarama FC'), false);
    await s.call('/admin/api/words', { method: 'POST', token: s.j, body: { extra: ['Bananarama', 'x'] } });
    assert.equal(isObjectionable('Bananarama FC'), true);
    assert.equal(isObjectionable('b a n a n a r a m a'), true);
    const w = await s.call('/admin/api/words', { token: s.v });
    assert.deepEqual(w.body.extra, ['bananarama']);
    assert.deepEqual(w.body.matches.map((m) => m.kind).sort(), ['announcement', 'team']);
    await s.call('/admin/api/words/team/t1/fix', { method: 'POST', token: s.j });
    await s.call('/admin/api/words/announcement/a1/fix', { method: 'POST', token: s.j });
    assert.equal(s.prisma.db.teams[0].name, 'Team QWE');
    assert.equal(s.prisma.db.announcements.length, 0);
    assert.equal(s.prisma.db.settings.find((x) => x.key === 'blockedWords').value[0], 'bananarama');
  } finally {
    setExtraWords([]);
    await s.close();
  }
});
