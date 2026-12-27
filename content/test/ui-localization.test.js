// Every text the app shows exists in all seven languages, with the same values in it, and no English left behind.
import test from 'node:test';
import assert from 'node:assert/strict';
import { existsSync, readFileSync } from 'node:fs';
import { uiKeys } from '../../tools/l10n.mjs';

const read = file => JSON.parse(readFileSync(new URL('../../l10n/' + file, import.meta.url), 'utf8'));
const english = read('en.json');
const languages = ['de', 'es', 'fr', 'it', 'ja', 'pt-BR'];
// Not sentences: tables, patterns and code the extractor can't tell from words.
const code = key => key.includes('\n') || /\\d|repeated-sprint|^[:{},"=]/.test(key) || !/\p{L}{2}/u.test(key);

test('the word list is up to date with the app (node tools/l10n.mjs extract)', () => {
  const generated = existsSync(new URL('../../app/Shared/Sources/Generated', import.meta.url));
  const now = new Set(uiKeys().keys());
  const missing = [...now].filter(key => !(key in english));
  assert.deepEqual(missing, [], 'shown in the app, not in l10n/en.json');
  if (generated) assert.deepEqual(Object.keys(english).filter(key => !now.has(key)), [], 'no longer in the app');
});

test('a sentence with a value in it goes through tr("…"), or it stays English', () => {
  const open = new Map();
  uiKeys(open);
  // Siri's phrases are translated in l10n/system.json; "Bearer" is for the server.
  assert.deepEqual([...open].filter(([key, where]) => !where.includes('AppShortcuts.swift') && !key.startsWith('Bearer ')), []);
});

test('a word put into a sentence is itself translated, or it stays English in the middle of it', () => {
  const pieces = new Map();
  const keys = uiKeys(new Map(), pieces);
  // "en" is the code of a language.
  assert.deepEqual([...pieces].filter(([word]) => word !== 'en' && !keys.has(word)), [], 'write the whole sentence out each way');
});

for (const language of languages) {
  const words = read(`${language}.json`);
  test(`${language}: nothing is left in English`, () => {
    assert.deepEqual(Object.keys(english).filter(key => !code(key) && !words[key]?.trim()), []);
  });
  test(`${language}: every sentence keeps its values`, () => {
    const values = text => (text.match(/%(\d\$)?@/g) ?? []).length;
    const wrong = Object.keys(english).filter(key => {
      const said = words[key];
      if (!said || code(key)) return false;
      // Numbered values may be said twice or in another order; the plain ones are filled one after the other.
      const numbered = [...said.matchAll(/%(\d)\$@/g)].map(match => match[1]);
      return numbered.length ? numbered.some(n => Number(n) > values(key)) : values(said) !== values(key);
    });
    assert.deepEqual(wrong.map(key => `${key} → ${words[key]}`), []);
  });
  test(`${language}: no English words inside a translated sentence`, () => {
    // Only words that mean nothing in any of the six languages. Names, titles and quotes stay as they are.
    const leftover = /\b(the|your|you|with|today|yesterday|tomorrow|knee|ankle|shoulder|strength|sleep|practice|mobility|because|this|that|are|feel)\b/;
    const titles = /\bet al\b|doi|https?:|\(\d{4}\)|position stand|, \d{4}$/;
    const wrong = Object.keys(english).filter(key => !code(key) && !titles.test(key) && leftover.test(words[key] ?? ''));
    assert.deepEqual(wrong.map(key => `${key} → ${words[key]}`), []);
  });
}
