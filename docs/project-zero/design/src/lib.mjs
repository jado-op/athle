// Shared parts of the three concepts: the app's own figures and anatomy, the phone frame, text sizes, the athlete.
// Concept drawings only. Nothing here is app code.
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
export const HERE = path.dirname(fileURLToPath(import.meta.url));
const read = (f) => fs.readFileSync(path.join(HERE, f), 'utf8');

// ---- One synthetic athlete. The plan and the change are real output of the app's engine (see engine-example.json).
export const M = {
  en: {
    date: 'Wednesday 14 October', dateShort: 'Wed 14 Oct', name: 'Mia',
    tabs: ['Home', 'Twin', 'Campus', 'Workout'],
    ask: 'How are you today?', askLine: '8 short questions. Then your training fits you.', check: 'Check in', skip: 'Skip for now',
    planned: 'Planned', full: 'Full body', min: 'min', today: 'Today', tomorrow: 'Tomorrow', practice: 'Practice', game: 'Game', rest: 'Rest', sat: 'Saturday', inDays: 'in 3 days',
    said: 'You said', saidText: 'Yesterday’s practice was hard.', changed: 'We changed',
    changedText: '6 minutes shorter. Step-downs and the farmer’s march are out.', same: 'Your squat, push-ups and rows stay the same.',
    out: 'We took these out.', fresh: 'Legs feel fresh?', freshLine: 'Tell us and the full session comes back.', start: 'Start', see: 'See exercises',
    sq: 'Goblet Squat', pu: 'Push-Up', row: 'Inverted Row', step: 'Eccentric Step-Down', farm: 'Farmer’s March',
    hurts: 'Something hurts?', hurtsLine: 'Stop and tap here', swap: 'Swap or skip', done: 'Set done',
    set: 'Set 2 of 2', reps: 'reps', effort: 'Stop with 2–3 good reps left.', of: '5 of 12', block: 'Main strength', last: 'Last time: 6 × 12 kg', then: 'Then: Push-Up',
  },
  de: {
    date: 'Mittwoch, 14. Oktober', dateShort: 'Mi., 14. Okt.', name: 'Mia',
    tabs: ['Home', 'Twin', 'Campus', 'Workout'],
    ask: 'Wie geht’s dir heute?', askLine: '8 kurze Fragen. Dann passt dein Training zu dir.', check: 'Check-in', skip: 'Jetzt nicht',
    planned: 'Geplant', full: 'Ganz&shy;körper', min: 'Min.', today: 'Heute', tomorrow: 'Morgen', practice: 'Training', game: 'Spiel', rest: 'Pause', sat: 'Samstag', inDays: 'in 3 Tagen',
    said: 'Du hast gesagt', saidText: 'Das Training gestern war hart.', changed: 'Wir haben geändert',
    changedText: '6 Minuten kürzer. Step-Downs und Farmer’s March fallen weg.', same: 'Kniebeuge, Liege&shy;stütz und Ruder&shy;zug bleiben gleich.',
    out: 'Das haben wir gestrichen.', fresh: 'Beine frisch?', freshLine: 'Sag es uns, dann kommt die volle Einheit zurück.', start: 'Start', see: 'Übungen ansehen',
    sq: 'Goblet Squat', pu: 'Liege&shy;stütz', row: 'Ruder&shy;zug im Hang', step: 'Step-Down', farm: 'Farmer’s March',
    hurts: 'Etwas tut weh?', hurtsLine: 'Stopp und hier tippen', swap: 'Tauschen', done: 'Satz fertig',
    set: 'Satz 2 von 2', reps: 'Wdh.', effort: 'Hör auf, wenn noch 2–3 gute gehen.', of: '5 von 12', block: 'Haupt&shy;kraft', last: 'Letztes Mal: 6 × 12 kg', then: 'Dann: Liege&shy;stütz',
  },
};

