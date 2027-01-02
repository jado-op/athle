import crypto from 'node:crypto';

import express from 'express';

import { langOf, parentWords } from '../lib/parentWords.js';
import { requireAuth } from '../lib/requireAuth.js';
import { shell } from '../lib/webPage.js';

const TOKEN = /^[A-Za-z0-9_-]{32,64}$/;
const DAY_MS = 86_400_000;
const EMAIL = /^[^\s@<>"']+@[^\s@<>"']+\.[a-z]{2,}$/i;

function escape(value) {
  return String(value ?? '').replace(/[&<>"']/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' })[c]);
}

/**
 * The parent's weekly summary. The athlete makes a private link in the app
 * and sends it to a parent; the page shows the last 7 days — check-ins,
 * sleep, readiness, training, upcoming games and (when the app has sent
 * it) Campus and Mindset progress — and never anything the athlete wrote.
 * The athlete can make a new link (the old one stops working) or switch it
 * off at any time.
 *
 *   GET    /parent-link        { url } or 404
 *   POST   /parent-link        make (or replace) the link → { url }
 *   DELETE /parent-link        switch it off
 *   GET    /parent/:token      the summary page (public, unlisted)
 *
 * The same summary by email, every Sunday. The athlete adds a parent's
 * address; the parent confirms it first (nothing else is sent before), and
 * every email has a one-click stop link. Emails go out from the server's
 * own mail system (src/scripts/parentEmails.js, run by a cron job).
 *   GET    /parent-email       { email, confirmed } or 404
 *   POST   /parent-email       { email } → asks the parent to confirm
 *   DELETE /parent-email
 *   GET    /parent-email/confirm/:token   (public) the page with the button; opening it changes nothing,
 *                              because mail scanners open every link in an email
 *   POST   /parent-email/confirm/:token   (public) the parent confirms
 *   GET    /parent-email/stop/:token      (public) the parent stops the emails
 */
export function parentRouter({ prisma, sessionSecret, publicBaseURL = process.env.PUBLIC_BASE_URL ?? 'https://api.lejacob.dev/athle', now = () => new Date() }) {
  const router = express.Router();
  const auth = requireAuth({ sessionSecret, prisma });
  const urlFor = (token) => `${publicBaseURL.replace(/\/$/, '')}/parent/${token}`;
  const stopURL = (token) => `${publicBaseURL.replace(/\/$/, '')}/parent-email/stop/${token}`;

  router.get('/parent-link', auth, async (req, res) => {
    const link = await prisma.parentLink.findUnique({ where: { athleteId: req.athleteId } });
    if (!link) {
      res.status(404).json({ error: 'no_link' });
      return;
    }
    res.json({ url: urlFor(link.token) });
  });

  router.post('/parent-link', auth, async (req, res) => {
    const token = crypto.randomBytes(24).toString('base64url');
    await prisma.parentLink.deleteMany({ where: { athleteId: req.athleteId } });
    await prisma.parentLink.create({ data: { token, athleteId: req.athleteId } });
    res.status(201).json({ url: urlFor(token) });
  });

  router.delete('/parent-link', auth, async (req, res) => {
    await prisma.parentLink.deleteMany({ where: { athleteId: req.athleteId } });
    res.status(204).end();
  });

  router.get('/parent-email', auth, async (req, res) => {
    const row = await prisma.parentEmail.findUnique({ where: { athleteId: req.athleteId } });
    if (!row) {
      res.status(404).json({ error: 'no_email' });
      return;
    }
    res.json({ email: row.email, confirmed: row.confirmed });
  });

  router.post('/parent-email', auth, async (req, res) => {
    const email = typeof req.body?.email === 'string' ? req.body.email.trim().toLowerCase() : '';
    if (!EMAIL.test(email) || email.length > 200) {
      res.status(400).json({ error: 'invalid_email' });
      return;
    }
    const existing = await prisma.parentEmail.findUnique({ where: { athleteId: req.athleteId } });
    if (existing?.email === email) {
      res.json({ email, confirmed: existing.confirmed });
      return;
    }
    // A new address at most every 10 minutes, so it can't be used to spam.
    if (existing && now() - existing.createdAt < 10 * 60_000) {
      res.status(429).json({ error: 'too_soon' });
      return;
    }
    await prisma.parentEmail.deleteMany({ where: { athleteId: req.athleteId } });
    await prisma.parentEmail.create({
      data: { athleteId: req.athleteId, email, token: crypto.randomBytes(24).toString('base64url'), confirmed: false, confirmMailed: null, lastSentAt: null },
    });
    res.status(201).json({ email, confirmed: false });
  });

  router.delete('/parent-email', auth, async (req, res) => {
    await prisma.parentEmail.deleteMany({ where: { athleteId: req.athleteId } });
    res.status(204).end();
  });

  const wordsFor = (req, res) => {
    res.vary('Accept-Language');
    const lang = langOf(req.get('accept-language'));
    return { lang, w: parentWords(lang) };
  };
  const noLink = (req, res) => {
    const { lang, w } = wordsFor(req, res);
    res.status(404).type('html').send(page(w.notFound, `<section><p>${escape(w.mailGone)}</p></section>`, lang));
  };
  const findEmail = async (token) => (TOKEN.test(token) ? prisma.parentEmail.findUnique({ where: { token } }) : null);

  router.get('/parent-email/confirm/:token', async (req, res) => {
    res.set('Cache-Control', 'no-store');
    const { token } = req.params;
    const row = await findEmail(token);
    if (!row) {
      noLink(req, res);
      return;
    }
    res.type('html').send(row.confirmed ? confirmedPage(req, res, token) : page('Weekly summary', `<section><p>Your athlete wants to send you a short summary every Sunday: workouts, sleep, morning check-ins and upcoming games. Only numbers — never anything they wrote.</p>
<form method="post" action="${escape(token)}" style="margin:16px 0 0"><button class="button" type="submit">Yes, send it to me</button></form></section>`));
  });

  router.post('/parent-email/confirm/:token', async (req, res) => {
    res.set('Cache-Control', 'no-store');
    const { token } = req.params;
    if (!(await findEmail(token))) {
      noLink(req, res);
      return;
    }
    await prisma.parentEmail.update({ where: { token }, data: { confirmed: true } });
    res.type('html').send(confirmedPage(req, res, token));
  });

  const confirmedPage = (req, res, token) => {
    const { lang, w } = wordsFor(req, res);
    return page(w.confirmed, `<section><p>${escape(w.confirmedText)}</p><p><a href="${escape(stopURL(token))}">${escape(w.stop)}</a></p></section>`, lang);
  };

  // Mail apps' one-click unsubscribe (RFC 8058) posts to the same address.
  router.post('/parent-email/stop/:token', async (req, res) => {
    if (TOKEN.test(req.params.token)) await prisma.parentEmail.deleteMany({ where: { token: req.params.token } });
    res.status(204).end();
  });

  router.get('/parent-email/stop/:token', async (req, res) => {
    res.set('Cache-Control', 'no-store');
    const lang = langOf(req.get('accept-language'));
    const w = parentWords(lang);
    res.vary('Accept-Language');
    const token = req.params.token;
    if (TOKEN.test(token)) await prisma.parentEmail.deleteMany({ where: { token } });
    res.type('html').send(page(w.stopped, `<section><p>${escape(w.stoppedText)}</p></section>`, lang));
  });

  router.get('/parent/:token', async (req, res) => {
    res.set('Cache-Control', 'no-store');
    res.set('X-Robots-Tag', 'noindex, nofollow');
    const lang = langOf(req.get('accept-language'));
    const w = parentWords(lang);
    res.vary('Accept-Language');
    const token = req.params.token;
    const link = TOKEN.test(token) ? await prisma.parentLink.findUnique({ where: { token } }) : null;
    if (!link) {
      res.status(404).type('html').send(page(w.notFound, `<section><p>${escape(w.linkGone)}</p></section>`, lang));
      return;
    }
    const summary = await weeklySummary(prisma, link.athleteId, now());
    res.type('html').send(page(w.thisWeek, renderSummary(summary, lang), lang));
  });

  return router;
}

/** The last 7 days, from the rows the app already backs up. */
export async function weeklySummary(prisma, athleteId, today) {
  const end = new Date(Date.UTC(today.getUTCFullYear(), today.getUTCMonth(), today.getUTCDate()) + DAY_MS);
  const start = new Date(end.getTime() - 7 * DAY_MS);
  const [checkIns, sessions, states] = await Promise.all([
    prisma.checkIn.findMany({ where: { athleteId, date: { gte: start, lt: end } } }),
    prisma.session.findMany({ where: { athleteId, startedAt: { gte: start, lt: end } } }),
    prisma.syncedState.findMany({ where: { athleteId, key: { in: ['competitions', 'summary'] } } }),
  ]);
  const state = Object.fromEntries(states.map((s) => [s.key, s.value]));
  const sleep = checkIns.map((c) => c.sleepHours).filter((h) => typeof h === 'number');
  const games = (Array.isArray(state.competitions) ? state.competitions : [])
    // The list is the athlete's own synced data: anything that isn't a game object is skipped, never a crash.
    .filter((g) => g && typeof g === 'object' && (g.date == null || Number.isFinite(g.date)))
    .map((g) => ({ date: new Date((g.date ?? 0) * 1000), kind: g.kind, isHome: g.isHome }))  // never the athlete's own notes
    .filter((g) => g.date >= today)
    .sort((a, b) => a.date - b.date)
    .slice(0, 3);
  return {
    from: start,
    to: new Date(end.getTime() - DAY_MS),
    checkIns: checkIns.length,
    averageSleepHours: sleep.length ? sleep.reduce((a, b) => a + b, 0) / sleep.length : null,
    readiness: {
      green: checkIns.filter((c) => c.readinessBand === 'GREEN').length,
      amber: checkIns.filter((c) => c.readinessBand === 'AMBER').length,
      red: checkIns.filter((c) => c.readinessBand === 'RED').length,
    },
    lowEnergyDays: checkIns.filter((c) => c.energy <= 2).length,
    sessions: sessions.length,
    minutes: sessions.reduce((sum, s) => sum + (s.minutes ?? 0), 0),
    games,
    app: state.summary && typeof state.summary === 'object' ? state.summary : null,
  };
}

export function renderSummary(s, lang = 'en') {
  const w = parentWords(lang);
  const fmt = (d) => d.toLocaleDateString(w.locale, { weekday: 'short', month: 'short', day: 'numeric', timeZone: 'UTC' });
  const stat = (value, label) => `<div class="stat"><b>${escape(value)}</b><span>${escape(label)}</span></div>`;
  // Rounded to minutes first: 7.995 hours are 8 h 0 m, never 7 h 60 m.
  const sleepMinutes = s.averageSleepHours == null ? null : Math.round(s.averageSleepHours * 60);
  const hours = sleepMinutes == null ? '—' : `${Math.floor(sleepMinutes / 60)} h ${sleepMinutes % 60} m`;
  const parts = [];
  parts.push(`<p class="updated">${escape(fmt(s.from))} – ${escape(fmt(s.to))}</p>`);
  parts.push(`<section><h2>${escape(w.training)}</h2><div class="stats">${stat(s.sessions, w.workouts)}${stat(s.minutes, w.minutes)}${stat(`${s.checkIns}/7`, w.checkIns)}</div></section>`);
  parts.push(`<section><h2>${escape(w.sleepTitle)}</h2><div class="stats">${stat(hours, w.averageSleep)}${stat(s.readiness.green, w.readyDays)}${stat(s.readiness.amber + s.readiness.red, w.tiredDays)}</div>
    <p>${escape(w.sleepNote)}</p></section>`);
  if (s.lowEnergyDays >= 4) {
    parts.push(`<section class="warn"><h2>${escape(w.lowTitle(s.lowEnergyDays))}</h2>
      <p>${escape(w.lowNote)}</p></section>`);
  }
  if (s.games.length) {
    const rows = s.games.map((g) => {
      const kind = String(g.kind ?? 'GAME');
      const word = Object.hasOwn(w.kinds, kind) ? w.kinds[kind] : kind.toLowerCase();
      return `<li>${escape(fmt(g.date))} · ${escape(word)} · ${escape(g.isHome ? w.home : w.away)}</li>`;
    }).join('');
    parts.push(`<section><h2>${escape(w.comingUp)}</h2><ul>${rows}</ul></section>`);
  }
  if (s.app) {
    const a = s.app;
    const items = [];
    if (Number.isFinite(a.campusLessons)) items.push(stat(a.campusLessons, w.lessons));
    if (Number.isFinite(a.reflections)) items.push(stat(a.reflections, w.reflections));
    if (Number.isFinite(a.focusDone) && Number.isFinite(a.focusTotal)) items.push(stat(`${a.focusDone}/${a.focusTotal}`, w.goals));
    if (items.length) parts.push(`<section><h2>${escape(w.learning)}</h2><div class="stats">${items.join('')}</div></section>`);
    if (typeof a.testHeadline === 'string' && a.testHeadline) parts.push(`<section><h2>${escape(w.tests)}</h2><p>${escape(a.testHeadline)}</p></section>`);
  }
  parts.push(`<p class="foot">${escape(w.foot)}</p>`);
  return parts.join('\n');
}

export function page(title, body, lang = 'en') {
  return shell({ title: escape(title), body, lang, head: '<meta name="robots" content="noindex, nofollow">' });
}
