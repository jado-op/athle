import assert from 'node:assert/strict';
import test from 'node:test';

import { LANGS, langOf, parentWords } from '../src/lib/parentWords.js';
import { renderSummary, weeklySummary } from '../src/routes/parent.js';

test('the parent summary never shows anything the athlete wrote', async () => {
  const today = new Date(Date.UTC(2026, 10, 18));
  const game = { date: Date.UTC(2026, 10, 21) / 1000, kind: 'GAME', isHome: true, notes: 'nervous about the coach' };
  const prisma = {
    checkIn: { findMany: async () => [] },
    session: { findMany: async () => [] },
    syncedState: { findMany: async () => [{ key: 'competitions', value: [game] }] },
  };
  const summary = await weeklySummary(prisma, 'a1', today);
  assert.equal(summary.games.length, 1);
  assert.equal('notes' in summary.games[0], false);
  const html = renderSummary(summary);
  assert.match(html, /Coming up/);
  assert.doesNotMatch(html, /nervous/);
});

test("the parent pages speak the parent's language, English when it isn't one of the app's", () => {
  assert.equal(langOf('de-AT,de;q=0.9,en;q=0.8'), 'de');
  assert.equal(langOf('en;q=0.3, pt-BR;q=0.9'), 'pt');
  assert.equal(langOf('nl-NL,nl'), 'en');
  assert.equal(langOf(undefined), 'en');
  assert.equal(langOf('constructor'), 'en');
});

test('every language has every word, and the low-energy note stays in all of them', () => {
  const keys = Object.keys(parentWords('en')).sort();
  const day = new Date(Date.UTC(2026, 10, 18));
  const s = { from: day, to: day, checkIns: 5, averageSleepHours: 7.5, readiness: { green: 1, amber: 2, red: 1 }, lowEnergyDays: 5,
    sessions: 3, minutes: 90, games: [{ date: day, kind: 'GAME', isHome: true }, { date: day, kind: '<b>x', isHome: false }],
    app: { campusLessons: 2, reflections: 3, focusDone: 1, focusTotal: 2 } };
  for (const lang of LANGS) {
    const w = parentWords(lang);
    assert.deepEqual(Object.keys(w).sort(), keys, lang);
    assert.deepEqual(Object.keys(w.kinds).sort(), Object.keys(parentWords('en').kinds).sort(), lang);
    const html = renderSummary(s, lang);
    assert.match(html, /class="warn"/);
    assert.doesNotMatch(html, /undefined|<b>x/);
  }
});
