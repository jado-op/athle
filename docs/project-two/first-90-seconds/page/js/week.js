// The living week: seven days as one field of dots. A day fills from the left with what is in it and thins out to the right.
// The same week is there on the first page, while it is being filled in, as the first plan, and on Home.
import { h, t, dayName, dayShort, dayDate, reduced, icon } from './core.js';
import { phone, count } from './phone.js';

const PITCH = 6.5, field = { canvas: null, dots: new Map(), touch: null, raf: 0, hold: false, shift: null };
// The A of the logo (athle.svg): two chevrons. On the first page its dots become the week.
const A = [[[0, 100], [62, 0], [124, 100], [113.41, 100], [62, 17.08], [10.59, 100]], [[24.71, 100], [62, 39.85], [99.29, 100], [88.7, 100], [62, 56.93], [35.3, 100]]];
const inside = (p, x, y) => p.reduce((on, [ax, ay], i) => { const [bx, by] = p[(i + 1) % p.length]; return (ay > y) !== (by > y) && x < ((bx - ax) * (y - ay)) / (by - ay) + ax ? !on : on; }, false);
function markDots(W, H, n) {
  const s = Math.min(W * 0.74, H * 0.9) / 124, x0 = (W - 124 * s) / 2, y0 = (H - 100 * s) / 2; let out = [];
  for (let step = 9; step > 2.2 && out.length < n; step -= 0.25) { out = []; for (let y = step / 2; y < 100 * s; y += step) for (let x = step / 2; x < 124 * s; x += step) if (A.some((p) => inside(p, x / s, y / s))) out.push({ x: x0 + x, y: y0 + y, r: step * 0.4, c: 'ink' }); }
  return out;
}
const ease = (x) => 1 - (1 - x) ** 3, smooth = (x) => { const c = Math.min(1, Math.max(0, x)); return c * c * (3 - 2 * c); };
/** cubic-bezier(.2,.7,.2,1), the curve the rows move on. */
const slide = (x) => { if (x >= 1) return 1; if (x <= 0) return 0; let lo = 0, hi = 1; for (let i = 0; i < 14; i++) { const u = (lo + hi) / 2; if (3 * u * (1 - u) ** 2 * 0.2 + 3 * u * u * (1 - u) * 0.2 + u ** 3 < x) lo = u; else hi = u; } return 3 * lo * (1 - lo) ** 2 * 0.7 + 3 * lo * lo * (1 - lo) + lo ** 3; };
const token = (name, el) => getComputedStyle(el).getPropertyValue(name).trim();

/** What one dot should look like: how big, which colour. The words sit on the solid start of a band. */
function target(row, x, line, lines) {
  let out = { r: line === (lines - 1) / 2 && Math.round(x / PITCH) % 2 === 0 ? 0.9 : 0, c: 'rest' };
  for (const b of row.bands) {
    if (x < b.from - 4) continue;
    const at = (x - b.from) / Math.max(1, b.to - b.from), edge = Math.abs(line - (lines - 1) / 2) / (lines / 2);
    const r = b.kind === 'maybe' || b.kind === 'held' ? ((Math.round(x / PITCH) + line) % 2 ? 0 : 2.1 * (1 - smooth(at * 1.05))) : 4.7 * (1 - smooth(at)) * (1 - edge * 0.35 * smooth(at * 2));
    if (r > out.r) out = { r, c: b.kind === 'maybe' ? 'practice' : b.kind === 'held' ? 'workout' : b.kind };
  }
  return out;
}

