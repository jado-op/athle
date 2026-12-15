import assert from 'node:assert/strict';
import test from 'node:test';

import { BRIEFINGS } from '../src/academy/briefings/index.js';
import { INTAKE } from '../src/academy/intake.js';
import { INSIGHTS } from '../src/academy/model.js';
import { academyPayload, validateBriefings, validateIntake, wordCount } from '../src/academy/validate.js';

test('the briefings are valid, one per insight', () => {
  assert.deepEqual(validateBriefings(BRIEFINGS), []);
  for (const insight of INSIGHTS) assert.equal(BRIEFINGS.filter((b) => b.insight === insight).length, 1, insight);
});

test('every briefing is a real read', () => {
  for (const b of BRIEFINGS) assert.ok(wordCount(b) >= 1700, `${b.id}: ${wordCount(b)} words`);
});

test('the intake interview is valid and has no right answers', () => {
  assert.deepEqual(validateIntake(INTAKE), []);
  assert.ok(INTAKE.length >= 8);
});

const sample = (over = {}) => ({
  ...BRIEFINGS[0],
  ...over,
});

test('safety: calorie talk, weight loss, supplements and loads are refused', () => {
  const cases = [
    'Keep a calorie deficit before the season.',
    'Cut weight the week before a tournament.',
    'Try to lose weight to get faster.',
    'Take creatine after training.',
    'A protein shake right after.',
    'Do 3 x 10 squats.',
    'Finish with 4 sets of lunges.',
    'Lift 80% of your max.',
    'Hold 20 kg dumbbells.',
    'An energy drink before kick-off.',
  ];
  for (const text of cases) {
    const chapters = [{ ...BRIEFINGS[0].chapters[0], blocks: [{ p: text }, ...BRIEFINGS[0].chapters[0].blocks] }, ...BRIEFINGS[0].chapters.slice(1)];
    const problems = validateBriefings([sample({ chapters }), ...BRIEFINGS.slice(1)]);
    assert.ok(problems.some((p) => p.includes('not for the Academy')), text);
  }
});

test('structure problems are reported', () => {
  const others = BRIEFINGS.slice(1);
  const problems = (over) => validateBriefings([sample(over), ...others]).join('\n');
  assert.match(problems({ topic: 'magic' }), /topic/);
  assert.match(problems({ why: 'You slept {sorenessDays} less.' }), /only fills/);
  assert.match(problems({ chapters: BRIEFINGS[0].chapters.slice(0, 2) }), /3–5 chapters|words|protocol/);
  assert.match(problems({ sources: ['made-up'] }), /unknown source/);
});

test('the intake refuses right answers', () => {
  const bad = [{ ...INTAKE[0], options: INTAKE[0].options.map((o, i) => ({ ...o, correct: i === 0 })) }];
  assert.ok(validateIntake(bad).some((p) => p.includes('no right answers')));
});

test('the payload carries reading time, blocks and the interview', () => {
  const payload = academyPayload(BRIEFINGS, INTAKE);
  assert.equal(payload.briefings.length, BRIEFINGS.filter((b) => b.review !== 'held_domain_review').length);
  assert.ok(payload.briefings.every((b) => b.minutes >= 8));
  assert.ok(payload.briefings.every((b) => b.chapters.every((c) => c.blocks.every((x) => ['p', 'h', 'quote', 'example', 'yourData', 'protocol'].includes(x.kind)))));
  assert.equal(payload.intake.length, INTAKE.filter((q) => !q.held).length);
  assert.ok(!JSON.stringify(payload).includes('"#'));
});

// Phase 3.1 §7: nutrition stays held, in the Academy as in Campus.
test('held nutrition never reaches the app, and nothing can claim a review', async () => {
  const { academyPayload, publishedBriefings, validateHolds } = await import('../src/academy/validate.js');
  const { INTAKE } = await import('../src/academy/intake.js');
  assert.deepEqual(validateHolds(BRIEFINGS, INTAKE), []);
  const payload = JSON.stringify(academyPayload(BRIEFINGS, INTAKE));
  assert.ok(!payload.includes('fuel-on-game-day'), 'the game-day fuel briefing is held');
  assert.ok(!/carbohydrate and protein|Then refuel|Drink too/.test(payload), 'held paragraphs and steps are cut');
  assert.ok(!payload.includes('"gameFood"'), 'the food interview question is held');
  assert.equal(publishedBriefings(BRIEFINGS).length, BRIEFINGS.length - 1);
  // Invalid fixtures: a fuel briefing shown, a made-up review, an unknown domain, a bare step object.
  const fuel = BRIEFINGS.find((b) => b.id === 'fuel-on-game-day');
  assert.match(validateHolds([{ ...fuel, review: undefined }]).join('\n'), /stays held/);
  assert.match(validateHolds([{ ...fuel, review: 'reviewed' }]).join('\n'), /review can only be/);
  assert.match(validateHolds([{ ...BRIEFINGS[0], domain: 'food' }]).join('\n'), /unknown domain/);
  const step = { ...BRIEFINGS[0], chapters: [{ title: 'x', blocks: [{ protocol: { title: 't', steps: ['a', 'b', { text: 'c' }] } }] }] };
  assert.match(validateHolds([step]).join('\n'), /must name a held domain/);
  assert.match(validateHolds([], [{ id: 'q', held: 'food' }]).join('\n'), /unknown held domain/);
});
