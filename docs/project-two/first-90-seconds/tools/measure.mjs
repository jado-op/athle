// Walks every way in with every athlete, keeps what it cost and every answer the planner gave.
// Usage: node measure.mjs <measured.json> <answers.json> [en|de]      Numbers are counted, not estimated; nobody was timed.
import fs from 'node:fs'; import { browser, open, walk } from './walk.mjs';
const [measured, answers, only] = process.argv.slice(2), WHO = ['nora', 'eli', 'zoe', 'tom', 'ines', 'sam'], jobs = [];
for (const lang of only && only !== 'c' ? [only] : ['en', 'de']) {
  for (const concept of only === 'c' ? ['C'] : ['R', 'A', 'B', 'C', 'D']) for (const who of WHO) jobs.push({ concept, who, lang, tries: 'all' });
  if (only !== 'c') for (const door of ['fit', 'learn', 'compete']) for (const who of ['tom', 'nora']) jobs.push({ concept: 'B', who, lang, door, tries: 'all' });
}
let stops = 0; const out = {}, asked = {}, missing = new Set(), b = await browser();
await Promise.all([0, 1, 2, 3].map(async () => {
  const p = await open(b);
  for (let j; stops < 3 && (j = jobs.shift());) { const id = [j.concept, j.door ?? '', j.who, j.lang].filter(Boolean).join('.');
    try { const r = await walk(p, j); r.missing.forEach((x) => missing.add(x)); out[id] = { value: { what: r.value, firstAnswer: r.rowTaps ?? r.valueTaps, firstAnswerWords: r.rowWords ?? r.valueWords, taps: r.valueTaps, digits: r.valueKeys, typed: r.valueTyped, page: r.log.split('>').findIndex((x) => x === 'plan' || x === 'b.count') + 1, words: r.valueWords, answers: r.valueAnswers }, plan: r.plan, firstSet: r.setTaps, ...(r.read ? { read: r.read } : {}), log: r.log }; }
    catch (e) { stops++; console.log('STOP', id, e.message.split('\n').slice(0, 2).join(' ')); } }
  Object.assign(asked, await p.evaluate(() => athle.engine.asked)); }));
await b.close(); const sort = (o) => Object.fromEntries(Object.keys(o).sort().map((k) => [k, o[k]]));
if (measured !== '-') fs.writeFileSync(measured, JSON.stringify(sort(out), null, 1)); fs.writeFileSync(answers, JSON.stringify(asked));
console.log(Object.keys(out).length, 'walks', Object.keys(asked).length, 'answers', fs.statSync(answers).size, 'missing', [...missing]);
