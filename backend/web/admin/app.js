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
  if (res.status === 401 && path !== 'login') { signOutLocal(); throw new Error('signed_out'); }
  if (res.status === 403 && data.error === 'must_change') { renderPassword(true); throw new Error('must_change'); }
  if (!res.ok) throw Object.assign(new Error(data.error || 'failed'), { status: res.status });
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

// ---------- sign in ----------
function mark() {
  return h('div', { class: 'mark' }, h('img', { src: '../dashboard/icon.png', alt: '' }),
    h('div', {}, h('span', { html: WORDMARK }), h('small', {}, 'Admin')));
}

function renderLogin(message = '') {
  const err = h('p', { class: 'err', role: 'alert' }, message);
  const user = h('input', { id: 'u', autocomplete: 'username', required: true, autocapitalize: 'none', spellcheck: 'false' });
  const pw = h('input', { id: 'p', type: 'password', autocomplete: 'current-password', required: true });
  const btn = h('button', { class: 'btn primary', type: 'submit' }, 'Sign in');
  const form = h('form', { class: 'login-card glass', onsubmit: async (e) => {
    e.preventDefault();
    btn.disabled = true; err.textContent = '';
    try {
      const r = await call('login', { method: 'POST', body: { username: user.value, password: pw.value } });
      localStorage.setItem(TOKEN_KEY, r.token);
      me = r.user;
      if (me.mustChange) renderPassword(true); else start();
    } catch (x) {
      err.textContent = x.message === 'too_many' ? 'Too many tries. Wait 15 minutes.' : 'That name or password is wrong.';
      btn.disabled = false;
    }
  } }, mark(), h('h1', {}, 'Sign in'), h('label', { for: 'u' }, 'Name'), user, h('label', { for: 'p' }, 'Password'), pw, btn, err);
  app.replaceChildren(h('main', { class: 'login' }, form));
  user.focus();
}

function renderPassword(forced) {
  clearInterval(timer);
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
  { id: 'content', title: 'Content', group: 'App' },
  { id: 'server', title: 'Server', group: 'App' },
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
    h('div', { class: 'who' }, h('div', {}, h('b', {}, me.name), `${me.role[0].toUpperCase()}${me.role.slice(1)} · live`),
      h('div', { class: 'row-actions' },
        h('button', { class: 'linkish', type: 'button', onclick: () => renderPassword(false) }, 'Password'),
        h('button', { class: 'linkish', type: 'button', 'aria-pressed': String(localStorage.getItem(NOTIFY_KEY) === 'on'), onclick: toggleAlerts },
          localStorage.getItem(NOTIFY_KEY) === 'on' ? 'Alerts on' : 'Alerts off'),
        h('button', { class: 'linkish', type: 'button', onclick: logout }, 'Sign out'))));
  const tabs = h('nav', { class: 'tabs', 'aria-label': 'Admin' }, visibleViews().map((v) => {
    const n = v.badge?.() ?? 0;
    return h('a', { href: `#${v.id}`, class: v.id === view.id ? 'on' : null }, v.title, n ? h('span', { class: 'dotmark', 'aria-label': `${n} open` }) : null);
  }));
  const phoneHead = h('div', { class: 'phone-head' }, h('span', { html: WORDMARK }),
    h('button', { class: 'linkish', type: 'button', onclick: logout }, 'Sign out'));
  return h('div', { class: 'shell' }, side, h('main', { class: 'main', id: 'main' }, phoneHead, body), tabs);
}

