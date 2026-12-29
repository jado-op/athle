// Small pieces every screen uses: building elements, language, the figures, the planner.
import { start } from './engine.js';
import { DE } from './de.js';

export function h(tag, props = {}, ...kids) {
  const el = document.createElement(tag);
  for (const [k, v] of Object.entries(props ?? {})) {
    if (v == null || v === false) continue;
    if (k === 'class') el.className = v;
    else if (k === 'on') for (const [e, f] of Object.entries(v)) el.addEventListener(e, f);
    else if (k === 'html') el.innerHTML = v;
    else if (k === 'style') el.style.cssText = v;
    else el.setAttribute(k, v === true ? '' : v);
  }
  el.append(...kids.flat(9).filter((x) => x != null && x !== false && x !== ''));
  return el;
}

// ---- Settings of the phone (language, light or dark, size, text size, motion)
export const set = { lang: 'en', theme: 'light', size: 'normal', text: 'normal', motion: 'full' };

/** The English sentence is the key, as in the app. "long" makes every text about 40 % longer to find places that break. */
export function t(key, ...values) {
  let s = set.lang === 'de' ? DE[key] ?? miss(key) : key;
  for (const v of values) s = s.replace('%@', v);
  return set.lang === 'long' ? longer(s) : s;
}
export const missing = new Set();
const miss = (k) => { missing.add(k); return k; };
function longer(s) {
  const words = s.split(' '), extra = Math.max(1, Math.round(words.length * 0.4));
  return [...words, ...words.slice(0, extra).map((w) => w.toLowerCase().replace(/[.,?!:]/g, ''))].join(' ');
}
export const engineLang = () => (set.lang === 'de' ? 'de' : 'en');
const locale = () => (set.lang === 'de' ? 'de-DE' : 'en-US');
export const reduced = () => set.motion === 'reduced' || matchMedia('(prefers-reduced-motion: reduce)').matches;

// ---- Dates. Everything happens in one invented week.
export const NOW = { y: 2026, m: 10, d: 6, h: 15, min: 40 }; // a Tuesday
export const dateOf = (n, now = NOW) => new Date(Date.UTC(now.y, now.m - 1, now.d + n));
export const weekday = (n, now) => dateOf(n, now).getUTCDay() + 1; // 1 = Sunday, as in the app
const fmt = (o, d) => new Intl.DateTimeFormat(locale(), { timeZone: 'UTC', ...o }).format(d);
export const dayName = (n, now) => fmt({ weekday: 'long' }, dateOf(n, now));
export const dayShort = (n, now) => fmt({ weekday: 'short' }, dateOf(n, now)).replace('.', '');
export const dayDate = (n, now) => fmt({ weekday: 'short', month: 'short', day: 'numeric' }, dateOf(n, now));
export const nextOn = (wd, now) => { for (let n = 0; n < 7; n++) if (weekday(n, now) === wd) return n; };
export const list = (a) => new Intl.ListFormat(locale(), { type: 'conjunction' }).format(a);
export const clock = (min) => fmt({ hour: 'numeric', minute: '2-digit' }, new Date(Date.UTC(2026, 0, 1, 0, min)));

// ---- Icons: one stroke, one weight
const I = {
  back: 'M15 5l-7 7 7 7', next: 'M9 5l7 7-7 7', close: 'M6 6l12 12M18 6L6 18', check: 'M5 12.5l4.5 4.5L19 7.5', search: 'M10.5 4a6.5 6.5 0 100 13 6.5 6.5 0 000-13zM15.5 15.5L20 20',
  home: 'M4 11l8-7 8 7v8a1 1 0 01-1 1h-4v-6H9v6H5a1 1 0 01-1-1z', body: 'M12 3.2a2 2 0 100 4 2 2 0 000-4zM8 10.2h8M10 10.2v5l-1 6M14 10.2v5l1 6', campus: 'M12 7c-2-1.6-5-2-8-1.6V18c3-.4 6 0 8 1.6 2-1.600 5-2 8-1.600V5.400C17 5 14 5.400 12 7zM12 7v12.500',
  gym: 'M3 12h18M6.500 7.500v9M17.500 7.500v9M4 9.500v5M20 9.500v5', undo: 'M8 5L4 9l4 4M4 9h10a5.500 5.500 0 010 11h-3', edit: 'M4 20l1-4L16 5l3 3L8 19z', person: 'M12 12a4 4 0 100-8 4 4 0 000 8M4.500 20c1.300-3.600 4.200-5 7.500-5s6.200 1.400 7.500 5', hurt: 'M8.500 3.500l12 12-5 5-12-12zM10 10h.01M14 14h.01M12 12h.01',
  swap: 'M7 4L3.500 7.500 7 11M3.500 7.500H17M17 13l3.500 3.500L17 20M20.500 16.500H7', down: 'M5 9l7 7 7-7', lock: 'M6 11h12v9H6zM8.500 11V8a3.500 3.500 0 017 0v3', del: 'M9 5h11v14H9l-6-7zM12.500 9.500l4.500 5M17 9.500l-4.500 5', plus: 'M12 5v14M5 12h14', bell: 'M6 17V11a6 6 0 0112 0v6l1.500 2h-15zM10 21h4',
};
export const icon = (n, size = 22) => h('span', { class: 'ico', 'aria-hidden': 'true', html: `<svg viewBox="0 0 24 24" width="${size}" height="${size}" fill="none" stroke="currentColor" stroke-width="1.700" stroke-linecap="round" stroke-linejoin="round"><path d="${I[n]}"/></svg>` });

