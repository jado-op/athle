// A switch that is on must show its knob in dark mode too. iOS draws the knob white; `accent` is white in dark mode, so
// every switch names `controlOn` itself. Run: node --test tools/switches.test.mjs
import assert from 'node:assert/strict';
import fs from 'node:fs';
import { test } from 'node:test';

const folder = new URL('../app/Shared/Sources/', import.meta.url);
const files = fs.readdirSync(folder).filter((name) => name.endsWith('.swift'));

test('every switch uses the colour that shows its knob', () => {
  const missing = [];
  let switches = 0;
  for (const name of files) {
    const lines = fs.readFileSync(new URL(name, folder), 'utf8').split('\n');
    lines.forEach((line, at) => {
      if (!/\bToggle\(/.test(line)) return;
      switches += 1;
      const rest = lines.slice(at + 1, at + 13);
      const next = rest.findIndex((l) => /\b(Toggle|Button)\(/.test(l));
      const own = [line, ...(next < 0 ? rest : rest.slice(0, next))].join('\n');
      if (!own.includes('.tint(AppTheme.controlOn)')) missing.push(`${name}:${at + 1}`);
    });
  }
  assert.ok(switches >= 15, `only ${switches} switches found: has the search gone blind?`);
  assert.deepEqual(missing, []);
});