async function logout() {
  try { await call('logout', { method: 'POST' }); } catch { /* signed out anyway */ }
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

// ---------- views ----------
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
        metric('Open in the inbox', fmt(open), `${d.inbox.reports} reports · ${d.inbox.support} messages`, { lit: open > 0, href: '#inbox' }),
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
    const d = await call('inbox');
    counts = { reports: d.reports.filter((r) => !r.handledAt).length, support: d.support.filter((m) => !m.handledAt).length };
    const canAct = ['owner', 'admin'].includes(me.role);
    const show = (x) => (inboxFilter === 'open' ? !x.handledAt : true);
    const act = async (path, body, done) => {
      try { await call(path, { method: 'POST', body }); toast(done); refresh(); } catch (x) { if (x.message !== 'signed_out') toast('That did not work'); }
    };
    const reports = d.reports.filter(show).map((r) => h('div', { class: `item${r.handledAt ? ' done' : ''}` },
      h('div', { class: 'top' }, h('div', { class: 'row-actions' },
        h('span', { class: `pill${r.handledAt ? '' : ' open'}` }, r.handledAt ? `${r.outcome === 'removed' ? 'Removed' : 'Kept'} by ${r.handledBy}` : 'Open'),
        h('span', { class: 'pill' }, r.kind), r.signedIn ? null : h('span', { class: 'pill' }, 'guest')), h('span', { class: 'faint small' }, when(r.createdAt))),
      r.workout ? h('p', { class: 'text' }, h('b', {}, r.workout.title), ` · ${r.workout.items} exercises${r.workout.sport ? ` · ${r.workout.sport}` : ''}`)
        : r.team ? h('p', { class: 'text' }, h('b', {}, r.team.name), ` · team of ${r.team.members}`)
        : h('p', { class: 'text mono' }, r.target, r.kind === 'workout' ? ' (no longer shared)' : ''),
      r.reason ? h('p', { class: 'text muted' }, `“${r.reason}”`) : null,
      canAct ? h('div', { class: 'row-actions' }, r.handledAt
        ? h('button', { class: 'btn small', onclick: () => act(`inbox/reports/${r.id}`, { action: 'reopen' }, 'Reopened') }, 'Reopen')
        : [h('button', { class: 'btn small', onclick: () => act(`inbox/reports/${r.id}`, { action: 'keep' }, 'Kept') }, 'Fine, keep it'),
          r.kind === 'workout' && r.workout ? h('button', { class: 'btn small danger', onclick: () => { if (confirm('Stop sharing this workout for everyone?')) act(`inbox/reports/${r.id}`, { action: 'remove' }, 'Removed'); } }, 'Stop sharing') : null]) : null));
    const support = d.support.filter(show).map((m) => h('div', { class: `item${m.handledAt ? ' done' : ''}` },
      h('div', { class: 'top' }, h('div', { class: 'row-actions' },
        h('span', { class: `pill${m.handledAt ? '' : ' open'}` }, m.handledAt ? `Done by ${m.handledBy}` : 'Open'),
        m.email ? h('a', { class: 'pill', href: `mailto:${encodeURIComponent(m.email).replace('%40', '@')}?subject=${encodeURIComponent('Your message to ATHLE')}` }, m.email) : h('span', { class: 'pill' }, 'no email')),
      h('span', { class: 'faint small' }, when(m.createdAt))),
      h('p', { class: 'text' }, m.message),
      canAct ? h('div', { class: 'row-actions' }, m.handledAt
        ? h('button', { class: 'btn small', onclick: () => act(`inbox/support/${m.id}`, { action: 'reopen' }, 'Reopened') }, 'Reopen')
        : h('button', { class: 'btn small', onclick: () => act(`inbox/support/${m.id}`, { action: 'done' }, 'Done') }, 'Mark done')) : null));
    const filter = h('div', { class: 'filter', role: 'group' }, ['open', 'all'].map((f) => h('button', {
      type: 'button', class: inboxFilter === f ? 'on' : null, 'aria-pressed': String(inboxFilter === f), onclick: () => { inboxFilter = f; refresh(); },
    }, f === 'open' ? 'Open' : 'Last 60 days')));
    return [
      h('div', { class: 'page-head' }, h('div', {}, h('h1', {}, 'Inbox'),
        h('p', { class: 'lede' }, 'Reports are looked at within 24 hours (App Store guideline 1.2). A workout three signed-in people report stops being shared by itself.')), filter),
      section('Reports', null, h('div', { class: 'glass list' }, reports.length ? reports : h('p', { class: 'empty' }, inboxFilter === 'open' ? 'No open reports.' : 'No reports.'))),
      section('Support messages', 'From the support page', h('div', { class: 'glass list' }, support.length ? support : h('p', { class: 'empty' }, inboxFilter === 'open' ? 'Nothing open.' : 'No messages.'))),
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

  async server() {
    const d = await call('server');
    return [
      h('div', { class: 'page-head' }, h('div', {}, h('h1', {}, 'Server'), h('p', { class: 'lede' }, `Version ${d.version}, up ${duration(d.uptimeSec)}.`))),
      h('div', { class: 'grid metrics' },
        metric('Uptime', duration(d.uptimeSec)), metric('Memory', fmt(d.memoryMb), `heap ${d.heapMb} MB`, { unit: 'MB' }),
        metric('Load', d.load[0].toFixed(2), `${d.cpus} cores · 5 min ${d.load[1].toFixed(2)}`), metric('Database', bytes(d.database.bytes))),
      h('div', { class: 'grid two section' },
        h('div', { class: 'glass card' }, h('h2', {}, 'API'), h('dl', { class: 'kv' },
          h('dt', {}, 'Version'), h('dd', { class: 'mono' }, d.version), h('dt', {}, 'Node'), h('dd', { class: 'mono' }, d.node),
          h('dt', {}, 'Last migration'), h('dd', { class: 'mono' }, d.database.lastMigration ?? '–'))),
        h('div', { class: 'glass card' }, h('h2', {}, 'Rows'), h('dl', { class: 'kv' },
          ...Object.entries({ Athletes: d.database.rows.athletes, Workouts: d.database.rows.sessions, Sets: d.database.rows.sets, 'Check-ins': d.database.rows.checkIns, 'Synced settings': d.database.rows.syncedStates })
            .flatMap(([k, v]) => [h('dt', {}, k), h('dd', {}, fmt(v))])))),
    ];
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
      h('td', { class: 'small muted' }, u.disabled ? 'Off' : u.mustChange ? 'Waiting for first sign-in' : `Signed in ${when(u.lastLoginAt)}`),
      h('td', {}, u.id === d.you ? null : h('div', { class: 'row-actions' },
        h('button', { class: 'btn small', onclick: () => patch(u, { resetPassword: true }, 'New password made') }, 'New password'),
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
    const d = await call(`pulse${pulseAt ? `?after=${encodeURIComponent(pulseAt)}` : ''}`);
    const first = pulseAt == null;
    pulseAt = d.now;
    if (d.open) counts = d.open;
    if (first || !d.events.length) return;
    for (const e of d.events) {
      const t = describe(e);
      if (!t) continue;
      toast(t);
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

async function toggleAlerts() {
  if (localStorage.getItem(NOTIFY_KEY) === 'on') {
    localStorage.removeItem(NOTIFY_KEY);
    toast('Desktop alerts off');
  } else if (!('Notification' in window)) {
    toast({ title: 'This browser has no desktop alerts', ms: 3200 });
  } else if ((await Notification.requestPermission()) === 'granted') {
    localStorage.setItem(NOTIFY_KEY, 'on');
    toast({ title: 'Desktop alerts on', detail: 'You get one when something comes in while this tab is in the background.' });
  } else {
    toast({ title: 'Alerts are blocked', detail: 'Allow notifications for this site in the browser settings.', ms: 4200 });
  }
  refresh();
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
    if (!['signed_out', 'must_change'].includes(x.message)) toast('Could not load. Trying again.');
  } finally {
    rendering = false;
  }
}

function start() {
  clearInterval(timer);
  refresh();
  if (!pulseTimer) startPulse();
  // Live: refresh while the tab is visible and nobody is typing.
  timer = setInterval(() => {
    const typing = ['INPUT', 'SELECT', 'TEXTAREA'].includes(document.activeElement?.tagName);
    if (document.visibilityState === 'visible' && !typing) refresh();
  }, LIVE_MS);
}

addEventListener('hashchange', () => { if (me) { app.replaceChildren(shell(current(), h('div', { class: 'skeleton' }))); refresh(); } });
document.addEventListener('visibilitychange', () => { if (document.visibilityState === 'visible' && me) refresh(); });

(async () => {
  if (!localStorage.getItem(TOKEN_KEY)) { renderLogin(); return; }
  try {
    me = (await call('me')).user;
    if (me.mustChange) renderPassword(true); else start();
  } catch (x) {
    if (x.message !== 'must_change') renderLogin();
  }
})();
