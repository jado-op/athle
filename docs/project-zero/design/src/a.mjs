// Direction A - Calm Light. Today's V9, settled: one lit card on the mist, and the halftone body on it.
import { M, page, figureSvg, halftone, icon, TAB_ICONS, TODAY, WEEK } from './lib.mjs';
export const css = `
html{--ground:#ECEBF1;--ink:#1A1820;--two:rgba(26,24,32,.72);--glass:rgba(255,255,255,.62);--edge:rgba(255,255,255,.9);--hair:rgba(26,24,32,.1);--solid:#fff;--act:#1C1B22;--onact:#fff}
html.dark{--ground:#0B0B0F;--ink:#fff;--two:rgba(255,255,255,.76);--glass:rgba(255,255,255,.08);--edge:rgba(255,255,255,.14);--hair:rgba(255,255,255,.13);--solid:#1D1D23;--contour:#D9D8E2;--act:#fff;--onact:#111014}
body{font-family:Inter,sans-serif;font-variant-numeric:normal;letter-spacing:-.011em}
.light .screen{background:radial-gradient(120% 50% at 50% 12%,#fff 0,transparent 60%),radial-gradient(90% 40% at 0 100%,#DDD8EF 0,transparent 70%),radial-gradient(80% 40% at 110% 70%,#F1EFDC 0,transparent 70%),#ECEBF1}
.pad{padding:0 20px}
.top{display:flex;align-items:center;gap:12px;height:44px}.av{width:44px;height:44px;border-radius:22px;background:var(--glass);border:1px solid var(--edge);display:grid;place-items:center;font-weight:500}
.top b{font-weight:500;font-size:var(--body)}
.two{color:var(--two)}.sub{font-size:var(--sub)}.foot{font-size:var(--foot)}
.card{border-radius:28px;padding:20px;position:relative;overflow:hidden}
.lemon{--ink:#1A1820;--two:rgba(26,24,32,.78);--act:#1C1B22;--onact:#fff;--hair:rgba(26,24,32,.16);color:var(--ink);background:linear-gradient(180deg,#D9D68C 0,#F1EE8B 26%,#F4F1A6 70%,#F3E9CF 100%)}
.lilac{--ink:#fff;--two:rgba(255,255,255,.9);--act:#fff;--onact:#1C1B22;--hair:rgba(255,255,255,.22);color:#fff;background:linear-gradient(180deg,#5F5A78 0,#6657B4 42%,#5344A8 100%)}
.coral{--ink:#fff;--two:rgba(255,255,255,.92);--act:#fff;--onact:#1C1B22;--hair:rgba(255,255,255,.24);color:#fff;background:linear-gradient(180deg,#7A4A48 0,#A8453F 38%,#97356B 100%)}
.glass{background:var(--glass);border:1px solid var(--edge)}
h1{font-weight:400;font-size:var(--large);line-height:1.12;letter-spacing:-.028em}
h2{font-weight:500;font-size:var(--t3);line-height:1.25;letter-spacing:-.018em}
.btn{display:flex;align-items:center;justify-content:center;min-height:56px;border-radius:28px;background:var(--act);color:var(--onact);font-weight:500;width:100%;padding:8px 20px;text-align:center}
.lnk{display:flex;align-items:center;justify-content:center;min-height:44px;width:100%;font-weight:500;font-size:var(--sub);text-align:center}
.rows{border-radius:20px;margin-top:12px}.rw{display:flex;align-items:center;gap:12px;min-height:56px;padding:8px 16px}.rw+.rw{border-top:1px solid var(--hair)}.rw span:last-child{margin-left:auto}
.tabs{position:absolute;left:20px;right:20px;bottom:26px;height:68px;border-radius:34px;padding:4px;background:var(--solid);border:1px solid var(--hair);display:flex;box-shadow:0 10px 24px rgba(20,18,30,.1);z-index:6}
.tabs a{flex:1;border-radius:30px;display:flex;flex-direction:column;align-items:center;justify-content:center;gap:2px;font-size:11px;font-weight:500;color:var(--two)}.tabs .on{background:var(--act);color:var(--onact)}
.big{font-weight:300;font-size:56px;line-height:1;letter-spacing:-.045em}.big small{font-size:var(--t3);font-weight:400;letter-spacing:-.01em;margin-left:4px}
/* you said - we changed: the V9 dotted guide joins the cause to the change */
.why{display:grid;grid-template-columns:18px 1fr;column-gap:12px;margin:18px 0 0}.why .n{width:10px;height:10px;border-radius:5px;border:1.6px solid var(--ink);margin:5px 0 0 4px}.why .n.f{background:var(--ink)}
.why.a{position:relative}.why.a:after{content:"";position:absolute;left:8px;top:20px;bottom:-14px;border-left:2px dotted var(--ink);opacity:.7}
html.ax .tabs{left:12px;right:12px;bottom:10px;height:72px}html.ax .tabs a{font-size:15px}
html.ax .halft{display:none}html.ax .av{font-size:22px;flex:none}html.ax header span{font-size:28px}html.ax .big small{margin-left:14px}html.ax .stick{position:absolute;left:0;right:0;bottom:0;padding:10px 12px 90px;background:var(--ground);z-index:5;--ground:#ECEBF1}html.ax .stick .btn{font-size:36px;min-height:68px}html.ax .lemon:has(.stick){position:static;overflow:visible}html.ax h1{line-height:1.06}html.ax .card{padding:16px}html.ax .pad{padding:0 12px}html.ax .top b{font-size:28px}
html.ax .split{display:block!important}html.ax .rw{flex-wrap:wrap}html.ax .rw span:last-child{margin-left:0;width:100%}
html.ax.long .screen{padding-bottom:180px}html.ax .hero{padding-right:0!important}
`;
export const tabs = (t, on) => `<nav class="tabs">${t.tabs.map((n, i) => `<a data-tap class="${i === on ? 'on' : ''}">${icon(TAB_ICONS[i])}<span>${n}</span></a>`).join('')}</nav>`;
export const top = (t, title) => `<header class="top pad"><a class="av" data-tap>M</a><b>${title}</b></header>`;

