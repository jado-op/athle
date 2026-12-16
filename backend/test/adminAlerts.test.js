import assert from 'node:assert/strict';
import crypto from 'node:crypto';
import test from 'node:test';

import { createWatcher } from '../src/routes/adminAlerts.js';
import { createNotify, inQuietHours, prefsOf } from '../src/routes/adminNotify.js';
import { createPush, encryptPayload, newVapidKeys, vapidHeader } from '../src/lib/webPush.js';
import { addUser, fakePrisma, serve } from './helpers/adminFake.js';

const hmac = (k, d) => crypto.createHmac('sha256', k).update(d).digest();

/** What a browser does with a push: RFC 8291 decryption with its own private key. */
function browserDecrypt(body, ua, authSecret) {
  const salt = body.subarray(0, 16);
  const idlen = body[20];
  const asPublic = body.subarray(21, 21 + idlen);
  const ct = body.subarray(21 + idlen);
  const shared = ua.computeSecret(asPublic);
  const prkKey = hmac(authSecret, shared);
  const ikm = hmac(prkKey, Buffer.concat([Buffer.from('WebPush: info\0'), ua.getPublicKey(), asPublic, Buffer.from([1])]));
  const prk = hmac(salt, ikm);
  const cek = hmac(prk, Buffer.from('Content-Encoding: aes128gcm\0\x01', 'binary')).subarray(0, 16);
  const nonce = hmac(prk, Buffer.from('Content-Encoding: nonce\0\x01', 'binary')).subarray(0, 12);
  const d = crypto.createDecipheriv('aes-128-gcm', cek, nonce);
  d.setAuthTag(ct.subarray(ct.length - 16));
  const plain = Buffer.concat([d.update(ct.subarray(0, ct.length - 16)), d.final()]);
  assert.equal(plain.at(-1), 2);
  return plain.subarray(0, -1).toString();
}

function fakeBrowser() {
  const ua = crypto.createECDH('prime256v1');
  ua.generateKeys();
  const auth = crypto.randomBytes(16);
  return { ua, auth, keys: { p256dh: ua.getPublicKey().toString('base64url'), auth: auth.toString('base64url') } };
}

test('a push payload decrypts the way a browser does it', () => {
  const b = fakeBrowser();
  const body = encryptPayload(JSON.stringify({ title: 'Hi' }), b.keys);
  assert.deepEqual(JSON.parse(browserDecrypt(body, b.ua, b.auth)), { title: 'Hi' });
});

test('the VAPID token is signed by our key for the push service only', () => {
  const v = newVapidKeys();
  const h = vapidHeader({ endpoint: 'https://web.push.apple.com/abc', vapid: v, now: 0 });
  const [, t, k] = h.match(/^vapid t=([^,]+), k=(.+)$/);
  assert.equal(k, v.publicKey);
  const [head, claims, sig] = t.split('.');
  assert.equal(JSON.parse(Buffer.from(claims, 'base64url')).aud, 'https://web.push.apple.com');
  const raw = Buffer.from(v.publicKey, 'base64url');
  const key = crypto.createPublicKey({ key: { kty: 'EC', crv: 'P-256', x: raw.subarray(1, 33).toString('base64url'), y: raw.subarray(33).toString('base64url') }, format: 'jwk' });
  assert.ok(crypto.verify('sha256', Buffer.from(`${head}.${claims}`), { key, dsaEncoding: 'ieee-p1363' }, Buffer.from(sig, 'base64url')));
});

test('quiet hours wrap past midnight in the person\'s own time zone', () => {
  const q = { from: 22, to: 7, tz: 'Europe/Berlin' };
  assert.equal(inQuietHours(q, Date.parse('2026-12-16T22:30:00Z')), true); // 23:30 Berlin
  assert.equal(inQuietHours(q, Date.parse('2026-12-16T05:30:00Z')), true); // 06:30
  assert.equal(inQuietHours(q, Date.parse('2026-12-16T12:00:00Z')), false);
  assert.equal(inQuietHours(null, 0), false);
});

