import assert from 'node:assert/strict';
import crypto from 'node:crypto';
import test from 'node:test';

import { createApp } from '../src/app.js';
import { dueParentEmails, markParentEmailSent, sweepConsentRequests } from '../src/lib/parentMail.js';
import { linkConsent } from '../src/routes/auth.js';
import { PRIVACY_BODY } from '../src/routes/legal.js';
import { consentEmail } from '../src/routes/consent.js';

const DAY_MS = 86_400_000;

/** An in-memory stand-in for the one model these routes touch. */
function fakePrisma() {
  const rows = [];
  const test1 = (value, cond) => {
    if (cond instanceof Date) return value instanceof Date && value.getTime() === cond.getTime();
    if (cond && typeof cond === 'object') {
      if ('gt' in cond && !(value > cond.gt)) return false;
      if ('gte' in cond && !(value >= cond.gte)) return false;
      if ('lt' in cond && !(value < cond.lt)) return false;
      if ('not' in cond && value === cond.not) return false;
      return true;
    }
    return value === cond;
  };
  const matches = (row, where = {}) => Object.entries(where).every(([k, cond]) => test1(row[k] ?? null, cond));
  return {
    rows,
    consentRequest: {
      async create({ data }) {
        const row = { id: crypto.randomUUID(), createdAt: new Date(), mailedAt: null, decidedAt: null, athleteId: null, ...data };
        rows.push(row);
        return { ...row };
      },
      async findUnique({ where }) { const r = rows.find((x) => matches(x, where)); return r ? { ...r } : null; },
      async findMany({ where } = {}) { return rows.filter((x) => matches(x, where)).map((r) => ({ ...r })); },
      async update({ where, data }) {
        const r = rows.find((x) => matches(x, where));
        if (!r) throw new Error('no row');
        Object.assign(r, data);
        return { ...r };
      },
      async updateMany({ where, data }) {
        const hit = rows.filter((x) => matches(x, where));
        for (const r of hit) Object.assign(r, data);
        return { count: hit.length };
      },
      async deleteMany({ where }) {
        const keep = rows.filter((x) => !matches(x, where));
        const count = rows.length - keep.length;
        rows.splice(0, rows.length, ...keep);
        return { count };
      },
    },
    parentEmail: { async findMany() { return []; } },
  };
}

async function serve(prisma) {
  const app = createApp({ prisma, sessionSecret: 'test-secret' });
  const server = await new Promise((resolve) => { const s = app.listen(0, '127.0.0.1', () => resolve(s)); });
  const url = `http://127.0.0.1:${server.address().port}`;
  return { url, close: () => new Promise((r) => server.close(r)) };
}

const ask = (url, body, ip = '203.0.113.1') => fetch(`${url}/consent/requests`, {
  method: 'POST',
  headers: { 'content-type': 'application/json', 'cf-connecting-ip': ip },
  body: JSON.stringify(body),
});
const decide = (url, token, decision) => fetch(`${url}/consent/${token}/${decision}`, {
  method: 'POST', headers: { 'content-type': 'application/x-www-form-urlencoded' }, body: '',
});

test('asking a parent needs no account; the app polls with its secret only', async () => {
  const prisma = fakePrisma();
  const { url, close } = await serve(prisma);
  try {
    assert.equal((await ask(url, { parentEmail: 'not an email' })).status, 400);
    assert.equal((await ask(url, { parentEmail: 'a@example.com', athleteFirstName: '<b>Lena</b>' })).status, 201);
    assert.equal(prisma.rows[0].athleteFirstName, null, 'anything but a plain name is dropped');
    prisma.rows.length = 0;
    const res = await ask(url, { parentEmail: ' Mum@Example.com ', athleteFirstName: 'Léa-Marie Maier' });
    assert.equal(res.status, 201);
    const { id, pollSecret } = await res.json();
    const row = prisma.rows[0];
    assert.equal(row.parentEmail, 'mum@example.com');
    assert.equal(row.athleteFirstName, 'Léa-Marie', 'first name only');
    assert.notEqual(row.pollSecretHash, pollSecret, 'only a hash is stored');
    assert.ok(row.expiresAt - row.createdAt >= 13 * DAY_MS, 'open for 14 days');

    const poll = (secret) => fetch(`${url}/consent/requests/${id}?secret=${encodeURIComponent(secret)}`);
    assert.equal((await poll('wrong')).status, 404);
    assert.equal((await (await poll(pollSecret)).json()).status, 'pending');

    const page = await (await fetch(`${url}/consent/${row.token}`)).text();
    assert.match(page, /Yes, I agree/);
    assert.match(page, /Apple or Google/);
    assert.match(page, /pain notes and interview answers are locked/);
    assert.doesNotMatch(page, /encrypted backup|anything they write stay/i, 'practice and game notes are readable on the server (N21)');
    assert.match(page, /Léa-Marie is under 16/);

    assert.equal((await decide(url, row.token, 'approve')).status, 200);
    assert.equal((await decide(url, row.token, 'approve')).status, 200, 'idempotent');
    assert.equal((await (await poll(pollSecret)).json()).status, 'approved');

    // Withdrawing later is one tap on the same page.
    assert.match(await (await decide(url, row.token, 'decline')).text(), /You said no/);
    assert.equal((await (await poll(pollSecret)).json()).status, 'declined');
    await decide(url, row.token, 'approve');
    assert.equal(prisma.rows[0].status, 'declined', 'a no is not turned back into a yes on the same request');

    assert.equal((await fetch(`${url}/consent/${'x'.repeat(40)}`)).status, 404);
  } finally {
    await close();
  }
});

