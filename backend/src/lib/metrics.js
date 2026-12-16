/**
 * Request numbers for the admin panel (plan items 59–61, 65), in memory, one API process:
 * per route (the route's pattern, never the real path with ids), status classes, durations,
 * the last server errors as codes only (no message, no body, no user), rate-limit hits per limiter,
 * and what Cloudflare tells about each request (its data centre and the country, as counts).
 */

const HOUR = 3_600_000;
const MAX_ROUTES = 300;

function newWindow(start) {
  return { start, total: 0, byStatus: { '2xx': 0, '3xx': 0, '4xx': 0, '5xx': 0 }, routes: new Map(), limits: {}, colos: {}, countries: {}, proxied: 0 };
}

let current = newWindow(Date.now());
let previous = null;
const errors = [];
const startedAt = Date.now();
const since = { total: 0, errors: 0, limits: 0 };

function roll(now) {
  if (now - current.start >= HOUR) {
    previous = current;
    current = newWindow(now - ((now - current.start) % HOUR));
  }
}

/** The route's pattern: "/teams/:id/announcements", never the real ids. */
function routeOf(req) {
  if (req.route?.path) return `${req.method} ${req.baseUrl ?? ''}${typeof req.route.path === 'string' ? req.route.path : ''}`;
  if (req.baseUrl) return `${req.method} ${req.baseUrl}/*`;
  return `${req.method} (unmatched)`;
}

export function metricsMiddleware(req, res, next) {
  const t0 = process.hrtime.bigint();
  res.on('finish', () => {
    const now = Date.now();
    roll(now);
    const ms = Number(process.hrtime.bigint() - t0) / 1e6;
    const w = current;
    w.total += 1;
    since.total += 1;
    const cls = `${Math.floor(res.statusCode / 100)}xx`;
    if (w.byStatus[cls] != null) w.byStatus[cls] += 1;
    const key = routeOf(req);
    let r = w.routes.get(key);
    if (!r && w.routes.size < MAX_ROUTES) {
      r = { n: 0, ms: 0, max: 0, errors: 0, slow: 0 };
      w.routes.set(key, r);
    }
    if (r) {
      r.n += 1;
      r.ms += ms;
      r.max = Math.max(r.max, ms);
      if (res.statusCode >= 500) r.errors += 1;
      if (ms > 1000) r.slow += 1;
    }
    const ray = req.get('cf-ray');
    if (typeof ray === 'string') {
      w.proxied += 1;
      const colo = ray.split('-')[1];
      if (colo && /^[A-Z]{3}$/.test(colo)) w.colos[colo] = (w.colos[colo] ?? 0) + 1;
      const c = req.get('cf-ipcountry');
      if (c && /^[A-Z]{2}$/.test(c)) w.countries[c] = (w.countries[c] ?? 0) + 1;
    }
    if (res.statusCode >= 500) {
      since.errors += 1;
      errors.push({ at: new Date(now), route: key, status: res.statusCode, code: res.locals?.errorCode ?? null });
      if (errors.length > 200) errors.shift();
    }
  });
  next();
}

/** Called by the error handler: the error's class and code, never its message. */
export function noteError(res, err) {
  const name = err?.name && /^[A-Za-z]+$/.test(err.name) ? err.name : 'Error';
  const code = typeof err?.code === 'string' && /^[\w.-]{1,40}$/.test(err.code) ? err.code : null;
  res.locals.errorCode = code ? `${name} ${code}` : name;
}

export function noteLimit(name) {
  roll(Date.now());
  current.limits[name] = (current.limits[name] ?? 0) + 1;
  since.limits += 1;
}

const plain = (w) => w && ({
  start: new Date(w.start),
  total: w.total,
  byStatus: w.byStatus,
  proxied: w.proxied,
  limits: w.limits,
  colos: w.colos,
  countries: w.countries,
  routes: [...w.routes].map(([route, r]) => ({ route, n: r.n, avgMs: Math.round(r.ms / r.n), maxMs: Math.round(r.max), errors: r.errors, slow: r.slow })),
});

/** This hour, the hour before, the last errors and totals since the process started. */
export function metricsSnapshot() {
  roll(Date.now());
  return { startedAt: new Date(startedAt), since, current: plain(current), previous: plain(previous), errors: [...errors].reverse() };
}

/** The finished hour once, for the history (the watcher stores it). */
let handedOver = null;
export function takeFinishedHour() {
  roll(Date.now());
  if (!previous || handedOver === previous.start) return null;
  handedOver = previous.start;
  return plain(previous);
}

export function resetMetrics() {
  current = newWindow(Date.now());
  previous = null;
  errors.length = 0;
  since.total = 0;
  since.errors = 0;
  since.limits = 0;
}
