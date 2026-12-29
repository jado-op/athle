// Arrows for the rows, and a large view that steps through the pictures of one part.
const calm = matchMedia('(prefers-reduced-motion: reduce)').matches, all = (s, e = document) => [...e.querySelectorAll(s)];
for (const strip of all('.strip')) { const row = strip.querySelector('.row'), [back, on] = all('[data-go]', strip);
  const look = () => { const room = row.scrollWidth - row.clientWidth; strip.classList.toggle('more', room > 8); back.disabled = row.scrollLeft < 8; on.disabled = row.scrollLeft > room - 8; };
  for (const b of [back, on]) b.addEventListener('click', () => row.scrollBy({ left: b.dataset.go * (row.children[1].offsetLeft - row.children[0].offsetLeft), behavior: calm ? 'auto' : 'smooth' }));
  row.addEventListener('scroll', look, { passive: true }); new ResizeObserver(look).observe(row); }
const box = document.querySelector('dialog'), img = box.querySelector('img'), text = box.querySelector('figcaption'), prev = box.querySelector('.prev'), next = box.querySelector('.next'); let set = [], at = 0;
const show = (n) => { at = n; const i = set[n].querySelector('img'); img.src = i.src; img.alt = i.alt; const c = set[n].closest('.cell'); img.className = c.classList[1]; text.textContent = `${i.alt} · ${c.querySelector('.kind').textContent}`; prev.disabled = !n; next.disabled = n === set.length - 1; };
for (const b of all('.shot')) b.addEventListener('click', () => { set = all(`.shot[data-area="${b.dataset.area}"]`); show(set.indexOf(b)); box.showModal(); });
prev.addEventListener('click', () => show(at - 1)); next.addEventListener('click', () => show(at + 1)); box.querySelector('.close').addEventListener('click', () => box.close());
box.addEventListener('keydown', (e) => { if (e.key === 'ArrowLeft' && at) show(at - 1); if (e.key === 'ArrowRight' && at < set.length - 1) show(at + 1); });
box.addEventListener('close', () => set[at]?.focus());