/** Draws the field behind the rows that are on the page now. Dots grow out from the finger that changed something. */
export function paint(root, { still = false } = {}) {
  if (field.hold) return;
  const box = root?.querySelector('.lw'); cancelAnimationFrame(field.raf);
  if (!box) { field.dots.clear(); return; }
  const cv = (field.canvas ??= h('canvas', { 'aria-hidden': 'true' })), W = box.clientWidth, H = box.clientHeight, dpr = Math.min(3, Math.max(2, devicePixelRatio || 1));
  box.prepend(cv);
  if (cv.width !== W * dpr || cv.height !== H * dpr) { cv.width = W * dpr; cv.height = H * dpr; cv.style.width = W + 'px'; cv.style.height = H + 'px'; }
  const color = { rest: token('--muted', box), ink: token('--ink', box), practice: token('--practice', box), game: token('--game', box), workout: token('--spark', box), easy: token('--muted', box), away: token('--muted', box) };
  const next = new Map();
  for (const el of box.querySelectorAll('.lw-row')) {
    const n = el.dataset.n, top = el.offsetTop, tall = el.offsetHeight, start = el.querySelector('.lw-day')?.offsetWidth ?? 0, compact = box.classList.contains('compact');
    const bands = [...el.querySelectorAll('[data-band]')].map((b) => { const size = +b.dataset.size || 0.6, from = b.offsetLeft; return { kind: b.dataset.band, from, to: from + b.offsetWidth + (W - start) * size * (compact ? 0.4 : 0.55), y: b.offsetTop + b.offsetHeight / 2 }; }).filter((b, _, all) => Math.abs(b.y - all[0].y) < 8); // a pill that wrapped to the next line has no room for dots
    const lines = compact ? 3 : 5, center = (bands.length ? bands[0].y - top : (el.querySelector('.lw-press')?.offsetHeight ?? tall) / 2), end = (el.querySelector('.lw-tail')?.offsetLeft ?? W + 6) - 6;
    for (let i = 0; i * PITCH < end - start; i++) for (let l = 0; l < lines; l++) {
      const x = start + i * PITCH + 3, y = top + center + (l - (lines - 1) / 2) * PITCH, g = target({ bands }, x, l, lines);
      if (compact) g.r = Math.min(g.r, 2.6);
      next.set(`${n}.${l}.${i}`, { x, y, n, ...g });
    }
  }
  const mark = root.classList.contains('e-open') && field.marked !== count.log && !reduced(); if (root.classList.contains('e-open')) field.marked = count.log;
  if (mark) { const seen = [...next].filter(([, d]) => d.r > 0.25), a = markDots(W, H, seen.length); field.dots = new Map(a.map((d, i) => { const k = seen[Math.floor((i * seen.length) / a.length)][0]; return [a.length > seen.length && i % Math.ceil(a.length / seen.length) ? k + '+' + i : k, d]; })); for (const [k, d] of field.dots) if (!next.has(k)) next.set(k, { ...next.get(k.split('+')[0]), r: 0 }); field.touch = null; }
  const from = field.dots, touch = field.touch, ctx = cv.getContext('2d'), quiet = still || reduced() || !from.size;
  const steps = [...next].map(([k, b]) => { const a = from.get(k) ?? { ...b, r: 0 }, dy = mark ? a.y - b.y : (field.shift?.get(b.n) ?? 0); return { a: { ...a, y: b.y + dy }, b, wait: touch ? Math.min(260, Math.hypot(b.x - touch.x, b.y - touch.y) * 0.9) : 0 }; });
  field.shift = null; const began = performance.now(), live = new Map();
  const frame = (now) => {
    let busy = false; ctx.setTransform(dpr, 0, 0, dpr, 0, 0); ctx.clearRect(0, 0, W, H);
    const keys = [...next.keys()];
    steps.forEach(({ a, b, wait }, k) => {
      const p = quiet ? 1 : mark ? Math.min(1, Math.max(0, (now - began - 900 - a.y * 0.9) / 620)) : Math.min(1, Math.max(0, (now - began - wait) / 300)); if (p < 1) busy = true;
      const e = mark ? smooth(p) : ease(p), same = mark || a.c === b.c, half = same ? e : p < 0.5 ? 0 : 1;
      const r = same ? a.r + (b.r - a.r) * e : a.r > b.r && p < 0.5 ? a.r * (1 - ease(p * 2)) : b.r * ease(Math.max(0, p * 2 - 1) || (a.r <= b.r ? p : 0));
      const go = mark || quiet ? e : slide((now - began) / 380); if (go < 1) busy = true; // a dot rides with its row, only its size waits for the touch
      const d = { x: a.x + (b.x - a.x) * go, y: a.y + (b.y - a.y) * go, r, c: mark ? (p < 0.6 ? a.c : b.c) : half || a.r <= b.r ? b.c : a.c }; live.set(keys[k], d);
      if (d.r < 0.25) return;
      ctx.globalAlpha = d.c === 'rest' ? 0.75 : 1; ctx.fillStyle = color[d.c]; ctx.beginPath(); ctx.arc(d.x, d.y, d.r, 0, 7); ctx.fill();
    });
    field.dots = live; if (busy) field.raf = requestAnimationFrame(frame);
  };
  frame(began); field.touch = null;
}
/** Where the next change starts from. */
export const touched = (e, root) => { const b = root.querySelector('.page:not(.leaving) .lw')?.getBoundingClientRect(); field.touch = b && e.clientX ? { x: e.clientX - b.left, y: e.clientY - b.top } : null; };