// ---- The app's own exercise figures, two positions that fade into each other
let figIndex; const chunks = {};
const json = async (u) => { const r = await fetch(u); if (!r.ok) throw new Error(u); return r.json(); };
async function shapes(slug) {
  figIndex ??= json('data/figures/index.json');
  const ix = await figIndex, p = ix.in[ix.of[slug] ?? slug] != null ? ix.of[slug] ?? slug : null;
  if (!p) return null;
  return (await (chunks[ix.in[p]] ??= json(`data/figures/${ix.in[p]}.json`)))[p];
}
export function figure(slug, cls = '') {
  const box = h('div', { class: 'fig ' + cls, 'aria-hidden': 'true' });
  shapes(slug).then((f) => {
    if (!f) return;
    box.innerHTML = f.frames.map((s, i) => `<svg class="f${i}" viewBox="${f.box.join(' ')}" preserveAspectRatio="xMidYMax meet">${s.map(([d, fill, o, st, w]) => `<polygon points="${d}" fill="${fill}"${o < 1 ? ` fill-opacity="${o}"` : ''}${st ? ` stroke="${st}" stroke-width="${w}"` : ''}/>`).join('')}</svg>`).join('');
    if (f.frames.length > 1) box.classList.add('two');
  }).catch(() => {});
  return box;
}

// ---- The planner, running in this page. A recorded answer is used only when it came from this very build and every single answer
// in the question is the same; anything else is asked live. What the planner does not understand is an error, never a plan.
export const engine = { state: 'idle', got: 0, size: 0, asked: {}, watchers: new Set(), error: '' };
const tell = () => engine.watchers.forEach((f) => f());
let saved, live, loadedPacks = new Set(), spoken = 'en';
const sorted = (v) => (Array.isArray(v) ? v.map(sorted) : v && typeof v === 'object' ? Object.fromEntries(Object.keys(v).sort().filter((k) => v[k] !== undefined).map((k) => [k, sorted(v[k])])) : v);
const keyOf = (name, body) => `${engineLang()}|${name}|${JSON.stringify(sorted(body))}`;
export const ready = Promise.all([json('data/answers.json'), json('engine/about.json')]).then(([a, b]) => { engine.build = b.build; engine.release = b.release; engine.releaseReadAt = b.releaseReadAt; return a.build === b.build ? a.answers : {}; }).catch(() => ({})).then((a) => (saved = a));

export function wake() { // loads the planner: about 26 MB, once
  return (live ??= (async () => {
    engine.state = 'loading'; tell();
    const parts = await json('engine/parts.json');
    engine.size = parts.reduce((a, p) => a + p.bytes, 0);
    const bufs = await Promise.all(parts.map(async (p) => {
      const r = await fetch('engine/' + p.file), out = [], reader = r.body.getReader();
      if (!r.ok) throw new Error(p.file + ' ' + r.status);
      for (;;) { const { done, value } = await reader.read(); if (done) break; out.push(value); engine.got += value.length; tell(); }
      const text = atob(JSON.parse(await new Blob(out).text())), bytes = new Uint8Array(text.length); // base64: served the same everywhere
      for (let i = 0; i < text.length; i++) bytes[i] = text.charCodeAt(i);
      return bytes;
    }));
    const stream = new Blob(bufs).stream().pipeThrough(new DecompressionStream('gzip'));
    const mod = await WebAssembly.compile(await new Response(stream).arrayBuffer());
    const e = await start(mod, () => {});
    await ready; if (engine.release) e.call('release', engine.release); // what is withdrawn; without it the page says that nobody checked
    await pack(e, 'core');
    engine.state = 'ready'; tell();
    return e;
  })().catch((x) => { engine.state = 'failed'; engine.error = String(x?.message ?? x); live = null; engine.got = 0; tell(); throw x; }));
}
async function pack(e, name) {
  if (loadedPacks.has(name)) return;
  const r = await fetch(`data/packs/${name}.json`);
  loadedPacks.add(name);
  if (r.ok) { e.pack(name, new Uint8Array(await r.arrayBuffer())); e.call('ready'); }
}
let line = Promise.resolve(), deText;
const german = () => (deText ??= json('data/de.json'));
export async function ask(name, body) {
  await ready;
  const key = keyOf(name, body);
  if (saved[key]) { engine.asked[key] = saved[key]; return saved[key]; }
  if (engine.asked[key]) return engine.asked[key];
  const lang = engineLang();
  const job = line.then(async () => {
    const e = await wake();
    if (spoken !== lang) {
      const de = lang === 'de' ? await german() : { ui: {}, content: {} };
      e.call('language', { code: lang, ...de }); spoken = lang;
    }
    if (body.athlete?.sport) await pack(e, body.athlete.sport);
    const out = e.call(name, body);
    if (out.error) throw new Error(`The planner refused: ${[out.error, ...(out.what ?? [])].join(', ')}`);
    if (out.days) for (const d of out.days) if (d.workout && d.inDays > 0) { const i = d.workout.items; d.workout.items = [i.find((x) => x.main) ?? i.find((x) => !x.warmUp) ?? i[0]].filter(Boolean); d.workout.reasons = d.workout.reasons.slice(0, 3); }
    // a reason is a whole sentence the app looks up when it draws it; the page does the same
    if (lang === 'de') { const { ui } = await german(); for (const w of [out.today, out.other, out.easy, ...(out.days ?? []).map((d) => d.workout)]) for (const r of w?.reasons ?? []) r.line = ui[r.line] ?? r.line; }
    return (engine.asked[key] = out);
  });
  line = job.catch(() => {});
  return job;
}
