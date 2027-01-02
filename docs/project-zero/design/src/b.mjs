// Direction B - Team Sheet. The day as the sheet a coach pins up: ruled lines, big condensed type, and a blue pencil
// that crosses out what changed. No cards.
import { M, page, figureSvg, plate, icon } from './lib.mjs';
const css = `
html{--ground:#F3F5F4;--paper:#F3F5F4;--ink:#12201B;--two:#47564F;--rule:#B9C3BE;--mid:#93A39B;--pen:#1746C7;--act:#12201B;--onact:#F3F5F4}
html.dark{--ground:#16241E;--paper:#16241E;--ink:#EDF3EF;--two:#B5C4BC;--rule:#3E5248;--mid:#5D7469;--pen:#A9C1FF;--act:#EDF3EF;--onact:#16241E}
body{font-family:Sofia,sans-serif;font-size:calc(var(--body) + 1px)}
.pad{padding:0 20px}.two{color:var(--two)}.foot{font-size:calc(var(--foot) + 1px)}.sub{font-size:calc(var(--sub) + 1px)}
h1,.c{font-family:SofiaC,sans-serif;font-weight:600;letter-spacing:-.012em;line-height:.94}
h1{font-size:64px}.c{font-size:28px;line-height:1.1}.num{font-variant-numeric:tabular-nums}
.pen{color:var(--pen)}
.hd{display:flex;justify-content:space-between;align-items:center;min-height:44px;border-bottom:2px solid var(--ink);margin:0 20px}
.hd a{display:flex;align-items:center;min-height:44px;min-width:44px}
.ln{display:grid;grid-template-columns:1fr auto;column-gap:12px;align-items:center;min-height:44px;border-bottom:1px solid var(--rule);padding:7px 0}
.ln .c{font-size:22px;font-weight:500}
.x{position:relative;color:var(--two)}.x>span:first-child{background:linear-gradient(177deg,transparent calc(50% - .9px),var(--pen) calc(50% - .9px) calc(50% + .9px),transparent calc(50% + .9px))}
.btn{display:flex;align-items:center;justify-content:center;min-height:60px;background:var(--act);color:var(--onact);font:600 24px SofiaC;width:100%;border-radius:4px;text-align:center;padding:8px 16px;line-height:1.05}
.lnk{display:flex;align-items:center;justify-content:center;min-height:44px;width:100%;font-weight:500;text-align:center}
.tabs{position:absolute;left:0;right:0;bottom:0;height:80px;padding:0 20px;background:var(--ground);display:flex;z-index:6;border-top:1px solid var(--rule)}
.tabs a{flex:1;height:52px;display:flex;align-items:center;justify-content:center;font:500 19px SofiaC;color:var(--two);border-top:4px solid transparent;margin-top:-1px}.tabs .on{color:var(--ink);border-color:var(--ink);font-weight:650}
.wk{display:grid;grid-template-columns:repeat(4,1fr)}.wk div{padding:10px 8px 10px 0;border-right:1px solid var(--rule)}.wk div+div{padding-left:10px}.wk div:last-child{border:0}.wk .c{font-size:20px;font-weight:500;margin-top:2px}
html.ax .tabs{height:60px;padding:0 6px}html.ax .tabs a{font-size:20px}html.ax .hd,html.ax .pad{margin-left:12px;margin-right:12px}html.ax .pad{padding:0;}html.ax .hd .foot{font-size:26px}
html.ax h1{font-size:76px;line-height:.92}html.ax .c,html.ax .ln .c{font-size:52px;line-height:1}html.ax .ln{grid-template-columns:1fr;row-gap:4px;padding:12px 0}html.ax .wk{display:block}html.ax .wk div,html.ax .wk div+div{padding:12px 0;border-right:0;border-bottom:1px solid var(--rule)}
html.ax .btn{font-size:44px;min-height:72px}html.ax .hide{display:none!important}html.ax.long .screen{padding-bottom:80px}
`;
const tabs = (t, on) => `<nav class="tabs">${t.tabs.map((n, i) => `<a data-tap class="${i === on ? 'on' : ''}">${n}</a>`).join('')}</nav>`;
const head = (t, r) => `<header class="hd"><span class="foot">${t.dateShort}</span><a data-tap class="foot" style="justify-content:flex-end">${r}</a></header>`;
const week = (t) => `<div class="wk pad" style="padding:0;margin:0 20px;border-bottom:1px solid var(--rule)"><div><p class="foot two">${t.tomorrow}</p><p class="c">${t.practice}</p><p class="foot two">17:00</p></div><div><p class="foot two">${t.lang === 'de' ? 'Freitag' : 'Friday'}</p><p class="c">${t.rest}</p></div><div style="grid-column:span 2"><p class="foot two">${t.sat}, ${t.inDays}</p><p class="c">${t.game}</p><p class="foot two">11:00</p></div></div>`;
const ln = (n, d, x) => `<div class="ln ${x ? 'x' : ''}"><span class="c">${n}</span><span class="num">${x ? '' : d}</span></div>`;