test('notify: per person and kind; push skipped in quiet hours, mail still goes; a gone browser is forgotten', async () => {
  const prisma = fakePrisma();
  const jacob = await addUser(prisma, { username: 'jacob' });
  const viewer = await addUser(prisma, { username: 'sam', role: 'viewer' });
  jacob.email = 'j@example.com';
  const b = fakeBrowser();
  prisma.db.pushSubs.push({ endpoint: 'https://push.example/1', userId: jacob.id, ...b.keys, label: 'Mac' });
  prisma.db.pushSubs.push({ endpoint: 'https://push.example/gone', userId: jacob.id, ...fakeBrowser().keys, label: 'Old' });
  prisma.db.pushSubs.push({ endpoint: 'https://push.example/2', userId: viewer.id, ...fakeBrowser().keys, label: 'Phone' });
  const sent = [];
  const fetchImpl = async (url, opts) => {
    sent.push({ url, body: opts.body });
    return { status: url.endsWith('gone') ? 410 : 201 };
  };
  let clock = Date.parse('2026-12-16T12:00:00Z');
  const push = createPush({ prisma, now: () => clock, fetchImpl });
  const notify = createNotify({ prisma, now: () => clock, push });

  await notify('deadline', { title: 'A report needs an answer within 4 h', detail: 'x' });
  assert.deepEqual(sent.map((s) => s.url).sort(), ['https://push.example/1', 'https://push.example/gone']); // viewers don't get reports
  assert.equal(JSON.parse(browserDecrypt(sent[0].body, b.ua, b.auth)).title, 'A report needs an answer within 4 h');
  assert.equal(prisma.db.pushSubs.some((s) => s.endpoint.endsWith('gone')), false);
  assert.equal(prisma.db.mail.length, 1); // deadline mails by default

  jacob.prefs = { quiet: { from: 22, to: 7, tz: 'UTC' }, kinds: { report: { push: true } } };
  clock = Date.parse('2026-12-16T23:00:00Z');
  sent.length = 0;
  await notify('deadline', { title: 'Again' });
  assert.equal(sent.length, 0);
  assert.equal(prisma.db.mail.length, 2);
  assert.equal(prefsOf(jacob).kinds.report.push, true);
});

test('the watcher tells new things once and warns about a report at 20 hours, once', async () => {
  const prisma = fakePrisma();
  await addUser(prisma, { username: 'jacob' });
  let clock = Date.parse('2026-12-16T12:00:00Z');
  const told = [];
  const tick = createWatcher({ prisma, now: () => clock, notify: async (kind, m) => { told.push([kind, m.title]); } });
  await tick(); // first run only sets the cursor
  prisma.db.reports.push({ id: 'r1', kind: 'workout', createdAt: new Date(clock + 1000), handledAt: null, deadlineAlertAt: null });
  prisma.db.support.push({ id: 's1', createdAt: new Date(clock + 2000) });
  prisma.db.athletes.push({ id: 'a1', createdAt: new Date(clock + 3000) });
  clock += 60_000;
  await tick();
  assert.deepEqual(told.map((t) => t[0]).sort(), ['athletes', 'report', 'support']);
  told.length = 0;
  clock += 60_000;
  await tick();
  assert.equal(told.length, 0);
  clock += 20 * 3_600_000;
  await tick();
  assert.deepEqual(told, [['deadline', 'A report needs an answer within 4 h']]);
  await tick();
  assert.equal(told.length, 1);
});

test('alert settings, push devices and who is online through the API', async () => {
  const prisma = fakePrisma();
  await addUser(prisma, { username: 'jacob' });
  await addUser(prisma, { username: 'dominik', role: 'admin' });
  for (const u of prisma.db.users) u.mustChange = false;
  const pushed = [];
  const { call, close } = await serve(prisma, null, { fetchImpl: async (url) => { pushed.push(url); return { status: 201 }; } });
  try {
    const login = async (username) => (await call('/admin/api/login', { method: 'POST', body: { username, password: 'correct horse battery' } })).body.token;
    const j = await login('jacob');
    const d = await login('dominik');
    const a = await call('/admin/api/me/alerts', { token: j });
    assert.match(a.body.push.publicKey, /^[A-Za-z0-9_-]{86,88}$/);
    assert.ok(a.body.kinds.some((k) => k.id === 'security'));
    assert.ok(!(await call('/admin/api/me/alerts', { token: d })).body.kinds.some((k) => k.id === 'security'));

    assert.equal((await call('/admin/api/me/alerts', { method: 'POST', token: j, body: { quiet: { from: 22, to: 22, tz: 'UTC' } } })).status, 400);
    const saved = await call('/admin/api/me/alerts', { method: 'POST', token: j, body: { quiet: { from: 22, to: 7, tz: 'Europe/Berlin' }, sound: false, kinds: { athletes: { push: true } } } });
    assert.equal(saved.body.prefs.quiet.tz, 'Europe/Berlin');
    assert.equal(saved.body.prefs.kinds.athletes.push, true);
    assert.equal(saved.body.prefs.sound, false);

    assert.equal((await call('/admin/api/me/push/test', { method: 'POST', token: j })).body.error, 'no_device');
    await call('/admin/api/me/push', { method: 'POST', token: j, body: { subscription: { endpoint: 'https://push.example/x', keys: fakeBrowser().keys }, label: 'Mac' } });
    assert.equal((await call('/admin/api/me/push/test', { method: 'POST', token: j })).body.devices, 1);
    assert.deepEqual(pushed, ['https://push.example/x']);
    // Dominik can't remove Jacob's device.
    await call('/admin/api/me/push/remove', { method: 'POST', token: d, body: { endpoint: 'https://push.example/x' } });
    assert.equal(prisma.db.pushSubs.length, 1);

    await call('/admin/api/pulse?view=inbox', { token: d });
    const p = await call('/admin/api/pulse?view=overview', { token: j });
    assert.deepEqual(p.body.online, [{ name: 'Dominik', view: 'inbox' }]);
  } finally { await close(); }
});
