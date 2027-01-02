import test from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';

const read = file => readFileSync(new URL('../../' + file, import.meta.url), 'utf8');
const swift = read('app/Shared/Sources/ContentLocalization.swift');
const extractor = read('tools/l10n.mjs');

function keys(source, declaration) {
  const start = source.indexOf(declaration);
  assert.ok(start >= 0, declaration);
  const body = source.slice(start + declaration.length).split(']')[0];
  return new Set([...body.matchAll(/["']([^"']+)["']/g)].map(match => match[1]));
}

test('Swift and the extractor preserve identical code keys and subtrees', () => {
  const codes = keys(swift, 'codeKeys: Set<String> = [');
  const skipped = keys(swift, 'skippedSubtrees: Set<String> = [');
  assert.ok(codes.has('personalRoute') && codes.has('route'));
  assert.ok(skipped.has('learningEvidence'));
  assert.deepEqual(codes, keys(extractor, 'const CODE_KEYS = new Set(['));
  assert.deepEqual(skipped, keys(extractor, 'const SKIPPED_SUBTREES = new Set(['));
});
