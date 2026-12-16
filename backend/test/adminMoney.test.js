import assert from 'node:assert/strict';
import test from 'node:test';
import { moneyReport, summarizeSales, createMoney } from '../src/routes/adminMoney.js';
import { billingEventRow, billingChain, productPeriod } from '../src/routes/billing.js';
import { fakePrisma } from './helpers/adminFake.js';

const NOW = Date.parse('2026-12-16T12:00:00Z');
const DAY = 86_400_000;
const at = (daysAgo) => new Date(NOW - daysAgo * DAY);
const ev = (chain, daysAgo, type, over = {}) => ({
  chain, signedAt: at(daysAgo), type, subtype: null, product: 'monthly', offer: null, price: 2990, currency: 'USD',
  storefront: 'USA', expiresAt: at(daysAgo - 30), autoRenew: true, ...over,
});

test('the webhook row keeps the plan, price and offer, and no athlete id', () => {
  const row = billingEventRow(
    { notificationType: 'SUBSCRIBED', subtype: 'INITIAL_BUY', notificationUUID: 'u1', signedDate: NOW, data: { environment: 'Production' } },
    { productId: 'com.studentathlete.app.pro.monthly', offerType: 1, price: 990, currency: 'USD', storefront: 'DEU', expiresDate: NOW + 30 * DAY, originalTransactionId: '2000001', appAccountToken: 'athlete-uuid' },
    { autoRenewStatus: 1 },
  );
  assert.equal(row.product, 'monthly');
  assert.equal(row.offer, 'intro');
  assert.equal(row.price, 990);
  assert.equal(row.autoRenew, true);
  assert.equal(row.chain, billingChain('2000001'));
  assert.ok(!JSON.stringify(row).includes('athlete-uuid'));
  assert.ok(!JSON.stringify(row).includes('2000001'));
  assert.equal(productPeriod('com.studentathlete.app.pro.yearly'), 'yearly');
});

test('MRR, monthly vs yearly, the intro offer, cancelling and churn', () => {
  const events = [
    // a: intro, then pays the regular price → converted, active.
    ev('a', 80, 'SUBSCRIBED', { offer: 'intro', price: 990 }),
    ev('a', 50, 'DID_RENEW', { offer: 'intro', price: 990 }),
    ev('a', 20, 'DID_RENEW'),
    // b: yearly, active, turned off auto-renew.
    ev('b', 100, 'SUBSCRIBED', { product: 'yearly', price: 24990, expiresAt: at(-265) }),
    ev('b', 5, 'DID_CHANGE_RENEWAL_STATUS', { product: 'yearly', price: 24990, expiresAt: at(-265), autoRenew: false }),
    // c: intro, then lapsed 10 days ago → churned, not converted.
    ev('c', 70, 'SUBSCRIBED', { offer: 'intro', price: 990, expiresAt: at(40) }),
    ev('c', 10, 'EXPIRED', { offer: 'intro', price: 990, expiresAt: at(10) }),
    // d: still in the intro offer.
    ev('d', 3, 'SUBSCRIBED', { offer: 'intro', price: 990, expiresAt: at(-27) }),
    // e: refunded.
    ev('e', 40, 'SUBSCRIBED', { expiresAt: at(10) }),
    ev('e', 2, 'REFUND', { expiresAt: at(10) }),
  ];
  const r = moneyReport(events, NOW);
  assert.equal(r.active, 3);
  assert.equal(r.monthly, 2);
  assert.equal(r.yearly, 1);
  assert.equal(r.inIntro, 1);
  assert.equal(r.cancelling, 1);
  assert.equal(r.mrr.USD, 6.06); // 2.99 + 0.99 (intro) + 24.99 / 12
  assert.deepEqual({ converted: r.intro.converted, lapsed: r.intro.lapsed, running: r.intro.running }, { converted: 1, lapsed: 1, running: 1 });
  assert.equal(r.churn30.ended, 1);
  assert.equal(r.churn30.refunded, 1);
  assert.equal(r.series.length, 12);
  const dec = r.series.at(-1);
  assert.equal(dec.month, '2026-12');
  assert.equal(dec.refunds, 1);
  assert.equal(r.recent[0].type, 'REFUND');
  assert.ok(!JSON.stringify(r).includes('"chain"'));
});

test('a sales summary counts downloads, updates and proceeds', () => {
  const head = ['Provider', 'SKU', 'Product Type Identifier', 'Units', 'Developer Proceeds', 'Currency of Proceeds', 'Country Code'].join('\t');
  const rows = [
    ['APPLE', 'x', '1F', '3', '0', 'USD', 'US'],
    ['APPLE', 'x', '7F', '5', '0', 'USD', 'DE'],
    ['APPLE', 'y', 'IAY', '2', '2.54', 'USD', 'US'],
  ].map((r) => r.join('\t'));
  const s = summarizeSales([head, ...rows].join('\n'));
  assert.equal(s.downloads, 3);
  assert.equal(s.updates, 5);
  assert.equal(s.subscriptions, 2);
  assert.equal(s.proceeds.USD, 5.08);
  assert.equal(s.countries.US, 3);
});

test('the report reads production only, counts sandbox apart, and says when App Store Connect is missing', async () => {
  const prisma = fakePrisma();
  await prisma.billingEvent.create({ data: { uuid: '1', environment: 'Production', ...ev('a', 3, 'SUBSCRIBED') } });
  await prisma.billingEvent.create({ data: { uuid: '2', environment: 'Sandbox', ...ev('s', 1, 'SUBSCRIBED') } });
  const money = createMoney({ prisma, now: () => NOW, env: {} });
  const r = await money.report('Production');
  assert.equal(r.active, 1);
  assert.equal(r.sandboxEvents, 1);
  assert.equal(r.asc.configured, false);
  assert.equal(r.prices, null);
});
