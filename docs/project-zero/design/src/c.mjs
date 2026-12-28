// Direction C - Long Exposure. One line of time runs through every screen; the athlete's own movement is printed on it
// as multiple exposures: past filled and fading, now bright, ahead only an outline. Words and buttons sit low, by the thumb.
import { M, page, figure, shapes, bounds, icon, TAB_ICONS, figureSvg } from './lib.mjs';
const css = `
html{--ground:#E6EAED;--ink:#0E151B;--two:#43505A;--past:#A9B4BC;--line:#0E151B;--now:#0E151B;--lit:#F2EC6B;--act:#0E151B;--onact:#fff;--sheet:#F6F8F9;--rule:#CCD4D9}
html.dark{--ground:#1B2E38;--ink:#F3F6F7;--two:#BCCAD1;--past:#4F6672;--line:#9DB0BA;--now:#F2EC6B;--lit:#F2EC6B;--act:#F3F6F7;--onact:#1B2E38;--sheet:#263C48;--rule:#3B5360;--contour:#F3F6F7;--band:.22}
body{font-family:Archivo,sans-serif;font-variation-settings:"wdth" 100;letter-spacing:-.004em}
.pad{padding:0 24px}.two{color:var(--two)}.foot{font-size:var(--foot)}.sub{font-size:var(--sub)}
h1,.w{font-stretch:125%;font-variation-settings:"wdth" 122;font-weight:560;letter-spacing:-.03em;line-height:1.06}h1{font-size:34px}
.num{font-variant-numeric:tabular-nums}
.pic{position:absolute;left:0;top:0;width:402px;overflow:visible}.pic text{font-family:Archivo;fill:var(--ink)}
.btn{display:flex;align-items:center;justify-content:center;min-height:60px;border-radius:14px;background:var(--act);color:var(--onact);font-weight:600;width:100%;padding:8px 18px;text-align:center}
.lnk{display:flex;align-items:center;min-height:44px;font-weight:500;color:var(--ink)}
.low{position:absolute;left:0;right:0;bottom:96px;padding:0 24px}
.tabs{position:absolute;left:0;right:0;bottom:0;height:84px;padding:0 12px 24px;display:flex;z-index:6;background:var(--ground)}
.tabs:before{content:"";position:absolute;left:0;right:0;top:0;border-top:1.5px solid var(--past)}
.tabs a{flex:1;position:relative;display:flex;align-items:center;justify-content:center;font-size:15px;font-weight:500;color:var(--two)}.tabs .on{color:var(--ink);font-weight:650}.tabs .on:before{content:"";position:absolute;top:-6px;left:50%;margin-left:-7px;width:12px;height:12px;border-radius:7px;background:var(--lit);border:2px solid var(--ink)}
.hl{background:linear-gradient(var(--lit),var(--lit)) 0 88%/100% 42% no-repeat;padding:0 3px;margin:0 -3px}html.dark .hl{background:none;color:var(--lit);padding:0;margin:0}
html.ax h1{font-size:46px;letter-spacing:-.04em;font-variation-settings:"wdth" 100}html.ax .low{position:static;padding:0 12px}html.ax .pic,html.ax .hide{display:none!important}html.ax .tabs{height:60px;padding:0 4px}html.ax .tabs a{font-size:17px}html.ax .pad{padding:0 12px}html.ax .btn{font-size:38px;min-height:68px}html.ax .stick{position:absolute;left:12px;right:12px;bottom:60px;z-index:5;padding:8px 0 14px;background:var(--ground)}html.ax .pad>.lnk:first-child,html.ax header .num{font-size:28px}html.ax.long .screen{padding-bottom:160px}
`;
const tabs = (t, on) => `<nav class="tabs">${t.tabs.map((n, i) => `<a data-tap class="${i === on ? 'on' : ''}">${n}</a>`).join('')}</nav>`;
/** One exposure standing on the line: x = middle, y = ground, h = height in points. */
function put(slug, i, x, y, h, look, o = {}) {
  const b = bounds(shapes(slug, i).shapes), k = h / b[3];
  return `<g transform="translate(${(x - (b[0] + b[2] / 2) * k).toFixed(1)},${(y - (b[1] + b[3]) * k).toFixed(1)}) scale(${k.toFixed(4)})" opacity="${o.op ?? 1}">${figure(slug, i, look, { ink: o.ink, ground: 'var(--ground)' })}</g>`;
}
const txt = (x, y, s, o = {}) => `<text x="${x}" y="${y}" text-anchor="${o.a ?? 'middle'}" font-size="${o.s ?? 13}" font-weight="${o.w ?? 450}" ${o.f ? `style="fill:${o.f}"` : ''}>${s}</text>`;
const mark = (x, y, r = 7) => `<circle cx="${x}" cy="${y}" r="${r}" fill="var(--lit)" stroke="var(--ink)" stroke-width="2"/>`;
const strip = (now) => { const Y = 382; return `<svg class="pic" height="470" viewBox="0 0 402 470" aria-hidden="true"><path d="M0 ${Y}H168" stroke="var(--line)" stroke-width="2"/><path d="M168 ${Y}H402" stroke="var(--line)" stroke-width="2" stroke-dasharray="2 6"/>
${put('soccer-dribble', 2, 46, Y, 118, 'solid', { ink: 'var(--past)' })}
${put('soccer-dribble', 6, 262, Y, 104, 'open', { ink: 'var(--two)' })}${put('soccer-side-foot-pass', 0, 368, Y, 104, 'open', { ink: 'var(--two)' })}
${now}${txt(24, Y + 26, 'Yesterday', { a: 'start', f: 'var(--two)' })}${txt(24, Y + 43, 'practice', { a: 'start', f: 'var(--two)' })}${txt(262, Y + 26, 'Tomorrow', { f: 'var(--two)' })}${txt(262, Y + 43, 'practice', { f: 'var(--two)' })}${txt(368, Y + 26, 'Saturday', { f: 'var(--two)' })}${txt(368, Y + 43, 'game', { f: 'var(--two)' })}${txt(150, Y + 26, 'Today', { w: 650 })}${mark(150, Y)}</svg>`; };

