// Packets for a blind test. node content/pilot/campus/blind.mjs <folder> <key folder>
// Writes options-only.md (no question), with-question.md (no lesson) to the first folder and key.json to the second, so readers never see it. 30 pilot questions and 30 of today's, mixed.
// Then: node content/pilot/campus/blind.mjs <folder> <key folder> answers.json  with {"1":"B", ...}  prints the score for each group.
import fs from 'node:fs'; import path from 'node:path';
import { scored } from './activities.mjs'; import { existing } from './existing.mjs'; import { interval, present, poissonBinomial } from './checks.mjs';
const [dir, keyDir, answers] = process.argv.slice(2);
const order = (n, seed) => present(Array.from({ length: n }), seed, 0);
if (!answers) {
  const old = existing().filter((q) => q.wrong.length === 2); const sample = order(old.length, 'sample-2026-12-25').slice(0, 30).map((i) => old[i]);
  const all = [...scored().map((q) => ({ group: 'pilot', id: q.id, prompt: q.prompt, o: q.options.map((x) => x[0]) })), ...sample.map((q) => ({ group: 'today', id: q.id, prompt: q.prompt, o: [q.best, ...q.wrong] }))];
  const key = {}, a = [], b = []; order(all.length, 'round-2-mix').forEach((i, n) => { const q = all[i]; const p = present(q.o, q.id, 11); const lines = p.map((x, j) => `${'ABC'[j]}. ${q.o[x]}`).join('\n'); key[n + 1] = { group: q.group, id: q.id, right: 'ABC'[p.indexOf(0)] }; a.push(`${n + 1}.\n${lines}`); b.push(`${n + 1}. ${q.prompt}\n${lines}`); });
  for (const d of [dir, keyDir]) fs.mkdirSync(d, { recursive: true }); fs.writeFileSync(path.join(dir, 'options-only.md'), a.join('\n\n')); fs.writeFileSync(path.join(dir, 'with-question.md'), b.join('\n\n')); fs.writeFileSync(path.join(keyDir, 'key.json'), JSON.stringify(key, null, 1));
} else {
  const key = JSON.parse(fs.readFileSync(path.join(keyDir, 'key.json'))), got = JSON.parse(fs.readFileSync(answers));
  for (const g of ['pilot', 'today']) { const k = Object.entries(key).filter(([, v]) => v.group === g); const r = k.filter(([n, v]) => got[n]?.trim().toUpperCase() === v.right).length; const p = poissonBinomial(new Array(k.length).fill(1 / 3)).slice(r).reduce((x, y) => x + y, 0);
    console.log(g, r, 'of', k.length, 'chance', k.length / 3, 'one-sided p', p.toPrecision(2), 'interval', interval(r, k.length).map((x) => Math.round(100 * x) + ' %').join(' to '), 'wrong:', k.filter(([n, v]) => got[n]?.trim().toUpperCase() !== v.right).map(([, v]) => v.id).join(', ')); }
}