export const before = (o, t = M[o.lang ?? 'en']) => page({ ...o, title: 'B · Home before check-in', css, body: `${head(t, t.name)}
<div class="pad" style="padding-top:22px"><h1 style="font-size:84px">${t.ask}</h1><p style="margin-top:14px;max-width:300px">${t.askLine}</p></div>
<div class="pad" style="margin-top:36px"><div class="ln" style="border-top:2px solid var(--ink)"><span class="c">${t.full}</span><span class="num">37 ${t.min}</span></div>${ln(t.sq, '2 × 6')}${ln(t.pu, '2 × 12')}${ln(t.row, '2 × 10')}<p class="foot two" style="padding-top:8px">Today as planned. It may change after your answers.</p></div>
<div style="position:absolute;left:20px;right:20px;bottom:92px"><button class="btn" data-tap>${t.check}</button><button class="lnk" data-tap>${t.skip}</button></div>${tabs(t, 0)}` });

export const after = (o, t = { ...M[o.lang ?? 'en'], lang: o.lang }) => page({ ...o, title: 'B · Home after check-in', css, body: `${head(t, t.name)}
<div class="pad" style="padding-top:18px"><h1>${t.full}</h1>
<div style="display:flex;align-items:baseline;gap:14px;margin-top:6px;flex-wrap:wrap"><span class="c x" style="font-size:48px"><span>37</span></span><span class="c pen" style="font-size:48px">31 ${t.min}</span></div></div>
<div class="pad" style="margin-top:14px"><div style="border-top:2px solid var(--ink)"></div>${ln(t.sq, '2 × 6')}${ln(t.pu, '2 × 12')}${ln(t.row, '2 × 10')}
<div class="note"><div>${`<div class="ln x"><span class="c">${t.step}</span></div><div class="ln x"><span class="c">${t.farm}</span></div>`}</div>
<p class="pen nt">${t.said}: ${t.saidText} ${t.out}</p></div>
<button class="lnk" data-tap style="justify-content:flex-start;text-align:left;min-height:52px;line-height:1.25"><span>${t.fresh} <span class="two">${t.freshLine}</span></span></button></div>
<div class="hide" style="border-top:1px solid var(--rule);margin:4px 20px 0"></div>${week(t)}
<div class="act"><button class="btn" data-tap>${t.start}</button></div>${tabs(t, 0)}
<style>.x>.c:first-child{background:linear-gradient(177deg,transparent calc(50% - .9px),var(--pen) calc(50% - .9px) calc(50% + .9px),transparent calc(50% + .9px));justify-self:start}
.note{display:grid;grid-template-columns:1fr 158px}.nt{border-left:3px solid var(--pen);margin:8px 0 8px 12px;padding-left:12px;font-weight:500;line-height:1.25;align-self:center}
.act{position:absolute;left:20px;right:20px;bottom:92px}html.ax .note{display:flex;flex-direction:column-reverse}html.ax .nt{margin:14px 0}html.ax .act{left:12px;right:12px;bottom:60px;padding:8px 0;background:var(--ground)}html.ax.long .screen{padding-bottom:160px}</style>` });

export const live = (o, t = M[o.lang ?? 'en']) => page({ ...o, title: 'B · Live workout', css, body: `<header class="hd"><a data-tap>${icon('x')}</a><span class="num">12:40</span><a data-tap style="justify-content:flex-end">${icon('more')}</a></header>
<div class="pad" style="padding-top:12px"><p class="sub two">${t.of}, ${t.block}</p><h1 style="margin-top:2px;font-size:56px" class="ttl">${t.sq}</h1></div>
<div class="hide" style="display:grid;grid-template-columns:1fr 1fr;margin:14px 20px 0;border-top:1px solid var(--rule);border-bottom:1px solid var(--rule)">${[0, 1].map((i) => `<div style="height:236px;display:flex;justify-content:center;align-items:flex-end;padding:10px 0 12px;position:relative;${i ? '' : 'border-right:1px solid var(--rule)'}"><span class="foot two" style="position:absolute;left:${i ? 10 : 0}px;top:8px">${['1 Start', '2 Bottom'][i]}</span>${figureSvg('goblet-squat', i, 'print', { style: `height:${i ? 148 : 208}px` })}</div>`).join('')}</div>
<div class="pad"><div class="setrow" style="display:flex;align-items:baseline;gap:10px;margin-top:14px"><span class="c num" style="font-size:92px;line-height:.9">6</span><span class="c">${t.reps}</span><span class="c num" style="font-size:92px;line-height:.9;margin-left:auto">14</span><span class="c">kg</span></div>
<div class="ln" style="margin-top:10px;border-top:1px solid var(--rule)"><span class="two">1</span><span class="num two">6 × 14 kg, ${o.lang === 'de' ? 'fertig' : 'done'}</span></div><div class="ln"><span>2</span><span style="font-weight:600">${t.effort}</span></div><p class="foot two" style="padding-top:8px">${t.last}</p></div>
<footer class="ft"><div style="display:flex;border-top:1px solid var(--rule)"><button class="hb" data-tap style="border-right:1px solid var(--rule)">${icon('stop', 22)}<span><b>${t.hurts}</b><br class="hide"><span class="foot two hide">${t.hurtsLine}</span></span></button><button class="hb hide" data-tap style="padding-left:14px">${icon('swap', 22)}<b>${t.swap}</b></button></div><button class="btn" data-tap>${t.done}</button></footer>
<style>.ft{position:absolute;left:20px;right:20px;bottom:30px;background:var(--ground)}.hb{flex:1;min-height:64px;display:flex;gap:10px;align-items:center;line-height:1.2}.hb b{font-weight:600;font-size:16px;white-space:nowrap}html.ax .hb b{font-size:inherit}html.ax .ft{left:12px;right:12px;bottom:0;padding-bottom:10px}html.ax .hd span.num{font-size:28px}html.ax .hb{font-size:30px;border:0!important}html.ax .ttl{font-size:64px!important}html.ax .setrow{flex-wrap:wrap}html.ax .setrow .num:nth-child(3){margin-left:0!important}html.ax.long .screen{padding-bottom:160px}</style>` });

