// The phone: one screen at a time, back, counting what a person has to do, coming back after an interruption.
import { h, t, icon, reduced, set } from './core.js';

export const D = {};          // what the athlete said (only what they said)
export const routes = {};     // name -> () => { top, body, foot, title, real, idea }
export const phone = { el: null, trail: [], hooks: new Set() };
export const count = {};
const KEEP = 'athle-p2-draft';
/** What was there when the page opened. Read before the first screen is drawn, because drawing it writes the new start. */
const LEFT = (() => { try { return sessionStorage.getItem(KEEP); } catch { return null; } })();

export function resetCount() { for (const k of Object.keys(count)) delete count[k]; Object.assign(count, { taps: 0, keys: 0, typed: 0, pages: 0, words: 0, answers: 0, startedAt: null, valueAt: null, valuePage: null, setAt: null, exampleTaps: null, log: [] }); seen = new Set(); }
let seen = new Set(), gridRead = false;
resetCount();

export function begin(concept, who, first) {
  for (const k of Object.keys(D)) delete D[k];
  Object.assign(D, { concept, who, practice: [], games: [], extras: [], goals: [], today: {} });
  phone.trail = []; resetCount(); go(first);
}
export function go(name, { back = false, replace = false } = {}) {
  if (back) phone.trail.pop(); else if (replace) phone.trail.splice(-1, 1, name); else phone.trail.push(name);
  draw(back ? 'back' : 'on'); store();
}
export const back = () => (phone.trail.length > 1 ? go(null, { back: true }) : null);
export const here = () => phone.trail.at(-1);
export function store() { try { sessionStorage.setItem(KEEP, JSON.stringify({ D, trail: phone.trail })); } catch { /* the page works without it */ } }
export function resume() {
  try { const s = JSON.parse(LEFT); if (!s?.trail?.length || !routes[s.trail.at(-1)]) return false; if (s.D.read?.wait) { delete s.D.read; s.trail.pop(); } Object.assign(D, s.D); phone.trail = s.trail; draw('none'); return true; } catch { return false; }
}

/** Words that are new to the reader: everything on a new page, and on the same page only the pieces of text that were not there before. */
const words = (el, fresh) => {
  const c = el.cloneNode(true); c.querySelectorAll('[aria-hidden=true],.keys,.sr,.own,textarea' + (fresh || !gridRead ? '' : ',.g-line')).forEach((x) => x.remove());
  gridRead = !!c.querySelector('.g-line'); const texts = [...c.querySelectorAll('*')].flatMap((x) => [...x.childNodes].filter((n) => n.nodeType === 3)).map((n) => n.textContent.trim()).filter(Boolean);
  const read = texts.filter((x) => fresh || !seen.has(x)); seen = new Set([...(fresh ? [] : seen), ...texts]);
  return read.join(' ').split(/\s+/).filter((w) => /[\p{L}\d]/u.test(w)).length;
};
let drawn = 0;
/** Draws the screen the trail ends on. `how`: on, back, none (nothing moves: a value on the same page changed). */
export function draw(how = 'none') {
  const id = ++drawn, name = here(), s = routes[name]();
  const page = h('div', { class: `page ${s.cls ?? ''}` }, s.top && h('header', { class: 'top' }, s.top), h('div', { class: 'body', tabindex: '-1' }, s.body), s.foot && h('footer', { class: 'foot' }, s.foot));
  const old = phone.el.querySelector('.page:not(.leaving)');
  phone.el.querySelectorAll('.leaving').forEach((x) => x.remove());
  if (how === 'none' || reduced() || !old) {
    const y = how === 'none' ? old?.querySelector('.body')?.scrollTop : 0, f = how === 'none' && document.activeElement?.dataset?.k;
    old?.remove(); phone.el.append(page);
    if (y) page.querySelector('.body').scrollTop = y;
    if (f) page.querySelector(`[data-k="${CSS.escape(f)}"]`)?.focus({ preventScroll: true });
  } else {
    old.classList.add('leaving', how); old.inert = true; page.classList.add('entering', how); phone.el.append(page);
    setTimeout(() => old.remove(), 300);
    page.addEventListener('animationend', (e) => e.target === page && page.classList.remove('entering', how), { once: true });
  }
  count.words += words(page, how !== 'none');
  if (how !== 'none') {
    if (how === 'on') { count.pages++; count.log.push(name); }
    page.querySelector('h1')?.focus({ preventScroll: true });
  }
  phone.hooks.forEach((f) => f(name, s));
  return id;
}
/** The first useful result is on the screen. */
export function value(what) { if (count.valueAt == null && count.startedAt != null) { count.valueAt = performance.now(); count.valuePage = count.pages; count.valueTaps = count.taps; count.valueKeys = count.keys; count.valueTyped = count.typed; count.valueWords = count.words; count.valueAnswers = count.answers; count.value = what; phone.hooks.forEach((f) => f(here())); } }

export function mount(el) {
  phone.el = el;
  el.addEventListener('click', (e) => {
    const b = e.target.closest('button,a,input,textarea');
    if (!b || b.disabled) return;
    count.startedAt ??= performance.now();
    if (b.closest('.keys') || b.dataset.key) count.keys++; else count.taps++;
    phone.hooks.forEach((f) => f(here()));
  }, true);
}

// ---- Parts
export const btn = (label, on, { cls = 'main', off = false, k = label, aria } = {}) =>
  h('button', { type: 'button', class: 'btn ' + cls, 'aria-disabled': off ? 'true' : null, 'data-k': k, 'aria-label': aria, on: { click: (e) => { if (off) { bump(e.currentTarget); return; } on(e); } } }, h('span', {}, label));
const bump = (b) => { if (reduced()) return; b.classList.remove('bump'); void b.offsetWidth; b.classList.add('bump'); };
export const round = (ic, label, on) => h('button', { type: 'button', class: 'round', 'aria-label': t(label), 'data-k': label, on: { click: on } }, icon(ic));
export const link = (label, on) => h('button', { type: 'button', class: 'link', 'data-k': label, on: { click: on } }, label);
export const h1 = (text) => h('h1', { tabindex: '-1' }, text);
export const rich = (s) => s.split('**').map((x, i) => (i % 2 ? h('b', {}, x) : x));
export const choice = (label, sub, on, chosen, k) => h('button', { type: 'button', class: 'choice', role: 'radio', 'aria-checked': String(!!chosen), 'data-k': k ?? label, on: { click: on } },
  h('span', { class: 'ch-text' }, h('span', { class: 'ch-main' }, label), sub && h('span', { class: 'ch-sub' }, sub)), h('span', { class: 'tick' }, chosen && icon('check', 18)));
export const chip = (label, on, { on: lit = false, k = label, pressed = true } = {}) => h('button', { type: 'button', class: 'chip', 'aria-pressed': pressed ? String(!!lit) : null, 'data-k': k, on: { click: on } }, label);
/** Steps as dots: how far, never how much is "complete". */
export const steps = (i, n) => h('div', { class: 'steps', role: 'img', 'aria-label': t('Step %@ of %@', i + 1, n) }, Array.from({ length: n }, (_, k) => h('i', { class: k < i ? 'past' : k === i ? 'now' : '' })));
