import assert from 'node:assert/strict';
import fs from 'node:fs';
import test from 'node:test';

import express from 'express';

import { createApp } from '../src/app.js';
import { dueParentEmails } from '../src/lib/parentMail.js';
import { parentRouter, renderSummary } from '../src/routes/parent.js';
import { signSessionToken } from '../src/lib/sessionToken.js';
import { schemaDb } from './helpers/schemaDb.js';

/**
 * What a parent is told they will get, against what the code really sends. The week below gives every value a number of
 * its own, and the pages and mails come from the real routes, so a new item in the summary fails "every item is known".
 */
const SECRET = 'test-session-secret';
const ME = 'athlete-me';
const SUNDAY = new Date('2026-12-20T17:00:00Z');
const day = (back, hour = 0) => new Date(Date.UTC(2026, 11, 20 - back, hour));

/** `shown`: how it looks in the page. `said`: how a text that names it sounds. `app`: false = the app never sends it. */
const ITEMS = {
  workouts: { shown: /<b>3<\/b><span>workouts/, said: /workouts/ },
  minutes: { shown: /<b>123<\/b><span>minutes/, said: /minutes/ },
  'check-ins': { shown: /<b>5\/7<\/b><span>morning check-ins/, said: /check-ins/ },
  'average sleep': { shown: /<b>7 h 30 m<\/b><span>average sleep/, said: /sleep/ },
  'ready days': { shown: /<b>1<\/b><span>ready days/, said: /ready (and|or) tired days|ready days/ },
  'tired days': { shown: /<b>4<\/b><span>tired days/, said: /tired days/ },
  'low energy on most days': { shown: /Low energy on 4 of 7 days/, said: /low on energy|low energy/ },
  'upcoming games': { shown: /Coming up.*Wed, Dec 23 · tournament · away/s, said: /games/ },
  'Campus lessons': { shown: /<b>11<\/b><span>Campus lessons/, said: /lessons/ },
  'evening reflections': { shown: /<b>6<\/b><span>evening reflections/, said: /reflections/ },
  'test results': { shown: /Latest tests.*Plank: \+10 s/s, said: /test results/ },
};

function week() {
  const db = schemaDb();
  db.rows.Athlete.push({ id: ME, createdAt: new Date(0), signInsValidFrom: null });
  ['GREEN', 'AMBER', 'AMBER', 'RED', 'RED'].forEach((readinessBand, i) => db.rows.CheckIn.push({
    id: `c${i}`, athleteId: ME, date: day(i), sleepHours: 7.5, energy: i === 0 ? 4 : 2, readinessBand, sorenessAreas: ['SECRET-knee'],
  }));
  [40, 41, 42].forEach((minutes, i) => db.rows.Session.push({ id: `s${i}`, athleteId: ME, startedAt: day(i, 15), minutes, notes: 'SECRET workout note' }));
  const state = (key, value) => db.rows.SyncedState.push({ athleteId: ME, key, value, updatedAt: SUNDAY });
  state('competitions', [{ date: Date.UTC(2026, 11, 23, 12) / 1000, kind: 'TOURNAMENT', isHome: false, notes: 'SECRET game note', sportSlug: 'soccer' }]);
  state('summary', { week: '2026-W51', campusLessons: 11, reflections: 6, testHeadline: 'Plank: +10 s' });
  db.rows.ParentLink.push({ token: 'l'.repeat(32), athleteId: ME, createdAt: SUNDAY });
  db.rows.ParentEmail.push({ athleteId: ME, email: 'parent@example.com', token: 't'.repeat(32), confirmed: false, confirmMailed: null, lastSentAt: null, createdAt: SUNDAY });
  return db;
}

async function get(db, path, language = 'en', app = createApp({ prisma: db, sessionSecret: SECRET, notifier: null })) {
  const server = await new Promise((resolve) => { const s = app.listen(0, '127.0.0.1', () => resolve(s)); });
  try {
    const res = await fetch(`http://127.0.0.1:${server.address().port}${path}`, { headers: { 'accept-language': language, authorization: `Bearer ${signSessionToken(ME, { secret: SECRET })}` }, signal: AbortSignal.timeout(3000) });
    return (await res.text()).replace(/^[\s\S]*<body/, '<body');
  } finally {
    await new Promise((r) => server.close(r));
  }
}

const confirmPage = (language) => get(week(), `/parent-email/confirm/${'t'.repeat(32)}`, language);
const confirmMail = async () => (await dueParentEmails(week(), SUNDAY)).find((m) => m.kind === 'confirm');
async function weeklyMail() {
  const db = week();
  db.rows.ParentEmail[0].confirmed = true;
  return (await dueParentEmails(db, SUNDAY)).find((m) => m.kind === 'weekly');
}

// The app's page is Swift; in a checkout without it these tests are skipped.
const APP = new URL('../../app/Shared/Sources/TeamViews.swift', import.meta.url);
const swift = fs.existsSync(APP) ? fs.readFileSync(APP, 'utf8') : null;
const appTexts = (swift?.slice(swift.indexOf('ScreenTitle("Weekly update for a parent"')) ?? '').match(/ScreenTitle[\s\S]*?Never what you write/)?.[0] ?? '';

const missing = (text) => Object.entries(ITEMS).filter(([, item]) => !item.said.test(text)).map(([name]) => name);

