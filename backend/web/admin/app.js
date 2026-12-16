// ATHLE admin. One page, relative API paths (works under /athle, /athleteos and /fitness),
// a bearer token in localStorage, live: every view refreshes itself while the tab is open.

const API = 'api';
const TOKEN_KEY = 'athle-admin-token';
const LIVE_MS = 15_000;
const WORDMARK = '<svg class="wordmark" aria-hidden="true" focusable="false" xmlns="http://www.w3.org/2000/svg" viewBox="0 0 649.76 100"><path fill="currentColor" d="M0.00 100.00 L62.00 0.00 L124.00 100.00 L113.41 100.00 L62.00 17.08 L10.59 100.00 Z M24.71 100.00 L62.00 39.85 L99.29 100.00 L88.70 100.00 L62.00 56.93 L35.30 100.00 Z M186.11979166666669 100.0V10.416666666666657H136.11979166666666V0.0H248.61979166666669V10.416666666666657H198.61979166666669V100.0Z M278.1666666666667 100.0V0.0H290.6666666666667V43.74999999999999H382.33333333333337V0.0H394.83333333333337V100.0H382.33333333333337V54.166666666666664H290.6666666666667V100.0Z M430.76041666666663 100.0V0.0H443.26041666666663V89.58333333333333H522.4270833333333V100.0Z M549.7604166666666 100.0V0.0H647.9375V10.416666666666657H562.2604166666666V43.74999999999999H644.3567708333333V54.166666666666664H562.2604166666666V89.58333333333333H649.7604166666666V100.0Z"/></svg>';

const app = document.getElementById('app');
let me = null;
let counts = { reports: 0, support: 0 };
let timer = null;
let inboxFilter = 'open';
let inboxQuery = '';
let sharedQuery = '';
const replyDrafts = new Map();
const noteDrafts = new Map();
const openReplies = new Set();
const INBOX_ERR = {
  no_key: 'Drafts need ANTHROPIC_API_KEY on the server', busy: 'Claude is busy. Try again in a minute.', refused: 'Claude would not draft this one',
  ai_failed: 'No draft this time', no_email: 'This message has no email address', invalid: 'Check what you wrote',
};

// ---------- small helpers (text always via textContent) ----------
function h(tag, attrs = {}, ...kids) {
  const el = document.createElement(tag);
  for (const [k, v] of Object.entries(attrs)) {
    if (v == null || v === false) continue;
    if (k === 'class') el.className = v;
    else if (k.startsWith('on')) el.addEventListener(k.slice(2), v);
    else if (k === 'html') el.innerHTML = v; // only ever our own constants
    else if (k === 'style') Object.assign(el.style, v); // CSSOM: allowed by the CSP, unlike a style attribute
    else el.setAttribute(k, v === true ? '' : v);
  }
  for (const kid of kids.flat()) if (kid != null && kid !== false) el.append(kid instanceof Node ? kid : String(kid));
  return el;
}
const fmt = (n) => (n == null ? '–' : Number(n).toLocaleString('en-US'));
const when = (iso) => {
  if (!iso) return '–';
  const d = new Date(iso);
  const mins = Math.round((Date.now() - d) / 60000);
  if (mins < 1) return 'just now';
  if (mins < 60) return `${mins} min ago`;
  if (mins < 24 * 60) return `${Math.round(mins / 60)} h ago`;
  return d.toLocaleDateString('en-GB', { day: 'numeric', month: 'short', year: d.getFullYear() === new Date().getFullYear() ? undefined : 'numeric' });
};
const bytes = (b) => (b > 1e9 ? `${(b / 1e9).toFixed(1)} GB` : b > 1e6 ? `${(b / 1e6).toFixed(1)} MB` : `${Math.round(b / 1e3)} KB`);
const duration = (s) => (s > 86400 ? `${Math.floor(s / 86400)} d ${Math.floor((s % 86400) / 3600)} h` : s > 3600 ? `${Math.floor(s / 3600)} h ${Math.floor((s % 3600) / 60)} min` : `${Math.floor(s / 60)} min`);

// ---------- toasts: a live stack (top right; top on a phone) ----------
// toast('Saved') for a quick confirmation; toast({ title, detail, href, tone, ms }) for a live event.
const MAX_TOASTS = 4;
const reduceMotion = matchMedia('(prefers-reduced-motion: reduce)');
function toastHost() {
  let host = document.querySelector('.toasts');
  if (!host) {
    host = h('section', { class: 'toasts', 'aria-live': 'polite', 'aria-label': 'Notifications' });
    document.body.append(host);
  }
  return host;
}
function dismiss(el) {
  if (!el.isConnected || el.dataset.leaving) return;
  el.dataset.leaving = '1';
  clearTimeout(el._timer);
  el.classList.remove('in');
  el.classList.add('out');
  setTimeout(() => el.remove(), reduceMotion.matches ? 0 : 200);
}
function arm(el) {
  clearTimeout(el._timer);
  el._started = Date.now();
  el._timer = setTimeout(() => dismiss(el), el._left);
}
function toast(input) {
  const t = typeof input === 'string' ? { title: input, ms: 2600 } : input;
  const host = toastHost();
  const body = h('div', { class: 'toast-body' }, h('b', {}, t.title), t.detail ? h('span', {}, t.detail) : null);
  const el = h('div', { class: `toast${t.tone ? ` ${t.tone}` : ''}${t.href ? ' link' : ''}`, role: 'status' },
    t.tone === 'open' ? h('i', { class: 'toast-dot', 'aria-hidden': 'true' }) : null,
    t.href ? h('a', { href: t.href, class: 'toast-main', onclick: () => dismiss(el) }, body) : h('div', { class: 'toast-main' }, body),
    h('button', { class: 'toast-close', type: 'button', 'aria-label': 'Dismiss', onclick: () => dismiss(el) }, '×'));
  el._left = t.ms ?? 6000;
  // Hovering holds it; leaving starts the rest of its time again.
  el.addEventListener('mouseenter', () => { clearTimeout(el._timer); el._left = Math.max(1200, el._left - (Date.now() - el._started)); });
  el.addEventListener('mouseleave', () => arm(el));
  host.prepend(el);
  requestAnimationFrame(() => requestAnimationFrame(() => el.classList.add('in')));
  [...host.querySelectorAll('.toast:not([data-leaving])')].slice(MAX_TOASTS).forEach(dismiss);
  if (document.visibilityState === 'visible') arm(el); else el._paused = true;
}
// A toast that arrived while the tab was hidden starts its time when you come back.
document.addEventListener('visibilitychange', () => {
  if (document.visibilityState !== 'visible') return;
  document.querySelectorAll('.toast').forEach((el) => { if (el._paused) { el._paused = false; arm(el); } });
});

async function call(path, { method = 'GET', body } = {}) {
  const token = localStorage.getItem(TOKEN_KEY);
  const res = await fetch(`${API}/${path}`, {
    method,
    headers: { 'content-type': 'application/json', ...(token ? { authorization: `Bearer ${token}` } : {}) },
    body: body ? JSON.stringify(body) : undefined,
  });
  const data = await res.json().catch(() => ({}));
  if (res.status === 401 && !path.startsWith('login')) { signOutLocal(); throw new Error('signed_out'); }
  if (res.status === 403 && data.error === 'must_change') { renderPassword(true); throw new Error('must_change'); }
  if (res.status === 403 && data.error === 'must_two_factor') { if (!hold) renderTwoFactorSetup(true); throw new Error('must_two_factor'); }
  if (!res.ok) throw Object.assign(new Error(data.error || 'failed'), { status: res.status, data });
  return data;
}

function signOutLocal() {
  localStorage.removeItem(TOKEN_KEY);
  me = null;
  clearInterval(timer);
  clearInterval(pulseTimer);
  pulseTimer = null;
  renderLogin();
}

// This browser's own random id, so a sign-in from a new device can be noticed.
function deviceId() {
  let id = localStorage.getItem('athle-admin-device');
  if (!id) {
    id = Array.from(crypto.getRandomValues(new Uint8Array(18)), (b) => b.toString(16).padStart(2, '0')).join('');
    localStorage.setItem('athle-admin-device', id);
  }
  return id;
}

