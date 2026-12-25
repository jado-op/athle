// node render.mjs [abcd] -> html/ and png (in $OUT), plus contrast, tap-size and overflow checks.
import fs from 'node:fs'; import path from 'node:path'; import { createRequire } from 'node:module';
import { HERE } from './lib.mjs';
const { chromium } = createRequire('/tmp/')('playwright');
const OUT = process.env.OUT ?? '/tmp/design-out'; fs.mkdirSync(OUT, { recursive: true }); fs.mkdirSync(path.join(HERE, 'html'), { recursive: true });
const jobs = [];
for (const d of (process.argv[2] ?? 'abcd')) {
  const m = await import(`./${d}.mjs`);
  for (const s of ['before', 'after', 'live', 'twin', 'campus'].filter((s) => m[s])) for (const dark of [false, true]) jobs.push([`${d}-${s}-${dark ? 'dark' : 'light'}`, m[s]({ dark })]);
  for (const s of d === 'd' ? ['after', 'twin'] : ['after', 'live']) for (const long of [false, true]) jobs.push([`${d}-${s}-stress${long ? '-whole' : ''}`, m[s]({ ax: true, lang: 'de', long })]);
}
const browser = await chromium.launch(); const report = [];
const parse = (c) => { const n = c.match(/[\d.]+/g).map(Number); return [n[0], n[1], n[2], n[3] ?? 1]; };
const L = (r, g, b) => { const f = (v) => ((v /= 255) <= 0.04045 ? v / 12.92 : ((v + 0.055) / 1.055) ** 2.4); return 0.2126 * f(r) + 0.7152 * f(g) + 0.0722 * f(b); };
for (const [name, html] of jobs) {
  const file = path.join(HERE, 'html', `${name}.html`); fs.writeFileSync(file, html);
  const ax = name.includes('stress'); const p = await browser.newPage({ viewport: ax ? { width: 375, height: 667 } : { width: 402, height: 874 }, deviceScaleFactor: 2 });
  await p.goto('file://' + file); await p.evaluate(() => document.fonts.ready);
  await p.screenshot({ path: path.join(OUT, `${name}.png`), fullPage: true });
  const info = await p.evaluate(() => {
    const texts = []; const w = document.createTreeWalker(document.querySelector('.screen'), NodeFilter.SHOW_TEXT);
    while (w.nextNode()) { const n = w.currentNode; if (!n.data.trim() || ['STYLE', 'SCRIPT'].includes(n.parentElement.tagName)) continue; const r = document.createRange(); r.selectNodeContents(n); const e = n.parentElement, cs = getComputedStyle(e);
      let op = 1; for (let q = e; q; q = q.parentElement) op *= +getComputedStyle(q).opacity;
      for (const b of r.getClientRects()) if (b.width > 1) texts.push({ t: n.data.trim().slice(0, 28), x: b.x, y: b.y, w: b.width, h: b.height, struck: !!e.closest('.x,.cut'), c: e.closest('svg') ? cs.fill : cs.color, op, s: parseFloat(cs.fontSize), wt: +cs.fontWeight }); }
    const taps = [...document.querySelectorAll('[data-tap]')].map((e) => { const b = e.getBoundingClientRect(); return { t: e.textContent.trim().slice(0, 20), w: b.width, h: b.height }; }).filter((b) => b.w > 0 && (b.w < 43.9 || b.h < 43.9));
    const W = innerWidth; return { texts, taps, over: texts.filter((t) => t.x < -0.5 || t.x + t.w > W + 0.5).map((t) => t.t) };
  });
  await p.addStyleTag({ content: '*{color:transparent!important}svg text{fill:transparent!important}' });
  const bg = await p.screenshot({ fullPage: true, scale: 'css' });
  const px = await p.evaluate(async ([b64, rects]) => { const im = new Image(); im.src = 'data:image/png;base64,' + b64; await im.decode(); const c = document.createElement('canvas'); c.width = im.width; c.height = im.height; const g = c.getContext('2d'); g.drawImage(im, 0, 0);
    return rects.map((r) => { const x = Math.max(0, r.x | 0), y = Math.max(0, r.y | 0); if (x >= im.width || y >= im.height) return []; const d = g.getImageData(x, y, Math.max(1, Math.min(r.w | 0, im.width - x)), Math.max(1, Math.min(r.h | 0, im.height - y))).data; const o = []; for (let i = 0; i < d.length; i += 4 * 7) o.push([d[i], d[i + 1], d[i + 2]]); return o; }); }, [bg.toString('base64'), info.texts]);
  let worst = 99; const bad = new Set();
  info.texts.forEach((t, i) => { const [r, g, b, a0] = parse(t.c), a = a0 * t.op; const cs = px[i].map(([x, y, z]) => { const f = L(r * a + x * (1 - a), g * a + y * (1 - a), b * a + z * (1 - a)), k = L(x, y, z); return (Math.max(f, k) + 0.05) / (Math.min(f, k) + 0.05); }).sort((m, n) => m - n); if (!cs.length) return;
    const v = cs[Math.floor(cs.length * (t.struck ? 0.4 : 0.02))]; const need = t.s >= 24 || (t.s >= 18.66 && t.wt >= 700) ? 3 : 4.5; worst = Math.min(worst, v); if (v < need) bad.add(`${t.t} ${v.toFixed(1)}<${need}`); });
  report.push({ name, worst: +worst.toFixed(2), texts: info.texts.length, lowContrast: [...bad], smallTaps: info.taps, offscreen: info.over }); await p.close();
}
await browser.close();
const f = path.join(OUT, `checks-${process.argv[2] ?? 'abcd'}.json`); fs.writeFileSync(f, JSON.stringify(report, null, 1));
for (const r of report) console.log(r.name, 'worst', r.worst, r.lowContrast.length ? 'LOW ' + r.lowContrast.join('; ') : '', r.smallTaps.length ? 'TAP ' + JSON.stringify(r.smallTaps) : '', r.offscreen.length ? 'OFF ' + r.offscreen.join('; ') : '');