export const before = (o, t = M[o.lang ?? 'en']) => page({ ...o, title: 'A · Home before check-in', css, body: `${top(t, t.date)}
<div class="pad" style="padding-top:20px"><section class="card lilac" style="min-height:396px;display:flex;flex-direction:column">
 ${halftone('front', {}, { cls: 'halft', box: '15 0 70 200' })}
 <h1 class="hero" style="padding-right:120px">${t.ask}</h1><p class="two hero" style="margin-top:12px;padding-right:130px">${t.askLine}</p>
 <div style="margin-top:auto;position:relative"><button class="btn" data-tap>${t.check}</button><button class="lnk" data-tap style="margin-bottom:-12px">${t.skip}</button></div></section>
 <section class="rows glass"><div class="rw"><span>${t.today}</span><span class="two">${t.full}, 37 ${t.min}, ${t.planned.toLowerCase()}</span></div><div class="rw"><span>${t.tomorrow}</span><span class="two">${t.practice}, 17:00</span></div><div class="rw"><span>${t.sat}</span><span class="two">${t.game}, 11:00</span></div></section></div>
 <style>.halft{position:absolute;right:14px;top:22px;height:268px;color:#fff;opacity:.62}</style>${tabs(t, 0)}` });

export const after = (o, t = M[o.lang ?? 'en']) => page({ ...o, title: 'A · Home after check-in', css, body: `${top(t, t.date)}
<div class="pad" style="padding-top:20px"><section class="card lemon">
 ${halftone('front', TODAY, { cls: 'halft' })}
 <h1>${t.full}</h1><p class="big" style="margin-top:10px">31<small>${t.min}</small></p>
 <div class="why a"><div class="n"></div><div class="hero" style="padding-right:110px"><p class="foot two">${t.said}</p><p>${t.saidText}</p></div></div>
 <div class="why" style="margin-top:12px"><div class="n f"></div><div><p class="foot two">${t.changed}</p><p>${t.changedText}</p><p class="two sub" style="margin-top:6px">${t.same}</p></div></div>
 <div style="margin-top:20px"><div class="stick"><button class="btn" data-tap>${t.start}</button></div><button class="lnk" data-tap style="margin-bottom:-12px">${t.see}</button></div></section>
 <section class="rows glass"><button class="rw" data-tap style="width:100%"><span><span>${t.fresh}</span><br><span class="two sub">${t.freshLine}</span></span><span class="two">${icon('go', 20)}</span></button>
 <div class="rw"><span>${t.tomorrow}</span><span class="two">${t.practice}, 17:00</span></div><div class="rw"><span>${t.sat}</span><span class="two">${t.game}, 11:00</span></div></section></div>
 <style>.halft{position:absolute;right:16px;top:20px;height:212px;color:#1A1820}</style>${tabs(t, 0)}` });

