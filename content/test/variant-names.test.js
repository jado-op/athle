import assert from 'node:assert/strict';
import test from 'node:test';
import { CATALOGUE } from '../src/catalogue.js';
import { VARIANT_NAMES } from '../src/variantNames.js';

const variants = CATALOGUE.filter((i) => i.variant?.axis === 'equipment');

test('every equipment variant has a name of its own, without brackets', () => {
  assert.ok(variants.length > 20);
  assert.deepEqual(variants.filter((i) => !VARIANT_NAMES[i.slug]).map((i) => i.slug), []);
  assert.deepEqual(variants.filter((i) => i.name.includes('(')).map((i) => i.name), []);
  assert.deepEqual(Object.keys(VARIANT_NAMES).filter((slug) => !variants.some((i) => i.slug === slug)), []);
});

test('a variant never names a tool it does not use (N080)', () => {
  const tools = { barbell: 'barbell', dumbbell: 'dumbbell', 'trap-bar': 'trap-bar', cable: 'cable-machine', kettlebell: 'kettlebell' };
  const wrong = [];
  for (const item of variants) {
    for (const [word, tag] of Object.entries(tools)) {
      if (item.name.toLowerCase().includes(word) && !item.equipment.includes(tag)) wrong.push(`${item.slug}: ${item.name}`);
    }
  }
  assert.deepEqual(wrong, []);
});
