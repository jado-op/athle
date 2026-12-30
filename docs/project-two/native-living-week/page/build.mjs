// Writes index.html, and the pictures when given the folder of a picture run: node build.mjs [folder with big/ and small/]
import fs from 'node:fs'; import { execFileSync } from 'node:child_process'; import { ROWS, DETAILS, TABLE, OPEN, FILMS, LEAD } from './content.mjs';
const here = new URL('.', import.meta.url).pathname, src = process.argv[2], py = process.env.PY ?? 'python3';
const names = [...new Set([...ROWS.flatMap((r) => r.pics.map((p) => p[0])), ...DETAILS.map((d) => d[2])])];
const file = (n) => n.replace('/', '-').toLowerCase();
if (src) execFileSync(py, ['-I', '-c', `
import sys,json,os
from PIL import Image
src,out=sys.argv[1:3]
for n,f in json.loads(sys.argv[3]):
    p=f'{src}/{n}.png'
    if not os.path.exists(p): print('missing',n); continue
    i=Image.open(p).convert('RGB')
    if i.width>560: i=i.resize((560,round(i.height*560/i.width)),Image.LANCZOS)
    i.save(f'{out}/{f}.webp',quality=82,method=6)
`, src, here + 'media', JSON.stringify(names.map((n) => [n, file(n)]))], { stdio: 'inherit' });
const esc = (t) => t.replace(/&/g, '&amp;').replace(/</g, '&lt;');
const size = (n) => { const b = fs.readFileSync(`${here}media/${file(n)}.webp`), k = b.toString('latin1', 12, 16); return k === 'VP8 ' ? [b.readUInt16LE(26) & 0x3fff, b.readUInt16LE(28) & 0x3fff] : [1 + b.readUIntLE(24, 3), 1 + b.readUIntLE(27, 3)]; };
const pic = (n, alt, set) => { const [w, h] = size(n); return `<button type="button" class="shot" data-set="${set}" aria-label="Enlarge: ${esc(alt)}"><img src="media/${file(n)}.webp" width="${w}" height="${h}" loading="lazy" alt="${esc(alt)}"></button>`; };
const row = (r) => `<section id="${r.id}"><h2>${esc(r.name)}</h2><p class="say">${esc(r.say)}</p><div class="strip"><ul class="row" tabindex="0" aria-label="${esc(r.name)}">${r.pics.map(([n, t, d]) => `<li>${pic(n, t, r.id)}<h3>${esc(t)}</h3>${d ? `<p>${esc(d)}</p>` : ''}</li>`).join('')}</ul><div class="arrows"><button type="button" data-go="-1" aria-label="Back">←</button><button type="button" data-go="1" aria-label="On">→</button></div></div></section>`;
const film = (f) => `<figure><video controls muted preload="none" playsinline poster="media/${f.id}.jpg" src="media/${f.id}.mp4" width="${f.w}" height="${f.h}" aria-label="${esc(f.name)}"></video><figcaption><b>${esc(f.name)}</b> ${esc(f.note)}</figcaption></figure>`;
fs.writeFileSync(here + 'index.html', `<!DOCTYPE html>
<html lang="en"><head><meta charset="utf-8"><title>ATHLE's native Living Week</title>
<meta name="claude:search" content="Pictures and films of the new setup in the ATHLE iPhone app, next to the setup from before, for the same invented ski racer. A light page with rows of phone screens that can be enlarged, a short comparison table and a list of what isn't good enough yet.">
<meta name="viewport" content="width=device-width, initial-scale=1"><link rel="stylesheet" href="styles.css"></head><body>
<header><div><h1>${esc(LEAD.title)}</h1><p class="lead">${esc(LEAD.text)}</p><p class="small">${esc(LEAD.small)}</p></div><div class="films">${FILMS.map(film).join('')}</div></header>
<main>${row(ROWS[0])}
<section id="compared"><h2>The same ski racer, both ways</h2><div class="scroll"><table class="stack"><thead><tr><th scope="col">Question</th><th scope="col">Setup from before</th><th scope="col">The Living Week</th></tr></thead><tbody>${TABLE.map((r) => `<tr>${r.map((c, i) => i ? `<td data-l="${['', 'Before', 'Living Week'][i]}">${esc(c)}</td>` : `<th scope="row">${esc(c)}</th>`).join('')}</tr>`).join('')}</tbody></table></div></section>
${ROWS.slice(1).map(row).join('\n')}
<section id="details"><h2>Small things, and why they are there</h2><ul class="details">${DETAILS.map(([t, d, n]) => `<li>${pic(n, t, 'details')}<div><h3>${esc(t)}</h3><p>${esc(d)}</p></div></li>`).join('')}</ul></section>
<section id="open"><h2>What isn't good enough yet</h2><ul class="open">${OPEN.map(([t, d]) => `<li><b>${esc(t)}</b> ${esc(d)}</li>`).join('')}</ul></section></main>
<dialog><button type="button" class="close" aria-label="Close">×</button><button type="button" class="prev" aria-label="Previous picture">←</button><figure><img alt=""><figcaption></figcaption></figure><button type="button" class="next" aria-label="Next picture">→</button></dialog>
<script src="page.js"></script></body></html>\n`);
console.log('written', names.length, 'pictures');