test('an expired request can no longer be approved', async () => {
  const prisma = fakePrisma();
  const { url, close } = await serve(prisma);
  try {
    const { id, pollSecret } = await (await ask(url, { parentEmail: 'dad@example.com' })).json();
    prisma.rows[0].expiresAt = new Date(Date.now() - 1000);
    assert.equal((await (await fetch(`${url}/consent/requests/${id}?secret=${pollSecret}`)).json()).status, 'expired');
    assert.match(await (await decide(url, prisma.rows[0].token, 'approve')).text(), /expired/);
    assert.equal(prisma.rows[0].status, 'pending');
  } finally {
    await close();
  }
});

test('asking is held to five an hour per client', async () => {
  const prisma = fakePrisma();
  const { url, close } = await serve(prisma);
  try {
    const statuses = [];
    for (let i = 0; i < 6; i += 1) statuses.push((await ask(url, { parentEmail: `p${i}@example.com` }, '198.51.100.7')).status);
    assert.deepEqual(statuses, [201, 201, 201, 201, 201, 429]);
    assert.equal((await ask(url, { parentEmail: 'other@example.com' }, '198.51.100.8')).status, 201, 'per client');
  } finally {
    await close();
  }
});

test('the parent gets one email with the link; old unlinked requests are swept', async () => {
  const prisma = fakePrisma();
  const { url, close } = await serve(prisma);
  try {
    await ask(url, { parentEmail: 'mum@example.com', athleteFirstName: 'Lena' });
    const now = new Date();
    const due = await dueParentEmails(prisma, now);
    assert.equal(due.length, 1);
    assert.equal(due[0].kind, 'consent');
    assert.equal(due[0].to, 'mum@example.com');
    assert.match(due[0].subject, /Lena/);
    assert.match(due[0].text, new RegExp(`/consent/${prisma.rows[0].token}`));
    assert.match(due[0].text, /stay on the phone/);
    await markParentEmailSent(prisma, 'consent', due[0].ref, now);
    assert.equal((await dueParentEmails(prisma, now)).length, 0, 'mailed once');

    const later = new Date(now.getTime() + 22 * DAY_MS);
    assert.equal(await sweepConsentRequests(prisma, later), 1);
    assert.equal(prisma.rows.length, 0);
  } finally {
    await close();
  }
});

test('an approved request is linked to the account at sign-in, once, with its secret', async () => {
  const prisma = fakePrisma();
  const { url, close } = await serve(prisma);
  try {
    const { id, pollSecret } = await (await ask(url, { parentEmail: 'mum@example.com' })).json();
    assert.equal(await linkConsent(prisma, { id, secret: pollSecret }, 'ath1'), false, 'not approved yet');
    await decide(url, prisma.rows[0].token, 'approve');
    assert.equal(await linkConsent(prisma, { id, secret: 'guess' }, 'ath1'), false);
    assert.equal(await linkConsent(prisma, { id, secret: pollSecret }, 'ath1'), true);
    assert.equal(prisma.rows[0].athleteId, 'ath1');
    assert.equal(await linkConsent(prisma, { id, secret: pollSecret }, 'ath2'), false, 'never moves to another account');
    assert.equal(await linkConsent(prisma, undefined, 'ath1'), false);
  } finally {
    await close();
  }
});

test('the privacy policy explains parental consent', () => {
  assert.match(PRIVACY_BODY, /under 16/);
  assert.match(PRIVACY_BODY, /parent/i);
});

