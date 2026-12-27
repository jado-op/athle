import assert from 'node:assert/strict';
import test from 'node:test';

import { inviteLanguage, invitePage } from '../src/lib/inviteWords.js';

test('the invitation speaks the reader\'s language, English otherwise', () => {
  assert.equal(inviteLanguage('de-DE,de;q=0.9,en;q=0.8'), 'de');
  assert.equal(inviteLanguage('sv, pt-BR;q=0.9'), 'pt');
  assert.equal(inviteLanguage('en;q=0.2, ja;q=0.7'), 'ja');
  assert.equal(inviteLanguage('sv'), 'en');
  assert.equal(inviteLanguage('constructor'), 'en');
  assert.equal(inviteLanguage(undefined), 'en');
});

test('getting the app comes before joining, and the code is there without either', () => {
  for (const language of ['en', 'de', 'es', 'fr', 'pt', 'it', 'ja']) {
    const { title, body } = invitePage({ language, team: 'Varsity $& Soccer', code: 'K7MP3Q', appLink: 'aos://team/K7MP3Q', storeLink: 'https://apps.apple.com/app/id1' });
    assert.ok(title.includes('Varsity $& Soccer'), language);
    assert.ok(body.indexOf('apps.apple.com') < body.indexOf('aos://team/K7MP3Q'), language);
    assert.ok(body.includes('K7MP3Q</div>'), language);
    assert.ok(!body.includes('{'), language);
  }
});
