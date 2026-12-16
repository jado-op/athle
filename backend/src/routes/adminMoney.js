import crypto from 'node:crypto';
import zlib from 'node:zlib';

/**
 * The Money page (plan items 23–28). From the App Store's own notifications (`BillingEvent`, kept by the
 * billing webhook): subscription events, monthly recurring revenue per currency, monthly vs yearly, the intro
 * offer and how many stay after it, cancellations and refunds. With an App Store Connect key on the server:
 * the prices as set there (read only — changes stay with `asc-pricing.yml`) and the daily sales reports.
 * Nothing here names or counts a single athlete beyond plain totals.
 */

const DAY = 86_400_000;
const ENDS = new Set(['EXPIRED', 'GRACE_PERIOD_EXPIRED', 'REFUND', 'REVOKE']);
const STARTS = new Set(['SUBSCRIBED', 'OFFER_REDEEMED']);
const PAID = new Set(['SUBSCRIBED', 'DID_RENEW', 'OFFER_REDEEMED']);

const monthKey = (d) => d.toISOString().slice(0, 7);
const round2 = (x) => Math.round(x * 100) / 100;

/** Everything the page shows, worked out from the events alone. Pure: easy to test. */
export function moneyReport(events, now, { months = 12 } = {}) {
  const list = [...events].sort((a, b) => a.signedAt - b.signedAt);
  const chains = new Map();
  const regular = new Map(); // product|currency → newest regular (non-offer) price, in units

  for (const e of list) {
    if (e.price != null && e.currency && e.product && !e.offer && PAID.has(e.type)) regular.set(`${e.product}|${e.currency}`, e.price / 1000);
    if (!e.chain) continue;
    const c = chains.get(e.chain) ?? { firstAt: e.signedAt, everIntro: false, paidAfterIntro: false, ended: false, endedAt: null, refunded: false };
    if (e.product) c.product = e.product;
    if (e.currency) c.currency = e.currency;
    if (e.price != null) c.price = e.price / 1000;
    if (e.offer !== undefined && (e.type !== 'DID_CHANGE_RENEWAL_STATUS')) c.offer = e.offer;
    if (e.expiresAt) c.expiresAt = e.expiresAt;
    if (e.autoRenew != null) c.autoRenew = e.autoRenew;
    if (e.offer === 'intro') c.everIntro = true;
    if (c.everIntro && e.type === 'DID_RENEW' && !e.offer) c.paidAfterIntro = true;
    if (e.type === 'DID_FAIL_TO_RENEW') c.billingTrouble = true;
    if (e.type === 'DID_RENEW' || STARTS.has(e.type)) c.billingTrouble = false;
    if (ENDS.has(e.type)) {
      c.ended = true; c.endedAt = e.signedAt;
      if (e.type === 'REFUND' || e.type === 'REVOKE') c.refunded = true;
    } else if (STARTS.has(e.type) || e.type === 'DID_RENEW') {
      c.ended = false; c.endedAt = null;
    }
    chains.set(e.chain, c);
  }

  const t = now;
  const active = [...chains.values()].filter((c) => !c.ended && c.expiresAt && c.expiresAt.getTime() > t);
  const mrr = {};
  for (const c of active) {
    if (!c.currency) continue;
    const pay = c.offer ? (c.price ?? 0) : (regular.get(`${c.product}|${c.currency}`) ?? c.price ?? 0);
    const monthly = c.product === 'yearly' ? pay / 12 : pay;
    mrr[c.currency] = round2((mrr[c.currency] ?? 0) + monthly);
  }
  const ended30 = [...chains.values()].filter((c) => c.ended && c.endedAt && t - c.endedAt.getTime() <= 30 * DAY);
  const introChains = [...chains.values()].filter((c) => c.everIntro);
  const converted = introChains.filter((c) => c.paidAfterIntro).length;
  const lapsed = introChains.filter((c) => !c.paidAfterIntro && c.ended).length;

  // Month by month: starts, renewals, ends, refunds and what customers paid (per currency).
  const series = [];
  const start = new Date(Date.UTC(new Date(t).getUTCFullYear(), new Date(t).getUTCMonth() - (months - 1), 1));
  for (let i = 0; i < months; i += 1) {
    const d = new Date(Date.UTC(start.getUTCFullYear(), start.getUTCMonth() + i, 1));
    series.push({ month: monthKey(d), starts: 0, renewals: 0, ends: 0, refunds: 0, paid: {} });
  }
  const byMonth = new Map(series.map((m) => [m.month, m]));
  for (const e of list) {
    const m = byMonth.get(monthKey(e.signedAt));
    if (!m) continue;
    if (STARTS.has(e.type)) m.starts += 1;
    if (e.type === 'DID_RENEW') m.renewals += 1;
    if (e.type === 'EXPIRED' || e.type === 'GRACE_PERIOD_EXPIRED') m.ends += 1;
    if (e.type === 'REFUND' || e.type === 'REVOKE') m.refunds += 1;
    if (e.price != null && e.currency) {
      const sign = PAID.has(e.type) ? 1 : e.type === 'REFUND' ? -1 : 0;
      if (sign) m.paid[e.currency] = round2((m.paid[e.currency] ?? 0) + sign * (e.price / 1000));
    }
  }

  return {
    since: list[0]?.signedAt ?? null,
    active: active.length,
    monthly: active.filter((c) => c.product === 'monthly').length,
    yearly: active.filter((c) => c.product === 'yearly').length,
    inIntro: active.filter((c) => c.offer === 'intro').length,
    cancelling: active.filter((c) => c.autoRenew === false).length,
    billingTrouble: active.filter((c) => c.billingTrouble).length,
    mrr,
    intro: { converted, lapsed, running: introChains.length - converted - lapsed, rate: converted + lapsed ? converted / (converted + lapsed) : null },
    churn30: {
      ended: ended30.filter((c) => !c.refunded).length,
      refunded: ended30.filter((c) => c.refunded).length,
      rate: active.length + ended30.length ? ended30.length / (active.length + ended30.length) : null,
    },
    series,
    recent: list.slice(-40).reverse().map((e) => ({
      at: e.signedAt, type: e.type, subtype: e.subtype, product: e.product, offer: e.offer,
      price: e.price == null ? null : e.price / 1000, currency: e.currency, storefront: e.storefront,
    })),
  };
}