// ---- iOS text sizes: the default (Large) and the largest accessibility size (AX5), as Apple's tables list them.
const std = { large: 34, t1: 28, t2: 22, t3: 20, body: 17, call: 16, sub: 15, foot: 13, cap: 12 };
const ax5 = { large: 60, t1: 58, t2: 56, t3: 55, body: 53, call: 51, sub: 49, foot: 44, cap: 43 };
const sizes = (s) => Object.entries(s).map(([k, v]) => `--${k}:${v}px`).join(';');

// ---- Exercise figures: exported from the app's rig (content/src), never redrawn.
export function shapes(slug, i) {
  const svg = read(`figures/${slug}-light-${i}.svg`);
  const box = svg.match(/viewBox="([^"]+)"/)[1].split(' ').map(Number);
  const out = [...svg.matchAll(/<path d="([^"]+)" fill="([^"]+)"/g)].map(([, d, fill]) => ({ d, fill })).filter((s) => !s.fill.startsWith('rgba'));
  return { box, shapes: out };
}
export function bounds(list) {
  const n = list.flatMap((s) => [...s.d.matchAll(/(-?[\d.]+),(-?[\d.]+)/g)].map((m) => [+m[1], +m[2]]));
  const xs = n.map((p) => p[0]), ys = n.map((p) => p[1]);
  return [Math.min(...xs) - 3, Math.min(...ys) - 3, Math.max(...xs) - Math.min(...xs) + 6, Math.max(...ys) - Math.min(...ys) + 6];
}
const lum = (h) => { const v = parseInt(h.slice(1), 16); return 0.3 * (v >> 16) + 0.59 * ((v >> 8) & 255) + 0.11 * (v & 255); };
/** toon: the app's flat colours with one dark outline. print: three flat tones, inked. solid / open: a silhouette, filled or contour only. */
export function figure(slug, i, look = 'toon', o = {}) {
  const { shapes: list } = shapes(slug, i);
  const line = (w, c) => list.map((s) => `<path d="${s.d}" fill="${c}" stroke="${c}" stroke-width="${w}" stroke-linejoin="round"/>`).join('');
  const flat = (f) => list.map((s) => `<path d="${s.d}" fill="${f(s)}"/>`).join('');
  if (look === 'toon') return line(2.4, 'var(--contour,#15161A)') + flat((s) => s.fill);
  if (look === 'solid') return line(0.8, o.ink ?? 'currentColor');
  if (look === 'open') return line(3, o.ink ?? 'currentColor') + line(0.6, o.ground);
  return list.map((s) => { const l = lum(s.fill); const f = l < 40 ? 'var(--ink)' : l < 85 ? 'var(--mid)' : 'var(--paper)';
    return `<path d="${s.d}" fill="${f}" stroke="var(--ink)" stroke-width="1.3" stroke-linejoin="round"/>`; }).join('');
}
export function figureSvg(slug, i, look, o = {}) {
  const b = o.box ?? bounds(shapes(slug, i).shapes);
  return `<svg class="${o.cls ?? ''}" viewBox="${b.map((n) => n.toFixed(1)).join(' ')}" style="${o.style ?? ''}" aria-hidden="true">${figure(slug, i, look, o)}</svg>`;
}

