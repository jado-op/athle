import assert from 'node:assert/strict';
import test from 'node:test';

import { createApp } from '../src/app.js';
import { deleteAccount } from '../src/lib/accountDeletion.js';
import { hashSecret } from '../src/routes/consent.js';
import { PRIVACY_BODY } from '../src/routes/legal.js';
import { signSessionToken } from '../src/lib/sessionToken.js';
import { readSchema, sample, schemaDb } from './helpers/schemaDb.js';

/**
 * What each way of deleting really removes, asked of the schema and the real routes. A new model fails the first test
 * until someone says whose data it holds.
 */
const SECRET = 'test-session-secret';
const ME = 'athlete-me';
const OTHER = 'athlete-other';
const models = readSchema();

/** Models that hold nothing of an athlete's account, and why. Anything else must go with the account. */
const NOT_THE_ATHLETES = {
  SupportMessage: 'sent from the Support page without an account',
  KnowledgeAction: 'the release log of rules and exercises',
  DeletionRecord: 'a hash and a time, named in the privacy policy',
  BillingEvent: "Apple's purchase notices, never linked to an athlete",
  OpsSample: 'server measurements',
  AdminUser: 'admin panel', AdminSession: 'admin panel', AdminActivity: 'admin panel', AdminLoginAttempt: 'admin panel',
  AdminBlock: 'admin panel', AdminSetting: 'admin panel', AdminDevice: 'admin panel', AdminPasskey: 'admin panel',
  AdminJob: 'admin panel', AdminNote: 'admin panel: notes on reports and support messages', AdminPushSub: 'admin panel', AdminMail: 'admin panel',
};

/** Columns that hold an athlete's id without a relation. A new column that looks like one fails the test below. */
const ATHLETE_ID_COLUMNS = {
  Report: ['reporterId'], PartnerSession: ['createdBy'], PartnerProgress: ['athleteId'], RtpEntry: ['athleteId', 'recordedBy'], WebLogin: ['athleteId'],
};
/** Columns that look like one and aren't. */
const OTHER_IDS = {
  Athlete: ['appleUserId', 'originalTransactionId'], Session: ['healthKitWorkoutId', 'clientId'], CheckIn: ['clientId'], SetLog: ['clientId'],
  WebLogin: ['approvedBy'], SignIn: ['approvedBy'], Report: ['handledBy'],
};

const related = (model) => models[model].relations.filter((r) => r.to === 'Athlete').flatMap((r) => r.from);
const athleteColumns = (model) => [...related(model), ...(ATHLETE_ID_COLUMNS[model] ?? [])];

/** One row per column that can name an athlete, for this athlete, with every parent row it needs. */
function seed(db, id) {
  const make = (model, set = {}, tag = `${model}-${id}`) => {
    const row = Object.fromEntries(Object.entries(models[model].fields).map(([name, field]) => [name, field.optional ? null : sample(field, `${tag}-${name}`)]));
    Object.assign(row, set);
    for (const rel of models[model].relations) {
      if (rel.from.some((f) => f in set)) continue;
      if (rel.to === 'Athlete') { for (const f of rel.from) row[f] = id; continue; }
      const parent = db.rows[rel.to].find((r) => r.seededFor === id) ?? make(rel.to);
      rel.from.forEach((f, i) => { row[f] = parent[rel.references[i]]; });
    }
    Object.defineProperty(row, 'seededFor', { value: id });
    db.rows[model].push(row);
    return row;
  };
  make('Athlete', { id, createdAt: new Date(0), signInsValidFrom: null });
  for (const model of Object.keys(models)) {
    if (model === 'Athlete' || model in NOT_THE_ATHLETES) continue;
    const columns = ATHLETE_ID_COLUMNS[model] ?? [];
    if (columns.length === 0) { if (!db.rows[model].some((r) => r.seededFor === id)) make(model); continue; }
    for (const column of columns) make(model, { [column]: id }, `${model}-${column}-${id}`);
  }
  return make;
}

/** "Model.column" of every place that still names this athlete. */
function traces(db, id) {
  return Object.entries(db.rows).flatMap(([model, rows]) => rows.flatMap((row) =>
    Object.entries(row).filter(([, v]) => v === id).map(([column]) => `${model}.${column}`))).sort();
}

const count = (db, model, id) => db.rows[model].filter((r) => r.seededFor === id).length;

async function request(db, method, path, { body, as = ME } = {}) {
  const server = await new Promise((resolve) => { const s = createApp({ prisma: db, sessionSecret: SECRET, notifier: null }).listen(0, '127.0.0.1', () => resolve(s)); });
  try {
    const headers = { 'content-type': 'application/json', authorization: `Bearer ${signSessionToken(as, { secret: SECRET })}` };
    return await fetch(`http://127.0.0.1:${server.address().port}${path}`, { method, headers, body: body && JSON.stringify(body), signal: AbortSignal.timeout(3000) });
  } finally {
    await new Promise((r) => server.close(r));
  }
}

function seeded() {
  const db = schemaDb(models);
  return { db, make: seed(db, ME), makeOther: seed(db, OTHER) };
}

