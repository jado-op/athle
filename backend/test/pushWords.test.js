import assert from 'node:assert/strict';
import test from 'node:test';

import { createNotifier } from '../src/lib/notifier.js';
import { PUSH_LANGUAGES, pushLanguage, pushText } from '../src/lib/pushWords.js';

const SENTENCES = ['assignment', 'shoutout', 'rtp', 'pain', 'paused'];

test('push words: every sentence exists in every language, and only the workout carries its title', () => {
  for (const words of SENTENCES) {
    const all = PUSH_LANGUAGES.map((l) => pushText(words, l, 'Leg day'));
    assert.equal(new Set(all).size, PUSH_LANGUAGES.length, `${words}: a language is missing or a copy of another`);
    for (const text of all) {
      assert.ok(text && text.length <= 110, text);
      assert.equal(text.includes('Leg day'), words === 'assignment');
    }
  }
});

test('push words: a phone that never said its language, or says an unknown one, reads English', () => {
  for (const l of [null, undefined, '', 'xx', 'constructor', '__proto__']) assert.equal(pushText('shoutout', l), 'Your coach left you a note.');
});

test('push language: what the app says wins, then the request header, else null', () => {
  assert.equal(pushLanguage('de', 'en-US'), 'de');
  assert.equal(pushLanguage('pt-BR', null), 'pt');
  assert.equal(pushLanguage(undefined, 'ja-JP;q=1.0, en;q=0.9'), 'ja');
  assert.equal(pushLanguage('nl', 'nl-NL,de-DE;q=0.9,en;q=0.8'), 'de');
  for (const [said, header] of [[undefined, undefined], [42, '*'], ['', 'nl'], [{}, '']]) assert.equal(pushLanguage(said, header), null);
});

test('notifier: one event reaches each phone in its own language; a coach\'s own words stay as typed', async () => {
  const sent = {};
  const devices = [{ token: 'a', language: 'de' }, { token: 'b', language: null }, { token: 'c', language: 'ja', muted: ['shoutout'] }];
  const notifier = createNotifier({
    prisma: { pushDevice: { findMany: async () => devices } },
    apns: { send: async (token, payload) => { sent[token] = payload; return { ok: true, status: 200 }; } },
  });
  assert.equal(await notifier.notify(['x'], { kind: 'shoutout', teamId: 't', title: 'Lions', words: 'shoutout' }), 2);
  assert.deepEqual(sent.a.aps.alert, { title: 'Lions', body: 'Dein Coach hat dir eine Nachricht geschrieben.' });
  assert.deepEqual(sent.b.aps.alert, { title: 'Lions', body: 'Your coach left you a note.' });
  assert.equal(sent.c, undefined);
  await notifier.notify(['x'], { kind: 'announcement', teamId: 't', title: 'Lions', body: 'Bus at 8' });
  assert.equal(sent.a.aps.alert.body, 'Bus at 8');
  assert.equal(sent.c.aps.alert.body, 'Bus at 8');
});
