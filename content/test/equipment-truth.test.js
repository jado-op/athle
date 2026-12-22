import assert from 'node:assert/strict';
import test from 'node:test';
import { CATALOGUE } from '../src/catalogue.js';
import { EQUIPMENT } from '../src/schema.js';

// Project Zero A2: an exercise whose own instructions need a machine must say so, or an athlete without one gets it.
const NEEDS = {
  bike: /\b(stationary|spin|exercise) bike\b|\bstationary or road bike\b/,
  'rowing-machine': /\browing machine\b/,
  'battle-rope': /\bheavy rope\b|\bbattle ropes?\b/,
  'cable-machine': /\bcable machine\b/,
  barbell: /\bbarbell across\b|\bbarbell on\b/,
};

test('general exercises name the machine their setup needs', () => {
  const wrong = [];
  for (const item of CATALOGUE.filter((i) => !i.itemSportSlug && !i.sport)) {
    const text = [item.name, ...(item.setup ?? [])].join(' ').toLowerCase();
    for (const [tag, pattern] of Object.entries(NEEDS)) if (pattern.test(text) && !item.equipment.includes(tag)) wrong.push(`${item.slug} needs ${tag}`);
  }
  assert.deepEqual(wrong, []);
  for (const tag of Object.keys(NEEDS)) assert.ok(tag in EQUIPMENT);
});

test('an interval exercise does not contradict the times the plan prescribes', () => {
  for (const slug of ['bike-intervals', 'rowing-machine-intervals']) {
    const item = CATALOGUE.find((i) => i.slug === slug);
    assert.doesNotMatch(item.execution.join(' '), /\d+ (seconds|minutes?|metres)/, `${slug}: the plan sets work and rest, the text must not name others`);
  }
});
