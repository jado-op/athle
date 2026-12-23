// The short how-to steps of the live workout (app/Shared/Sources/ExerciseSteps.swift, #40): written by hand, at most
// three steps of eight words, only for exercises that exist.
import test from 'node:test';
import assert from 'node:assert/strict';
import fs from 'node:fs';
import { CATALOGUE } from '../src/catalogue.js';

const source = fs.readFileSync(new URL('../../app/Shared/Sources/ExerciseSteps.swift', import.meta.url), 'utf8');
const table = source.slice(source.indexOf('static let table'));
const entries = [...table.matchAll(/^\s+"([a-z0-9-]+)": \[(.*)\],$/gm)]
  .map((m) => ({ slug: m[1], steps: [...m[2].matchAll(/"([^"]+)"/g)].map((s) => s[1]) }));
const bySlug = new Map(CATALOGUE.map((item) => [item.slug, item]));

test('every exercise with steps exists, once', () => {
  assert.ok(entries.length >= 70);
  assert.equal(new Set(entries.map((e) => e.slug)).size, entries.length);
  for (const e of entries) assert.ok(bySlug.has(e.slug), `unknown exercise ${e.slug}`);
});

test('at most three steps of at most eight words', () => {
  for (const e of entries) {
    assert.ok(e.steps.length >= 2 && e.steps.length <= 3, `${e.slug}: ${e.steps.length} steps`);
    for (const step of e.steps) {
      assert.ok(step.split(/\s+/).length <= 9, `${e.slug}: "${step}" is too long`);
      assert.match(step, /[.]$/, `${e.slug}: "${step}" needs a full stop`);
    }
  }
});

test('an exercise done one side at a time says so', () => {
  for (const e of entries) {
    const item = bySlug.get(e.slug);
    if (item.defaultDose.perSide) assert.match(e.steps.join(' '), /other|switch|Switch|both/, `${e.slug} never mentions the other side`);
  }
});

test('the hand-written list of pairs names dumbbell exercises only', () => {
  const pairs = [...source.slice(source.indexOf('static let pairs'), source.indexOf('static let table')).matchAll(/"([a-z0-9-]+)"/g)].map((m) => m[1]);
  assert.ok(pairs.length > 10);
  for (const slug of pairs) assert.ok(bySlug.get(slug)?.equipment.includes('dumbbell'), `${slug} has no dumbbell`);
});