// ---- The anatomy (MuscleMapPaths.swift) as polygons, for the halftone and the plate.
export const anat = JSON.parse(read('figures/anatomy.json'));
function poly(d) {
  const out = []; let cur = [0, 0];
  for (const [, c, args] of d.matchAll(/([MCLZ])([^MCLZ]*)/g)) {
    const n = args.trim().split(/[\s,]+/).filter(Boolean).map(Number);
    if (c === 'M' || c === 'L') { cur = [n[0], n[1]]; out.push(cur); }
    if (c === 'C') for (let k = 0; k < n.length; k += 6) {
      const [a, b, p, q, x, y] = n.slice(k, k + 6), s = cur;
      for (let t = 0.125; t <= 1; t += 0.125) { const u = 1 - t; out.push([u ** 3 * s[0] + 3 * u * u * t * a + 3 * u * t * t * p + t ** 3 * x, u ** 3 * s[1] + 3 * u * u * t * b + 3 * u * t * t * q + t ** 3 * y]); }
      cur = [x, y];
    }
  }
  return out;
}
const inside = (p, g) => { let c = false; for (let i = 0, j = g.length - 1; i < g.length; j = i++) if (g[i][1] > p[1] !== g[j][1] > p[1] && p[0] < ((g[j][0] - g[i][0]) * (p[1] - g[i][1])) / (g[j][1] - g[i][1]) + g[i][0]) c = !c; return c; };
const outlinePoly = poly(anat.outline);
const inHead = ([x, y]) => ((x - 50) / 7.6) ** 2 + ((y - 12.2) / 10.2) ** 2 <= 1;
const muscles = (side) => Object.entries(anat.muscles).filter(([k]) => k.includes(`.${side}`)).map(([k, d]) => ({ slug: k.split('.')[0], g: poly(d) }));
/** The app's halftone: pitch 1.75 in the 100 × 200 space, dot size by load (DesignV9.swift). */
export function halftone(side, heat = {}, o = {}) {
  const ms = muscles(side), pitch = 1.75; let row = 0, out = '';
  for (let y = pitch / 2; y < 200; y += pitch * 0.866, row++) for (let x = row % 2 ? pitch : pitch / 2; x < 100; x += pitch) {
    const p = [x, y]; if (!inside(p, outlinePoly) && !inHead(p)) continue;
    const m = ms.findLast((k) => inside(p, k.g)); const v = heat[m?.slug] ?? 0;
    const size = v ? 0.34 + 0.2 * v : m ? 0.3 : 0.26, a = v ? 0.55 + 0.45 * v : m ? 0.42 : 0.32;
    out += `<circle cx="${x.toFixed(2)}" cy="${y.toFixed(2)}" r="${(pitch * size).toFixed(2)}" opacity="${a.toFixed(2)}"${v >= 0.85 && o.spark ? ` fill="${o.spark}"` : ''}/>`;
  }
  return `<svg class="${o.cls ?? ''}" viewBox="${o.box ?? '15 0 70 200'}" fill="currentColor" aria-hidden="true">${out}</svg>`;
}
/** The same anatomy as an inked plate: contour, muscle edges, hatching where the week's work was. */
export function plate(side, heat = {}, o = {}) {
  const ms = Object.entries(anat.muscles).filter(([k]) => k.includes(`.${side}`));
  return `<svg class="${o.cls ?? ''}" viewBox="${o.box ?? '9 0 82 200'}" aria-hidden="true"><defs><pattern id="h${side}" width="1.7" height="1.7" patternUnits="userSpaceOnUse" patternTransform="rotate(38)"><path d="M0,0 V1.7" stroke="var(--ink)" stroke-width="1.1"/></pattern></defs>
  <path d="${anat.outline}" fill="var(--paper)" stroke="var(--ink)" stroke-width=".9"/><ellipse cx="50" cy="12.2" rx="7.6" ry="10.2" fill="var(--paper)" stroke="var(--ink)" stroke-width=".9"/>
  ${ms.map(([k, d]) => `<path d="${d}" fill="${heat[k.split('.')[0]] ? `url(#h${side})` : 'none'}" stroke="var(--ink)" stroke-width=".35" stroke-opacity=".75"/>`).join('')}</svg>`;
}
/** What today's session trains, from the engine's own muscle lists: main lifts 1, trunk work 0.5. */
export const TODAY = { 'gluteus-maximus': 1, 'rectus-femoris': 0.8, 'vastus-lateralis': 0.8, 'pectoralis-major': 0.8, 'triceps-brachii': 0.8, 'latissimus-dorsi': 0.8, rhomboids: 0.8, 'trapezius-middle': 0.8, 'obliques-external': 0.4, 'rectus-abdominis': 0.4, adductors: 0.4, 'biceps-femoris': 0.4 };
export const WEEK = { 'rectus-femoris': 0.8, 'vastus-lateralis': 0.8, 'vastus-medialis': 0.8, 'pectoralis-major': 0.4, gastrocnemius: 0.4, 'tibialis-anterior': 0.4 };