test('the weekly mail shows every item, and nothing the athlete wrote', async () => {
  const mail = await weeklyMail();
  for (const [name, item] of Object.entries(ITEMS)) assert.match(mail.html, item.shown, name);
  assert.doesNotMatch(mail.html + mail.text, /SECRET/);
});

test('every item is known: the summary has no number or section this list lacks', async () => {
  const { html } = await weeklyMail();
  assert.equal(html.match(/class="stat"/g).length, 8, 'a new number: add it to ITEMS and to what parents are told');
  assert.deepEqual([...html.matchAll(/<h2>([^<]+)<\/h2>/g)].map((m) => m[1]),
    ['Training', 'Sleep &amp; recovery', 'Low energy on 4 of 7 days', 'Coming up', 'Learning &amp; mindset', 'Latest tests']);
});

test('the private page shows the same items as the mail', async () => {
  const router = express().use(parentRouter({ prisma: week(), sessionSecret: SECRET, now: () => SUNDAY }));
  const page = await get(null, `/parent/${'l'.repeat(32)}`, 'en', router);
  for (const [name, item] of Object.entries(ITEMS)) assert.match(page, item.shown, name);
  assert.doesNotMatch(page, /SECRET/);
});

test('the low-energy section appears from four low days on', () => {
  const s = { from: day(6), to: day(0), checkIns: 5, averageSleepHours: 7.5, readiness: { green: 1, amber: 2, red: 2 }, sessions: 1, minutes: 30, games: [], app: null };
  assert.doesNotMatch(renderSummary({ ...s, lowEnergyDays: 3 }), /class="warn"/);
  assert.match(renderSummary({ ...s, lowEnergyDays: 4 }), /class="warn"/);
});

test('average sleep is rounded to minutes before it is split', () => {
  const s = { from: day(6), to: day(0), checkIns: 3, readiness: { green: 3, amber: 0, red: 0 }, lowEnergyDays: 0, sessions: 0, minutes: 0, games: [], app: null };
  assert.match(renderSummary({ ...s, averageSleepHours: 7.995 }), /8 h 0 m/);
  assert.match(renderSummary({ ...s, averageSleepHours: 7.25 }), /7 h 15 m/);
  assert.match(renderSummary({ ...s, averageSleepHours: null }), /—/);
});

test('the confirmation page names workouts, sleep, check-ins and games, and opening it confirms nothing', async () => {
  const db = week();
  const page = await get(db, `/parent-email/confirm/${'t'.repeat(32)}`);
  for (const name of ['workouts', 'average sleep', 'check-ins', 'upcoming games']) assert.match(page, ITEMS[name].said, name);
  assert.match(page, /never anything they wrote/);
  assert.equal(db.rows.ParentEmail[0].confirmed, false);
});

test('the confirmation mail names the health-related items before a parent says yes', async () => {
  const { text } = await confirmMail();
  for (const name of ['average sleep', 'ready days', 'tired days', 'low energy on most days', 'upcoming games', 'Campus lessons', 'test results']) assert.match(text, ITEMS[name].said, name);
});

test('the app names every item before the athlete shares', { skip: !swift }, () => {
  assert.ok(appTexts, 'the page in TeamViews.swift was found');
  assert.deepEqual(missing(appTexts), []);
});

test('the confirmation page names every item of the mail', { todo: 'to align: see docs/technical-excellence/PARENT-PAGE-PROPOSAL.md' }, async () => {
  assert.deepEqual(missing(await confirmPage()), []);
});

const PROPOSAL = new URL('../../docs/technical-excellence/PARENT-PAGE-PROPOSAL.md', import.meta.url);

test('the proposed text has seven languages, and its English names every item', { skip: !fs.existsSync(PROPOSAL) }, () => {
  const proposal = fs.readFileSync(PROPOSAL, 'utf8');
  const texts = Object.fromEntries([...proposal.matchAll(/^### (\S+)\n[\s\S]*?^> Text: (.+)$/gm)].map((m) => [m[1], m[2]]));
  assert.deepEqual(Object.keys(texts), ['en', 'de', 'es', 'fr', 'pt-BR', 'it', 'ja']);
  assert.deepEqual(missing(texts.en), []);
});

test('the confirmation mail names every item of the mail', { todo: 'to align: see docs/technical-excellence/PARENT-PAGE-PROPOSAL.md' }, async () => {
  assert.deepEqual(missing((await confirmMail()).text), []);
});

test("the confirmation page speaks the parent's language like the pages around it", { todo: 'to align: texts in docs/technical-excellence/PARENT-PAGE-PROPOSAL.md' }, async () => {
  assert.doesNotMatch(await confirmPage('de-DE'), /Your athlete wants/);
});

test('the plain-text part of the weekly mail holds what its HTML part holds', { todo: 'to align: games, lessons, reflections, tests and the low-energy note are only in the HTML part' }, async () => {
  const { text } = await weeklyMail();
  assert.match(text, /tournament/);
  assert.match(text, /reflections/);
  assert.match(text, /Plank/);
  assert.match(text, /[Ll]ow energy/);
});

test('the app names only what is sent', { skip: !swift, todo: 'to align: weekly goals are named, CloudSync.weekSummary sends none' }, () => {
  assert.doesNotMatch(appTexts, /weekly goals/);
});
