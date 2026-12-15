// The TestFlight build number is one above every build App Store Connect knows (docs/RELEASES.md).
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { nextBuildNumber } from '../../tools/asc.mjs';

test('one above the highest build, from any source', () => {
  // 275 from the workflow, 276–279 uploaded locally on 14 December 2026.
  assert.equal(nextBuildNumber(['273', '275', '276', '277', '278', '279']), 280);
  assert.equal(nextBuildNumber(['279', '5', '251']), 280, 'order does not matter');
});

test('non-numbers and junk are ignored, never parsed loosely', () => {
  assert.equal(nextBuildNumber(['12', '1.0', '300abc', null, undefined, '']), 13);
  assert.equal(nextBuildNumber([]), 1);
});