// ---------- App Store Connect (optional: needs a key on the server) ----------

function ascConfig(env) {
  const key = env.ASC_PRIVATE_KEY?.replace(/\\n/g, '\n');
  if (!env.ASC_KEY_ID || !env.ASC_ISSUER_ID || !key) return null;
  return { keyId: env.ASC_KEY_ID, issuer: env.ASC_ISSUER_ID, key, vendor: env.ASC_VENDOR_NUMBER || null, bundleId: env.APPLE_BUNDLE_ID || 'com.studentathlete.app' };
}

function ascToken(cfg, nowMs) {
  const b64 = (x) => Buffer.from(JSON.stringify(x)).toString('base64url');
  const iat = Math.floor(nowMs / 1000);
  const input = `${b64({ alg: 'ES256', kid: cfg.keyId, typ: 'JWT' })}.${b64({ iss: cfg.issuer, iat, exp: iat + 15 * 60, aud: 'appstoreconnect-v1' })}`;
  const sig = crypto.sign('sha256', Buffer.from(input), { key: crypto.createPrivateKey(cfg.key), dsaEncoding: 'ieee-p1363' });
  return `${input}.${sig.toString('base64url')}`;
}

const COLS = { type: 'Product Type Identifier', units: 'Units', proceeds: 'Developer Proceeds', currency: 'Currency of Proceeds', country: 'Country Code' };

/** One day's SALES SUMMARY report → downloads, updates, subscription units, proceeds per currency. */
export function summarizeSales(tsv) {
  const lines = tsv.trim().split('\n');
  const head = lines.shift()?.split('\t') ?? [];
  const at = Object.fromEntries(Object.entries(COLS).map(([k, name]) => [k, head.indexOf(name)]));
  const out = { downloads: 0, updates: 0, subscriptions: 0, purchases: 0, proceeds: {}, countries: {} };
  for (const line of lines) {
    const c = line.split('\t');
    const type = c[at.type] ?? '';
    const units = Number(c[at.units]) || 0;
    if (/^(1|1F|1T|F1|1E|1EP|1EU)$/.test(type)) { out.downloads += units; out.countries[c[at.country]] = (out.countries[c[at.country]] ?? 0) + units; }
    else if (/^(7|7F|7T|F7)$/.test(type)) out.updates += units;
    else if (/^IA/.test(type)) { if (type === 'IAY' || type === 'IAC') out.subscriptions += units; else out.purchases += units; }
    const p = Number(c[at.proceeds]) * units;
    if (p && c[at.currency]) out.proceeds[c[at.currency]] = round2((out.proceeds[c[at.currency]] ?? 0) + p);
  }
  return out;
}

