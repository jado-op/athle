import assert from 'node:assert/strict';
import test from 'node:test';

import { createApp } from '../src/app.js';

test('a whole team can sign in on one Wi-Fi within a minute; a flood still can\'t', async () => {
  const app = createApp({ prisma: {}, sessionSecret: 's', packsDir: null, campusDir: null, webDir: null });
  const server = await new Promise((resolve) => { const s = app.listen(0, '127.0.0.1', () => resolve(s)); });
  try {
    const statuses = [];
    for (let i = 0; i < 61; i += 1) {
      const res = await fetch(`http://127.0.0.1:${server.address().port}/auth/apple`, { method: 'POST', headers: { 'content-type': 'application/json', 'cf-connecting-ip': '192.0.2.7' }, body: '{}' });
      statuses.push(res.status);
    }
    assert.ok(statuses.slice(0, 60).every((s) => s !== 429), 'sixty athletes get an answer about their own sign-in');
    assert.equal(statuses[60], 429);
  } finally {
    await new Promise((r) => server.close(r));
  }
});
