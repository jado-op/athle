// "Back" is a place that hurts, never a button (N042, N052, #40). Reads the finished word lists of every language: the
// pain list, the button and the figure each have their own key, and no place in the pain list may read like the button.
// Run: node --test tools/back-words.test.mjs
import assert from 'node:assert/strict';
import fs from 'node:fs';
import { test } from 'node:test';

const root = new URL('..', import.meta.url);
const read = (file) => fs.readFileSync(new URL(file, root), 'utf8');
const loop = read('app/Shared/Sources/DailyLoop.swift');
const places = [...loop.slice(loop.indexOf('enum PainArea'), loop.indexOf('enum PainLevel')).matchAll(/case \.\w+: "([^"]+)"/g)].map((m) => m[1]);
const buttons = ['Go back', 'Close', 'Cancel', 'Done'];
const expected = { de: 'Rücken', es: 'Espalda', fr: 'Dos', it: 'Schiena', 'pt-BR': 'Costas', ja: '背中' };

test('the pain list has its twelve places', () => assert.equal(places.length, 12));

for (const [language, back] of Object.entries(expected)) {
  test(`${language}: a place never reads like a button`, () => {
    const words = JSON.parse(read(`l10n/${language}.json`));
    assert.equal(words.Back, back);
    for (const button of ['Go back', 'From behind']) assert.ok(words[button], `${button} has no translation`);
    for (const place of places) {
      assert.ok(words[place], `${place} has no translation`);
      for (const button of buttons) assert.notEqual(words[place].toLowerCase(), (words[button] ?? '').toLowerCase(), `${place} = ${button}`);
    }
  });
}

test('no button or figure asks for the place', () => {
  const dir = new URL('app/Shared/Sources/', root);
  const wrong = fs.readdirSync(dir).filter((f) => f.endsWith('.swift')).filter((f) => {
    const source = fs.readFileSync(new URL(f, dir), 'utf8');
    return /(accessibilityLabel(\(|: ).{0,60}|Button\(|label: .{0,30}|\? "Front" : )"Back"/.test(source);
  });
  assert.deepEqual(wrong, []);
});