export const before = (o, t = M[o.lang ?? 'en']) => page({ ...o, title: 'C · Home before check-in', css, body: `<div style="position:absolute;top:40px;left:0">${strip(put('goblet-squat', 0, 150, 382, 256, 'open', { ink: 'var(--ink)' }))}</div>
<div class="pad" style="position:relative;display:flex;justify-content:space-between"><span class="lnk">${t.dateShort}</span><a class="lnk" data-tap style="min-width:44px;justify-content:flex-end">${t.name}</a></div>
<div class="low"><h1 style="font-size:42px">${t.ask}</h1><p class="two" style="margin:12px 0 22px">${t.askLine}</p><button class="btn" data-tap>${t.check}</button><button class="lnk" data-tap style="width:100%;justify-content:center">${t.skip}</button></div>${tabs(t, 0)}` });

const ticks = `<svg class="hide" viewBox="0 0 354 18" style="display:block;margin:14px 0 8px;overflow:visible" aria-hidden="true">${Array.from({ length: 14 }, (_, i) => `<rect x="${i * 25.4}" y="${i < 12 ? 2 : 3}" width="${i < 12 ? 22 : 20}" height="${i < 12 ? 14 : 12}" rx="4" fill="${i < 12 ? 'var(--ink)' : 'none'}" ${i < 12 ? '' : 'stroke="var(--two)" stroke-width="1.5" stroke-dasharray="3 3"'}/>`).join('')}</svg>`;
export const after = (o, t = M[o.lang ?? 'en']) => page({ ...o, title: 'C · Home after check-in', css, body: `<div class="up">${strip(put('goblet-squat', 0, 128, 382, 256, 'solid', { ink: 'var(--past)' }) + put('goblet-squat', 1, 158, 382, 166, 'solid', { ink: 'var(--now)' }))}</div>
<div class="pad" style="position:relative;display:flex;justify-content:space-between"><span class="lnk">${t.dateShort}</span><a class="lnk hide" data-tap style="min-width:44px;justify-content:flex-end">${t.name}</a></div>
<div class="low"><h1>${t.full}, <span class="hl">31 ${t.min}</span></h1>${ticks}<p class="foot two hide">12 exercises now, 14 before</p>
<p style="margin-top:14px"><span class="two">${t.said}:</span> ${t.saidText}</p><p style="margin-top:6px"><span class="two">${t.changed}:</span> ${t.changedText}</p>
<button class="lnk sub" data-tap style="margin:4px 0 12px;text-align:left;line-height:1.3"><span>${t.fresh} <span class="two">${t.freshLine}</span></span></button><div class="stick"><button class="btn" data-tap>${t.start}</button></div></div>${tabs(t, 0)}
<style>.up .pic{top:-44px}html:not(.ax) .screen>.pad{z-index:2}</style>` });