export const live = (o, t = M[o.lang ?? 'en']) => page({ ...o, title: 'A · Live workout', css, body: `
<header class="pad" style="display:flex;justify-content:space-between;align-items:center"><button class="av" data-tap>${icon('x')}</button><span>12:40</span><button class="av" data-tap>${icon('more')}</button></header>
<div class="pad" style="display:flex;gap:4px;padding-top:14px">${Array.from({ length: 12 }, (_, i) => `<i style="flex:1;height:4px;border-radius:2px;background:var(--ink);opacity:${i < 4 ? 1 : i === 4 ? 0.5 : 0.14}"></i>`).join('')}</div>
<div class="pad" style="padding-top:16px"><p class="sub two">${t.of} · ${t.block}</p><h1 style="font-size:var(--t1);margin-top:2px">${t.sq}</h1>
<section class="card glass fig" style="height:286px;margin-top:12px;display:flex;justify-content:center;align-items:flex-end;padding:16px">${figureSvg('goblet-squat', 1, 'toon', { style: 'height:236px' })}</section>
<section class="card lemon" style="margin-top:12px"><div class="split" style="display:flex;align-items:flex-end;justify-content:space-between"><p class="big">6<small>${t.reps}</small></p><p class="big">14<small>kg</small></p></div><p class="sub" style="margin-top:12px"><b style="font-weight:500">${t.set}</b> <span class="two">· ${t.last}</span></p><p class="sub two">${t.effort}</p></section></div>
<footer class="pad ft"><div class="split" style="display:flex;gap:8px;margin-bottom:8px"><button class="glass hb" data-tap>${icon('stop', 22)}<span><b>${t.hurts}</b><br><span class="foot two">${t.hurtsLine}</span></span></button><button class="glass hb" data-tap>${icon('swap', 22)}<b>${t.swap}</b></button></div><button class="btn" data-tap>${t.done}</button></footer>
<style>.ft{position:absolute;left:0;right:0;bottom:30px}.hb{flex:1;min-height:60px;border-radius:20px;padding:8px 14px;display:flex;gap:10px;align-items:center;font-size:var(--sub)}.hb b{font-weight:500}
html.ax .fig{display:none!important}html.ax .ft{bottom:0;background:var(--ground);padding-top:8px;padding-bottom:10px}html.ax .ft .foot{display:none}html.ax .hb{font-size:28px;min-height:64px;width:100%;margin-bottom:6px}html.ax .ft .btn{font-size:36px;min-height:68px}html.ax .ft .hb:nth-child(2){display:none}html.ax.long .screen{padding-bottom:170px}</style>` });