test('every model says whose data it holds', () => {
  assert.ok(Object.keys(models).length > 30, 'the schema was read');
  const reaches = (model, seen = []) => model === 'Athlete' || (ATHLETE_ID_COLUMNS[model] ?? []).length > 0
    || models[model].relations.some((r) => !seen.includes(r.to) && reaches(r.to, [...seen, model]));
  for (const model of Object.keys(models)) {
    const named = model in NOT_THE_ATHLETES;
    assert.notEqual(reaches(model), named, named ? `${model} is listed as nobody's but hangs on an athlete` : `${model}: delete it with the account, or say in NOT_THE_ATHLETES why it holds nothing of theirs`);
  }
  for (const [model, { fields }] of Object.entries(models)) {
    if (model in NOT_THE_ATHLETES) continue;
    const inRelation = models[model].relations.flatMap((r) => r.from);
    for (const name of Object.keys(fields).filter((f) => /(Id|By)$/.test(f) && !inRelation.includes(f))) {
      assert.ok([...(ATHLETE_ID_COLUMNS[model] ?? []), ...(OTHER_IDS[model] ?? [])].includes(name), `${model}.${name}: an athlete's id or not?`);
    }
  }
});

test('deleting the account leaves no row of the athlete in any model, and every row of the others', async () => {
  const { db } = seeded();
  const before = Object.fromEntries(Object.keys(models).map((m) => [m, count(db, m, OTHER)]));
  for (const model of Object.keys(models)) if (!(model in NOT_THE_ATHLETES)) assert.ok(count(db, model, ME) > 0, `${model} was never seeded`);
  await deleteAccount(db, ME);
  // `recordedBy` is the trainer who wrote a step about somebody else: see the next test.
  assert.deepEqual(traces(db, ME), []);
  const own = Object.keys(models).filter((m) => athleteColumns(m).length === 0 && count(db, m, ME) > 0);
  assert.deepEqual(own, [], "rows without an athlete's id of their own (sets, announcements, assignments) go with their parent");
  for (const model of Object.keys(models)) assert.equal(count(db, model, OTHER), before[model], `${model}: another athlete lost a row`);
  assert.equal(db.rows.DeletionRecord.length, 1);
});

test('a parent withdrawing their yes deletes the same as Delete account', async () => {
  const { db, make } = seeded();
  const token = 'c'.repeat(32);
  make('ConsentRequest', { athleteId: ME, token, status: 'approved', pollSecretHash: hashSecret('s'), expiresAt: new Date(Date.now() + 86_400_000) }, 'yes');
  const res = await request(db, 'POST', `/consent/${token}/decline`);
  assert.equal(res.status, 200);
  assert.deepEqual(traces(db, ME), []);
  assert.ok(traces(db, OTHER).length > 0);
});

test('"Log out all others" ends the other sign-ins, their browsers and pushes, and deletes no training data', async () => {
  const { db } = seeded();
  const kept = Object.keys(models).filter((m) => !['SignIn', 'WebLogin', 'PushDevice', 'DeletionRecord'].includes(m));
  const before = Object.fromEntries(kept.map((m) => [m, db.rows[m].length]));
  const res = await request(db, 'POST', '/athlete/devices/sign-out-others');
  assert.equal(res.status, 200);
  for (const model of ['SignIn', 'WebLogin', 'PushDevice']) assert.equal(count(db, model, ME), 0, model);
  for (const model of ['SignIn', 'WebLogin', 'PushDevice']) assert.ok(count(db, model, OTHER) > 0, `${model} of another account`);
  for (const model of kept) assert.equal(db.rows[model].length, before[model], model);
});

test('leaving the last team that sees health deletes the health notes', async () => {
  const { db } = seeded();
  const teamId = db.rows.TeamMember.find((m) => m.athleteId === ME).teamId;
  assert.equal((await request(db, 'DELETE', `/teams/${teamId}/membership`)).status, 204);
  assert.equal(count(db, 'TeamMember', ME), 0);
  assert.equal(count(db, 'HealthNote', ME), 0);
  assert.ok(count(db, 'HealthNote', OTHER) > 0);
});

test('"Delete twin" removes the twin document and nothing else', async () => {
  const { db, make } = seeded();
  make('SyncedState', { athleteId: ME, key: 'settings.academyTwin' }, 'twin');
  make('SyncedState', { athleteId: ME, key: 'settings.mindset' }, 'mind');
  const before = db.rows.SyncedState.length;
  assert.equal((await request(db, 'DELETE', '/sync/state/settings.academyTwin')).status, 204);
  assert.equal(db.rows.SyncedState.length, before - 1);
  assert.equal(db.rows.SyncedState.some((r) => r.key === 'settings.academyTwin'), false);
});

// The policy's own sentences.
const section = (title) => PRIVACY_BODY.split('<section>').find((s) => s.includes(`<h2>${title}</h2>`)) ?? '';
const IN_THE_POLICY = {
  CheckIn: /check-in/, Session: /session/, SetLog: /\bset\b/, SyncedState: /backup/, TeamMember: /team membership/, SharedWorkout: /shared workout/,
  HealthNote: /shared health note/, RtpEntry: /return-to-play step/, Report: /\breport\b/, PartnerSession: /training-together workout/,
  PushDevice: /push token/, ParentLink: /parent link/, ParentEmail: /parent email/,
};

test('the policy names these when it lists what Delete account removes', () => {
  const text = section('Deleting your data');
  for (const [model, words] of Object.entries(IN_THE_POLICY)) {
    assert.ok(model in models, model);
    assert.match(text, words, model);
  }
});