export const live = (o, t = M[o.lang ?? 'en']) => page({ ...o, title: 'C · Live workout', css, body: `<svg class="pic" height="480" viewBox="0 0 402 480" aria-hidden="true"><path d="M0 456H402" stroke="var(--line)" stroke-width="2"/>${put('goblet-squat', 0, 108, 456, 292, 'solid', { ink: 'var(--past)', op: 0.75 })}${put('goblet-squat', 1, 240, 456, 206, 'toon')}${mark(240, 456)}</svg>
<header class="pad" style="position:relative;display:flex;justify-content:space-between;align-items:center"><button class="lnk" data-tap style="min-width:44px">${icon('x')}</button><span class="num">12:40</span><button class="lnk" data-tap style="min-width:44px;justify-content:flex-end">${icon('more')}</button></header>
<div class="pad" style="position:relative;padding-top:6px"><h1>${t.sq}</h1><p class="sub two" style="margin-top:4px">${t.of}, ${t.block}</p></div>
<div class="low lv"><div class="vals" style="display:flex;align-items:baseline;justify-content:space-between"><p><span class="w num" style="font-size:76px;font-weight:500">6</span> ${t.reps}</p><p><span class="w num" style="font-size:76px;font-weight:500">14</span> kg</p></div>
<p class="sub" style="margin:6px 0 16px"><b style="font-weight:650">${t.set}.</b> ${t.effort}</p></div>
<footer class="ft"><div style="display:flex;gap:8px"><button class="hb" data-tap>${icon('stop', 22)}<span><b>${t.hurts}</b><br class="hide"><span class="foot two hide">${t.hurtsLine}</span></span></button><button class="hb hide" data-tap>${icon('swap', 22)}<b>${t.swap}</b></button></div><button class="btn" data-tap style="margin-top:8px">${t.done}</button></footer>
<style>.lv{bottom:178px}.ft{position:absolute;left:24px;right:24px;bottom:32px;background:var(--ground)}.hb{flex:1;min-height:62px;border-radius:14px;background:var(--sheet);display:flex;gap:10px;align-items:center;padding:8px 12px;font-size:var(--sub);line-height:1.25}.hb b{font-weight:600}html.ax .ft{left:12px;right:12px;bottom:0;padding:8px 0 10px}html.ax .hb{font-size:30px}html.ax .vals{flex-wrap:wrap}html.ax.long .screen{padding-bottom:170px}</style>` });

