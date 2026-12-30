// Writes index.html and the pictures from content.mjs. Usage: node build.mjs [folder with the picture runs]   (without a folder only the text is written)
import fs from 'node:fs'; import { execFileSync } from 'node:child_process'; import { WHO, KIND, AREAS, TAKE, FILMS } from './content.mjs'; import { PICS } from './pictures.mjs';
const here = new URL('.', import.meta.url).pathname, src = process.argv[2], py = process.env.PY ?? 'python3';
if (src) execFileSync(py, ['-I', '-c', `
import sys,json,os
from PIL import Image
src,out,pics=sys.argv[1],sys.argv[2],json.loads(sys.argv[3])
for n,f in pics.items():
    p=next((src+'/'+f+e for e in ('.png','.jpg','.webp') if os.path.exists(src+'/'+f+e)),None)
    if not p: print('missing',n,f); continue
    i=Image.open(p).convert('RGB')
    if '/proto/' in p: e=round(i.width*.012); i=i.crop((e,e,i.width-e,i.height-e))
    if n.startswith('nav-'): i=i.crop((0,int(i.height*.86),i.width,i.height))
    if i.width>520: i=i.resize((520,round(i.height*520/i.width)),Image.LANCZOS)
    i.save(f'{out}/{n}.webp',quality=80,method=6)
`, src, here + 'media', JSON.stringify(PICS)], { stdio: 'inherit' });
const esc = (t) => t.replace(/&/g, '&amp;').replace(/</g, '&lt;'), size = (n) => { const b = fs.readFileSync(`${here}media/${n}.webp`), k = b.toString('latin1', 12, 16); return k === 'VP8 ' ? [b.readUInt16LE(26) & 0x3fff, b.readUInt16LE(28) & 0x3fff] : [1 + (b.readUIntLE(24, 3)), 1 + b.readUIntLE(27, 3)]; };
const pic = (n, alt, a) => { const [w, h] = size(n); return `<button type="button" class="shot" data-area="${a}" aria-label="Enlarge: ${esc(alt)}"><img src="media/${n}.webp" width="${w}" height="${h}" loading="lazy" alt="${esc(alt)}"></button>`; };
const cell = (a, k) => { const v = a.v[k], [name] = WHO[k];
  const body = v.kind === 'same' ? `<div class="blank"><p>Looks like ${v.like === 'live' ? 'the live version' : 'the combined app'}.</p></div>` : v.img ? `<div class="pics${v.more ? ' two' : ''}">${[v.img, ...(v.more ?? [])].map((n, i) => pic(n, `${a.name}, ${name}${i ? ', second picture' : ''}`, a.id)).join('')}</div>` : `<div class="blank"><p>${v.kind === 'idea' && k === 'next' ? 'Nothing to show yet.' : 'No picture.'}</p></div>`;
  return `<li class="cell ${v.kind}${v.img?.startsWith('nav-') ? ' wide' : ''}"><h3>${name}</h3><p class="kind">${k !== 'next' && v.kind === 'idea' ? 'Not in this version' : KIND[v.kind]}</p>${body}${v.note ? `<p class="note">${esc(v.note)}</p>` : ''}</li>`; };
const area = (a) => `<section id="${a.id}" class="area"><h2>${a.name}</h2><p class="say">${esc(a.say)}</p>
<div class="strip"><ul class="row" tabindex="0" aria-label="${a.name} in five versions">${Object.keys(WHO).map((k) => cell(a, k)).join('')}</ul><div class="arrows"><button type="button" data-go="-1" aria-label="Previous version">←</button><button type="button" data-go="1" aria-label="Next version">→</button></div></div>
<dl class="verdict">${[['Keep', a.keep], ['Remove', a.remove], ['Improve', a.improve], ['Rebuild', a.rebuild]].filter((x) => x[1]).map(([k, t]) => `<div><dt>${k}</dt><dd>${esc(t)}</dd></div>`).join('')}</dl></section>`;
const film = (f) => `<figure><video controls preload="none" playsinline poster="media/${f.id}.jpg" src="media/${f.id}.mp4" width="${f.w}" height="${f.h}" aria-label="${esc(f.name)}"></video><figcaption><b>${esc(f.name)}</b> ${esc(f.note)}</figcaption></figure>`;
const have = FILMS.filter((f) => fs.existsSync(`${here}media/${f.id}.mp4`));
fs.writeFileSync(here + 'index.html', `<!DOCTYPE html>
<html lang="en"><head><meta charset="utf-8"><title>ATHLE compared</title>
<meta name="claude:search" content="ATHLE app compared screen by screen: live version, our branch, Jacob's redesign, the combined app and the proposed direction">
<meta name="viewport" content="width=device-width, initial-scale=1"><link rel="stylesheet" href="styles.css"></head><body>
<header><h1>Thirteen parts of ATHLE, five versions</h1>
<p class="lead">The redesign is calmer and safer than the live version, so its code becomes our ground. Our preview of a change is the part no other version has. Neither is good enough to simply keep: the athlete’s own week should carry the app.</p>
<p class="legend"><span class="k app">Solid frame: photographed from the running app.</span> <span class="k proto">Dashed frame: our prototype, with plans from the real planner.</span> <span class="k drawn">Dotted frame: a drawing with invented content.</span></p>
<nav aria-label="Parts of the app"><ul>${AREAS.map((a) => `<li><a href="#${a.id}">${a.name}</a></li>`).join('')}</ul></nav></header>
<main>${area(AREAS[0])}
<section class="area"><h2>What we take from where</h2><div class="scroll"><table><thead><tr><th scope="col">Part</th><th scope="col">Strongest today</th><th scope="col">What happens next</th></tr></thead><tbody>${TAKE.map(([id, b, n]) => `<tr><th scope="row"><a href="#${id}">${AREAS.find((a) => a.id === id).name}</a></th><td>${esc(b)}</td><td>${esc(n)}</td></tr>`).join('')}</tbody></table></div></section>
${AREAS.slice(1).map(area).join('\n')}
${have.length ? `<section class="area"><h2>In motion</h2><p class="say">Recorded by script. The pace says nothing about how fast an athlete would be.</p><div class="films">${have.map(film).join('')}</div></section>` : ''}
<section class="area plain"><h2>What these pictures can and can’t say</h2><ul>
<li>The app pictures show one invented athlete: Maya, 16, soccer midfielder, a knee that still hurts. Most show a game in three days. The prototype’s Home and week use the same athlete, sport, practice days, knee and game.</li>
<li>The other prototype pictures show other invented athletes, because those moments need a different day.</li>
<li>Pictures of our branch are from 25 and 28 December; a new set failed because GitHub lost its Mac computers before the first step. Jacob’s own version was photographed on 29 December (the phone’s clock already said the 30th), except Workout and the bar (25 December), because the new set fell on a day whose training was already done. Where our branch “looks like the live version”, the code of that page is unchanged or only repaired inside.</li>
<li>No athlete has used any of this yet. “Strongest” is our judgment, not a test result.</li>
<li>Nothing here is on master, released or deployed.</li></ul></section></main>
<dialog><button type="button" class="close" aria-label="Close">×</button><button type="button" class="prev" aria-label="Previous picture">←</button><figure><img alt=""><figcaption></figcaption></figure><button type="button" class="next" aria-label="Next picture">→</button></dialog>
<script src="page.js"></script></body></html>\n`);
console.log('written', AREAS.length, 'areas', have.length, 'films');