const tag = (s, x, y, side, name, val, note) => `<div style="position:absolute;top:${y}px;${side}:${x}px;width:132px;text-align:${side}" class="tg"><p class="foot two">${name}</p><p style="font-weight:400;font-size:var(--t2);letter-spacing:-.02em;line-height:1.2">${val}</p><p class="foot two" style="line-height:1.3">${note}</p></div>`;
export const twin = (o, t = M.en) => page({ ...o, title: 'A · Twin', css, body: `${top(t, 'Twin')}
<div class="pad" style="padding-top:16px"><h1 style="font-size:var(--t1);line-height:1.22"><span class="two">Since August your</span> goblet squat <span class="two">went from</span> 10 to 14 kg<span class="two">.</span></h1>
<section class="card lilac" style="height:372px;margin-top:16px;padding:0">${halftone('front', WEEK, { spark: '#F2EC6B', cls: 'st' })}
<svg style="position:absolute;inset:0" width="362" height="372" fill="none" stroke="#fff" stroke-width="1.6" stroke-linecap="round" stroke-dasharray="0.1 5"><path d="M96 38H168"/><path d="M238 82H198"/><path d="M118 176H162"/></svg>
${[[181, 38], [184, 82], [170, 176]].map(([x, y]) => `<i style="position:absolute;left:${x - 13}px;top:${y - 13}px;width:26px;height:26px;border-radius:13px;background:rgba(255,255,255,.22);border:1.4px solid #fff;display:grid;place-items:center"><i style="width:8px;height:8px;border-radius:4px;background:#fff"></i></i>`).join('')}
${tag(0, 20, 14, 'left', 'Mind', 'Calmer', 'before games,<br>3 to 4 of 5')}${tag(0, 20, 70, 'right', 'Body', '7 h 40 min', 'sleep, close to<br>your usual')}${tag(0, 20, 152, 'left', 'Performing', '14 kg × 6', 'goblet squat,<br>4 kg more')}
<div style="position:absolute;left:20px;right:20px;bottom:0;border-top:1px solid var(--hair);height:64px;display:flex;align-items:center;justify-content:space-between"><div><p class="foot two">Learning</p><p>14 lessons</p></div><p class="foot two" style="text-align:right">last read:<br>One test is a snapshot</p></div></section>
<h2 style="margin:16px 0 8px">What changes your plan</h2><section class="card glass" style="padding:16px;border-radius:20px"><p>After your hardest leg days your legs usually feel normal again on day 4, not day 3.</p><p class="sub two" style="margin-top:4px">5 of 6 times. Your plan gives them that extra day.</p></section></div>
<style>.st{position:absolute;left:50%;margin-left:-48px;top:20px;height:276px;color:#fff}</style>${tabs(t, 1)}` });

// Noor's jumps come word for word from the lesson "One test is a snapshot" (content/src/campus).
const noor = [[44, 'Fresh'], [41, 'After hard practice'], [44, 'Fresh'], [45, 'Fresh']];
export const campus = (o, t = M.en) => page({ ...o, title: 'A · Campus', css, body: `<header class="pad" style="display:flex;justify-content:space-between;align-items:center"><button class="av" data-tap>${icon('back')}</button><span class="sub two">6 min</span></header>
<div class="pad" style="padding-top:16px"><h1>One test is a snapshot</h1><p style="margin-top:12px">If you jumped three times today with full rest, you wouldn’t get the same number three times.</p>
<section class="card coral" style="margin-top:20px"><p class="sub two">A made-up example: Noor, 16</p><p style="font-size:var(--t2);line-height:1.25;margin-top:4px;letter-spacing:-.02em">Two bests, one real</p>
<svg viewBox="0 0 322 190" style="display:block;margin:8px 0 0;overflow:visible" fill="#fff" font-family="Inter" font-size="13">
<rect x="0" y="${190 - 40 - (45.5 - 40) * 22}" width="322" height="44" rx="10" fill="#fff" opacity=".13"/>
${noor.map(([v, l], i) => { const x = 40 + i * 80, y = 150 - (v - 40) * 22; return `${Array.from({ length: Math.floor((150 - y) / 7) }, (_, k) => `<circle cx="${x}" cy="${150 - k * 7}" r="1.5" opacity=".6"/>`).join('')}<circle cx="${x}" cy="${y}" r="${i === 1 ? 6 : 7}" fill="${i === 1 ? 'none' : '#fff'}" stroke="#fff" stroke-width="1.8"/><text x="${x}" y="${y - 14}" text-anchor="middle" font-size="20">${v}</text>`; }).join('')}
<path d="M0 156H322" stroke="#fff" opacity=".3"/><text x="40" y="176" text-anchor="middle">fresh</text><text x="120" y="176" text-anchor="middle">tired</text><text x="200" y="176" text-anchor="middle">fresh</text><text x="280" y="176" text-anchor="middle">fresh</text></svg>
<p class="sub two">Jump height in cm, same mat. The band holds her fresh jumps: a change she can trust more than one good day.</p></section>
<section class="rows glass"><button class="rw" data-tap style="width:100%"><span>How noisy are tests?<br><span class="two sub">One study, 93 active students</span></span><span class="two">${icon('go', 20)}</span></button></section></div>
<footer class="pad" style="position:absolute;left:0;right:0;bottom:30px"><button class="btn" data-tap>Try it: what would you conclude?</button></footer>` });
