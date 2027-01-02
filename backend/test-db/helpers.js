import assert from 'node:assert/strict';
import crypto from 'node:crypto';

import { PrismaClient } from '@prisma/client';

import { createApp } from '../src/app.js';
import { startSignIn } from '../src/lib/signIns.js';

// These tests write and delete: only ever in the database run.sh just made.
assert.equal(process.env.ATHLE_TEST_DB, 'throwaway', 'run with: npm run test:db');

export const secret = 'test-session-secret';
export const prisma = new PrismaClient({ log: [] });
export const uuid = () => crypto.randomUUID();
export const pushToken = () => crypto.randomBytes(32).toString('hex');

export async function account() {
  const id = uuid();
  await prisma.athlete.create({ data: { id, appleUserId: `test.${id}`, birthDate: new Date('2008-01-01'), createdAt: new Date(Date.now() - 60_000) } });
  return id;
}

export const phone = (athleteId, device = 'iPhone', more = {}) => startSignIn(prisma, { athleteId, kind: 'app', device, secret, ...more });

let client = 0;
/** A server on the real database; call(token, method, path, body) → { status, body }. */
export async function serve(options = {}) {
  const app = createApp({ prisma, sessionSecret: secret, packsDir: null, campusDir: null, webDir: null, notifier: null, ...options });
  const server = await new Promise((resolve) => { const s = app.listen(0, '127.0.0.1', () => resolve(s)); });
  const base = `http://127.0.0.1:${server.address().port}`;
  async function call(token, method, path, body, headers = {}) {
    client += 1; // its own address, so the flood limits stay out of the way
    const res = await fetch(base + path, {
      method,
      headers: { ...(token ? { authorization: `Bearer ${token}` } : {}), 'content-type': 'application/json', 'cf-connecting-ip': `test-${client}`, ...headers },
      body: body === undefined ? undefined : JSON.stringify(body),
      signal: AbortSignal.timeout(15_000),
    });
    return { status: res.status, body: res.status === 204 ? null : await res.json().catch(() => null) };
  }
  return { call, base, close: () => new Promise((r) => server.close(r)) };
}