export const twin = (o, t = M.en) => page({ ...o, title: 'B · Twin', css, body: `<header class="hd"><span class="foot">Twin</span><a data-tap class="foot" style="justify-content:flex-end">12 weeks</a></header>
<div class="pad" style="padding-top:16px"><h1 style="font-size:52px;white-space:nowrap">Mia, since August</h1></div>
<div style="display:grid;grid-template-columns:118px 1fr;column-gap:18px;margin:16px 20px 0;border-top:2px solid var(--ink)"><div style="padding-top:14px">${plate('front', { 'rectus-femoris': 1, 'vastus-lateralis': 1, 'vastus-medialis': 1 }, { style: '', cls: 'pl' })}<p class="foot two" style="margin-top:8px;line-height:1.3">Hatched: most work this week</p></div>
<div>${[['Performing', '10', '14 kg', 'Goblet squat, 6 reps'], ['Body', '', '7 h 50 min', 'Usual sleep. Last night 7 h 40.'], ['Mind', '3', '4 of 5', 'Calm before games, your answers'], ['Learning', '', '14 lessons', 'Last: One test is a snapshot']].map(([a, was, now, n]) => `<button data-tap class="tr"><span class="sub two">${a}</span><span class="c num" style="font-size:36px;display:block">${was ? `<span class="two" style="font-weight:500">${was} to</span> ` : ''}${now}</span><span class="sub">${n}</span></button>`).join('')}</div></div>
<div class="pad" style="margin-top:14px"><p class="c pen" style="font-size:24px">Changed in your plan</p><p style="margin-top:4px;line-height:1.3">After your hardest leg days your legs usually feel normal again on day <span class="x"><span>3</span></span> <b class="pen" style="font-weight:600">4</b>. Your plan gives them that extra day.</p><p class="foot two" style="margin-top:4px">5 of 6 times</p></div>
<style>.pl{width:118px;height:288px;display:block}.tr{display:block;width:100%;padding:8px 0 9px;border-bottom:1px solid var(--rule);line-height:1.25}</style>${tabs(t, 1)}` });

const noor = [[44, 'Monday, fresh'], [41, 'After a hard practice'], [44, 'Fresh, weeks later'], [45, 'Fresh, weeks later']];
export const campus = (o, t = M.en) => page({ ...o, title: 'B · Campus', css, body: `<header class="hd"><a data-tap>${icon('back')}</a><span class="foot">6 min</span></header>
<div class="pad" style="padding-top:18px"><h1 style="font-size:76px">One test is a snapshot</h1><p style="margin-top:14px;font-size:19px;line-height:1.35">If you jumped three times today with full rest, you wouldn’t get the same number three times.</p>
<p class="c" style="margin-top:26px;border-top:2px solid var(--ink);padding-top:10px;font-size:24px">Two bests, one real</p><p class="foot two">A made-up example. Noor, 16, jump height in cm</p>
<div style="margin-top:8px">${noor.map(([v, l], i) => `<div class="ln" style="grid-template-columns:128px 1fr 44px;min-height:48px;padding:4px 0"><span class="sub" style="line-height:1.2">${l}</span><svg viewBox="0 0 170 34" style="overflow:visible"><g stroke="var(--rule)">${Array.from({ length: 8 }, (_, k) => `<path d="M${k * 24} ${k % 2 ? 13 : 8}V${k % 2 ? 21 : 26}"/>`).join('')}<path d="M0 17H168"/></g><path d="M${(v - 39) * 24} 3V31" stroke="${i === 1 ? 'var(--mid)' : 'var(--ink)'}" stroke-width="5"/></svg><span class="c num" style="text-align:right;font-size:28px">${v}</span></div>`).join('')}</div>
<p style="margin-top:12px;line-height:1.3">The first best was mostly a good day. The later ones she can trust more.</p>
<button data-tap class="lnk" style="justify-content:space-between;border-top:1px solid var(--rule);margin-top:12px;min-height:56px;text-align:left;line-height:1.25"><span>How noisy are tests?<br><span class="two sub">One study, 93 active students</span></span>${icon('go', 20)}</button></div>
<footer style="position:absolute;left:20px;right:20px;bottom:30px"><button class="btn" data-tap>What would you conclude?</button></footer>` });
