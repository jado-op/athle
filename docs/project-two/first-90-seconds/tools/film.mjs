// Short films of real runs, with a mark where the finger lands. Usage: node film.mjs <folder> <name>
import fs from 'node:fs'; import path from 'node:path'; import { execFileSync } from 'node:child_process'; import { browser, open, walk } from './walk.mjs';
const [out, name] = process.argv.slice(2), FILMS = { A: { concept: 'A', who: 'nora' }, B: { concept: 'B', who: 'nora', door: 'compete' }, C: { concept: 'C', who: 'zoe' }, D: { concept: 'D', who: 'tom' }, D2: { concept: 'D', who: 'zoe' }, home: null }, size = { width: 786, height: 1704 };
const b = await browser(), t0 = Date.now(), c = await b.newContext({ viewport: size, recordVideo: { dir: out, size } }), p = await c.newPage(); p.setDefaultTimeout(9000);
await p.goto(`${process.env.URL0 ?? 'http://127.0.0.1:8123/index.html'}#${name === 'home' ? 'home' : 'try'}`); await p.waitForFunction(() => window.athle);
await p.addStyleTag({ content: `body{overflow:hidden!important}.device{position:fixed!important;inset:0 auto auto 0!important;margin:0!important;width:393px!important;height:852px!important;border-radius:0!important;box-shadow:none!important;zoom:2;z-index:50}
.finger{position:fixed;z-index:99;width:64px;height:64px;margin:-32px;border-radius:50%;background:rgb(90 80 200/.35);border:2px solid rgb(255 255 255/.8);pointer-events:none;animation:f .5s ease-out forwards}@keyframes f{from{transform:scale(.6);opacity:1}to{transform:scale(1.25);opacity:0}}` });
await p.evaluate(() => addEventListener('pointerdown', (e) => { const f = document.createElement('i'); f.className = 'finger'; f.style.left = e.clientX + 'px'; f.style.top = e.clientY + 'px'; document.body.append(f); setTimeout(() => f.remove(), 520); }, true));
let cut = 0; const ready = () => { cut ||= (Date.now() - t0) / 1000; };
const hold = (ms) => p.waitForTimeout(ms);
if (name === 'home') { const N = '.device .page:not(.leaving) ', go = async (k, idea = true) => { await p.evaluate(([k, idea]) => { athle.H.key = k; athle.H.idea = idea; athle.restart(); }, [k, idea]); await p.waitForSelector('.device .a-head'); await hold(cut ? 1500 : 300); if (!cut) { ready(); await hold(1500); } }, tap = async (s) => { await p.locator(N + s).first().click(); await hold(1100); };
  await go('ordinary'); await tap('[data-k=change]'); await tap('[data-k=lessTime]'); await hold(700); await p.locator(N + '.foot .btn').first().click(); await hold(1500); await p.locator(N + '.kept .link').click(); await hold(1200);
  for (const k of ['tomorrow', 'today', 'rest', 'open', 'done', 'evening', 'knee', 'head']) await go(k); }
else await walk(p, { ...FILMS[name], slow: 380, shot: async (n) => { if (!cut) { await hold(300); ready(); } return hold(/plan|countdown|whatif|read|home/.test(n) ? 1700 : 500); } });
const v = p.video(); await c.close(); await b.close(); const f = await v.path(), mp4 = path.join(out, name + '.mp4'); // MP4 plays everywhere, Safari included
execFileSync('ffmpeg', ['-v', 'error', '-y', '-ss', String(cut), '-i', f, '-vf', 'fps=30,scale=590:-2', '-c:v', 'libx264', '-crf', '23', '-preset', 'medium', '-threads', '1', '-pix_fmt', 'yuv420p', '-movflags', '+faststart', '-an', mp4]);
execFileSync('ffmpeg', ['-v', 'error', '-y', '-i', mp4, '-frames:v', '1', '-q:v', '3', path.join(out, name + '.jpg')]); console.log(name, cut, fs.statSync(mp4).size);