export function createMoney({ prisma, now, fetchImpl = fetch, env = process.env }) {
  const cfg = ascConfig(env);
  let prices = null;
  let pricesAt = 0;

  async function asc(path, accept = 'application/json') {
    const res = await fetchImpl(`https://api.appstoreconnect.apple.com${path}`, { headers: { authorization: `Bearer ${ascToken(cfg, now())}`, accept } });
    if (res.status === 404) return null;
    if (!res.ok) throw new Error(`asc ${res.status}`);
    return accept === 'application/json' ? res.json() : Buffer.from(await res.arrayBuffer());
  }

  /** Prices as set in App Store Connect for a few storefronts, regular and intro (item 28). */
  async function loadPrices() {
    const apps = await asc(`/v1/apps?filter[bundleId]=${encodeURIComponent(cfg.bundleId)}&limit=5`);
    const app = apps?.data?.find((a) => a.attributes?.bundleId === cfg.bundleId);
    if (!app) return [];
    const out = [];
    const groups = await asc(`/v1/apps/${app.id}/subscriptionGroups?limit=10`);
    for (const g of groups?.data ?? []) {
      const subs = await asc(`/v1/subscriptionGroups/${g.id}/subscriptions?limit=20`);
      for (const s of subs?.data ?? []) {
        const row = { product: s.attributes?.productId, name: s.attributes?.name, state: s.attributes?.state, period: s.attributes?.subscriptionPeriod, prices: [], intro: [] };
        const p = await asc(`/v1/subscriptions/${s.id}/prices?filter[territory]=USA,DEU,GBR&include=subscriptionPricePoint,territory&limit=50`);
        const points = new Map((p?.included ?? []).filter((r) => r.type === 'subscriptionPricePoints').map((r) => [r.id, r.attributes]));
        const today = new Date(now()).toISOString().slice(0, 10);
        const best = new Map();
        for (const price of p?.data ?? []) {
          const terr = price.relationships?.territory?.data?.id;
          const startDate = price.attributes?.startDate ?? '0000';
          if (startDate > today) continue;
          if (!best.has(terr) || best.get(terr).startDate < startDate) best.set(terr, { startDate, point: points.get(price.relationships?.subscriptionPricePoint?.data?.id) });
        }
        for (const [terr, b] of best) row.prices.push({ territory: terr, price: b.point?.customerPrice ?? null, proceeds: b.point?.proceeds ?? null });
        const o = await asc(`/v1/subscriptions/${s.id}/introductoryOffers?filter[territory]=USA,DEU,GBR&include=subscriptionPricePoint&limit=20`);
        const op = new Map((o?.included ?? []).filter((r) => r.type === 'subscriptionPricePoints').map((r) => [r.id, r.attributes]));
        for (const x of o?.data ?? []) {
          row.intro.push({ territory: x.relationships?.territory?.data?.id, mode: x.attributes?.offerMode, periods: x.attributes?.numberOfPeriods, duration: x.attributes?.duration, price: op.get(x.relationships?.subscriptionPricePoint?.data?.id)?.customerPrice ?? null });
        }
        out.push(row);
      }
    }
    return out;
  }

  /** Daily sales summaries for the last 30 days (item 27); past days are kept, so each is fetched once. */
  async function refreshSales() {
    if (!cfg?.vendor) return;
    const row = await prisma.adminSetting.findUnique({ where: { key: 'ascSales' } });
    const days = (row?.value && typeof row.value === 'object') ? { ...row.value } : {};
    let changed = false;
    for (let i = 1; i <= 30; i += 1) {
      const date = new Date(now() - i * DAY).toISOString().slice(0, 10);
      // A day with sales is final; a day without a report yet is asked again until it's 4 days old.
      if (days[date] && (days[date].final || i > 4)) continue;
      const gz = await asc(`/v1/salesReports?filter[frequency]=DAILY&filter[reportType]=SALES&filter[reportSubType]=SUMMARY&filter[version]=1_1&filter[vendorNumber]=${encodeURIComponent(cfg.vendor)}&filter[reportDate]=${date}`, 'application/a-gzip');
      days[date] = gz ? { ...summarizeSales(zlib.gunzipSync(gz).toString('utf8')), final: true } : { downloads: 0, updates: 0, subscriptions: 0, purchases: 0, proceeds: {}, countries: {}, final: false };
      changed = true;
    }
    const keep = Object.fromEntries(Object.entries(days).sort().slice(-60));
    if (!changed) return;
    if (row) await prisma.adminSetting.update({ where: { key: 'ascSales' }, data: { value: keep } });
    else await prisma.adminSetting.create({ data: { key: 'ascSales', value: keep } });
  }

  async function tick() {
    if (!cfg) return;
    if (now() - pricesAt > 6 * 3_600_000) {
      pricesAt = now();
      prices = await loadPrices().catch((err) => { console.error('admin money prices:', err.message); return prices; });
    }
    await refreshSales().catch((err) => console.error('admin money sales:', err.message));
  }

  async function report(environment) {
    const events = await prisma.billingEvent.findMany({
      where: { environment, signedAt: { gte: new Date(now() - 400 * DAY) } },
      select: { signedAt: true, type: true, subtype: true, product: true, offer: true, price: true, currency: true, storefront: true, expiresAt: true, autoRenew: true, chain: true },
    });
    const sandbox = environment === 'Production' ? await prisma.billingEvent.count({ where: { environment: 'Sandbox' } }) : null;
    const proNow = await prisma.athlete.count({ where: { proUntil: { gt: new Date(now()) } } });
    const sales = cfg?.vendor ? (await prisma.adminSetting.findUnique({ where: { key: 'ascSales' } }))?.value ?? null : null;
    return {
      environment, sandboxEvents: sandbox, proNow,
      ...moneyReport(events, now()),
      asc: { configured: Boolean(cfg), sales: Boolean(cfg?.vendor) },
      prices,
      sales: sales ? Object.entries(sales).sort().slice(-30).map(([day, s]) => ({ day, ...s })) : null,
    };
  }

  function mount(api, { only }) {
    api.get('/money', only(['owner', 'admin']), async (req, res) => {
      res.json(await report(req.query.env === 'Sandbox' ? 'Sandbox' : 'Production'));
    });
  }

  return { tick, report, mount };
}
