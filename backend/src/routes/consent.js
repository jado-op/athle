import crypto from 'node:crypto';

import express from 'express';

import { deleteAccount } from '../lib/accountDeletion.js';
import { consentLang, consentWords } from '../lib/consentWords.js';
import { langOf } from '../lib/parentWords.js';
import { forgetAccount } from '../lib/requireAuth.js';

import { page } from './parent.js';

const TOKEN = /^[A-Za-z0-9_-]{32,64}$/;
const UUID = /^[0-9a-f]{8}-[0-9a-f]{4}-[1-8][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i;
const EMAIL = /^[^\s@<>"']+@[^\s@<>"']+\.[a-z]{2,}$/i;
const DAY_MS = 86_400_000;
export const CONSENT_DAYS = 14;

function escape(value) {
  return String(value ?? '').replace(/[&<>"']/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' })[c]);
}

export const hashSecret = (secret) => crypto.createHash('sha256').update(String(secret)).digest('hex');

/** EU27 + Iceland, Liechtenstein, Norway (EEA) + Switzerland — the same list as the app's ParentConsent.regions. */
export const CONSENT_REGIONS = new Set([
  'AT', 'BE', 'BG', 'HR', 'CY', 'CZ', 'DK', 'EE', 'FI', 'FR', 'DE', 'GR', 'HU', 'IE', 'IT', 'LV', 'LT',
  'LU', 'MT', 'NL', 'PL', 'PT', 'RO', 'SK', 'SI', 'ES', 'SE',
  'IS', 'LI', 'NO', 'CH',
]);
export const AGE_OF_CONSENT = 16;

/** pending | approved | declined | expired — what the app and the page see. */
export function consentStatus(row, now = new Date()) {
  if (row.status === 'pending' && row.expiresAt <= now) return 'expired';
  return row.status;
}

/** A first name only, short, no markup: it goes into an email. */
function cleanName(value) {
  if (typeof value !== 'string') return null;
  const name = value.trim().split(/\s+/)[0] ?? '';
  return /^[\p{L}\p{M}][\p{L}\p{M}'’-]{0,39}$/u.test(name) ? name : null;
}

/**
 * Parental consent for athletes under 16 in the EU/EEA (GDPR Art. 8). Until
 * a parent agrees, the app works on the phone only and sends nothing
 * personal here; asking needs no account.
 *
 *   POST /consent/requests          { parentEmail, athleteFirstName?, language? } → { id, pollSecret }
 *                                   (language = the app's language, optional: the email and page follow it)
 *   GET  /consent/requests/:id?secret=…   → { status }  (the app polls on foreground)
 *   GET  /consent/:token            the parent's page: what is stored, Approve / Decline
 *   POST /consent/:token/approve    (form) idempotent
 *   POST /consent/:token/decline    (form) idempotent; also withdraws an earlier yes — and a
 *                                   withdrawn yes deletes the account it was linked to, with
 *                                   everything on the server (GDPR Art. 7(3), 17(1)(b))
 *
 * The email goes out with the parent emails (src/lib/parentMail.js, host cron).
 * At sign-in the app sends { consent: { id, secret } } and the request is
 * linked to the account (src/routes/auth.js, linkConsent).
 */
export function consentRouter({ prisma, appleRevoker = null, now = () => new Date() }) {
  const router = express.Router();
  const form = express.urlencoded({ extended: false, limit: '2kb' });

  router.post('/consent/requests', async (req, res) => {
    const parentEmail = typeof req.body?.parentEmail === 'string' ? req.body.parentEmail.trim().toLowerCase() : '';
    if (!EMAIL.test(parentEmail) || parentEmail.length > 200) {
      res.status(400).json({ error: 'invalid_email' });
      return;
    }
    const pollSecret = crypto.randomBytes(24).toString('base64url');
    const at = now();
    const row = await prisma.consentRequest.create({
      data: {
        parentEmail,
        athleteFirstName: cleanName(req.body?.athleteFirstName),
        language: consentLang(req.body?.language),
        token: crypto.randomBytes(24).toString('base64url'),
        pollSecretHash: hashSecret(pollSecret),
        status: 'pending',
        expiresAt: new Date(at.getTime() + CONSENT_DAYS * DAY_MS),
      },
    });
    res.status(201).json({ id: row.id, pollSecret, expiresAt: row.expiresAt });
  });

  router.get('/consent/requests/:id', async (req, res) => {
    res.set('Cache-Control', 'no-store');
    const { id } = req.params;
    const secret = typeof req.query.secret === 'string' ? req.query.secret : '';
    const row = UUID.test(id) && secret ? await prisma.consentRequest.findUnique({ where: { id } }) : null;
    if (!row || !timingSafeEqualHex(row.pollSecretHash, hashSecret(secret))) {
      res.status(404).json({ error: 'not_found' });
      return;
    }
    res.json({ status: consentStatus(row, now()), decidedAt: row.decidedAt ?? null });
  });

  const notFound = (req, res) => {
    const lang = langOf(req.get('accept-language'));
    const w = consentWords(lang);
    res.status(404).type('html').send(page(w.notFoundTitle, `<section><p>${escape(w.notFound)}</p></section>`, lang));
  };

  async function find(token) {
    return TOKEN.test(token) ? prisma.consentRequest.findUnique({ where: { token } }) : null;
  }

  router.get('/consent/:token', async (req, res) => {
    res.set('Cache-Control', 'no-store');
    res.set('X-Robots-Tag', 'noindex, nofollow');
    res.set('Referrer-Policy', 'no-referrer');
    const row = await find(req.params.token);
    if (!row) {
      notFound(req, res);
      return;
    }
    res.type('html').send(renderConsentPage(row, consentStatus(row, now()), pageLang(row, req)));
  });

  for (const decision of ['approve', 'decline']) {
    router.post(`/consent/:token/${decision}`, form, async (req, res) => {
      res.set('Cache-Control', 'no-store');
      const row = await find(req.params.token);
      if (!row) {
        notFound(req, res);
        return;
      }
      const status = consentStatus(row, now());
      const target = decision === 'approve' ? 'approved' : 'declined';
      // A yes only while the request is open; a no any time (it withdraws a yes).
      const allowed = decision === 'decline' ? status !== 'declined' : status === 'pending';
      let current = row;
      if (allowed) {
        current = await prisma.consentRequest.update({
          where: { token: row.token },
          data: { status: target, decidedAt: now() },
        });
        // A withdrawn yes: the account it allowed goes, with everything stored for it
        // (the request row cascades with the account). The phone keeps working on its own.
        if (target === 'declined' && row.status === 'approved' && row.athleteId) {
          await deleteAccount(prisma, row.athleteId, { appleRevoker });
          forgetAccount(row.athleteId);
          current = { ...current, athleteId: null };
        }
      }
      res.type('html').send(renderConsentPage(current, consentStatus(current, now()), pageLang(row, req)));
    });
  }

  return router;
}

/** The athlete's app language when the app sent it, else what the parent's browser asks for, else English. */
function pageLang(row, req) {
  return consentLang(row.language) ?? langOf(req.get('accept-language'));
}

function timingSafeEqualHex(a, b) {
  const left = Buffer.from(String(a), 'utf8');
  const right = Buffer.from(String(b), 'utf8');
  return left.length === right.length && crypto.timingSafeEqual(left, right);
}

/** What ATHLE keeps on the server, and what stays on the phone. Shared by the email and the page. */
export const CONSENT_FACTS = {
  server: consentWords('en').server,
  phone: consentWords('en').phone,
};

export function consentEmail(row, link) {
  const lang = consentLang(row.language) ?? 'en';
  const w = consentWords(lang);
  const who = row.athleteFirstName ? row.athleteFirstName : w.child;
  return {
    subject: w.subject(who),
    text: [
      w.hi,
      '',
      w.intro(who),
      w.why,
      '',
      w.stores,
      ...w.server.map((line) => `- ${line}`),
      '',
      w.phone,
      '',
      `${w.decide} ${link}`,
      '',
      w.valid(CONSENT_DAYS),
      w.withdrawMail,
    ].join('\n'),
  };
}

function renderConsentPage(row, status, lang = 'en') {
  const w = consentWords(lang);
  const who = row.athleteFirstName ? escape(row.athleteFirstName) : escape(w.child);
  const whose = row.athleteFirstName ? escape(row.athleteFirstName) : escape(w.childPoss);
  const facts = `<section><h2>${escape(w.storedTitle)}</h2><ul>${w.server.map((l) => `<li>${escape(l)}</li>`).join('')}</ul>
<p>${escape(w.phone)}</p>
<p>${escape(w.deleteLine)} <a href="../privacy">${escape(w.privacy)}</a></p></section>`;
  const button = (action, label, dark) => `<form method="post" action="${escape(row.token)}/${action}" style="margin:12px 0 0">
<button type="submit" style="width:100%;font:inherit;font-weight:700;padding:14px;border-radius:999px;border:${dark ? '0' : '1px solid #999'};background:${dark ? '#111' : 'transparent'};color:${dark ? '#fff' : 'inherit'}">${escape(label)}</button></form>`;
  let decide;
  if (status === 'pending') {
    decide = `<section><p>${w.pending(who)}</p>
${button('approve', w.yes, true)}${button('decline', w.no, false)}</section>`;
  } else if (status === 'approved') {
    decide = `<section><p>${w.approved(who, whose)}</p>
${button('decline', w.withdraw, false)}</section>`;
  } else if (status === 'declined') {
    decide = `<section><p>${w.declined(whose)}</p></section>`;
  } else {
    decide = `<section><p>${escape(w.expired)}</p></section>`;
  }
  return page(w.pageTitle, `${decide}${facts}`, lang);
}