// Twin: the same line, twelve weeks long. The jump is the athlete's own test; the four strands are the whole athlete.
const X = (w) => 24 + (w / 12) * 348;
const strand = (r, name, now, note, pts, lit) => { const y = (v) => (r + 66 - v * 17).toFixed(1); return `<g>${txt(24, r + 12, name, { a: 'start', w: 600, s: 15 })}${txt(24, r + 29, note, { a: 'start', f: 'var(--two)' })}${txt(378, r + 14, now, { a: 'end', w: 560, s: 20 })}<polyline points="${pts.map(([w, v]) => `${X(w).toFixed(1)},${y(v)}`).join(' ')}" fill="none" stroke="${lit ? 'var(--now)' : 'var(--ink)'}" stroke-width="2"/>${pts.map(([w, v], i) => i === pts.length - 1 ? mark(X(w), y(v), 5) : `<circle cx="${X(w)}" cy="${y(v)}" r="2.6" fill="var(--ink)"/>`).join('')}</g>`; };
export const twin = (o, t = M.en) => { const b = [0, 0, 0, 0]; return page({ ...o, title: 'C · Twin', css, body: `<svg class="pic" height="780" viewBox="0 0 402 780" aria-hidden="true">
<g transform="translate(24,318) scale(1.04)">${[0, 1, 2, 3].map((i) => `<g opacity="${[0.55, 0.7, 0.85, 1][i]}">${figure('broad-jump', i, 'solid', { ink: 'var(--past)' })}</g>`).join('')}${figure('broad-jump', 4, 'solid', { ink: 'var(--now)' })}</g>
${txt(318, 262, '2.12 m', { s: 20, w: 560, a: 'start' })}<path d="M0 318H402" stroke="var(--line)" stroke-width="2"/>
${strand(338, 'Performing', '14 kg × 6', 'goblet squat, from 10 kg', [[0, 0], [2, 0], [4, 0.5], [6, 0.5], [8, 1], [10, 1], [12, 1.5]], true)}
${strand(424, 'Body', '7 h 40 min', 'sleep last night, usual 7 h 50', [[0, 0.8], [1, 1], [2, 0.7], [3, 0.9], [4, 1.1], [5, 0.8], [6, 0.9], [7, 0.4], [8, 0.8], [9, 1], [10, 0.9], [11, 1], [12, 0.9]])}
${strand(510, 'Mind', '4 of 5', 'calm before games, from 3', [[0, 0], [2, 0], [4, 0.5], [6, 0], [8, 0.5], [10, 1], [12, 1]])}
${strand(596, 'Learning', '14 lessons', 'last: One test is a snapshot', [[0, 0], [2, 0.2], [4, 0.4], [6, 0.6], [8, 1], [10, 1.2], [12, 1.4]])}
${txt(24, 688, 'August', { a: 'start', f: 'var(--two)' })}${txt(378, 688, 'today', { a: 'end', f: 'var(--two)' })}</svg>
<div class="pad" style="position:relative;padding-top:4px"><h1>Mia, 12 weeks</h1><p class="two sub" style="margin-top:6px">Broad jump 2.05, 2.08, then 2.12 m. Test again the same way before you call it a change.</p></div>
<div class="low" style="bottom:88px"></div><div style="position:absolute;left:24px;right:24px;top:700px" class="sub"><button class="lnk" data-tap style="text-align:left;line-height:1.3"><span>Your legs usually need 4 days after hard leg days, not 3. Your plan gives them that. <span class="two">5 of 6 times</span></span></button></div>${tabs(t, 1)}` }); };

export const campus = (o, t = M.en) => { const Y = 640, v = [[44, 'fresh'], [41, 'tired'], [44, 'fresh'], [45, 'fresh']]; const top = (n) => 392 - (n - 41) * 17; return page({ ...o, title: 'C · Campus', css, body: `<svg class="pic" height="720" viewBox="0 0 402 720" aria-hidden="true"><rect x="0" y="${top(45.2)}" width="402" height="${top(43.8) - top(45.2)}" fill="var(--lit)" style="opacity:var(--band,.75)"/>
${v.map(([n], i) => put('vertical-jump', 3, 62 + i * 92, top(n) + 182, 182, 'solid', { ink: i === 1 ? 'var(--past)' : i === 3 ? 'var(--now)' : 'var(--two)' })).join('')}
<path d="M0 ${Y - 30}H402" stroke="var(--line)" stroke-width="2"/>${v.map(([n, l], i) => txt(62 + i * 92, Y - 38, n, { s: 22, w: 560 }) + txt(62 + i * 92, Y - 8, l, { f: 'var(--two)' })).join('')}</svg>
<header class="pad" style="position:relative;display:flex;justify-content:space-between;align-items:center"><button class="lnk" data-tap style="min-width:44px">${icon('back')}</button><span class="sub two">6 min</span></header>
<div class="pad" style="position:relative;padding-top:4px"><h1>One test is a snapshot</h1><p style="margin-top:10px">If you jumped three times today with full rest, you wouldn’t get the same number three times.</p></div>
<div class="low" style="bottom:32px"><p class="sub"><b style="font-weight:650">A made-up example.</b> Noor, 16, jump height in cm. The first best was mostly a good day. The later ones she can trust more. <span class="two">Differences drawn larger.</span></p><button class="lnk sub" data-tap style="width:100%;justify-content:space-between;margin:4px 0"><span>How noisy are tests? One study, 93 students</span>${icon('go', 20)}</button><button class="btn" data-tap>What would you conclude?</button></div>` }); };
