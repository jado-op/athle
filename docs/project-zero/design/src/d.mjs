// D - Recommended mix. A's page, card and dotted body; B's correction on the Home card; C's four lines on the Twin.
import { M, page, halftone, icon, TODAY, WEEK } from './lib.mjs';
import { css as base, top, tabs, before as aBefore, live as aLive } from './a.mjs';
const css = base + `
.cut{position:relative;color:var(--two);background:linear-gradient(177deg,transparent calc(50% - .8px),var(--ink) calc(50% - .8px) calc(50% + .8px),transparent calc(50% + .8px))}
html.ax .ro .split span{white-space:normal!important}html.ax .ro{font-size:46px}html.ax .ro .split>span:last-child{font-size:48px!important}html.ax .plan{padding-top:16px}
`;
export const before = aBefore, live = aLive;
const W = {
  en: { out: 'We took out', lead: '<span class="two">Since August your</span> goblet squat <span class="two">went from</span> 10 to 14&nbsp;kg<span class="two">.</span>', aug: 'August', now: 'today', plan: 'Your legs usually need 4 days after hard leg days, not 3. Your plan gives them that.', n: '5 of 6 times',
    rows: [['Performing', 'goblet squat, 6 reps', '14 kg'], ['Body', 'sleep last night, usual 7 h 50', '7 h 40 min'], ['Mind', 'calm before games, was 3', '4 of 5'], ['Learning', 'last: One test is a snapshot', '14 lessons']] },
  de: { out: 'Wir haben gestrichen', lead: '<span class="two">Seit August:</span> Goblet Squat <span class="two">von</span> 10 auf 14&nbsp;kg<span class="two">.</span>', aug: 'August', now: 'heute', plan: 'Nach harten Bein&shy;tagen brauchen deine Beine meist 4 Tage, nicht 3. Dein Plan gibt sie ihnen.', n: '5 von 6 Mal',
    rows: [['Leistung', 'Goblet Squat, 6 Wdh.', '14 kg'], ['Körper', 'Schlaf letzte Nacht, sonst 7 h 50', '7 h 40'], ['Kopf', 'Ruhe vor Spielen, vorher 3', '4 von 5'], ['Lernen', 'zuletzt: Ein Test ist eine Moment&shy;aufnahme', '14 Lektionen']] },
};
export const after = (o, t = M[o.lang ?? 'en'], w = W[o.lang ?? 'en']) => page({ ...o, title: 'D · Home after check-in', css, body: `${top(t, t.date)}
<div class="pad" style="padding-top:20px"><section class="card lemon">
 ${halftone('front', TODAY, { cls: 'halft' })}
 <h1>${t.full}</h1><p class="big" style="margin-top:10px"><span class="cut" style="font-size:.64em;padding:0 3px;margin:0 12px 0 -3px" aria-label="was 37">37</span>31<small>${t.min}</small></p>
 <div class="why a"><div class="n"></div><div class="hero" style="padding-right:110px"><p class="foot two">${t.said}</p><p>${t.saidText}</p></div></div>
 <div class="why" style="margin-top:12px"><div class="n f"></div><div><p class="foot two">${w.out}</p><p><span class="cut">${t.step}</span></p><p><span class="cut">${t.farm}</span></p><p class="two sub" style="margin-top:6px">${t.same}</p></div></div>
 <div style="margin-top:20px"><div class="stick"><button class="btn" data-tap>${t.start}</button></div><button class="lnk" data-tap style="margin-bottom:-12px">${t.see}</button></div></section>
 <section class="rows glass"><button class="rw" data-tap style="width:100%"><span><span>${t.fresh}</span><br><span class="two sub">${t.freshLine}</span></span><span class="two">${icon('go', 20)}</span></button>
 <div class="rw"><span>${t.tomorrow}</span><span class="two">${t.practice}, 17:00</span></div><div class="rw"><span>${t.sat}</span><span class="two">${t.game}, 11:00</span></div></section></div>
 <style>.halft{position:absolute;right:16px;top:20px;height:212px;color:#1A1820}</style>${tabs(t, 0)}` });

const P = [[0, 0, 0.33, 0.33, 0.66, 0.66, 1], [0.6, 0.8, 0.5, 0.7, 0.9, 0.6, 0.7, 0.1, 0.6, 0.8, 0.7, 0.8, 0.6], [0, 0, 0.5, 0, 0.5, 1, 1], [0, 0.15, 0.3, 0.45, 0.7, 0.85, 1]];
const line = (v) => { const p = v.map((n, i) => [6 + (i / (v.length - 1)) * 308, 20 - n * 14]); return `<svg viewBox="0 0 320 26" style="display:block;width:100%;margin-top:6px" fill="none" stroke="#fff" aria-hidden="true"><polyline points="${p.map((q) => q.join(',')).join(' ')}" stroke-width="1.8" stroke-linecap="round" stroke-dasharray=".1 4.4"/>${p.map(([x, y], i) => i < p.length - 1 ? `<circle cx="${x}" cy="${y}" r="2.2" fill="#fff" stroke="none"/>` : `<circle cx="${x}" cy="${y}" r="5" fill="#F2EC6B" stroke="#fff" stroke-width="1.6"/>`).join('')}</svg>`; };
export const twin = (o, t = M[o.lang ?? 'en'], w = W[o.lang ?? 'en']) => page({ ...o, title: 'D · Twin', css, body: `${top(t, 'Twin')}
<div class="pad" style="padding-top:12px"><div style="position:relative;min-height:142px;display:flex;align-items:center"><h1 class="hero" style="font-size:var(--t1);line-height:1.2;padding-right:92px">${w.lead}</h1>${halftone('front', WEEK, { cls: 'halft' })}</div>
<section class="card lilac" style="margin-top:12px;padding:6px 20px 14px">${w.rows.map(([a, n, v], i) => `<button class="ro" data-tap><span class="split" style="display:flex;justify-content:space-between;align-items:flex-start;gap:8px"><span><span style="display:block;font-weight:500">${a}</span><span class="foot two" style="display:block">${n}</span></span><span style="display:block;font-size:var(--t2);letter-spacing:-.02em;white-space:nowrap;line-height:1.2">${v}</span></span>${line(P[i])}</button>`).join('')}
<p class="foot two" style="display:flex;justify-content:space-between"><span>${w.aug}</span><span>${w.now}</span></p></section>
<p class="plan" style="margin-top:14px;font-size:var(--call);line-height:1.3">${w.plan} <span class="two">${w.n}</span></p></div>
<style>.halft{position:absolute;right:4px;top:0;height:142px;color:var(--ink)}.ro{display:block;width:100%;padding:9px 0 7px}</style>${tabs(t, 1)}` });