test('under 16 with an EU/EEA/CH phone region needs a parent; elsewhere or at 16 it does not', async () => {
  const { needsParentConsent } = await import('../src/routes/auth.js');
  const now = new Date('2026-12-14T12:00:00Z');
  const fifteen = new Date('2011-06-01T00:00:00Z');
  const sixteen = new Date('2010-12-14T00:00:00Z');
  assert.equal(needsParentConsent(fifteen, 'DE', { now }), true);
  assert.equal(needsParentConsent(fifteen, 'ch', { now }), true);
  assert.equal(needsParentConsent(fifteen, 'US', { now }), false);
  assert.equal(needsParentConsent(fifteen, undefined, { now }), false);
  assert.equal(needsParentConsent(fifteen, undefined, { now, unknownNeedsConsent: true }), true, 'a new account without a region is held back');
  assert.equal(needsParentConsent(fifteen, 'US', { now, unknownNeedsConsent: true }), false);
  assert.equal(needsParentConsent(sixteen, undefined, { now, unknownNeedsConsent: true }), false);
  assert.equal(needsParentConsent(sixteen, 'DE', { now }), false);
});

test('a withdrawn yes deletes the account it was linked to; a plain no deletes nothing', async () => {
  const prisma = fakePrisma();
  const deleted = [];
  for (const model of ['rtpEntry', 'report', 'partnerProgress', 'partnerSession', 'webLogin', 'athlete']) {
    prisma[model] = { async deleteMany({ where }) { deleted.push([model, where]); return { count: 1 }; } };
  }
  prisma.deletionRecord = { async upsert({ create }) { return create; } };
  prisma.$queryRaw = async () => [];
  prisma.$transaction = (ops) => Promise.all(ops);
  const { url, close } = await serve(prisma);
  try {
    assert.equal((await ask(url, { parentEmail: 'a@example.com' })).status, 201);
    assert.equal((await ask(url, { parentEmail: 'b@example.com' }, '203.0.113.2')).status, 201);
    const [linked, plain] = prisma.rows;
    assert.equal((await decide(url, linked.token, 'approve')).status, 200);
    linked.athleteId = 'athlete-1';
    const page = await (await decide(url, linked.token, 'decline')).text();
    assert.match(page, /deleted/);
    assert.ok(deleted.some(([model, where]) => model === 'athlete' && where.id === 'athlete-1'));
    const before = deleted.length;
    assert.equal((await decide(url, plain.token, 'decline')).status, 200);
    assert.equal(deleted.length, before);
  } finally {
    await close();
  }
});

test('the email and page follow the language the app sent, English when it sent none (F012)', async () => {
  const prisma = fakePrisma();
  const { url, close } = await serve(prisma);
  try {
    const post = (body) => fetch(`${url}/consent/requests`, { method: 'POST', headers: { 'content-type': 'application/json' }, body: JSON.stringify(body) });
    assert.equal((await post({ parentEmail: 'mama@example.com', athleteFirstName: 'Lena', language: 'pt-BR' })).status, 201);
    assert.equal((await post({ parentEmail: 'papa@example.com', language: 'klingon' })).status, 201);
    assert.equal(prisma.rows[0].language, 'pt');
    assert.equal(prisma.rows[1].language, null);
    const page = await (await fetch(`${url}/consent/${prisma.rows[0].token}`)).text();
    assert.match(page, /lang="pt"/);
    assert.match(page, /Permissão dos pais/);
    const english = await (await fetch(`${url}/consent/${prisma.rows[1].token}`)).text();
    assert.match(english, /Parent permission/);
    const mail = consentEmail(prisma.rows[0], 'https://x/consent/t');
    assert.match(mail.subject, /Lena/);
    assert.match(mail.text, /Apple ou Google/);
    assert.match(consentEmail(prisma.rows[1], 'https://x/consent/t').text, /Sign in with Apple or Google/);
    // The parent's browser decides when the app sent nothing.
    const german = await (await fetch(`${url}/consent/${prisma.rows[1].token}`, { headers: { 'accept-language': 'de-DE,de;q=0.9' } })).text();
    assert.match(german, /Erlaubnis der Eltern/);
    // Without a name the sentences still read right.
    const { consentWords } = await import('../src/lib/consentWords.js');
    const de = consentWords('de');
    assert.match(de.approved(de.child, de.childPoss), /Die App von deinem Kind kann/);
    assert.match(de.declined(de.childPoss), /von deinem Kind/);
    assert.match(consentWords('es').approved('Tu hijo o hija', consentWords('es').childPoss), /de tu hijo o hija/);
    assert.match(consentWords('en').approved('Lena'), /Lena's app/);
  } finally {
    await close();
  }
});
