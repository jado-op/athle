import assert from 'node:assert/strict';
import test from 'node:test';

import { createApp } from '../src/app.js';
import { signSessionToken } from '../src/lib/sessionToken.js';
import { signedUp } from './helpers/signedUp.js';

async function serve(options) {
  const app = createApp(options);
  const server = await new Promise((resolve) => { const s = app.listen(0, '127.0.0.1', () => resolve(s)); });
  return { url: `http://127.0.0.1:${server.address().port}`, close: () => new Promise((r) => server.close(r)) };
}

for (const [name, query, status] of [
  ['answers 200 with a working database', async () => [{ ok: 1 }], 200],
  ['answers 503 when the database refuses', async () => { throw new Error('no connection'); }, 503],
  ['answers 503 when the database hangs', () => new Promise(() => {}), 503],
]) {
  test(`ready: ${name}; health stays about the process`, async () => {
    const { url, close } = await serve({ prisma: { $queryRaw: query }, readyTimeoutMs: 50 });
    try {
      assert.equal((await fetch(`${url}/ready`)).status, status);
      assert.equal((await fetch(`${url}/health`)).status, 200);
    } finally {
      await close();
    }
  });
}

test('web login: a dashboard session cannot approve the next sign-in', async () => {
  const sessionSecret = 'test-session-secret';
  const updates = [];
  const prisma = signedUp({
    webLogin: {
      async findUnique({ where: { id } }) { return { id, device: 'Chrome on Mac', createdAt: new Date(), expiresAt: new Date(Date.now() + 60_000), approvedAt: null, deniedAt: null, claimedAt: null }; },
      async update(args) { updates.push(args); return args; },
    },
  });
  const { url, close } = await serve({ prisma, sessionSecret });
  try {
    const approve = (scope) => fetch(`${url}/web-login/${'a'.repeat(24)}/approve`, { method: 'POST', headers: { authorization: `Bearer ${signSessionToken('athlete-1', { secret: sessionSecret, scope })}` } });
    assert.equal((await approve('dashboard')).status, 403);
    assert.equal(updates.length, 0);
    assert.equal((await approve(undefined)).status, 200, 'the phone still can');
  } finally {
    await close();
  }
});
