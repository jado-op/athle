import assert from 'node:assert/strict';
import test from 'node:test';
import { mkdtempSync, mkdirSync, writeFileSync, rmSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { contentSources } from './l10n.mjs';

test('Campus extraction selects the lesson constant regardless of companion order', t => {
  const root = mkdtempSync(join(tmpdir(), 'campus-extract-'));
  t.after(() => rmSync(root, { recursive: true, force: true }));
  const dir = join(root, 'app/Shared/Sources/Generated');
  mkdirSync(dir, { recursive: true });
  mkdirSync(join(root, 'content/dist'), { recursive: true });
  for (const name of ['AcademyContent', 'SportGuides', 'AllSports']) {
    writeFileSync(join(dir, name + '.swift'), '');
  }
  const file = join(dir, 'CampusPackContent.swift');
  const companion = 'public let campusLearningEvidenceJSON = #"""\n{"items":[]}\n"""#\n';
  const lessons = 'public let campusPackJSON = #"""\n{"lessons":[{"id":"sample"}]}\n"""#\n';
  for (const text of [companion + lessons, lessons + companion]) {
    writeFileSync(file, text);
    assert.deepEqual(contentSources(root), [['CampusPackContent', { lessons: [{ id: 'sample' }] }]]);
  }
  writeFileSync(file, companion);
  assert.throws(() => contentSources(root), /Campus lesson payload missing/);
});