const pill = (kind, text, { size, cls = '' } = {}) => h('span', { class: `lw-pill ${kind} ${cls}`, 'data-band': kind, 'data-size': size }, text);
/** One day. `d`: { n, practice: yes|maybe|read, game: yes|read, workout: {title, minutes}, held: still open because something hurts, easy, was, note, tail, open } */
export function dayRow(d, { compact = false, press, tail, now, detail } = {}) {
  const parts = [], say = [];
  const add = (kind, text, o, spoken = text) => { parts.push(pill(kind, text, o)); say.push(spoken); };
  if (d.game) add(d.game === 'read' ? 'maybe' : 'game', d.game === 'read' ? `${d.words.Event}?` : d.words.Event, { size: 1, cls: d.game === 'read' ? 'for-game' : '' });
  if (d.practice) add(d.practice === 'yes' ? 'practice' : 'maybe', d.practice === 'yes' ? d.words.Practice : `${d.words.Practice}?`, { size: 0.8 });
  if (d.workout && d.held) add('held', t('Workout?'), { size: 0.6 }, t('Workout, still open'));
  else if (d.workout) add('workout', d.done ? h('span', { class: 'lw-done' }, icon('check', 14), `${d.workout.title} · ${d.workout.minutes} min`) : `${d.workout.title} · ${d.workout.minutes} min`, { size: Math.min(1, d.workout.minutes / 60), cls: d.changed ? 'changed' : '' }, `${d.workout.title} · ${d.workout.minutes} min${d.done ? ', ' + t('done') : ''}`);
  if (d.away) add('away', d.away, { size: 0.3 });
  if (d.was) parts.push(h('span', { class: 'lw-was' }, h('s', {}, d.was)));
  const name = h('span', { class: 'lw-day' }, h('b', {}, d.n === 0 && !compact ? t('Today') : d.later ? dayDate(d.n, now).split(/, ?/).slice(1).join(' ') : dayShort(d.n, now)));
  const main = [name, h('span', { class: 'lw-in' }, parts)];
  const label = `${d.n ? dayName(d.n, now) : t('Today')}: ${say.join(', ') || t('open')}${d.tail ? ', ' + d.tail : ''}`;
  return h('li', { class: `lw-row${d.n === 0 ? ' is-today' : ''}${d.open ? ' open' : ''}${d.changed ? ' changed' : ''}`, 'data-n': d.n, 'data-f': 'day' + d.n },
    press ? h('button', { type: 'button', class: 'lw-press', 'data-k': 'day' + d.n, 'aria-label': label, 'aria-pressed': press.pressed == null ? null : String(press.pressed(d)), 'aria-expanded': press.expands ? String(!!d.open) : null, on: { click: (e) => { touched(e, phone.el); press.on(d, e); } } }, main) : h('span', { class: 'lw-press', role: 'img', 'aria-label': label }, main),
    tail && d.tail && h('button', { type: 'button', class: 'lw-tail', 'data-k': 'tail' + d.n, 'aria-label': `${dayName(d.n, now)}: ${d.tail}, ${t('Edit')}`, on: { click: () => tail(d) } }, d.tail, icon('next', 14)),
    d.open && detail && h('div', { class: 'lw-detail' }, detail(d)));
}
export const week = (days, o = {}) => h('ol', { class: `lw${o.compact ? ' compact' : ''}${o.painting ? ' painting' : ''}${days.some((d) => d.later) ? ' dated' : ''}`, 'aria-label': t('Your week'), 'aria-hidden': o.hidden ? 'true' : null }, days.map((d) => dayRow(d, o)));

/** A finger drawn down the days fills them in one go. Taps, keyboard and VoiceOver use the same buttons one by one. */
export function painting(el, { active, start, over, end }) {
  let from = null, on = false, block = false, last = null;
  const row = (e) => +(document.elementFromPoint(e.clientX, e.clientY)?.closest?.('.lw-row')?.dataset.n ?? NaN);
  el.addEventListener('pointerdown', (e) => { block = false; if (!active() || e.target.closest('.lw-tail') || !e.target.closest('.lw-press')) return; from = row(e); on = false; last = from; });
  el.addEventListener('pointermove', (e) => { if (from == null) return; const n = row(e); if (Number.isNaN(n) || n === last) return; touched(e, el); if (!on) { on = true; try { el.setPointerCapture(e.pointerId); } catch { /* a mouse without capture still paints */ } start(from); } last = n; over(n); });
  const stop = () => { if (on) { block = true; end(); setTimeout(() => (block = false), 60); } from = null; on = false; };
  addEventListener('pointerup', stop); addEventListener('pointercancel', stop);
  el.addEventListener('click', (e) => { if (block) { e.stopPropagation(); e.preventDefault(); block = false; } }, true);
}

/** Redraws and lets everything that stayed travel from where it was: motion shows what became what. */
export function flow(redraw) {
  const old = phone.el.querySelector('.page:not(.leaving)'), was = new Map([...(old?.querySelectorAll('[data-f]') ?? [])].map((x) => [x.dataset.f, x.getBoundingClientRect()]));
  field.hold = true; try { redraw(); } finally { field.hold = false; }
  const page = phone.el.querySelector('.page:not(.leaving)');
  if (reduced() || !was.size) return paint(page);
  field.shift = new Map([...page.querySelectorAll('.lw-row')].map((x) => [x.dataset.n, was.has(x.dataset.f) ? was.get(x.dataset.f).top - x.getBoundingClientRect().top : 0])); paint(page);
  for (const x of page.querySelectorAll('[data-f]')) {
    const a = was.get(x.dataset.f), b = x.getBoundingClientRect();
    if (a) { const dx = a.left - b.left, dy = a.top - b.top; if (Math.abs(dx) + Math.abs(dy) > 1) x.animate([{ transform: `translate(${dx}px, ${dy}px)` }, { transform: 'none' }], { duration: 380, easing: 'cubic-bezier(.2,.7,.2,1)' }); }
    else x.animate([{ opacity: 0, transform: 'translateY(10px)' }, { opacity: 1, transform: 'none' }], { duration: 260, delay: 90, easing: 'ease-out', fill: 'backwards' });
  }
}
