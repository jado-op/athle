import assert from 'node:assert/strict';
import { test } from 'node:test';
import { campusManifest, campusPayload, existingLessonIDs, FEATURE_FIRST_BUILD, LESSONS, minimumAppBuild, packRequires, validateKinds } from '../src/campus/index.js';
import { classifyLegacy, eligibility, LEGACY_TOPICS, REVIEW_REQUIRED_TOPICS } from '../src/campus/legacy.js';
import { SCENARIO_KINDS } from '../src/campus/scenario-kinds.js';

// Project 3, Phase 3.0 (docs/CAMPUS-INTEGRITY-3.0.md).
const known = existingLessonIDs(new URL('../../app/Shared/Sources', import.meta.url).pathname);

test('every old Swift lesson is classified, and only those', () => {
  assert.deepEqual([...known].sort(), Object.keys(LEGACY_TOPICS).sort());
  const rows = classifyLegacy();
  assert.equal(rows.length, known.size);
  const classes = new Set(['superseded', 'held-concept', 'needs-review', 'duplicate', 'migrate', 'unmapped', 'retire', 'hold']);
  for (const r of rows) assert.ok(classes.has(r.class), `${r.id}: ${r.class}`);
});

test('no old lesson in a review-required topic is shown unless a published full lesson replaces it', () => {
  const { restricted } = eligibility();
  const published = new Set(LESSONS.filter((l) => (l.publish ?? 'published') === 'published').map((l) => l.id));
  for (const [id, topic] of Object.entries(LEGACY_TOPICS)) {
    if (!REVIEW_REQUIRED_TOPICS.has(topic)) continue;
    const replaced = published.has(id) || LESSONS.some((l) => l.replaces === id && published.has(l.id));
    assert.ok(replaced || restricted.includes(id), `${id} (${topic}) must be restricted`);
  }
  assert.ok(restricted.includes('pain'), 'the old pain lesson is held: pain goes through the safety path');
});

test('a lesson replaced by a held full lesson is restricted', () => {
  const { restricted } = eligibility();
  for (const l of LESSONS) {
    if ((l.publish ?? 'published') === 'published' || !l.replaces) continue;
    if (known.has(l.replaces)) assert.ok(restricted.includes(l.replaces), `${l.replaces} → held ${l.id}`);
  }
});

test('the pack carries eligibility, and kinds that agree with every verdict', () => {
  const payload = campusPayload();
  assert.ok(Array.isArray(payload.eligibility.restricted));
  assert.equal(payload.eligibility.restricted.length, 44, '36 + 5 retired + 3 held legacy lessons (Phase 3.1B)');
  assert.deepEqual(payload.requires, []);
  for (const l of payload.lessons) for (const b of l.blocks) if (b.type === 'scenario') for (const n of b.nodes) for (const c of n.choices) {
    assert.ok(c.kind, `${l.id}/${n.id}`);
  }
  assert.deepEqual(validateKinds(LESSONS), []);
});

test('a wrong or missing kind is caught', () => {
  const lesson = LESSONS.find((l) => l.blocks.some((b) => b.type === 'scenario'));
  const scenario = lesson.blocks.find((b) => b.type === 'scenario');
  const key = `${lesson.id}/${scenario.nodes[0].id}/0`;
  const verdict = scenario.nodes[0].choices[0].verdict;
  const wrong = { ...SCENARIO_KINDS, [key]: verdict === 'best' ? 'potentially_unsafe' : 'appropriate' };
  assert.ok(validateKinds([lesson], wrong).some((p) => p.startsWith(key)));
  const missing = { ...SCENARIO_KINDS };
  delete missing[key];
  assert.ok(validateKinds([lesson], missing).some((p) => p.includes('no kind')));
});

test('revoking a lesson makes eligibility required and raises the minimum build', () => {
  assert.deepEqual(packRequires({ eligibility: { revoked: [] } }), []);
  const req = packRequires({ eligibility: { revoked: ['sleep-power'] } });
  assert.deepEqual(req, ['eligibility']);
  assert.equal(minimumAppBuild(req), FEATURE_FIRST_BUILD.eligibility);
  assert.equal(minimumAppBuild(['a-feature-no-build-knows']), Number.MAX_SAFE_INTEGER, 'unknown features never install');
  const manifest = campusManifest(JSON.stringify(campusPayload()));
  assert.equal(manifest.minimumAppBuild, 0);
  assert.equal(manifest.restricted, 44);
});

test('real build combinations: 276–279 predate Phase 3.0, 280 is the first that can hold it', () => {
  for (const f of ['eligibility', 'scenario-semantics']) assert.equal(FEATURE_FIRST_BUILD[f], 280, f);
  const needed = minimumAppBuild(packRequires({ eligibility: { revoked: ['sleep-power'] } }));
  for (const build of [273, 275, 276, 277, 278, 279]) assert.ok(build < needed, `build ${build} never installs a revoking pack`);
  for (const build of [280, 281, 400]) assert.ok(build >= needed, `build ${build} may`);
  // Nothing revoked: nothing required, every build may install it (older builds ignore the extra fields).
  assert.equal(minimumAppBuild(packRequires({ eligibility: { revoked: [] } })), 0);
});

test('legacy decisions: retired and held old lessons are hidden, keep an id mapping, and are archived word for word', async () => {
  const { LEGACY_DECISIONS } = await import('../src/campus/legacy-decisions.js');
  const fs = await import('node:fs');
  const archive = fs.readFileSync(new URL('../../docs/CAMPUS-LEGACY-ARCHIVE.md', import.meta.url), 'utf8');
  const { restricted } = eligibility();
  const rows = new Map(classifyLegacy().map((r) => [r.id, r]));
  const lessonIDs = new Set(LESSONS.map((l) => l.id));
  for (const [id, d] of Object.entries(LEGACY_DECISIONS)) {
    assert.ok(archive.includes(id), `${id} archived`);
    assert.ok(typeof d.reason === 'string' && d.reason.length > 20, `${id} has a reason`);
    if (d.decision === 'retire') {
      assert.ok(restricted.includes(id), `${id} retired → hidden`);
      assert.ok(lessonIDs.has(d.target), `${id} maps to ${d.target}`);
      assert.equal(rows.get(id).by, d.target);
    } else if (d.decision === 'hold') {
      assert.ok(restricted.includes(id), `${id} held → hidden`);
    } else {
      // A merge, migrate or rewrite stays shown until its unique lines are carried over — nothing unique is lost.
      assert.ok(!restricted.includes(id) || rows.get(id).class !== 'duplicate', `${id} (${d.decision}) stays shown`);
      if (d.decision === 'merge') assert.ok(lessonIDs.has(d.target), `${id} merges into ${d.target}`);
    }
  }
});