// ---- Icons: one plain line set, drawn on a 24 grid.
const I = {
  home: 'M4 11 12 4.5 20 11V19.5H14.5V14H9.5V19.5H4Z', body: 'M12 7.2A2.1 2.1 0 1 0 12 3 2.1 2.1 0 0 0 12 7.2ZM7 10H17M12 10V14.5M12 14.5 9 21M12 14.5 15 21',
  book: 'M12 6.5C10 5 7 4.8 4 5.3V18.5C7 18 10 18.3 12 19.8 14 18.3 17 18 20 18.5V5.3C17 4.8 14 5 12 6.5ZM12 6.5V19.8', bar: 'M7 6.5V17.5M17 6.5V17.5M4 9V15M20 9V15M7 12H17',
  x: 'M6 6 18 18M18 6 6 18', more: 'M5.5 12h.01M12 12h.01M18.5 12h.01', go: 'M9.5 6 15.5 12 9.5 18', swap: 'M5 9H19L15.5 5.5M19 15H5L8.5 18.5', stop: 'M8.2 3.8H15.8L20.2 8.2V15.8L15.8 20.2H8.2L3.8 15.8V8.2ZM12 8V12.8M12 16h.01', back: 'M14.5 6 8.5 12 14.5 18',
};
export const icon = (n, s = 24) => `<svg class="i" width="${s}" height="${s}" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="${n === 'more' ? 2.6 : 1.6}" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="${I[n]}"/></svg>`;
export const TAB_ICONS = ['home', 'body', 'book', 'bar'];

// ---- The phone.
const base = `
@font-face{font-family:Inter;src:url(../fonts/inter-var.woff2);font-weight:100 900}
@font-face{font-family:Archivo;src:url(../fonts/archivo-latin-wdth-normal.woff2);font-weight:100 900;font-stretch:62% 125%}
@font-face{font-family:SofiaC;src:url(../fonts/sofia-sans-condensed-latin-wght-normal.woff2);font-weight:1 1000}
@font-face{font-family:Sofia;src:url(../fonts/sofia-sans-latin-wght-normal.woff2);font-weight:1 1000}
*{box-sizing:border-box;margin:0;padding:0}
html{${sizes(std)};--w:402px;--h:874px}
html.ax{${sizes(ax5)};--w:375px;--h:667px}
body{width:var(--w);background:var(--ground);color:var(--ink);font-size:var(--body);line-height:1.35;font-variant-numeric:tabular-nums;-webkit-font-smoothing:antialiased}
.screen{position:relative;width:var(--w);height:var(--h);overflow:hidden;background:var(--ground)}
html.long .screen{height:auto;min-height:var(--h)}
button,a{font:inherit;color:inherit;background:none;border:0;text-align:left;text-decoration:none}
.i{flex:none;display:block}
.status{height:59px;padding:19px 30px 0 46px;display:flex;justify-content:space-between;font:600 17px/22px Inter;position:relative;z-index:5}
.status i{display:block;width:26px;height:13px;border:1.4px solid currentColor;border-radius:4px;opacity:.9;margin-top:4px;position:relative}.status i:after{content:"";position:absolute;inset:1.6px;background:currentColor;border-radius:1.6px;right:6px}
.isl{position:absolute;left:50%;top:11px;width:124px;height:36px;margin-left:-62px;border-radius:18px;background:#000}
html.ax .status{height:24px;padding:3px 14px 0;font-size:13px;line-height:18px}html.ax .isl{display:none}html.ax .status i{height:11px;width:22px}
.homebar{position:absolute;left:50%;bottom:8px;width:138px;height:5px;margin-left:-69px;border-radius:3px;background:var(--ink);z-index:9}html.ax .homebar{display:none}
`;
export const page = ({ title, css, body, dark, ax, long, lang = 'en', cls = '' }) => `<!doctype html><html lang="${lang}" class="${dark ? 'dark' : 'light'} ${ax ? 'ax' : ''} ${long ? 'long' : ''} ${cls}"><meta charset="utf-8"><title>${title}</title><style>${base}${css}</style><body><main class="screen"><div class="status"><span>9:41</span><div class="isl"></div><i></i></div>${body}<div class="homebar"></div></main></body></html>`;