// ---------- WebAuthn helpers (base64url ⇄ bytes) ----------
const fromB64u = (s) => Uint8Array.from(atob(s.replace(/-/g, '+').replace(/_/g, '/').padEnd(Math.ceil(s.length / 4) * 4, '=')), (c) => c.charCodeAt(0));
const toB64u = (buf) => btoa(String.fromCharCode(...new Uint8Array(buf))).replace(/\+/g, '-').replace(/\//g, '_').replace(/=+$/, '');
const passkeysWork = () => Boolean(window.PublicKeyCredential && navigator.credentials);

async function signedIn(r) {
  localStorage.setItem(TOKEN_KEY, r.token);
  me = r.user;
  sessionStorage.removeItem(SIGNED_OUT_KEY);
  const m = await call('me');
  if (m.needsPassword) renderPassword(true);
  else if (m.needsTwoFactor) renderTwoFactorSetup(true);
  else start();
}

// Cloudflare Access (SAML): when the panel sits behind the team's Cloudflare sign-in, the server reads
// who that is from Cloudflare's signed token. Tried once on opening, never right after signing out.
const SIGNED_OUT_KEY = 'athle-admin-signed-out';
let cloudflareOffered = false;
let cloudflareRequired = false;
// Cloudflare only names the person; the code (or a passkey) is still asked every time.
async function cloudflareSignIn({ quiet = false } = {}) {
  try {
    const r = await call('login/cloudflare', { method: 'POST', body: { deviceId: deviceId() } });
    renderCode(r.ticket, r.name);
    return true;
  } catch (x) {
    if (!quiet) renderLogin(CLOUDFLARE_ERRORS[x.message] ?? LOGIN_ERRORS[x.message] ?? 'Cloudflare could not sign you in.');
    return false;
  }
}

// ---------- sign in ----------
function mark() {
  return h('div', { class: 'mark' }, h('img', { src: '../dashboard/icon.png', alt: '' }),
    h('div', {}, h('span', { html: WORDMARK }), h('small', {}, 'Admin')));
}

const LOGIN_ERRORS = {
  too_many: 'Too many tries. Wait 15 minutes.',
  blocked: 'Sign-in from this address is blocked for now.',
  country: 'Sign-in is not allowed from this country.',
  wrong_code: 'That code is wrong. Try the newest one.',
  expired: 'That took too long. Start again.',
};
const CLOUDFLARE_ERRORS = {
  no_access_token: 'Open the panel at athle.lejacob.dev/admin to sign in with Cloudflare.',
  no_account: 'Cloudflare knows you, but no admin account has your email. Ask an owner.',
  two_factor_needed: 'Your account has no authenticator code yet. Ask an owner to help you set one up.',
  cloudflare_required: 'Sign in through Cloudflare at athle.lejacob.dev/admin.',
  cloudflare_unavailable: 'Cloudflare is not answering. Use your password for now.',
};

function renderLogin(message = '') {
  if (cloudflareRequired) { renderCloudflareLogin(message); return; }
  const err = h('p', { class: 'err', role: 'alert' }, message);
  const user = h('input', { id: 'u', autocomplete: 'username webauthn', required: true, autocapitalize: 'none', spellcheck: 'false' });
  const pw = h('input', { id: 'p', type: 'password', autocomplete: 'current-password', required: true });
  const btn = h('button', { class: 'btn primary', type: 'submit' }, 'Sign in');
  const form = h('form', { class: 'login-card glass', onsubmit: async (e) => {
    e.preventDefault();
    btn.disabled = true; err.textContent = '';
    try {
      const r = await call('login', { method: 'POST', body: { username: user.value, password: pw.value, deviceId: deviceId() } });
      if (r.step === 'code') renderCode(r.ticket); else await signedIn(r);
    } catch (x) {
      err.textContent = LOGIN_ERRORS[x.message] ?? 'That name or password is wrong.';
      btn.disabled = false;
    }
  } }, mark(), h('h1', {}, 'Sign in'), h('label', { for: 'u' }, 'Name'), user, h('label', { for: 'p' }, 'Password'), pw, btn,
  passkeysWork() ? h('button', { class: 'btn', type: 'button', onclick: () => passkeySignIn(err) }, 'Sign in with a passkey') : null,
  cloudflareOffered ? h('button', { class: 'btn', type: 'button', onclick: () => cloudflareSignIn() }, 'Sign in with Cloudflare') : null, err);
  app.replaceChildren(h('main', { class: 'login' }, form));
  user.focus();
}

async function passkeySignIn(err) {
  err.textContent = '';
  try {
    const o = await call('login/passkey/options', { method: 'POST' });
    const cred = await navigator.credentials.get({ publicKey: { ...o.publicKey, challenge: fromB64u(o.publicKey.challenge) } });
    const r = await call('login/passkey', {
      method: 'POST',
      body: {
        id: o.id, deviceId: deviceId(),
        credential: {
          id: cred.id,
          response: {
            clientDataJSON: toB64u(cred.response.clientDataJSON),
            authenticatorData: toB64u(cred.response.authenticatorData),
            signature: toB64u(cred.response.signature),
          },
        },
      },
    });
    await signedIn({ ...r, method: 'passkey' });
  } catch (x) {
    if (x.name === 'NotAllowedError' || x.name === 'AbortError') return; // cancelled in the system sheet
    err.textContent = LOGIN_ERRORS[x.message] ?? 'That passkey did not work here.';
  }
}

// Cloudflare is the only way in: one button to Cloudflare's identity, then the code; or a passkey.
function renderCloudflareLogin(message = '') {
  const err = h('p', { class: 'err', role: 'alert' }, message);
  const card = h('div', { class: 'login-card glass' }, mark(), h('h1', {}, 'Sign in'),
    h('p', { class: 'muted' }, 'Through Cloudflare, then the code from your authenticator app.'),
    h('button', { class: 'btn primary', type: 'button', onclick: () => cloudflareSignIn() }, 'Continue with Cloudflare'),
    passkeysWork() ? h('button', { class: 'btn', type: 'button', onclick: () => passkeySignIn(err) }, 'Use a passkey instead of the code') : null, err);
  app.replaceChildren(h('main', { class: 'login' }, card));
}

function renderCode(ticket, name = '') {
  const err = h('p', { class: 'err', role: 'alert' });
  const code = h('input', { id: 'code', inputmode: 'numeric', autocomplete: 'one-time-code', required: true, maxlength: '11', spellcheck: 'false' });
  const form = h('form', { class: 'login-card glass', onsubmit: async (e) => {
    e.preventDefault();
    err.textContent = '';
    try {
      await signedIn(await call('login/code', { method: 'POST', body: { ticket, code: code.value } }));
    } catch (x) {
      if (x.message === 'expired') { renderLogin(LOGIN_ERRORS.expired); return; }
      err.textContent = LOGIN_ERRORS[x.message] ?? 'That code is wrong.';
      code.select();
    }
  } }, mark(), h('h1', {}, name ? `Hi ${name.split(' ')[0]}, your code` : 'Your code'),
  h('p', { class: 'muted' }, 'The 6-digit code from your authenticator app. Lost it? Type one of your recovery codes.'),
  h('label', { for: 'code' }, 'Code'), code, h('button', { class: 'btn primary', type: 'submit' }, 'Continue'),
  h('button', { class: 'linkish', type: 'button', onclick: () => renderLogin() }, 'Back'), err);
  app.replaceChildren(h('main', { class: 'login' }, form));
  code.focus();
}

// Two-factor setup: a QR code (or the secret by hand), then one code to switch it on, then the recovery codes once.
async function renderTwoFactorSetup(forced) {
  clearInterval(timer);
  clearInterval(pulseTimer);
  pulseTimer = null;
  hold = true;
  const err = h('p', { class: 'err', role: 'alert' });
  let setup;
  try { setup = await call('me/totp/setup', { method: 'POST' }); } catch (x) { hold = false; if (x.message === 'already_on') start(); return; }
  const code = h('input', { id: 'tc', inputmode: 'numeric', autocomplete: 'one-time-code', required: true, maxlength: '6' });
  const qr = h('div', { class: 'qr', html: setup.qr });
  const form = h('form', { class: 'login-card glass wide', onsubmit: async (e) => {
    e.preventDefault();
    try {
      const r = await call('me/totp/enable', { method: 'POST', body: { code: code.value } });
      renderRecovery(r.recoveryCodes);
    } catch (x) { err.textContent = x.message === 'wrong_code' ? 'That code is wrong. Check the time on your phone.' : 'That did not work.'; }
  } }, mark(), h('h1', {}, 'Two-factor sign-in'),
  h('p', { class: 'muted' }, forced ? 'This admin asks everyone for a second step. Scan the code with an authenticator app (Apple Passwords, 1Password, Google Authenticator), then type the 6 digits it shows.'
    : 'Scan the code with an authenticator app (Apple Passwords, 1Password, Google Authenticator), then type the 6 digits it shows.'),
  qr, h('p', { class: 'small muted' }, 'Can\'t scan? Enter this key by hand: ', h('code', { class: 'mono' }, setup.secret.replace(/(.{4})/g, '$1 ').trim())),
  h('label', { for: 'tc' }, 'Code'), code, h('button', { class: 'btn primary', type: 'submit' }, 'Turn on'),
  forced ? h('button', { class: 'linkish', type: 'button', onclick: logout }, 'Sign out') : h('button', { class: 'linkish', type: 'button', onclick: () => { hold = false; start(); } }, 'Cancel'), err);
  app.replaceChildren(h('main', { class: 'login' }, form));
  code.focus();
}

function renderRecovery(codes) {
  hold = true;
  const list = h('ol', { class: 'codes' }, codes.map((c) => h('li', { class: 'mono' }, c)));
  app.replaceChildren(h('main', { class: 'login' }, h('div', { class: 'login-card glass wide' }, mark(), h('h1', {}, 'Recovery codes'),
    h('p', { class: 'muted' }, 'Each works once if your phone is gone. Keep them in your password manager. They are shown only now.'),
    list,
    h('div', { class: 'row-actions' },
      h('button', { class: 'btn', type: 'button', onclick: () => navigator.clipboard?.writeText(codes.join('\n')).then(() => toast('Copied')) }, 'Copy'),
      h('button', { class: 'btn primary', type: 'button', onclick: () => { hold = false; toast('Two-factor is on'); start(); } }, 'I saved them')))));
}

function renderPassword(forced) {
  clearInterval(timer);
  clearInterval(pulseTimer);
  pulseTimer = null;
  const err = h('p', { class: 'err', role: 'alert' });
  const cur = h('input', { type: 'password', autocomplete: 'current-password', required: true, id: 'c' });
  const next = h('input', { type: 'password', autocomplete: 'new-password', minlength: '12', required: true, id: 'n' });
  const form = h('form', { class: 'login-card glass', onsubmit: async (e) => {
    e.preventDefault();
    try {
      const r = await call('password', { method: 'POST', body: { current: cur.value, next: next.value } });
      me = r.user;
      toast('Password saved');
      start();
    } catch (x) {
      if (x.message === 'signed_out') return;
      err.textContent = x.message === 'wrong_password' ? 'The current password is wrong.' : 'Pick at least 12 characters, different from the old one.';
    }
  } }, mark(), h('h1', {}, forced ? 'Choose your password' : 'Change password'),
  h('p', { class: 'muted' }, forced ? 'You signed in with a one-time password. Pick your own: at least 12 characters.' : 'At least 12 characters. Your other browsers sign out.'),
  h('label', { for: 'c' }, forced ? 'One-time password' : 'Current password'), cur, h('label', { for: 'n' }, 'New password'), next,
  h('button', { class: 'btn primary', type: 'submit' }, 'Save and continue'),
  forced ? null : h('button', { class: 'linkish', type: 'button', onclick: () => start() }, 'Cancel'), err);
  app.replaceChildren(h('main', { class: 'login' }, form));
  cur.focus();
}

// ---------- shell ----------
const VIEWS = [
  { id: 'overview', title: 'Overview', group: 'ATHLE' },
  { id: 'athletes', title: 'Athletes', group: 'ATHLE' },
  { id: 'inbox', title: 'Inbox', group: 'ATHLE', badge: () => counts.reports + counts.support },
  { id: 'money', title: 'Money', group: 'ATHLE', roles: ['owner', 'admin'] },
  { id: 'shared', title: 'Shared workouts', group: 'ATHLE' },
  { id: 'words', title: 'Word filter', group: 'ATHLE' },
  { id: 'content', title: 'Content', group: 'App' },
  { id: 'builds', title: 'Builds', group: 'App', roles: ['owner', 'admin'] },
  { id: 'server', title: 'Server', group: 'App' },
  { id: 'alerts', title: 'Alerts', group: 'Team' },
  { id: 'security', title: 'Security', group: 'Team' },
  { id: 'people', title: 'People', group: 'Team', roles: ['owner'] },
  { id: 'activity', title: 'Activity', group: 'Team', roles: ['owner'] },
];
const visibleViews = () => VIEWS.filter((v) => !v.roles || v.roles.includes(me.role));
const current = () => {
  const id = location.hash.slice(1);
  return visibleViews().find((v) => v.id === id) ?? visibleViews()[0];
};

function shell(view, body) {
  const nav = h('nav', { class: 'nav', 'aria-label': 'Admin' });
  let group = '';
  for (const v of visibleViews()) {
    if (v.group !== group) { group = v.group; nav.append(h('p', { class: 'nav-label' }, group)); }
    const n = v.badge?.() ?? 0;
    nav.append(h('a', { href: `#${v.id}`, class: v.id === view.id ? 'on' : null, 'aria-current': v.id === view.id ? 'page' : null }, v.title, n ? h('span', { class: 'badge' }, n) : null));
  }
  const side = h('aside', { class: 'side' },
    h('a', { class: 'brand', href: '#overview' }, h('img', { src: '../dashboard/icon.png', alt: '' }), h('div', {}, h('span', { html: WORDMARK }), h('small', {}, 'Admin'))),
    nav, h('div', { class: 'grow' }),
    onlineList(),
    h('div', { class: 'who' }, h('div', {}, h('b', {}, me.name), `${me.role[0].toUpperCase()}${me.role.slice(1)} · live`),
      h('div', { class: 'row-actions' },
        h('button', { class: 'linkish', type: 'button', onclick: () => renderPassword(false) }, 'Password'),
        h('button', { class: 'linkish', type: 'button', onclick: logout }, 'Sign out'))));
  // Phone: the three places used most, and everything else in a sheet (like the app's tab bar).
  const PHONE_TABS = ['overview', 'inbox', 'server'];
  const main = visibleViews().filter((v) => PHONE_TABS.includes(v.id));
  const rest = visibleViews().filter((v) => !PHONE_TABS.includes(v.id));
  const inRest = rest.some((v) => v.id === view.id);
  const restOpen = rest.reduce((sum, v) => sum + (v.badge?.() ?? 0), 0);
  const tabs = h('nav', { class: 'tabs', 'aria-label': 'Admin' },
    main.map((v) => {
      const n = v.badge?.() ?? 0;
      return h('a', { href: `#${v.id}`, class: v.id === view.id ? 'on' : null, 'aria-current': v.id === view.id ? 'page' : null },
        h('span', {}, v.title), n ? h('span', { class: 'dotmark', 'aria-label': `${n} open` }) : null);
    }),
    h('button', { type: 'button', class: inRest ? 'on' : null, 'aria-haspopup': 'dialog', onclick: () => openMore(view) },
      h('span', {}, inRest ? view.title : 'More'), restOpen ? h('span', { class: 'dotmark', 'aria-label': `${restOpen} open` }) : null));
  const phoneHead = h('div', { class: 'phone-head' }, h('a', { class: 'phone-brand', href: '#overview', 'aria-label': 'Overview' }, h('span', { html: WORDMARK })),
    h('button', { class: 'avatar', type: 'button', 'aria-label': `${me.name}, more`, onclick: () => openMore(view) }, me.name.slice(0, 1).toUpperCase()));
  return h('div', { class: 'shell' }, side, h('main', { class: 'main', id: 'main' }, phoneHead, body), tabs);
}

// The phone's "More": every page by group, who is here, and the account — a sheet from the bottom,
// closed by a tap outside, Escape, a link, or a downward swipe (it follows the finger, a flick is enough).
function openMore(view) {
  document.querySelector('dialog.more')?.remove();
  const dlg = h('dialog', { class: 'more', 'aria-label': 'All pages' });
  const close = () => {
    if (!dlg.open || dlg.classList.contains('leaving')) return;
    dlg.classList.add('leaving');
    const done = () => { dlg.close(); dlg.remove(); };
    if (matchMedia('(prefers-reduced-motion: reduce)').matches) done();
    else sheet.addEventListener('transitionend', done, { once: true });
    sheet.style.transform = '';
  };
  const list = h('nav', { class: 'more-list' });
  let group = '';
  for (const v of visibleViews()) {
    if (v.group !== group) { group = v.group; list.append(h('p', { class: 'nav-label' }, group)); }
    const n = v.badge?.() ?? 0;
    list.append(h('a', { href: `#${v.id}`, class: v.id === view.id ? 'on' : null, 'aria-current': v.id === view.id ? 'page' : null, onclick: close },
      h('span', {}, v.title), n ? h('span', { class: 'badge' }, n) : h('span', { class: 'chev', 'aria-hidden': 'true' }, '›')));
  }
  const grabber = h('div', { class: 'grabber', 'aria-hidden': 'true' });
  const sheet = h('div', { class: 'more-sheet', tabindex: '-1', autofocus: '' }, grabber,
    h('div', { class: 'more-head' }, h('div', {}, h('b', {}, me.name), h('span', { class: 'faint small' }, ` · ${me.role[0].toUpperCase()}${me.role.slice(1)}`)),
      h('button', { class: 'btn small', type: 'button', onclick: close }, 'Done')),
    list, onlineList(),
    h('div', { class: 'row-actions more-foot' },
      h('button', { class: 'btn small', type: 'button', onclick: () => { close(); renderPassword(false); } }, 'Password'),
      h('button', { class: 'btn small', type: 'button', onclick: () => { close(); logout(); } }, 'Sign out')));
  dlg.append(sheet);
  dlg.addEventListener('click', (e) => { if (e.target === dlg) close(); });
  dlg.addEventListener('cancel', (e) => { e.preventDefault(); close(); });
  // Swipe down to close: 1:1 with the finger, resisting upward; a flick or half the height closes it.
  let start = null;
  const down = (e) => {
    // Dragged by its top (grabber and header); the list below scrolls natively.
    if (e.pointerType === 'mouse' || !e.target.closest('.grabber, .more-head') || e.target.closest('button')) return;
    start = { y: e.clientY, t: e.timeStamp, last: e.clientY, lastT: e.timeStamp, v: 0, moved: false, id: e.pointerId };
  };
  const move = (e) => {
    if (!start || e.pointerId !== start.id) return;
    const dy = e.clientY - start.y;
    if (!start.moved && Math.abs(dy) < 10) return;
    if (!start.moved) { start.moved = true; try { sheet.setPointerCapture(e.pointerId); } catch { /* a pointer the browser already let go */ } sheet.classList.add('dragging'); }
    const dt = Math.max(1, e.timeStamp - start.lastT);
    start.v = (e.clientY - start.last) / dt;
    start.last = e.clientY; start.lastT = e.timeStamp;
    const y = dy >= 0 ? dy : -(Math.abs(dy) * 40) / (40 + Math.abs(dy));
    sheet.style.transform = `translateY(${y}px)`;
  };
  const up = (e) => {
    if (!start || e.pointerId !== start.id) return;
    const dy = e.clientY - start.y;
    const moved = start.moved;
    const v = start.v;
    start = null;
    sheet.classList.remove('dragging');
    if (!moved) return;
    const projected = dy + (v * 1000 * 0.998) / (1 - 0.998) / 1000;
    if (projected > sheet.offsetHeight / 2 || v > 0.5) close();
    else sheet.style.transform = '';
  };
  sheet.addEventListener('pointerdown', down);
  sheet.addEventListener('pointermove', move);
  sheet.addEventListener('pointerup', up);
  sheet.addEventListener('pointercancel', up);
  document.body.append(dlg);
  dlg.showModal();
}

async function logout() {
  try { await call('logout', { method: 'POST' }); } catch { /* signed out anyway */ }
  sessionStorage.setItem(SIGNED_OUT_KEY, '1'); // stay out: no automatic Cloudflare sign-in until the next visit
  signOutLocal();
}

// ---------- charts: a line with dots ----------
function lineChart(series, { height = 180, labels = [] } = {}) {
  const W = 640; const H = height; const pad = { l: 34, r: 12, t: 12, b: 24 };
  const all = series.flatMap((s) => s.values);
  const max = Math.max(1, ...all);
  const n = series[0].values.length;
  const x = (i) => pad.l + (n === 1 ? 0 : (i / (n - 1)) * (W - pad.l - pad.r));
  const y = (v) => pad.t + (1 - v / max) * (H - pad.t - pad.b);
  const ns = 'http://www.w3.org/2000/svg';
  const svg = document.createElementNS(ns, 'svg');
  svg.setAttribute('viewBox', `0 0 ${W} ${H}`);
  svg.setAttribute('class', 'chart');
  svg.setAttribute('role', 'img');
  const add = (tag, attrs, text) => {
    const e = document.createElementNS(ns, tag);
    for (const [k, v] of Object.entries(attrs)) e.setAttribute(k, v);
    if (text != null) e.textContent = text;
    svg.append(e);
    return e;
  };
  for (const v of [0, max]) {
    add('line', { class: 'grid-line', x1: pad.l, x2: W - pad.r, y1: y(v), y2: y(v) });
    add('text', { x: pad.l - 8, y: y(v) + 4, 'text-anchor': 'end' }, fmt(v));
  }
  if (labels.length) {
    add('text', { x: x(0), y: H - 4, 'text-anchor': 'start' }, labels[0]);
    add('text', { x: x(n - 1), y: H - 4, 'text-anchor': 'end' }, labels.at(-1));
  }
  series.forEach((s, si) => {
    const cls = si ? ' second' : '';
    add('polyline', { class: `line${cls}`, points: s.values.map((v, i) => `${x(i)},${y(v)}`).join(' ') });
    s.values.forEach((v, i) => add('circle', { class: `dot${cls}${i === n - 1 && !si ? ' last' : ''}`, cx: x(i), cy: y(v), r: n > 20 ? 2.4 : 3.6 }));
  });
  svg.setAttribute('aria-label', series.map((s) => `${s.name}: latest ${s.values.at(-1)}`).join(', '));
  return svg;
}
const shortDay = (iso) => new Date(`${iso}T00:00:00Z`).toLocaleDateString('en-GB', { day: 'numeric', month: 'short', timeZone: 'UTC' });

function metric(label, value, note, { lit = false, href = null, unit = null } = {}) {
  return h(href ? 'a' : 'div', { class: `metric glass${lit ? ' lit' : ''}`, href },
    h('span', { class: 'label' }, label), h('span', { class: 'value' }, value, unit ? h('small', {}, unit) : null),
    note ? h('span', { class: 'note' }, note) : null);
}
const section = (title, note, ...kids) => h('section', { class: 'section' },
  h('div', { class: 'section-head' }, h('div', {}, h('h2', {}, title), note ? h('p', { class: 'muted small' }, note) : null)), ...kids);


const ERR = {
  wrong_code: 'That code is wrong.', wrong_password: 'That password is wrong.', required: 'Two-factor is required here.',
  turn_on_yours_first: 'Turn on your own two-factor first.', own_address: 'That is your own address.',
  would_lock_you_out: 'That list leaves out your own country.', invalid: 'Check what you typed.', origin: 'Passkeys work only on the admin\'s own address.',
};

// A small native dialog asking for one value; resolves to the value or null.
function ask(title, label, attrs = {}) {
  return new Promise((resolve) => {
    const input = h('input', { id: 'ask', required: true, ...attrs });
    const dlg = h('dialog', { class: 'ask glass' });
    const done = (v) => { dlg.close(); dlg.remove(); resolve(v); };
    dlg.append(h('form', { method: 'dialog', onsubmit: (e) => { e.preventDefault(); done(input.value); } },
      h('h2', {}, title), h('label', { for: 'ask' }, label), input,
      h('div', { class: 'row-actions', style: { marginTop: '14px' } }, h('button', { class: 'btn primary', type: 'submit' }, 'Continue'),
        h('button', { class: 'btn', type: 'button', onclick: () => done(null) }, 'Cancel'))));
    dlg.addEventListener('cancel', () => done(null));
    document.body.append(dlg);
    hold = true;
    dlg.showModal();
    input.focus();
  }).finally(() => { hold = false; });
}

async function addPasskey() {
  const o = await call('me/passkeys/options', { method: 'POST' });
  const pk = o.publicKey;
  const cred = await navigator.credentials.create({
    publicKey: {
      ...pk, challenge: fromB64u(pk.challenge), user: { ...pk.user, id: fromB64u(pk.user.id) },
      excludeCredentials: pk.excludeCredentials.map((c) => ({ ...c, id: fromB64u(c.id) })),
    },
  });
  await call('me/passkeys', {
    method: 'POST',
    body: { id: o.id, credential: { id: cred.id, response: { clientDataJSON: toB64u(cred.response.clientDataJSON), attestationObject: toB64u(cred.response.attestationObject) } } },
  });
}

function ownerSecurity(o, act) {
  const countries = h('input', { id: 'cc', value: o.settings.allowedCountries.join(', '), placeholder: 'empty = any country, e.g. DE, US', autocapitalize: 'characters' });
  const ip = h('input', { id: 'bip', placeholder: '203.0.113.7', required: true });
  const hours = h('select', { id: 'bh' }, [[24, '1 day'], [168, '1 week'], [720, '30 days'], [8760, '1 year']].map(([v, l]) => h('option', { value: v }, l)));
  const resultWord = { ok: 'signed in', wrong_login: 'wrong password', wrong_code: 'wrong code', blocked: 'blocked address', country: 'country not allowed', disabled: 'login turned off' };
  return [
    h('div', { class: 'section page-head' }, h('div', {}, h('h1', {}, 'Who can get in'), h('p', { class: 'lede' }, `For owners. ${o.failedToday} failed sign-ins in the last 24 hours.`))),
    h('div', { class: 'grid two' },
      h('div', { class: 'glass card' }, h('h2', {}, 'Two-factor for everyone'),
        h('p', { class: 'muted small' }, o.people.map((p) => `${p.name}: ${p.twoFactor ? 'code' : p.passkeys ? 'passkey' : 'password only'}`).join(' · ')),
        h('label', { class: 'switch' }, h('input', { type: 'checkbox', checked: o.settings.require2fa, onchange: (e) => act(() => call('security/settings', { method: 'POST', body: { require2fa: e.target.checked } }), 'Saved') }),
          h('span', {}, 'Ask everyone for a code or a passkey'))),
      h('form', { class: 'glass card', onsubmit: (e) => { e.preventDefault(); act(() => call('security/settings', { method: 'POST', body: { allowedCountries: countries.value.split(/[\s,]+/).filter(Boolean) } }), 'Saved'); } },
        h('h2', {}, 'Allowed countries'), h('p', { class: 'muted small' }, `Sign-in only from these (two-letter codes). You are in ${o.yourCountry ?? 'an unknown country'} now.`),
        h('div', { class: 'form-row' }, h('div', {}, h('label', { for: 'cc' }, 'Countries'), countries), h('button', { class: 'btn primary', type: 'submit' }, 'Save')))),
    section('Blocked addresses', 'Twenty failed sign-ins in an hour block an address for a day by themselves.',
      h('div', { class: 'glass list' }, o.blocks.length ? o.blocks.map((b) => h('div', { class: 'item' }, h('div', { class: 'top' },
        h('span', {}, h('b', { class: 'mono' }, b.ip), ` · ${b.reason} · by ${b.by}`), h('span', { class: 'row-actions' }, h('span', { class: 'faint small' }, `until ${new Date(b.until).toLocaleString('en-GB')}`),
          h('button', { class: 'btn small', onclick: () => act(() => call(`security/blocks/${encodeURIComponent(b.ip)}`, { method: 'DELETE' }), 'Unblocked') }, 'Unblock'))))) : h('p', { class: 'empty' }, 'Nothing blocked.')),
      h('form', { class: 'glass card form-row', style: { marginTop: '14px' }, onsubmit: (e) => { e.preventDefault(); act(() => call('security/blocks', { method: 'POST', body: { ip: ip.value.trim(), hours: Number(hours.value) } }), 'Blocked'); } },
        h('div', {}, h('label', { for: 'bip' }, 'Address'), ip), h('div', {}, h('label', { for: 'bh' }, 'For'), hours), h('button', { class: 'btn', type: 'submit' }, 'Block'))),
    section('Sign-in tries', 'The last 150, kept 90 days.',
      h('div', { class: 'glass' }, h('table', {}, h('thead', {}, h('tr', {}, h('th', {}, 'When'), h('th', {}, 'Name'), h('th', {}, 'Result'), h('th', {}, 'From'))),
        h('tbody', {}, o.attempts.map((a) => h('tr', {}, h('td', { class: 'small muted' }, when(a.at)), h('td', {}, a.username),
          h('td', {}, h('span', { class: `pill${a.result === 'ok' ? '' : ' warn'}` }, resultWord[a.result] ?? a.result)),
          h('td', { class: 'small muted' }, h('span', { class: 'mono' }, a.ip), a.country ? ` · ${a.country}` : ''))))))),
  ];
}

// Reply templates: edited in place, saved as one list.
function templatesEditor(list) {
  const rows = list.map((t) => ({ ...t }));
  const box = h('div', { class: 'tpl-list' });
  const draw = () => box.replaceChildren(...rows.map((t, i) => h('div', { class: 'tpl' },
    h('input', { value: t.title, 'aria-label': 'Template title', oninput: (e) => { t.title = e.target.value; } }),
    (() => { const a = h('textarea', { rows: '3', 'aria-label': 'Template text', oninput: (e) => { t.text = e.target.value; } }); a.value = t.text; return a; })(),
    h('button', { class: 'linkish', type: 'button', onclick: () => { rows.splice(i, 1); draw(); } }, 'Remove'))));
  draw();
  return h('details', { class: 'section glass card' }, h('summary', {}, h('h2', { class: 'inline' }, 'Reply templates')),
    h('p', { class: 'muted small' }, 'Shared by everyone who answers. Pick one in a reply, then change it to fit.'), box,
    h('div', { class: 'row-actions', style: { marginTop: '12px' } },
      h('button', { class: 'btn small', type: 'button', onclick: () => { rows.push({ id: `t${Date.now()}`, title: '', text: '' }); draw(); } }, 'Add a template'),
      h('button', { class: 'btn small primary', type: 'button', onclick: async () => {
        try { await call('inbox/templates', { method: 'POST', body: { templates: rows } }); toast('Templates saved'); refresh(); } catch { toast('That did not save'); }
      } }, 'Save templates')));
}

// ---------- views ----------
let moneyEnv = 'Production';
let moneyAll = false;
const RENDER = {
  async overview() {
    const d = await call('overview');
    counts = d.inbox;
    const open = d.inbox.reports + d.inbox.support;
    return [
      h('div', { class: 'page-head' }, h('div', {}, h('h1', {}, 'Overview'),
        h('p', { class: 'lede' }, `${fmt(d.athletes.total)} athletes, ${fmt(d.athletes.active7)} active this week.`))),
      h('div', { class: 'grid metrics' },
        metric('Athletes', fmt(d.athletes.total), `${fmt(d.athletes.new7)} new in 7 days`),
        metric('Active this week', fmt(d.athletes.active7), 'trained or checked in'),
        metric('Pro', fmt(d.athletes.pro), d.athletes.total ? `${Math.round((d.athletes.pro / d.athletes.total) * 100)} % of accounts` : null),
        metric('Teams', fmt(d.teams), null, { href: '#athletes' }),
        metric('Open in the inbox', fmt(open), `${d.inbox.reports} ${d.inbox.reports === 1 ? "report" : "reports"} · ${d.inbox.support} ${d.inbox.support === 1 ? "message" : "messages"}`, { lit: open > 0, href: '#inbox' }),
        metric('Waiting for a parent', fmt(d.consent.pending), 'consent requests')),
      h('div', { class: 'grid two section' },
        h('div', { class: 'glass card' }, h('h2', {}, 'New accounts'), h('p', { class: 'muted small' }, 'Per day, last 30 days'),
          lineChart([{ name: 'New accounts', values: d.signups.map((s) => s.n) }], { labels: [shortDay(d.signups[0].day), shortDay(d.signups.at(-1).day)] })),
        h('div', { class: 'glass card' }, h('h2', {}, 'Active athletes'), h('p', { class: 'muted small' }, 'Per week: a workout or a check-in synced'),
          lineChart([{ name: 'Active', values: d.active.map((w) => w.n) }], { labels: [shortDay(d.active[0].week), shortDay(d.active.at(-1).week)] }))),
    ];
  },

  async athletes() {
    const d = await call('athletes');
    const share = (label, n) => h('div', { class: 'share' }, h('span', {}, label),
      h('span', { class: 'track' }, h('span', { style: { width: `${d.total ? Math.round((n / d.total) * 100) : 0}%` } })), h('b', {}, fmt(n)));
    return [
      h('div', { class: 'page-head' }, h('div', {}, h('h1', {}, 'Athletes'),
        h('p', { class: 'lede' }, 'Numbers only. No names, no ids, nothing an athlete logged: that stays theirs.'))),
      h('div', { class: 'grid metrics' },
        metric('Accounts', fmt(d.total)), metric('Pro', fmt(d.pro)), metric('Train under a coach', fmt(d.coached)),
        metric('Teams', fmt(d.teams.count), `${d.teams.avgSize} athletes on average · ${fmt(d.teams.staff)} trainers`),
        metric('Shared workouts', fmt(d.sharedWorkouts)), metric('Phones with push', fmt(d.pushDevices))),
      h('div', { class: 'grid two section' },
        h('div', { class: 'glass card' }, h('h2', {}, 'Joined and active'), h('p', { class: 'muted small' }, 'Per week, last 12 weeks'),
          lineChart([{ name: 'Active', values: d.weeks.map((w) => w.active) }, { name: 'Joined', values: d.weeks.map((w) => w.joined) }],
            { labels: [shortDay(d.weeks[0].week), shortDay(d.weeks.at(-1).week)] }),
          h('div', { class: 'legend' }, h('span', {}, h('i'), 'Active'), h('span', {}, h('i', { class: 'second' }), 'Joined'))),
        h('div', { class: 'glass card' }, h('h2', {}, 'Ages'), h('p', { class: 'muted small' }, 'From the birthday at sign-up'),
          h('div', { class: 'bars' }, Object.entries(d.ages).map(([k, n]) => share(k, n))))),
      h('div', { class: 'grid two section' },
        h('div', { class: 'glass card' }, h('h2', {}, 'Sign-in'), h('div', { class: 'bars' }, share('Apple', d.signIn.apple), share('Google', d.signIn.google))),
        h('div', { class: 'glass card' }, h('h2', {}, 'Parent consent'), h('p', { class: 'muted small' }, 'Under 16 in the EU/EEA and Switzerland'),
          h('dl', { class: 'kv' }, ...['pending', 'approved', 'declined'].flatMap((k) => [h('dt', {}, k[0].toUpperCase() + k.slice(1)), h('dd', {}, fmt(d.consent[k] ?? 0))])))),
    ];
  },

  async inbox() {
    const params = new URLSearchParams({ status: inboxFilter === 'mine' ? 'open' : inboxFilter, ...(inboxFilter === 'mine' ? { mine: '1' } : {}), ...(inboxQuery ? { q: inboxQuery } : {}) });
    const [d, st] = await Promise.all([call(`inbox?${params}`), call('inbox/stats')]);
    if (inboxFilter === 'open' && !inboxQuery) counts = { reports: d.reports.length, support: d.support.length };
    const canAct = ['owner', 'admin'].includes(me.role);
    const act = async (path, body, done, method = 'POST') => {
      try { await call(path, { method, body }); if (done) toast(done); refresh(); } catch (x) { if (x.message !== 'signed_out') toast(INBOX_ERR[x.message] ?? 'That did not work'); }
    };
    const nameOf = (id) => d.people.find((p) => p.id === id)?.name;

    const assign = (type, x) => canAct ? h('select', {
      class: 'mini', 'aria-label': 'Who takes it',
      onchange: (e) => act(`inbox/${type}/${x.id}/assign`, { userId: e.target.value || null }, e.target.value ? `Given to ${nameOf(e.target.value)}` : 'Nobody on it'),
    }, h('option', { value: '' }, 'Nobody on it'), d.people.map((p) => h('option', { value: p.id, selected: x.assignedTo === p.id }, p.id === me.id ? `${p.name} (you)` : p.name)))
      : x.assignedTo ? h('span', { class: 'pill' }, nameOf(x.assignedTo) ?? 'someone') : null;

    const thread = (type, x) => {
      const box = h('div', { class: 'thread' }, x.notes.map((n) => h('div', { class: `note${n.kind === 'reply' ? ' reply' : ''}` },
        h('div', { class: 'note-head' }, h('b', {}, n.name), h('span', { class: 'faint small' }, ` · ${n.kind === 'reply' ? 'replied' : 'note'} · ${when(n.at)}`)),
        h('p', {}, n.text))));
      if (canAct) {
        const id = `note-${x.id}`;
        const input = h('input', { id, placeholder: 'Add a note for the team', maxlength: '2000', value: noteDrafts.get(x.id) ?? '', oninput: (e) => noteDrafts.set(x.id, e.target.value) });
        box.append(h('form', { class: 'note-form', onsubmit: (e) => { e.preventDefault(); if (!input.value.trim()) return; noteDrafts.delete(x.id); act(`inbox/${type}/${x.id}/notes`, { text: input.value }, 'Note added'); } },
          input, h('button', { class: 'btn small', type: 'submit' }, 'Add')));
      }
      return box;
    };

    const composer = (m) => {
      if (!canAct || m.handledAt || !m.email) return null;
      const area = h('textarea', { id: `reply-${m.id}`, rows: '6', placeholder: 'Write the reply. It goes out by mail from noreply@lejacob.dev; answers come to the contact address.', oninput: (e) => replyDrafts.set(m.id, e.target.value) });
      area.value = replyDrafts.get(m.id) ?? '';
      const tpl = h('select', { class: 'mini', 'aria-label': 'Template', onchange: (e) => {
        const t = d.templates.find((x) => x.id === e.target.value);
        if (t) { area.value = t.text; replyDrafts.set(m.id, t.text); }
      } }, h('option', { value: '' }, 'Template…'), d.templates.map((t) => h('option', { value: t.id }, t.title)));
      const draftBtn = h('button', { class: 'btn small', type: 'button', title: d.drafts ? 'Only the message text is sent to Anthropic, never the email address.' : 'Needs ANTHROPIC_API_KEY on the server.', disabled: !d.drafts, onclick: async () => {
        draftBtn.disabled = true; draftBtn.textContent = 'Drafting…';
        try {
          const r = await call(`inbox/support/${m.id}/draft`, { method: 'POST', body: { templateId: tpl.value || null } });
          area.value = r.text; replyDrafts.set(m.id, r.text);
        } catch (x) { toast(INBOX_ERR[x.message] ?? 'No draft this time'); }
        draftBtn.disabled = false; draftBtn.textContent = 'Draft with Claude';
      } }, 'Draft with Claude');
      const send = (close) => () => {
        if (area.value.trim().length < 10) { toast('Write a little more first'); return; }
        if (!confirm(`Send this reply to ${m.email}?`)) return;
        replyDrafts.delete(m.id); openReplies.delete(m.id);
        act(`inbox/support/${m.id}/reply`, { text: area.value, close }, close ? 'Reply sent, message done' : 'Reply sent');
      };
      const det = h('details', { class: 'composer', open: openReplies.has(m.id), ontoggle: (e) => (e.target.open ? openReplies.add(m.id) : openReplies.delete(m.id)) },
        h('summary', {}, 'Reply by email'),
        h('div', { class: 'row-actions' }, tpl, draftBtn), area,
        h('div', { class: 'row-actions' }, h('button', { class: 'btn small primary', type: 'button', onclick: send(true) }, 'Send and mark done'),
          h('button', { class: 'btn small', type: 'button', onclick: send(false) }, 'Send, keep open')));
      return det;
    };

    const reports = d.reports.map((r) => h('div', { class: `item${r.handledAt ? ' done' : ''}` },
      h('div', { class: 'top' }, h('div', { class: 'row-actions' },
        h('span', { class: `pill${r.handledAt ? '' : ' open'}` }, r.handledAt ? `${r.outcome === 'removed' ? 'Removed' : 'Kept'} by ${r.handledBy}` : 'Open'),
        h('span', { class: 'pill' }, r.kind), r.signedIn ? null : h('span', { class: 'pill' }, 'guest'),
        !r.handledAt && Date.now() - new Date(r.createdAt) > 20 * 3_600_000 ? h('span', { class: 'pill warn' }, 'near 24 h') : null),
      h('div', { class: 'row-actions' }, assign('report', r), h('span', { class: 'faint small' }, when(r.createdAt)))),
      r.workout ? h('p', { class: 'text' }, h('b', {}, r.workout.title), ` · ${r.workout.items} exercises${r.workout.sport ? ` · ${r.workout.sport}` : ''}`)
        : r.team ? h('p', { class: 'text' }, h('b', {}, r.team.name), ` · team of ${r.team.members}`)
        : h('p', { class: 'text mono' }, r.target, r.kind === 'workout' ? ' (no longer shared)' : ''),
      r.reason ? h('p', { class: 'text muted' }, `“${r.reason}”`) : null,
      thread('report', r),
      canAct ? h('div', { class: 'row-actions' }, r.handledAt
        ? h('button', { class: 'btn small', onclick: () => act(`inbox/reports/${r.id}`, { action: 'reopen' }, 'Reopened') }, 'Reopen')
        : [h('button', { class: 'btn small', onclick: () => act(`inbox/reports/${r.id}`, { action: 'keep' }, 'Kept') }, 'Fine, keep it'),
          r.kind === 'workout' && r.workout ? h('button', { class: 'btn small danger', onclick: () => { if (confirm('Stop sharing this workout for everyone?')) act(`inbox/reports/${r.id}`, { action: 'remove' }, 'Removed'); } }, 'Stop sharing') : null]) : null));

    const support = d.support.map((m) => h('div', { class: `item${m.handledAt ? ' done' : ''}` },
      h('div', { class: 'top' }, h('div', { class: 'row-actions' },
        h('span', { class: `pill${m.handledAt ? '' : ' open'}` }, m.handledAt ? `Done by ${m.handledBy}` : 'Open'),
        m.email ? h('span', { class: 'pill mono' }, m.email) : h('span', { class: 'pill' }, 'no email')),
      h('div', { class: 'row-actions' }, assign('support', m), h('span', { class: 'faint small' }, when(m.createdAt)))),
      h('p', { class: 'text' }, m.message),
      thread('support', m),
      composer(m),
      canAct ? h('div', { class: 'row-actions' }, m.handledAt
        ? h('button', { class: 'btn small', onclick: () => act(`inbox/support/${m.id}`, { action: 'reopen' }, 'Reopened') }, 'Reopen')
        : h('button', { class: 'btn small', onclick: () => act(`inbox/support/${m.id}`, { action: 'done' }, 'Done') }, 'Mark done')) : null));

    const filter = h('div', { class: 'filter', role: 'group' }, [['open', 'Open'], ['mine', 'Mine'], ['recent', '60 days'], ['all', 'All']].map(([f, label]) => h('button', {
      type: 'button', class: inboxFilter === f ? 'on' : null, 'aria-pressed': String(inboxFilter === f), onclick: () => { inboxFilter = f; refresh(); },
    }, label)));
    let timerQ = null;
    const search = h('input', { id: 'inbox-q', type: 'search', placeholder: 'Search messages, notes, emails', value: inboxQuery, 'aria-label': 'Search the inbox',
      oninput: (e) => { clearTimeout(timerQ); timerQ = setTimeout(() => { inboxQuery = e.target.value.trim(); refresh(); }, 250); } });
    const empty = inboxQuery ? 'Nothing matches.' : inboxFilter === 'mine' ? 'Nothing open is yours.' : inboxFilter === 'open' ? 'Nothing open.' : 'Nothing here.';
    const pct = (x) => (x == null ? '–' : `${Math.round(x * 100)} %`);
    const hrs = (x) => (x == null ? '–' : x < 1 ? `${Math.round(x * 60)} min` : `${x.toFixed(1)} h`);

    return [
      h('div', { class: 'page-head' }, h('div', {}, h('h1', {}, 'Inbox'),
        h('p', { class: 'lede' }, 'Reports are looked at within 24 hours (App Store guideline 1.2). A workout three signed-in people report stops being shared by itself.')), filter),
      h('div', { class: 'searchbar' }, search),
      section('Reports', null, h('div', { class: 'glass list' }, reports.length ? reports : h('p', { class: 'empty' }, empty))),
      section('Support messages', 'From the support page', h('div', { class: 'glass list' }, support.length ? support : h('p', { class: 'empty' }, empty))),
      section('The last 12 weeks', null,
        h('div', { class: 'grid metrics' },
          metric('Reports', fmt(st.reports.total), `${st.reports.kept} kept · ${st.reports.removed} removed`),
          metric('Answered within 24 h', pct(st.reports.within24h), `median ${hrs(st.reports.medianHours)}`, { lit: st.reports.openOver24h === 0 }),
          metric('Open past 24 h', fmt(st.reports.openOver24h), st.reports.openOver24h ? 'look at these first' : 'none'),
          metric('Support messages', fmt(st.support.total), `median answer ${hrs(st.support.medianHours)}`)),
        h('div', { class: 'glass card', style: { marginTop: '14px' } }, h('h2', {}, 'Per week'),
          lineChart([{ name: 'Reports', values: st.weeks.map((w) => w.reports) }, { name: 'Support', values: st.weeks.map((w) => w.support) }],
            { labels: [shortDay(st.weeks[0].week), shortDay(st.weeks.at(-1).week)] }),
          h('p', { class: 'small muted' }, 'Reports and support messages per week.'))),
      canAct ? templatesEditor(d.templates) : null,
    ];
  },

  async shared() {
    const d = await call(`shared${sharedQuery ? `?q=${encodeURIComponent(sharedQuery)}` : ''}`);
    const canAct = ['owner', 'admin'].includes(me.role);
    let t = null;
    const search = h('input', { id: 'shared-q', type: 'search', placeholder: 'Title, code or sport', value: sharedQuery, 'aria-label': 'Search shared workouts',
      oninput: (e) => { clearTimeout(t); t = setTimeout(() => { sharedQuery = e.target.value.trim(); refresh(); }, 250); } });
    const dose = (i) => [i.sets && `${i.sets}×`, i.reps ?? (i.seconds ? `${i.seconds} s` : null)].filter(Boolean).join('');
    const rows = d.workouts.map((w) => h('div', { class: 'item' },
      h('div', { class: 'top' }, h('div', { class: 'row-actions' }, h('b', {}, w.title), h('span', { class: 'pill mono' }, w.code),
        w.sport ? h('span', { class: 'pill' }, w.sport) : null, w.reports ? h('span', { class: 'pill open' }, `${w.reports} report${w.reports === 1 ? '' : 's'}`) : null,
        w.flagged ? h('span', { class: 'pill warn' }, 'word filter') : null), h('span', { class: 'faint small' }, when(w.createdAt))),
      h('p', { class: 'text small muted' }, w.items.map((i) => `${i.slug.replace(/-/g, ' ')}${dose(i) ? ` ${dose(i)}` : ''}`).join(' · ') || 'no exercises'),
      canAct ? h('div', { class: 'row-actions' }, h('button', { class: 'btn small danger', onclick: async () => {
        if (!confirm(`Stop sharing "${w.title}" for everyone?`)) return;
        try { await call(`shared/${w.code}/remove`, { method: 'POST' }); toast('No longer shared'); refresh(); } catch { toast('That did not work'); }
      } }, 'Stop sharing')) : null));
    return [
      h('div', { class: 'page-head' }, h('div', {}, h('h1', {}, 'Shared workouts'),
        h('p', { class: 'lede' }, `${fmt(d.total)} workouts are shared by code. Who shared them is never shown here.`))),
      h('div', { class: 'searchbar' }, search),
      h('div', { class: 'glass list section-tight' }, rows.length ? rows : h('p', { class: 'empty' }, sharedQuery ? 'Nothing matches.' : 'Nothing is shared yet.')),
    ];
  },

  async words() {
    const d = await call('words');
    const canAct = ['owner', 'admin'].includes(me.role);
    const area = h('textarea', { id: 'extra-words', rows: '5', placeholder: 'One word per line' });
    area.value = d.extra.join('\n');
    const kindWord = { team: 'Team name', announcement: 'Announcement', workout: 'Shared workout' };
    const fixWord = { team: 'Rename to "Team <code>"', announcement: 'Remove it', workout: 'Stop sharing' };
    const fix = async (m) => {
      if (!confirm(`${fixWord[m.kind]}?`)) return;
      try { await call(`words/${m.kind}/${encodeURIComponent(m.id)}/fix`, { method: 'POST' }); toast('Done'); refresh(); } catch { toast('That did not work'); }
    };
    return [
      h('div', { class: 'page-head' }, h('div', {}, h('h1', {}, 'Word filter'),
        h('p', { class: 'lede' }, 'Names and texts other people see are checked before they are saved: nicknames, team names, announcements, workout titles, coach notes.'))),
      h('div', { class: 'grid two' },
        h('form', { class: 'glass card', onsubmit: async (e) => {
          e.preventDefault();
          try { await call('words', { method: 'POST', body: { extra: area.value.split(/[\n,]+/).map((w) => w.trim()).filter(Boolean) } }); toast('Saved. The filter uses them now.'); refresh(); } catch { toast('That did not save'); }
        } }, h('h2', {}, 'Your words'), h('p', { class: 'muted small' }, 'Added to the built-in list, matched as whole words (and inside other words from six letters).'),
          area, canAct ? h('div', { class: 'row-actions', style: { marginTop: '12px' } }, h('button', { class: 'btn primary', type: 'submit' }, 'Save')) : null),
        h('div', { class: 'glass card' }, h('h2', {}, 'Built in'), h('p', { class: 'muted small' }, `${d.builtIn} words in English and German, with disguises undone (l33t, dots, repeats).`),
          h('details', {}, h('summary', {}, 'Show the list'), h('p', { class: 'small mono wordlist' }, d.builtInWords.join(', '))))),
      section('What it catches today', `Checked: ${fmt(d.scanned.teams)} team names, ${fmt(d.scanned.announcements)} announcements from 90 days, ${fmt(d.scanned.workouts)} shared workouts.`,
        h('div', { class: 'glass list' }, d.matches.length ? d.matches.map((m) => h('div', { class: 'item' },
          h('div', { class: 'top' }, h('div', { class: 'row-actions' }, h('span', { class: 'pill warn' }, kindWord[m.kind]), h('b', {}, m.text)), h('span', { class: 'faint small' }, when(m.at))),
          canAct ? h('div', { class: 'row-actions' }, h('button', { class: 'btn small danger', onclick: () => fix(m) }, fixWord[m.kind])) : null))
          : h('p', { class: 'empty' }, 'Nothing it would block.'))),
    ];
  },

  async content() {
    const d = await call('content');
    const card = (title, note, rows) => h('div', { class: 'glass card' }, h('h2', {}, title), note ? h('p', { class: 'muted small' }, note) : null,
      h('dl', { class: 'kv' }, ...rows.flatMap(([k, v]) => [h('dt', {}, k), h('dd', {}, v)])));
    return [
      h('div', { class: 'page-head' }, h('div', {}, h('h1', {}, 'Content'),
        h('p', { class: 'lede' }, 'What the app downloads from this server. Changes ship with a push and a backend redeploy, no app build.'))),
      h('div', { class: 'grid metrics' },
        metric('Animations release', d.animations?.release ?? '–', d.animations ? `${fmt(d.animations.patterns)} patterns` : 'not built', { lit: true }),
        metric('Campus release', d.campus?.release ?? '–', d.campus ? `${fmt(d.campus.lessons)} lessons` : 'not built'),
        metric('Tell ATHLE words', d.tellLexicon ? `v${d.tellLexicon.version}` : '–', d.tellLexicon ? `${d.tellLexicon.languages} extra languages` : null),
        metric('Sport packs', fmt(d.packs?.count), d.packs ? bytes(d.packs.bytes) : null)),
      h('div', { class: 'grid two section' },
        card('Exercise figure', 'content/dist/animations.json', [['Release', d.animations?.release ?? '–'], ['Pose model', d.animations?.poseModelVersion ?? '–'],
          ['Patterns', fmt(d.animations?.patterns)], ['Exercises with a pose', fmt(d.animations?.items)]]),
        card('Campus', 'Signed pack', [['Release', d.campus?.release ?? '–'], ['Lessons', fmt(d.campus?.lessons)], ['Waiting for review', fmt(d.campus?.held)],
          ['Concepts', fmt(d.campus?.concepts)], ['Sources', fmt(d.campus?.sources)]]),
        card('Knowledge release', 'Changed with src/scripts/knowledge.js on the server', [['Release', d.knowledge.release],
          ['Rules switched off', d.knowledge.disabledRules.length ? d.knowledge.disabledRules.join(', ') : 'none'],
          ['Exercises held back', d.knowledge.quarantinedItems.length ? d.knowledge.quarantinedItems.join(', ') : 'none'],
          ['Reviewed', `${fmt(d.knowledge.reviewedItems)} exercises · ${fmt(d.knowledge.reviewedSports)} sports`]]),
        card('Packs', null, [['Built', d.packs?.generatedAt ? when(d.packs.generatedAt) : '–'], ['Sport packs', fmt(d.packs?.count)], ['Size', d.packs ? bytes(d.packs.bytes) : '–']])),
    ];
  },

  async money() {
    const m = await call(`money${moneyEnv === 'Sandbox' ? '?env=Sandbox' : ''}`);
    const money = (cur, x) => { try { return Number(x).toLocaleString('en-US', { style: 'currency', currency: cur, maximumFractionDigits: 2 }); } catch { return `${x} ${cur}`; } };
    const pct = (x) => (x == null ? '–' : `${Math.round(x * 100)}`);
    const mrr = Object.entries(m.mrr).sort((a, b) => b[1] - a[1]);
    const env = h('div', { class: 'filter', role: 'group' }, [['Production', 'Customers'], ['Sandbox', 'Sandbox']].map(([e, label]) => h('button', {
      type: 'button', class: moneyEnv === e ? 'on' : null, 'aria-pressed': String(moneyEnv === e), onclick: () => { moneyEnv = e; refresh(); },
    }, label)));
    const out = [h('div', { class: 'page-head' }, h('div', {}, h('h1', {}, 'Money'),
      h('p', { class: 'lede' }, m.active
        ? `${fmt(m.active)} paying ${m.active === 1 ? 'subscription' : 'subscriptions'}${mrr.length ? `, ${mrr.map(([c, x]) => money(c, x)).join(' + ')} a month` : ''}.`
        : m.since ? 'No paying subscriptions right now.' : 'Nothing from the App Store yet.')), env)];
    out.push(h('div', { class: 'grid metrics' },
      metric('Monthly revenue', mrr.length ? money(mrr[0][0], mrr[0][1]) : '–', mrr.length > 1 ? mrr.slice(1).map(([c, x]) => money(c, x)).join(' · ') : 'what customers pay, before Apple\'s share and tax'),
      metric('Monthly · yearly', `${fmt(m.monthly)} · ${fmt(m.yearly)}`, `${fmt(m.inIntro)} in the intro offer · ${fmt(m.proNow)} with Pro now`),
      metric('Stay after the intro', pct(m.intro.rate), m.intro.rate == null ? `${fmt(m.intro.running)} still in it` : `${m.intro.converted} stayed · ${m.intro.lapsed} left · ${m.intro.running} still in it`, { unit: m.intro.rate == null ? null : '%' }),
      metric('Churn, 30 days', pct(m.churn30.rate), `${m.churn30.ended} ended · ${m.churn30.refunded} refunded · ${m.cancelling} will end`, { unit: m.churn30.rate == null ? null : '%', lit: m.billingTrouble > 0 }),
    ));
    if (m.billingTrouble) out.push(h('p', { class: 'muted small section' }, `${m.billingTrouble} ${m.billingTrouble === 1 ? 'subscription has' : 'subscriptions have'} a payment problem; Apple keeps trying.`));
    if (m.since) out.push(h('p', { class: 'faint small' }, `Counted from the App Store's own messages since ${when(m.since)}. Earlier subscriptions appear when they next renew.${m.sandboxEvents ? ` ${m.sandboxEvents} sandbox ${m.sandboxEvents === 1 ? 'message' : 'messages'} left out.` : ''}`));

    const cur = mrr[0]?.[0] ?? m.series.flatMap((x) => Object.keys(x.paid))[0] ?? null;
    const label = (k) => new Date(`${k}-01T00:00:00Z`).toLocaleDateString('en-GB', { month: 'short', year: '2-digit', timeZone: 'UTC' });
    if (m.series.some((x) => x.starts || x.renewals || x.ends || x.refunds)) {
      out.push(section('By month', 'New subscriptions and the ones that ended, the last 12 months.',
        h('div', { class: 'glass card' },
          lineChart([{ name: 'new', values: m.series.map((x) => x.starts) }, { name: 'ended', values: m.series.map((x) => x.ends + x.refunds) }], { height: 160, labels: [label(m.series[0].month), label(m.series.at(-1).month)] }),
          h('div', { class: 'legend' }, h('span', {}, h('i', { class: 'key' }), 'New'), h('span', {}, h('i', { class: 'key second' }), 'Ended or refunded')),
          cur ? [h('h3', { class: 'sub' }, `Paid by customers, ${cur}`), lineChart([{ name: cur, values: m.series.map((x) => x.paid[cur] ?? 0) }], { height: 140, labels: [label(m.series[0].month), label(m.series.at(-1).month)] })] : null)));
    }

    const WORDS = {
      SUBSCRIBED: { INITIAL_BUY: 'Subscribed', RESUBSCRIBE: 'Came back', '': 'Subscribed' }, DID_RENEW: { BILLING_RECOVERY: 'Renewed after a payment problem', '': 'Renewed' },
      DID_CHANGE_RENEWAL_STATUS: { AUTO_RENEW_DISABLED: 'Turned off renewal', AUTO_RENEW_ENABLED: 'Turned renewal back on', '': 'Changed renewal' },
      DID_CHANGE_RENEWAL_PREF: { UPGRADE: 'Switched up', DOWNGRADE: 'Will switch down', '': 'Changed plan' }, EXPIRED: { '': 'Ended' },
      DID_FAIL_TO_RENEW: { GRACE_PERIOD: 'Payment failed, still has access', '': 'Payment failed' }, GRACE_PERIOD_EXPIRED: { '': 'Ended after a payment problem' },
      REFUND: { '': 'Refunded' }, REFUND_DECLINED: { '': 'Refund declined' }, REFUND_REVERSED: { '': 'Refund reversed' }, REVOKE: { '': 'Family sharing ended' },
      OFFER_REDEEMED: { '': 'Used an offer' }, PRICE_INCREASE: { '': 'Price increase' }, RENEWAL_EXTENDED: { '': 'Renewal extended' }, CONSUMPTION_REQUEST: { '': 'Apple asks about a refund' }, TEST: { '': 'Test from App Store Connect' },
    };
    const word = (e) => WORDS[e.type]?.[e.subtype ?? ''] ?? WORDS[e.type]?.[''] ?? e.type.toLowerCase().replaceAll('_', ' ');
    const rows = moneyAll ? m.recent : m.recent.slice(0, 10);
    out.push(section('Latest', 'Every message the App Store sends, newest first. Never which athlete.',
      m.recent.length ? h('div', { class: 'glass card flush' }, h('div', { class: 'table-wrap' }, h('table', { class: 'money-table' },
        h('thead', {}, h('tr', {}, h('th', {}, 'What'), h('th', {}, 'Plan'), h('th', {}, 'Price'), h('th', {}, 'When'))),
        h('tbody', {}, rows.map((e) => h('tr', {},
          h('td', {}, word(e), e.offer ? h('span', { class: 'pill tiny' }, e.offer) : null),
          h('td', {}, e.product ?? '–', e.storefront ? h('span', { class: 'faint' }, ` · ${e.storefront}`) : null),
          h('td', {}, e.price == null ? '–' : money(e.currency, e.price)), h('td', { class: 'faint' }, when(e.at))))))),
        m.recent.length > 10 ? h('div', { class: 'pad' }, h('button', { class: 'btn small', type: 'button', onclick: () => { moneyAll = !moneyAll; refresh(); } }, moneyAll ? 'Show fewer' : `Show all ${m.recent.length}`)) : null)
        : h('p', { class: 'muted small' }, 'Nothing yet. The App Store tells the server about every purchase, renewal, cancellation and refund.')));

    // Prices (28) and sales (27) from App Store Connect.
    if (!m.asc.configured) {
      out.push(section('App Store Connect', null, h('p', { class: 'muted small' },
        'Prices and daily sales appear here once the server has a read-only App Store Connect key (ASC_KEY_ID, ASC_ISSUER_ID, ASC_PRIVATE_KEY, and ASC_VENDOR_NUMBER for sales). Prices change only through the asc-pricing workflow.')));
      return out;
    }
    if (m.prices?.length) {
      out.push(section('Prices', 'As set in App Store Connect. Read only; changes go through the asc-pricing workflow.',
        h('div', { class: 'glass card flush' }, h('div', { class: 'table-wrap' }, h('table', {},
          h('thead', {}, h('tr', {}, h('th', {}, 'Plan'), h('th', {}, 'Store'), h('th', {}, 'Price'), h('th', {}, 'You get'), h('th', {}, 'Intro offer'))),
          h('tbody', {}, m.prices.flatMap((p) => p.prices.map((x) => {
            const intro = p.intro.find((o) => o.territory === x.territory);
            return h('tr', {}, h('td', {}, p.name ?? p.product), h('td', {}, x.territory), h('td', {}, x.price ?? '–'), h('td', {}, x.proceeds ?? '–'),
              h('td', {}, intro ? `${intro.price ?? 'free'} × ${intro.periods} (${String(intro.mode ?? '').toLowerCase().replaceAll('_', ' ')})` : '–'));
          }))))))));
    } else out.push(section('Prices', null, h('p', { class: 'muted small' }, 'Loading from App Store Connect; it refreshes every 6 hours.')));
    if (m.sales?.length) {
      const total = (k) => m.sales.reduce((a, d) => a + (d[k] ?? 0), 0);
      const proceeds = {};
      for (const d of m.sales) for (const [c, x] of Object.entries(d.proceeds ?? {})) proceeds[c] = (proceeds[c] ?? 0) + x;
      out.push(section('Sales, 30 days', 'Apple\'s daily sales reports; each day arrives the day after.',
        h('div', { class: 'grid metrics' },
          metric('Downloads', fmt(total('downloads')), `${fmt(total('updates'))} updates`),
          metric('Subscriptions sold', fmt(total('subscriptions')), 'new and renewed'),
          metric('Proceeds', Object.keys(proceeds).length ? Object.entries(proceeds).map(([c, x]) => money(c, x)).join(' · ') : '–', 'after Apple\'s share')),
        h('div', { class: 'glass card' }, lineChart([{ name: 'downloads', values: m.sales.map((d) => d.downloads) }, { name: 'subscriptions', values: m.sales.map((d) => d.subscriptions) }], { height: 150, labels: [shortDay(m.sales[0].day), shortDay(m.sales.at(-1).day)] }),
          h('div', { class: 'legend' }, h('span', {}, h('i', { class: 'key' }), 'Downloads'), h('span', {}, h('i', { class: 'key second' }), 'Subscriptions')))));
    } else if (m.asc.sales) out.push(section('Sales, 30 days', null, h('p', { class: 'muted small' }, 'Loading Apple\'s daily reports.')));
    return out;
  },

  async builds() {
    const b = await call('builds');
    const g = b.github && !b.github.error ? b.github : null;
    const asc = b.asc;
    const result = (c, status) => (status && status !== 'completed' ? h('span', { class: 'pill open' }, 'running')
      : c === 'success' ? h('span', { class: 'pill ok' }, 'passed') : c === 'failure' ? h('span', { class: 'pill bad' }, 'failed') : h('span', { class: 'pill' }, c ?? '–'));
    const mins = (sec) => (sec == null ? '–' : sec < 90 ? `${Math.round(sec)} s` : `${Math.round(sec / 60)} min`);
    const STATE = {
      PROCESSING: 'Processing', FAILED: 'Failed', INVALID: 'Invalid', VALID: 'Ready',
      IN_BETA_TESTING: 'In TestFlight', READY_FOR_BETA_TESTING: 'Ready for testers', IN_EXPORT_COMPLIANCE_REVIEW: 'Export compliance', MISSING_EXPORT_COMPLIANCE: 'Needs export compliance',
      READY_FOR_BETA_SUBMISSION: 'Ready to submit', WAITING_FOR_BETA_REVIEW: 'Waiting for beta review', IN_BETA_REVIEW: 'In beta review', BETA_APPROVED: 'Beta approved', BETA_REJECTED: 'Beta rejected', EXPIRED: 'Expired',
      PREPARE_FOR_SUBMISSION: 'Preparing', READY_FOR_REVIEW: 'Ready for review', WAITING_FOR_REVIEW: 'Waiting for review', IN_REVIEW: 'In review', PENDING_DEVELOPER_RELEASE: 'Approved, waiting for you',
      READY_FOR_DISTRIBUTION: 'On the App Store', REJECTED: 'Rejected', DEVELOPER_REJECTED: 'Pulled back', ACCEPTED: 'Accepted', PROCESSING_FOR_DISTRIBUTION: 'Going live',
    };
    const word = (x) => STATE[x] ?? (x ? x.toLowerCase().replaceAll('_', ' ') : '–');
    const check = g?.workflows?.find((w) => w.name === 'check');
    const version = Array.isArray(asc?.versions) ? asc.versions[0] : null;
    const newestBuild = Array.isArray(asc?.builds) ? asc.builds[0] : null;

    const out = [h('div', { class: 'page-head' }, h('div', {}, h('h1', {}, 'Builds'),
      h('p', { class: 'lede' }, `The next build is ${b.next.next}.${g ? ` ${g.gate.ok ? 'Master is ready for TestFlight.' : g.gate.why}` : ''}`)))];
    out.push(h('div', { class: 'grid metrics' },
      metric('Next build', String(b.next.next), `${b.next.highest} is the highest, from ${b.next.from}`),
      metric('Check on master', check ? (check.status !== 'completed' ? 'Running' : check.conclusion === 'success' ? 'Passed' : 'Failed') : '–', g ? `${g.head.sha} · ${(g.head.subject ?? '').length > 38 ? `${g.head.subject.slice(0, 36)}…` : g.head.subject ?? ''}` : 'GitHub not reachable', { lit: check?.conclusion === 'failure' }),
      metric('Newest in TestFlight', newestBuild ? String(newestBuild.version) : g?.testflight?.[0] ? `#${g.testflight[0].number}` : '–', newestBuild ? `${word(newestBuild.processing === 'VALID' ? newestBuild.external ?? newestBuild.internal : newestBuild.processing)} · ${when(newestBuild.uploadedAt)}` : 'GitHub workflow run'),
      metric('App Store', version ? version.version : '–', version ? word(version.state) : asc ? 'no version' : 'needs an App Store Connect key'),
    ));

    // One-liner (36) and the build button (34).
    const line = h('pre', { class: 'output oneliner' }, b.oneLiner);
    out.push(section('Build on the Mac', 'Pulls master, runs the local check, and uploads only when it is green.',
      h('div', { class: 'glass card' }, line,
        h('div', { class: 'row-actions', style: { marginTop: '12px' } },
          h('button', { class: 'btn primary', type: 'button', onclick: () => navigator.clipboard?.writeText(b.oneLiner).then(() => toast('Copied')) }, 'Copy the line'),
          h('button', { class: 'btn', type: 'button', onclick: async () => {
            try { await call('builds/used', { method: 'POST', body: { build: b.next.next } }); toast(`Build ${b.next.next} marked as used`); refresh(); } catch { toast('That did not work'); }
          } }, `Mark ${b.next.next} as used`),
          me.role === 'owner' && b.canDispatch ? h('button', { class: 'btn', type: 'button', disabled: !g?.gate?.ok, title: g?.gate?.ok ? null : g?.gate?.why, onclick: async (e) => {
            const notes = await ask(`Build TestFlight from ${g.head.sha}?`, 'What is in this build (for "What to Test")', { value: g.head.subject ?? '', maxlength: 300 });
            if (notes == null) return;
            e.currentTarget.disabled = true;
            try { await call('builds/testflight', { method: 'POST', body: { notes } }); toast('Started on GitHub. It uploads when the run finishes.'); refresh(); }
            catch (x) { toast(x.data?.why ?? (x.message === 'no_token' ? 'The server has no GitHub token.' : 'That did not work')); e.currentTarget.disabled = false; }
          } }, 'Build on GitHub instead') : null),
        me.role === 'owner' && !b.canDispatch ? h('p', { class: 'faint small', style: { marginTop: '10px' } }, 'A "Build on GitHub" button appears once the server has a GITHUB_TOKEN that may start workflows.') : null)));

    // GitHub Actions (33).
    out.push(section('GitHub Actions', `The newest run of each workflow on master in ${b.repo}.`,
      g ? h('div', { class: 'glass card flush' }, h('div', { class: 'table-wrap' }, h('table', {},
        h('thead', {}, h('tr', {}, h('th', {}, 'Workflow'), h('th', {}, 'Result'), h('th', {}, 'Commit'), h('th', { class: 'hide-phone' }, 'Took'), h('th', {}, 'When'))),
        h('tbody', {}, g.workflows.map((w) => h('tr', {},
          h('td', {}, h('a', { href: w.url, target: '_blank', rel: 'noopener' }, w.name)), h('td', {}, result(w.conclusion, w.status)),
          h('td', {}, h('span', { class: 'mono' }, w.sha), h('span', { class: 'faint small hide-phone' }, ` ${w.title && w.title.length > 60 ? `${w.title.slice(0, 58)}…` : w.title ?? ''}`)), h('td', { class: 'hide-phone' }, mins(w.seconds)), h('td', { class: 'faint' }, when(w.at))))))),
        g.failedJobs?.length ? h('p', { class: 'muted small pad' }, `Failed on the newest commit: ${g.failedJobs.filter((j) => j.conclusion === 'failure').map((j) => j.name).join(', ')}.`) : null)
        : h('p', { class: 'muted small' }, 'GitHub did not answer. It is asked again in 3 minutes.')));

    // TestFlight (29) and the submission (30).
    if (!asc) {
      out.push(section('TestFlight and the App Store', null, h('p', { class: 'muted small' },
        'Builds, review status, tester crashes and App Store reviews appear here once the server has a read-only App Store Connect key (ASC_KEY_ID, ASC_ISSUER_ID, ASC_PRIVATE_KEY).'),
        g?.testflight?.length ? h('div', { class: 'glass card flush', style: { marginTop: '12px' } }, h('h3', { class: 'sub pad' }, 'TestFlight runs on GitHub'), h('div', { class: 'table-wrap' }, h('table', {},
          h('tbody', {}, g.testflight.map((r) => h('tr', {}, h('td', {}, h('a', { href: r.url, target: '_blank', rel: 'noopener' }, `#${r.number}`)), h('td', {}, result(r.conclusion, r.status)), h('td', { class: 'mono' }, r.sha), h('td', { class: 'faint' }, when(r.at)))))))) : null));
    } else {
      const err = (x) => h('p', { class: 'muted small pad' }, `App Store Connect: ${x.error}.`);
      out.push(section('TestFlight', 'The newest uploads and where each stands.',
        h('div', { class: 'glass card flush' }, asc.builds?.error ? err(asc.builds) : h('div', { class: 'table-wrap' }, h('table', {},
          h('thead', {}, h('tr', {}, h('th', {}, 'Build'), h('th', {}, 'Processing'), h('th', {}, 'Your team'), h('th', {}, 'Outside testers'), h('th', {}, 'Uploaded'))),
          h('tbody', {}, asc.builds.map((x) => h('tr', {}, h('td', {}, h('b', {}, x.version), x.expired ? h('span', { class: 'pill tiny' }, 'expired') : null),
            h('td', {}, word(x.processing)), h('td', {}, word(x.internal)), h('td', {}, word(x.external)), h('td', { class: 'faint' }, when(x.uploadedAt))))))))));
      if (Array.isArray(asc.versions) && asc.versions.length) {
        out.push(section('App Store submission', null, h('div', { class: 'glass card' }, h('dl', { class: 'kv' },
          asc.versions.flatMap((v) => [h('dt', {}, `Version ${v.version}`), h('dd', {}, word(v.state))])))));
      }

      // Crashes (32).
      out.push(section('Crashes from testers', 'Sent from TestFlight. Device, system and build only — never who.',
        asc.crashes?.error ? err(asc.crashes) : asc.crashes.length ? h('div', { class: 'jobs' }, asc.crashes.map((c) => {
          const box = h('div');
          return h('details', { class: 'job glass card', ontoggle: async (e) => {
            if (!e.currentTarget.open || box.childElementCount) return;
            box.append(h('p', { class: 'muted small' }, 'Loading the log…'));
            try { const r = await call(`builds/crash/${encodeURIComponent(c.id)}`); box.replaceChildren(h('pre', { class: 'output tall' }, r.log || 'Apple sent no log text.')); }
            catch { box.replaceChildren(h('p', { class: 'muted small' }, 'The log could not be loaded.')); }
          } }, h('summary', {}, h('b', {}, `Build ${c.build ?? '?'}`), ` · ${[c.device, c.os].filter(Boolean).join(' · ')}${c.uptimeSec != null ? ` · after ${mins(c.uptimeSec)}` : ''} · ${when(c.at)}`), box);
        })) : h('p', { class: 'muted small' }, 'No crashes sent.')));

      // Reviews (31).
      out.push(section('App Store reviews', 'Newest first, without the reviewer\'s name.',
        asc.reviews?.error ? err(asc.reviews) : asc.reviews.length ? h('div', { class: 'jobs' }, asc.reviews.map((r) => h('div', { class: 'glass card' },
          h('div', { class: 'row-actions' }, h('b', { 'aria-label': `${r.rating} of 5 stars` }, '★'.repeat(r.rating) + '☆'.repeat(5 - r.rating)), h('span', { class: 'faint small' }, `${r.territory ?? ''} · ${when(r.at)}`)),
          r.title ? h('p', {}, h('b', {}, r.title)) : null, r.body ? h('p', { class: 'muted' }, r.body) : null)))
          : h('p', { class: 'muted small' }, 'No reviews yet.')));
    }

    // What's new (37).
    const nextRelease = b.whatsNew.find((r) => r.build > b.next.highest && r.build <= b.next.next);
    out.push(section('What\'s new', nextRelease ? `Build ${b.next.next} shows this sheet once after the update.` : `Build ${b.next.next} adds nothing new: people who update see no sheet. The newest entry is for build ${b.whatsNew[0]?.build ?? '–'}.`,
      b.whatsNew.length ? h('div', { class: 'jobs' }, b.whatsNew.slice(0, 3).map((r) => h('div', { class: 'glass card' },
        h('h3', { class: 'sub' }, `From build ${r.build}`),
        h('ul', { class: 'whats' }, r.items.slice(0, 5).map((i) => h('li', {}, h('b', {}, i.title), h('span', { class: 'muted' }, i.detail)))))))
        : h('p', { class: 'muted small' }, 'WhatsNew.swift could not be read from GitHub.')));
    return out;
  },

  async server() {
    const [d, o] = await Promise.all([call('server'), call('ops').catch(() => null)]);
    const out = [h('div', { class: 'page-head' }, h('div', {}, h('h1', {}, 'Server'),
      h('p', { class: 'lede' }, o?.problems?.length ? `${o.problems.length} ${o.problems.length === 1 ? 'thing needs' : 'things need'} a look.` : `Version ${d.version}, up ${duration(d.uptimeSec)}. Everything looks fine.`)))];
    if (o?.problems?.length) {
      out.push(h('div', { class: 'problems' }, o.problems.map((p) => h('div', { class: 'problem glass' },
        h('span', { class: 'warn-dot', 'aria-hidden': 'true' }), h('div', {}, h('b', {}, p.title), h('p', { class: 'muted small' }, p.detail))))));
    }
    const host = o?.host;
    const up = o?.uptime;
    const newestBackup = host?.backups?.files?.[0];
    const rootDisk = host?.disk?.find((x) => x.mount === '/') ?? host?.disk?.[0];
    const sinceS = (t) => {
      if (!t) return '–';
      const sec = Math.max(60, Date.now() / 1000 - t);
      return sec < 3600 ? `${Math.round(sec / 60)} min` : sec < 172_800 ? `${Math.round(sec / 3600)} h` : `${Math.round(sec / 86_400)} d`;
    };
    out.push(h('div', { class: 'grid metrics' },
      metric('Uptime, 30 days', up?.percent == null ? '–' : (up.percent * 100).toFixed(up.percent === 1 ? 0 : 2), up?.lastDown ? `last down ${when(up.lastDown)}` : `${fmt(up?.checks ?? 0)} checks, never down`, { unit: up?.percent == null ? null : '%' }),
      metric('Answer time', up?.lastCheck?.ms == null ? '–' : fmt(up.lastCheck.ms), 'health check, now', { unit: up?.lastCheck?.ms == null ? null : 'ms' }),
      metric('Last backup', newestBackup ? sinceS(newestBackup.at) : '–', newestBackup ? `${bytes(newestBackup.size)} · ${host.backups.offsite ? 'also offsite' : 'only on this server'}` : 'no report yet', { lit: !newestBackup || Date.now() / 1000 - newestBackup.at > 26 * 3600 }),
      metric('Disk', rootDisk ? Math.round((rootDisk.used / rootDisk.size) * 100) : '–', rootDisk ? `${bytes(rootDisk.free)} free` : 'no report yet', { unit: rootDisk ? '%' : null, lit: rootDisk && rootDisk.used / rootDisk.size >= 0.9 }),
    ));
    if (!host) out.push(h('p', { class: 'muted small section' }, 'The server sends its facts every 15 minutes (uptime cron). They appear here after the first report.'));

    // Uptime history (57): 30 days as a strip, the last 24 hours' answer times as a line.
    if (up) {
      out.push(section('Uptime', 'Checked from this server every 5 minutes, and from GitHub every 15.',
        h('div', { class: 'glass card' },
          h('div', { class: 'strip', role: 'img', 'aria-label': 'Last 30 days' }, up.days.map((x) => h('span', {
            class: `cell ${!x.checks ? 'none' : x.up === x.checks ? 'ok' : x.up / x.checks >= 0.98 ? 'dip' : 'bad'}`,
            title: `${shortDay(x.day)}: ${x.checks ? `${Math.round((x.up / x.checks) * 1000) / 10} % of ${x.checks} checks` : 'no checks'}`,
          }))),
          h('div', { class: 'strip-labels faint small' }, h('span', {}, shortDay(up.days[0].day)), h('span', {}, 'today')),
          up.hours.some((x) => x.ms != null)
            ? [h('h3', { class: 'sub' }, 'Answer time, last 24 hours'), lineChart([{ name: 'ms', values: up.hours.map((x) => x.ms ?? 0) }], { height: 150, labels: ['24 h ago', 'now'] })]
            : null)));
    }

    // Requests (60), errors as codes (59), rate limits (61).
    const rq = o?.requests;
    if (rq) {
      const cur = rq.current;
      const slow = [...(cur?.routes ?? []), ...(rq.previous?.routes ?? [])].sort((a, b) => b.avgMs - a.avgMs).slice(0, 8);
      const limits = Object.entries({ ...(rq.previous?.limits ?? {}), ...(cur?.limits ?? {}) });
      out.push(section('Requests', `Since the API started ${when(rq.startedAt)}: ${fmt(rq.since.total)} requests, ${fmt(rq.since.errors)} server errors, ${fmt(rq.since.limits)} slowed by the rate limit.`,
        h('div', { class: 'grid metrics' },
          metric('This hour', fmt(cur?.total ?? 0), `${cur?.byStatus['4xx'] ?? 0} refused · ${cur?.byStatus['5xx'] ?? 0} errors`, { lit: (cur?.byStatus['5xx'] ?? 0) > 0 }),
          metric('Hour before', fmt(rq.previous?.total ?? 0), rq.previous ? `${rq.previous.byStatus['5xx']} errors` : 'not yet'),
          metric('Rate limit', fmt(limits.reduce((a, [, n]) => a + n, 0)), limits.length ? limits.map(([k, n]) => `${k} ${n}`).join(' · ') : 'nobody hit it'),
          metric('Via Cloudflare', cur?.total ? Math.round((cur.proxied / cur.total) * 100) : '–', Object.entries(cur?.colos ?? {}).sort((a, b) => b[1] - a[1]).slice(0, 3).map(([k, n]) => `${k} ${n}`).join(' · ') || 'edge data centres', { unit: cur?.total ? '%' : null })),
        rq.history?.length > 1 ? h('div', { class: 'glass card' }, h('h3', { class: 'sub' }, 'Per hour, 7 days'),
          lineChart([{ name: 'requests', values: rq.history.map((x) => x.total) }, { name: 'errors', values: rq.history.map((x) => x.errors) }], { height: 160, labels: [when(rq.history[0].at), 'now'] }),
          h('div', { class: 'legend' }, h('span', {}, h('i', { class: 'key' }), 'Requests'), h('span', {}, h('i', { class: 'key second' }), 'Server errors'))) : null,
        h('div', { class: 'grid two' },
          h('div', { class: 'glass card flush' }, h('h3', { class: 'sub pad' }, 'Slowest routes'),
            slow.length ? h('div', { class: 'table-wrap' }, h('table', {}, h('thead', {}, h('tr', {}, h('th', {}, 'Route'), h('th', {}, 'Avg'), h('th', {}, 'Max'), h('th', {}, 'Calls'))),
              h('tbody', {}, slow.map((r) => h('tr', {}, h('td', { class: 'mono' }, r.route), h('td', {}, `${r.avgMs} ms`), h('td', {}, `${r.maxMs} ms`), h('td', {}, fmt(r.n)))))))
              : h('p', { class: 'muted small pad' }, 'No requests yet.')),
          h('div', { class: 'glass card flush' }, h('h3', { class: 'sub pad' }, 'Server errors'),
            rq.errors.length ? h('div', { class: 'table-wrap' }, h('table', {}, h('thead', {}, h('tr', {}, h('th', {}, 'When'), h('th', {}, 'Route'), h('th', {}, 'Code'))),
              h('tbody', {}, rq.errors.slice(0, 12).map((e) => h('tr', {}, h('td', {}, when(e.at)), h('td', { class: 'mono' }, e.route), h('td', { class: 'mono' }, `${e.status}${e.code ? ` ${e.code}` : ''}`))))))
              : h('p', { class: 'muted small pad' }, 'None since the API started. Only codes are kept, never messages or data.')))));
    }

    // Backups (58), restore test, scheduled jobs (68), parent email delivery (69).
    if (host) {
      const ago = (t) => (t ? `${sinceS(t)} ago` : 'never');
      const pm = host.parentMail ?? {};
      const mailDays = Object.entries(pm.days ?? {});
      out.push(section('Backups and scheduled jobs', null,
        h('div', { class: 'grid two' },
          h('div', { class: 'glass card' }, h('h3', { class: 'sub' }, 'Nightly backups'),
            h('p', { class: 'muted small' }, host.backups.offsite ? 'Encrypted, kept 14 days here and 30 days offsite.' : 'Encrypted, kept 14 days here. Offsite copy not set up.'),
            h('dl', { class: 'kv' }, ...host.backups.files.slice(0, 5).flatMap((f) => [h('dt', {}, new Date(f.at * 1000).toLocaleString('en-GB', { day: 'numeric', month: 'short', hour: '2-digit', minute: '2-digit' })), h('dd', {}, bytes(f.size))])),
            h('h3', { class: 'sub' }, 'Weekly restore test'),
            h('p', { class: 'small' }, host.backups.restoreTest?.at(-1) ?? 'Not run yet.')),
          h('div', { class: 'glass card' }, h('h3', { class: 'sub' }, 'Last runs'),
            h('dl', { class: 'kv' },
              h('dt', {}, 'Uptime check'), h('dd', {}, ago(host.cron?.uptime)),
              h('dt', {}, 'Parent and team mail'), h('dd', {}, `${ago(host.cron?.parentEmails)}${pm.lastRun ? ` · ${pm.lastRun.status === 'ok' ? `${pm.lastRun.sent} sent` : 'failed'}` : ''}`),
              h('dt', {}, 'Backup'), h('dd', {}, ago(host.cron?.backup)),
              h('dt', {}, 'Restore test'), h('dd', {}, ago(host.cron?.restoreTest)),
              h('dt', {}, 'Mail queue'), h('dd', {}, pm.queue ? `${pm.queue} waiting` : 'empty')),
            mailDays.length ? [h('h3', { class: 'sub' }, 'Mails sent per day'), lineChart([{ name: 'mails', values: mailDays.map(([, k]) => Object.values(k).reduce((a, b) => a + b, 0)) }], { height: 120, labels: [shortDay(mailDays[0][0]), shortDay(mailDays.at(-1)[0])] })] : null))));

      // Containers (62), disk (63), certificates (64).
      out.push(section('Machine', `Reported ${when(host.at ? new Date(host.at * 1000).toISOString() : null)}. Load ${host.load?.map((l) => l.toFixed(2)).join(' · ') ?? '–'}.`,
        h('div', { class: 'grid two' },
          h('div', { class: 'glass card flush' }, h('h3', { class: 'sub pad' }, 'Containers'),
            h('div', { class: 'table-wrap' }, h('table', {}, h('thead', {}, h('tr', {}, h('th', {}, 'Name'), h('th', {}, 'State'), h('th', {}, 'Memory'), h('th', {}, 'Restarts'))),
              h('tbody', {}, (host.containers ?? []).map((c) => h('tr', {}, h('td', { class: 'mono' }, c.name.replace('student-athlete-', '')),
                h('td', {}, h('span', { class: `pill${c.state === 'running' ? ' ok' : ' bad'}` }, c.state), h('div', { class: 'faint small' }, c.status)),
                h('td', {}, c.mem?.split(' / ')[0] ?? '–', c.cpu ? h('div', { class: 'faint small' }, `CPU ${c.cpu}`) : null), h('td', {}, c.restarts ?? '–'))))))),
          h('div', { class: 'glass card' }, h('h3', { class: 'sub' }, 'Disks'),
            (host.disk ?? []).map((x) => h('div', { class: 'share' }, h('span', { class: 'mono' }, x.mount),
              h('div', { class: 'bar' }, h('i', { style: { width: `${Math.round((x.used / x.size) * 100)}%` } })), h('span', {}, `${Math.round((x.used / x.size) * 100)} %`))),
            h('h3', { class: 'sub' }, 'Certificates'),
            h('dl', { class: 'kv' }, ...(host.certs ?? []).flatMap((c) => [h('dt', {}, c.host), h('dd', {}, c.notAfter ? `${c.issuer ?? ''} · until ${new Date(Date.parse(c.notAfter)).toLocaleDateString('en-GB', { day: 'numeric', month: 'short', year: 'numeric' })}` : 'not readable')]))))));
    }

    // What runs vs GitHub (71), the outside check (70), Cloudflare (65), the website button (66).
    if (o) {
      const gh = o.github ?? {};
      const dep = host?.deployed;
      const runs = gh.outside?.runs ?? [];
      out.push(section('Code and outside view', null,
        h('div', { class: 'grid two' },
          h('div', { class: 'glass card' }, h('h3', { class: 'sub' }, 'What is running'),
            h('dl', { class: 'kv' },
              h('dt', {}, 'On this server'), h('dd', {}, dep?.commit ? [h('span', { class: 'mono' }, dep.commit.slice(0, 7)), ` ${dep.subject ?? ''}`] : '–'),
              h('dt', {}, 'Built'), h('dd', {}, dep?.containerCreated ? when(dep.containerCreated) : '–'),
              h('dt', {}, 'GitHub master'), h('dd', {}, gh.master ? [h('a', { href: gh.master.url, target: '_blank', rel: 'noopener', class: 'mono' }, gh.master.sha.slice(0, 7)), ` ${gh.master.subject}`] : 'not reachable')),
            gh.behind == null ? null : h('p', { class: `small ${gh.behind ? 'warn' : 'muted'}` }, gh.behind ? 'The server runs a different commit than GitHub master.' : 'The server runs GitHub master.')),
          h('div', { class: 'glass card' }, h('h3', { class: 'sub' }, 'Checked from outside'),
            h('p', { class: 'muted small' }, 'GitHub opens the API and the website every 15 minutes.'),
            runs.length ? h('div', { class: 'strip runs', role: 'img', 'aria-label': 'Last outside checks' }, runs.slice(0, 30).reverse().map((r) => h('a', {
              class: `cell ${r.conclusion === 'success' ? 'ok' : r.conclusion === 'failure' ? 'bad' : 'none'}`, href: r.url, target: '_blank', rel: 'noopener', title: `${when(r.at)}: ${r.conclusion ?? r.status}`,
            }))) : h('p', { class: 'small' }, 'GitHub not reachable right now.'),
            runs[0] ? h('p', { class: 'small' }, `Last: ${runs[0].conclusion ?? runs[0].status}, ${when(runs[0].at)}.`) : null)),
        o.cloudflare?.length ? h('div', { class: 'glass card' }, h('h3', { class: 'sub' }, 'Cloudflare, 7 days'),
          lineChart([{ name: 'requests', values: o.cloudflare.map((x) => x.requests) }, { name: 'from cache', values: o.cloudflare.map((x) => x.cached) }], { height: 150, labels: [shortDay(o.cloudflare[0].day), shortDay(o.cloudflare.at(-1).day)] }),
          h('p', { class: 'muted small' }, `${fmt(o.cloudflare.reduce((a, x) => a + x.threats, 0))} threats blocked · ${bytes(o.cloudflare.reduce((a, x) => a + x.bytes, 0))} served.`))
          : h('p', { class: 'muted small' }, 'Cloudflare totals appear once CLOUDFLARE_API_TOKEN and CLOUDFLARE_ZONE_ID are in the server\'s env (read-only analytics token).')));

      const busy = (o.jobs ?? []).some((j) => j.kind === 'website-deploy' && ['queued', 'running'].includes(j.status));
      out.push(section('Website', 'Builds the site from the server\'s copy of master and publishes it. Picked up within 5 minutes.',
        h('div', { class: 'glass card' },
          me.role === 'owner' ? h('button', { class: 'btn primary', type: 'button', disabled: busy, onclick: async (e) => {
            e.currentTarget.disabled = true;
            try { await call('ops/jobs', { method: 'POST', body: { kind: 'website-deploy' } }); toast('Asked. The server deploys within 5 minutes.'); refresh(); }
            catch (x) { toast(x.message === 'busy' ? 'A deploy is already waiting.' : 'That did not work'); e.currentTarget.disabled = false; }
          } }, busy ? 'Deploy waiting…' : 'Deploy the website') : h('p', { class: 'muted small' }, 'Only owners can deploy.'),
          (o.jobs ?? []).length ? h('div', { class: 'jobs' }, o.jobs.slice(0, 5).map((j) => h('details', { class: 'job' },
            h('summary', {}, h('span', { class: `pill${j.status === 'done' ? ' ok' : j.status === 'failed' ? ' bad' : ''}` }, j.status), ` ${j.label} · ${j.by} · ${when(j.createdAt)}`),
            j.output ? h('pre', { class: 'output' }, j.output) : h('p', { class: 'muted small' }, 'No output yet.')))) : null)));
    }

    out.push(section('API', null, h('div', { class: 'grid metrics' },
      metric('Up', duration(d.uptimeSec)), metric('Memory', fmt(d.memoryMb), `heap ${d.heapMb} MB`, { unit: 'MB' }),
      metric('Load', d.load[0].toFixed(2), `${d.cpus} cores · 5 min ${d.load[1].toFixed(2)}`), metric('Database', bytes(d.database.bytes))),
      h('div', { class: 'grid two' },
        h('div', { class: 'glass card' }, h('h3', { class: 'sub' }, 'Versions'), h('dl', { class: 'kv' },
          h('dt', {}, 'API'), h('dd', { class: 'mono' }, d.version), h('dt', {}, 'Node'), h('dd', { class: 'mono' }, d.node),
          h('dt', {}, 'Last migration'), h('dd', { class: 'mono' }, d.database.lastMigration ?? '–'))),
        h('div', { class: 'glass card' }, h('h3', { class: 'sub' }, 'Rows'), h('dl', { class: 'kv' },
          ...Object.entries({ Athletes: d.database.rows.athletes, Workouts: d.database.rows.sessions, Sets: d.database.rows.sets, 'Check-ins': d.database.rows.checkIns, 'Synced settings': d.database.rows.syncedStates })
            .flatMap(([k, v]) => [h('dt', {}, k), h('dd', {}, fmt(v))]))))));
    return out;
  },

  async people() {
    const d = await call('people');
    const result = h('div');
    const patch = async (u, body, done) => {
      try {
        const r = await call(`people/${u.id}`, { method: 'PATCH', body });
        if (r.password) showSecret(result, `${u.name}'s one-time password`, r.password);
        toast(done);
        if (!r.password) refresh();
      } catch (x) { if (x.message !== 'signed_out') toast(x.message === 'last_owner' ? 'There must stay one owner who can sign in.' : 'That did not work'); }
    };
    const rows = d.people.map((u) => h('tr', {},
      h('td', {}, h('b', {}, u.name), h('div', { class: 'faint small' }, u.username)),
      h('td', {}, u.id === d.you ? h('span', { class: 'pill' }, u.role) : h('select', { 'aria-label': `Role of ${u.name}`, onchange: (e) => patch(u, { role: e.target.value }, 'Role changed') },
        d.roles.map((r) => h('option', { value: r, selected: r === u.role }, r)))),
      h('td', { class: 'small muted' }, u.disabled ? 'Off' : u.mustChange ? 'Waiting for first sign-in' : `Signed in ${when(u.lastLoginAt)}`, h('div', {}, u.twoFactor ? 'Two-factor on' : 'Password only')),
      h('td', {}, u.id === d.you ? null : h('div', { class: 'row-actions' },
        h('button', { class: 'btn small', onclick: () => patch(u, { resetPassword: true }, 'New password made') }, 'New password'),
        u.twoFactor ? h('button', { class: 'btn small', onclick: () => { if (confirm(`Reset ${u.name}'s two-factor and passkeys? Use this when their phone is lost.`)) patch(u, { resetTwoFactor: true }, 'Two-factor reset'); } }, 'Reset two-factor') : null,
        h('button', { class: `btn small${u.disabled ? '' : ' danger'}`, onclick: () => patch(u, { disabled: !u.disabled }, u.disabled ? 'Turned on' : 'Turned off') }, u.disabled ? 'Turn on' : 'Turn off')))));
    const name = h('input', { id: 'pn', required: true, maxlength: '60' });
    const username = h('input', { id: 'pu', required: true, pattern: '[a-z0-9._\\-]{2,32}', autocapitalize: 'none', spellcheck: 'false' });
    const role = h('select', { id: 'pr' }, d.roles.map((r) => h('option', { value: r, selected: r === 'admin' }, r)));
    const form = h('form', { class: 'glass card', onsubmit: async (e) => {
      e.preventDefault();
      try {
        const r = await call('people', { method: 'POST', body: { name: name.value, username: username.value.toLowerCase(), role: role.value } });
        showSecret(result, `${r.user.name}'s one-time password`, r.password);
        form.reset();
      } catch (x) { if (x.message !== 'signed_out') toast(x.message === 'taken' ? 'That name is taken' : 'Use 2–32 letters, numbers, dots or dashes'); }
    } }, h('h2', {}, 'Add someone'), h('p', { class: 'muted small' }, 'Owner: everything. Admin: works the inbox. Viewer: reads.'),
    h('div', { class: 'form-row' }, h('div', {}, h('label', { for: 'pn' }, 'Name'), name), h('div', {}, h('label', { for: 'pu' }, 'Sign-in name'), username),
      h('div', {}, h('label', { for: 'pr' }, 'Role'), role), h('button', { class: 'btn primary', type: 'submit' }, 'Add')));
    return [
      h('div', { class: 'page-head' }, h('div', {}, h('h1', {}, 'People'), h('p', { class: 'lede' }, 'Who can sign in here. A new login starts with a one-time password.'))),
      h('div', { class: 'glass' }, h('table', {}, h('thead', {}, h('tr', {}, h('th', {}, 'Person'), h('th', {}, 'Role'), h('th', {}, 'Status'), h('th', {}, ''))), h('tbody', {}, rows))),
      h('div', { class: 'section' }, form), result,
    ];
  },

  async alerts() {
    const d = await call('me/alerts');
    alertPrefs = d.prefs;
    const sub = await currentSubscription().catch(() => null);
    const here = sub && d.push.devices.some((x) => x.endpoint === sub.endpoint);
    const save = async (body, done = 'Saved') => {
      try { alertPrefs = (await call('me/alerts', { method: 'POST', body })).prefs; toast(done); refresh(); } catch (x) { if (x.message !== 'signed_out') toast('That did not save'); }
    };
    const act = async (fn, done) => { try { await fn(); if (done) toast(done); refresh(); } catch (x) {
      toast(x.message === 'blocked' ? { title: 'Alerts are blocked', detail: 'Allow notifications for this site in the browser or phone settings.', ms: 5000 } : ERR[x.message] ?? 'That did not work');
    } };

    let pushBody;
    if (!pushWorks()) {
      pushBody = isIos() && !standalone()
        ? [h('p', { class: 'muted small' }, 'On iPhone, push needs the panel on your Home Screen: tap Share, then "Add to Home Screen", open ATHLE Admin from there and come back to this page.')]
        : [h('p', { class: 'muted small' }, 'This browser can\'t get push alerts. Safari, Chrome, Edge and Firefox can.')];
    } else {
      pushBody = [
        h('p', { class: 'muted small' }, here ? 'On for this device. Alerts arrive even when the panel is closed.' : 'Alerts on this device even when the panel is closed.'),
        h('div', { class: 'row-actions' },
          here ? h('button', { class: 'btn small', onclick: () => act(() => call('me/push/test', { method: 'POST' }), 'Test sent') }, 'Send a test')
            : h('button', { class: 'btn primary', onclick: () => act(() => turnOnPush(d.push.publicKey), 'Push is on for this device') }, 'Turn on push here'),
          here ? h('button', { class: 'btn small', onclick: () => act(turnOffPush, 'Push is off for this device') }, 'Turn off here') : null),
      ];
    }
    const others = d.push.devices.filter((x) => x.endpoint !== sub?.endpoint);

    const hours = (sel) => h('select', { id: sel.id }, Array.from({ length: 24 }, (_, i) => h('option', { value: i, selected: sel.value === i }, `${String(i).padStart(2, '0')}:00`)));
    const q = d.prefs.quiet;
    const from = hours({ id: 'qf', value: q?.from ?? 22 });
    const to = hours({ id: 'qt', value: q?.to ?? 7 });
    const tz = Intl.DateTimeFormat().resolvedOptions().timeZone || 'UTC';

    const row = (k) => {
      const p = d.prefs.kinds[k.id];
      const box = (channel, disabled) => h('input', {
        type: 'checkbox', checked: p[channel], disabled, 'aria-label': `${k.label}: ${channel}`,
        onchange: (e) => save({ kinds: { [k.id]: { [channel]: e.target.checked } } }),
      });
      return h('tr', {}, h('td', {}, k.label), h('td', { class: 'center' }, box('push', false)), h('td', { class: 'center' }, box('mail', !d.email)));
    };

    return [
      h('div', { class: 'page-head' }, h('div', {}, h('h1', {}, 'Alerts'), h('p', { class: 'lede' }, 'What reaches you, where, and when it stays quiet.'))),
      h('div', { class: 'grid two' },
        h('div', { class: 'glass card' }, h('h2', {}, 'Push'), ...pushBody,
          others.length ? h('dl', { class: 'kv', style: { marginTop: '14px' } }, ...others.flatMap((x) => [h('dt', {}, x.label), h('dd', {}, x.lastSentAt ? `last alert ${when(x.lastSentAt)} ` : `added ${when(x.createdAt)} `,
            h('button', { class: 'linkish', onclick: () => act(() => call('me/push/remove', { method: 'POST', body: { endpoint: x.endpoint } }), 'Removed') }, 'Remove'))])) : null),
        h('div', { class: 'glass card' }, h('h2', {}, 'Quiet hours'),
          h('p', { class: 'muted small' }, q ? `No pushes ${String(q.from).padStart(2, '0')}:00–${String(q.to).padStart(2, '0')}:00 (${q.tz}). Mail still arrives.` : 'Off. Pushes come at any hour.'),
          h('div', { class: 'form-row' }, h('div', {}, h('label', { for: 'qf' }, 'From'), from), h('div', {}, h('label', { for: 'qt' }, 'To'), to),
            h('button', { class: 'btn', onclick: () => save({ quiet: { from: Number(from.value), to: Number(to.value), tz } }) }, q ? 'Change' : 'Turn on')),
          q ? h('button', { class: 'linkish', style: { marginTop: '10px' }, onclick: () => save({ quiet: null }, 'Quiet hours off') }, 'Turn off') : null)),
      section('What you get', d.email ? `Mail goes to ${d.email}.` : 'Add an email under Security to get mail too.',
        h('div', { class: 'glass' }, h('table', {}, h('thead', {}, h('tr', {}, h('th', {}, 'When'), h('th', { class: 'center' }, 'Push'), h('th', { class: 'center' }, 'Mail'))),
          h('tbody', {}, d.kinds.map(row))))),
      h('div', { class: 'grid two section' },
        h('div', { class: 'glass card' }, h('h2', {}, 'Sound'), h('p', { class: 'muted small' }, 'A short chime with a new toast while the panel is open, and sound with pushes.'),
          h('label', { class: 'switch' }, h('input', { type: 'checkbox', checked: d.prefs.sound, onchange: (e) => save({ sound: e.target.checked }) }), h('span', {}, 'Play a sound'))),
        h('div', { class: 'glass card' }, h('h2', {}, 'In this tab'), h('p', { class: 'muted small' }, 'A system alert when something comes in while this tab is in the background.'),
          h('label', { class: 'switch' }, h('input', { type: 'checkbox', checked: localStorage.getItem(NOTIFY_KEY) === 'on', onchange: toggleDesktop }), h('span', {}, 'Alerts from this tab')))),
    ];
  },

  async security() {
    const d = await call('me/security');
    const owner = me.role === 'owner' ? await call('security') : null;
    const act = async (fn, done) => { try { await fn(); if (done) toast(done); hold = false; refresh(); } catch (x) { if (!['signed_out'].includes(x.message)) toast(ERR[x.message] ?? 'That did not work'); } };
    const email = h('input', { id: 'em', type: 'email', value: d.email ?? '', placeholder: 'you@example.com', autocomplete: 'email' });

    const twoFactor = h('div', { class: 'glass card' }, h('h2', {}, 'Two-factor sign-in'),
      h('p', { class: 'muted small' }, d.twoFactor.enabled
        ? `On. ${d.twoFactor.recoveryLeft} recovery codes left.${d.twoFactor.required ? ' Required for everyone here.' : ''}`
        : 'Off. A code from your phone after the password keeps a stolen password useless.'),
      h('div', { class: 'row-actions' }, d.twoFactor.enabled ? [
        h('button', { class: 'btn small', onclick: async () => {
          const code = await ask('New recovery codes', 'A code from your authenticator app', { inputmode: 'numeric', autocomplete: 'one-time-code' });
          if (code) act(async () => renderRecovery((await call('me/recovery', { method: 'POST', body: { code } })).recoveryCodes));
        } }, 'New recovery codes'),
        d.twoFactor.required ? null : h('button', { class: 'btn small danger', onclick: async () => {
          const password = await ask('Turn off two-factor', 'Your password', { type: 'password', autocomplete: 'current-password' });
          if (password) act(() => call('me/totp/disable', { method: 'POST', body: { password } }), 'Two-factor is off');
        } }, 'Turn off'),
      ] : h('button', { class: 'btn primary', onclick: () => renderTwoFactorSetup(false) }, 'Turn on')));

    const passkeys = h('div', { class: 'glass card' }, h('h2', {}, 'Passkeys'),
      h('p', { class: 'muted small' }, 'Sign in with Face ID, Touch ID or your phone instead of the password and code. A passkey works on the address it was made on.'),
      d.passkeys.length ? h('dl', { class: 'kv' }, ...d.passkeys.flatMap((k) => [h('dt', {}, k.label), h('dd', {}, `added ${when(k.createdAt)}${k.lastUsedAt ? `, used ${when(k.lastUsedAt)}` : ''} `,
        h('button', { class: 'linkish', onclick: () => { if (confirm(`Remove the passkey "${k.label}"?`)) act(() => call(`me/passkeys/${encodeURIComponent(k.id)}`, { method: 'DELETE' }), 'Passkey removed'); } }, 'Remove'))])) : null,
      passkeysWork() ? h('div', { class: 'row-actions', style: { marginTop: '14px' } }, h('button', { class: 'btn small', onclick: () => act(addPasskey, 'Passkey added') }, 'Add a passkey'))
        : h('p', { class: 'small faint' }, 'This browser has no passkeys.'));

    const sessions = h('div', { class: 'glass' }, h('table', {}, h('thead', {}, h('tr', {}, h('th', {}, 'Session'), h('th', {}, 'Where'), h('th', {}, 'Last seen'), h('th', {}, ''))),
      h('tbody', {}, d.sessions.map((x) => h('tr', {},
        h('td', {}, h('b', {}, x.device), x.current ? h('span', { class: 'pill', style: { marginLeft: '8px' } }, 'this one') : null, h('div', { class: 'faint small' }, `via ${x.method ?? 'password'}`)),
        h('td', { class: 'small muted' }, [x.country, x.ip].filter(Boolean).join(' · ') || '–'),
        h('td', { class: 'small muted' }, when(x.lastSeenAt ?? x.createdAt)),
        h('td', {}, x.current ? null : h('button', { class: 'btn small', onclick: () => act(() => call(`me/sessions/${x.id}`, { method: 'DELETE' }), 'Signed out') }, 'Sign out')))))));

    const body = [
      h('div', { class: 'page-head' }, h('div', {}, h('h1', {}, 'Security'), h('p', { class: 'lede' }, 'Your sign-in, your devices, and who can get in.'))),
      h('div', { class: 'grid two' }, twoFactor, passkeys),
      section('Alerts by email', 'New-device sign-ins and urgent alerts go here. Optional.',
        h('form', { class: 'glass card form-row', onsubmit: (e) => { e.preventDefault(); act(() => call('me/email', { method: 'POST', body: { email: email.value } }), 'Saved'); } },
          h('div', {}, h('label', { for: 'em' }, 'Email'), email), h('button', { class: 'btn primary', type: 'submit' }, 'Save'))),
      h('section', { class: 'section' }, h('div', { class: 'section-head' }, h('div', {}, h('h2', {}, 'Your sessions'), h('p', { class: 'muted small' }, 'Each browser signed in as you. Sessions end after 12 hours.')),
        d.sessions.length > 1 ? h('button', { class: 'btn small', onclick: () => act(() => call('me/sessions/others', { method: 'POST' }), 'Signed out everywhere else') }, 'Sign out everywhere else') : null), sessions),
      section('Your devices', 'Browsers you have signed in from. A new one sends you an alert.',
        h('div', { class: 'glass list' }, d.devices.length ? d.devices.map((v) => h('div', { class: 'item' }, h('div', { class: 'top' }, h('b', {}, v.label), h('span', { class: 'faint small' }, `first ${when(v.firstSeenAt)} · last ${when(v.lastSeenAt)}`)))) : h('p', { class: 'empty' }, 'None yet.'))),
    ];
    if (owner) body.push(...ownerSecurity(owner, act));
    return body;
  },

  async activity() {
    const d = await call('activity');
    return [
      h('div', { class: 'page-head' }, h('div', {}, h('h1', {}, 'Activity'), h('p', { class: 'lede' }, 'What happened in the admin, newest first.'))),
      h('div', { class: 'glass list' }, d.activity.length ? d.activity.map((a) => h('div', { class: 'item' },
        h('div', { class: 'top' }, h('span', {}, h('b', {}, a.name), ` ${a.action}`), h('span', { class: 'faint small' }, when(a.at))))) : h('p', { class: 'empty' }, 'Nothing yet.')),
    ];
  },
};

function showSecret(where, title, secret) {
  hold = true; // keep it on screen until copied
  where.replaceChildren(h('div', { class: 'glass card section' }, h('h2', {}, title),
    h('p', { class: 'muted small' }, 'Shown once. Hand it over in person or in a private message; the first sign-in asks for a new one.'),
    h('div', { class: 'secret' }, secret),
    h('div', { class: 'row-actions', style: { marginTop: '14px' } },
      h('button', { class: 'btn small', onclick: () => navigator.clipboard?.writeText(secret).then(() => toast('Copied')) }, 'Copy'),
      h('button', { class: 'btn small', onclick: () => { hold = false; where.replaceChildren(); refresh(); } }, 'Done'))));
}

// ---------- live events (toasts, title count, optional system alerts) ----------
const PULSE_MS = 10_000;
const NOTIFY_KEY = 'athle-admin-notify';
let pulseAt = null;
let pulseTimer = null;
let unseen = 0;
const baseTitle = document.title;

function describe(e) {
  switch (e.type) {
    case 'athletes': return { title: e.n === 1 ? 'A new athlete joined' : `${e.n} new athletes joined`, href: '#athletes' };
    case 'report': return { title: 'New report', detail: `A ${e.kind} was reported. Look at it within 24 hours.`, href: '#inbox', tone: 'open' };
    case 'support': return { title: 'New support message', detail: 'From the support page', href: '#inbox', tone: 'open' };
    case 'consent': return { title: e.status === 'approved' ? 'A parent said yes' : 'A parent said no', detail: 'Parent consent' };
    case 'admin': return { title: e.name, detail: e.action, href: me?.role === 'owner' ? '#activity' : null };
    case 'deadline': return { title: e.n === 1 ? 'A report is close to 24 hours' : `${e.n} reports are close to 24 hours`, detail: 'Answer it in the inbox now.', href: '#inbox', tone: 'open', ms: 12_000 };
    default: return null;
  }
}

function setTitle() { document.title = unseen ? `(${unseen}) ${baseTitle}` : baseTitle; }

function systemAlert(t) {
  if (localStorage.getItem(NOTIFY_KEY) !== 'on' || !('Notification' in window) || Notification.permission !== 'granted') return;
  const n = new Notification(t.title, { body: t.detail ?? '', icon: '../dashboard/icon.png', tag: `athle-${t.title}` });
  n.onclick = () => { window.focus(); if (t.href) location.hash = t.href.slice(1); n.close(); };
}

async function pulse() {
  if (!me || me.mustChange) return;
  try {
    const q = new URLSearchParams({ view: current().id, ...(pulseAt ? { after: String(Date.parse(pulseAt)) } : {}) });
    const d = await call(`pulse?${q}`);
    const first = pulseAt == null;
    pulseAt = d.now;
    if (d.open) counts = d.open;
    const was = JSON.stringify(online);
    online = d.online ?? [];
    if (was !== JSON.stringify(online)) document.querySelector('.online')?.replaceWith(onlineList());
    if (first || !d.events.length) return;
    let chimed = false;
    for (const e of d.events) {
      const t = describe(e);
      if (!t) continue;
      toast(t);
      if (!chimed && alertPrefs?.sound !== false && e.type !== 'admin') { chime(); chimed = true; }
      if (document.visibilityState !== 'visible') { unseen += 1; systemAlert(t); }
    }
    setTitle();
    // The open view shows what just came in (not while someone types).
    if (!['INPUT', 'SELECT', 'TEXTAREA'].includes(document.activeElement?.tagName)) refresh();
  } catch { /* the next beat tries again */ }
}

function startPulse() {
  clearInterval(pulseTimer);
  pulseAt = null;
  pulse();
  pulseTimer = setInterval(pulse, PULSE_MS);
}
document.addEventListener('visibilitychange', () => {
  if (document.visibilityState === 'visible') { unseen = 0; setTitle(); }
});

async function toggleDesktop() {
  if (localStorage.getItem(NOTIFY_KEY) === 'on') {
    localStorage.removeItem(NOTIFY_KEY);
    toast('Tab alerts off');
  } else if (!('Notification' in window)) {
    toast({ title: 'This browser has no alerts', ms: 3200 });
  } else if ((await Notification.requestPermission()) === 'granted') {
    localStorage.setItem(NOTIFY_KEY, 'on');
    toast({ title: 'Tab alerts on', detail: 'You get one when something comes in while this tab is in the background.' });
  } else {
    toast({ title: 'Alerts are blocked', detail: 'Allow notifications for this site in the browser settings.', ms: 4200 });
  }
  refresh();
}

// Who else has the panel open right now, and where.
let online = [];
function onlineList() {
  const titleOf = (id) => VIEWS.find((v) => v.id === id)?.title ?? '';
  return h('div', { class: 'online', 'aria-live': 'polite' }, online.length
    ? [h('p', { class: 'nav-label' }, 'Here now'), ...online.map((p) => h('div', { class: 'person' }, h('span', { class: 'live-dot', 'aria-hidden': 'true' }), h('b', {}, p.name), p.view ? h('span', { class: 'faint' }, ` · ${titleOf(p.view)}`) : null))]
    : null);
}

// A short, quiet two-note chime for things that need a person (never for other admins' actions).
let audio = null;
function chime() {
  try {
    audio ??= new AudioContext();
    if (audio.state === 'suspended') return; // the browser needs a tap first
    const t = audio.currentTime;
    for (const [i, f] of [[0, 880], [1, 1318.5]]) {
      const o = audio.createOscillator();
      const g = audio.createGain();
      o.type = 'sine';
      o.frequency.value = f;
      g.gain.setValueAtTime(0, t + i * 0.09);
      g.gain.linearRampToValueAtTime(0.06, t + i * 0.09 + 0.015);
      g.gain.exponentialRampToValueAtTime(0.0001, t + i * 0.09 + 0.35);
      o.connect(g).connect(audio.destination);
      o.start(t + i * 0.09);
      o.stop(t + i * 0.09 + 0.4);
    }
  } catch { /* no sound, no problem */ }
}
addEventListener('pointerdown', () => { try { audio ??= new AudioContext(); audio.resume(); } catch { /* none */ } }, { once: true });

// ---------- push (works with the panel closed) ----------
let alertPrefs = null;
const pushWorks = () => 'serviceWorker' in navigator && 'PushManager' in window && 'Notification' in window;
const isIos = () => /iPhone|iPad/.test(navigator.userAgent);
const standalone = () => matchMedia('(display-mode: standalone)').matches || navigator.standalone === true;

async function pushRegistration() {
  return navigator.serviceWorker.register('sw.js', { scope: './' });
}
async function currentSubscription() {
  if (!pushWorks()) return null;
  const reg = await navigator.serviceWorker.getRegistration('./');
  return reg ? reg.pushManager.getSubscription() : null;
}
async function turnOnPush(publicKey) {
  if ((await Notification.requestPermission()) !== 'granted') throw new Error('blocked');
  const reg = await pushRegistration();
  await navigator.serviceWorker.ready;
  let sub = await reg.pushManager.getSubscription();
  if (!sub) sub = await reg.pushManager.subscribe({ userVisibleOnly: true, applicationServerKey: fromB64u(publicKey) });
  const label = navigator.userAgent.includes('iPhone') ? 'iPhone' : navigator.userAgent.includes('iPad') ? 'iPad' : navigator.userAgent.includes('Android') ? 'Android phone'
    : navigator.userAgent.includes('Mac') ? 'Mac' : navigator.userAgent.includes('Windows') ? 'Windows PC' : 'This browser';
  await call('me/push', { method: 'POST', body: { subscription: sub.toJSON(), label } });
}
async function turnOffPush() {
  const sub = await currentSubscription();
  if (sub) {
    await call('me/push/remove', { method: 'POST', body: { endpoint: sub.endpoint } });
    await sub.unsubscribe();
  }
}

// ---------- live ----------
let rendering = false;
let hold = false; // a one-time password is on screen: nothing redraws over it
async function refresh() {
  if (!me || rendering || hold) return;
  rendering = true;
  const view = current();
  try {
    const body = await RENDER[view.id]();
    const y = window.scrollY;
    const focused = document.activeElement?.id;
    app.replaceChildren(shell(view, body));
    window.scrollTo(0, y);
    if (focused) document.getElementById(focused)?.focus();
  } catch (x) {
    if (!['signed_out', 'must_change', 'must_two_factor'].includes(x.message)) toast('Could not load. Trying again.');
  } finally {
    rendering = false;
  }
}

function start() {
  clearInterval(timer);
  refresh();
  call('me/alerts').then((a) => { alertPrefs = a.prefs; }).catch(() => {});
  if (!pulseTimer) startPulse();
  // Live: refresh while the tab is visible and nobody is typing.
  timer = setInterval(() => {
    const typing = ['INPUT', 'SELECT', 'TEXTAREA'].includes(document.activeElement?.tagName);
    if (document.visibilityState === 'visible' && !typing) refresh();
  }, LIVE_MS);
}

if ('serviceWorker' in navigator) navigator.serviceWorker.register('sw.js', { scope: './' }).catch(() => {});
addEventListener('hashchange', () => { document.querySelector('dialog.more:not(.leaving)')?.remove(); if (me) { app.replaceChildren(shell(current(), h('div', { class: 'skeleton' }))); refresh(); } });
document.addEventListener('visibilitychange', () => { if (document.visibilityState === 'visible' && me) refresh(); });

(async () => {
  if (!localStorage.getItem(TOKEN_KEY)) {
    try {
      const o = await call('login/options');
      cloudflareOffered = Boolean(o.cloudflare);
      cloudflareRequired = Boolean(o.required);
    } catch { /* offline: password only */ }
    // Straight to the code screen when Cloudflare already knows the person — never signed in without the code.
    if (cloudflareOffered && !sessionStorage.getItem(SIGNED_OUT_KEY) && await cloudflareSignIn({ quiet: true })) return;
    renderLogin();
    return;
  }
  try {
    const m = await call('me');
    me = m.user;
    if (m.needsPassword) renderPassword(true);
    else if (m.needsTwoFactor) renderTwoFactorSetup(true);
    else start();
  } catch (x) {
    if (!['must_change', 'must_two_factor'].includes(x.message)) renderLogin();
  }
})();
