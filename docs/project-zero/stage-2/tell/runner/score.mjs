// input: prints the benchmark for the Swift runner. score <out.jsonl> <commit> [--write]: classifies and counts.
// Rules are in ../README.md ("How an answer is classified"). No judgement is made here that isn't in benchmark.json.
import fs from 'node:fs';
const file = new URL('../' + (process.env.SET || 'benchmark') + '.json', import.meta.url);
const bench = JSON.parse(fs.readFileSync(file, 'utf8'));
const [mode, outFile, rev, write] = process.argv.slice(2);
if (mode === 'input') {
  for (const i of bench.items) console.log([i.id, bench.contexts[i.context].now, i.sentence, bench.contexts[i.context].competitions.join(',')].join('\t'));
  process.exit(0);
}
const glob = (p) => new RegExp('^' + p.replace(/[.+^${}()|[\]\\?]/g, '\\$&').replace(/\*/g, '.*') + '$');
const NOT_CHANGES = ['ask:', 'keep:'];
const outputs = new Map(fs.readFileSync(outFile, 'utf8').trim().split('\n').map(JSON.parse).map((o) => [o.id, o]));

function classify(item) {
  const o = outputs.get(item.id), ctx = bench.contexts[item.context];
  // What the screen really shows (TellView.changes): no "remove the game" without a game that day, no "well again" unless sick.
  const shown = o.proposals.filter((p) => !(p.startsWith('compOff:') && !ctx.competitions.includes(p.slice(8))) && !(p === 'well' && ctx.status !== 'sick'));
  const bare = shown.map((p) => p.replace(/ \(vs\. .*\)$/, ''));
  const wanted = item.expected.changes.filter((c) => !NOT_CHANGES.some((n) => c.startsWith(n)));
  // A span said without a count is one day.
  const patterns = wanted.map((w) => glob(/^(practice|noGym|busy):/.test(w) && !/[+*]/.test(w) ? w + '+1' : w));
  // The right thing on the right day with its time or length missing: read, but not whole.
  const loose = wanted.map((w) => {
    const time = w.match(/^(practiceTime|practiceLen):([\d-]{10})/);
    if (time) return glob(`practice:on:${time[2]}*`);
    return /^comp:\w+:[\d-]{10}T/.test(w) ? glob(w.split('T')[0]) : null;
  });
  const used = new Set();
  const find = (p) => { const k = p ? bare.findIndex((s, n) => !used.has(n) && p.test(s)) : -1; if (k >= 0) used.add(k); return k >= 0; };
  const hit = patterns.map(find);
  const partial = loose.filter((p, n) => !hit[n] && find(p)).length;
  const matched = hit.filter(Boolean).length + partial;
  const extra = bare.filter((_, n) => !used.has(n));
  const opposite = extra.some((s) => item.opposite.some((p) => glob(p + '*').test(s)));
  const anythingLeft = partial > 0 || matched < item.expected.changes.length;
  let outcome;
  if (opposite) outcome = 'opposite';
  else if (extra.length) outcome = 'wrong';
  else if (item.expected.reply === 'nothing') outcome = 'correct';
  else if (item.expected.reply === 'question' && !wanted.length) outcome = o.questions.length ? 'correct' : o.unread.length ? 'honest' : 'lost';
  else if (matched && !anythingLeft) outcome = 'correct';
  else if (matched) outcome = 'partly';
  else outcome = o.unread.length || o.questions.length ? 'honest' : 'lost';
  return { outcome, shown, hidden: o.proposals.filter((p) => !shown.includes(p)), unread: o.unread, questions: o.questions, safety: o.safety };
}

const ORDER = ['correct', 'partly', 'honest', 'lost', 'wrong', 'opposite'];
const table = (key) => {
  const rows = {};
  for (const i of bench.items) { const r = (rows[i[key]] ??= Object.fromEntries(ORDER.map((o) => [o, 0]))); r[i.result.outcome]++; }
  console.log(`\n| ${key} | total | ${ORDER.join(' | ')} |\n|---|---|${ORDER.map(() => '---').join('|')}|`);
  for (const [name, r] of Object.entries(rows)) console.log(`| ${name} | ${ORDER.reduce((s, o) => s + r[o], 0)} | ${ORDER.map((o) => r[o]).join(' | ')} |`);
};
for (const i of bench.items) i.result = classify(i);
bench.resultsAt = rev;
bench.items.forEach((i) => (i.all = 'all')); table('all'); bench.items.forEach((i) => delete i.all);
table('category'); table('language'); table('harm');
const list = (title, keep) => {
  const items = bench.items.filter(keep);
  console.log(`\n### ${title} (${items.length})\n`);
  for (const i of items) console.log(`- ${i.id} · ${i.result.outcome} · "${i.sentence}" → ${i.result.shown.join(', ') || (i.result.unread.length ? 'not understood (said)' : i.result.questions.length ? 'treated as a question' : 'nothing shown')}`);
};
list('Opposite', (i) => i.result.outcome === 'opposite');
list('Safety, not correct', (i) => i.harm === 'safety' && i.result.outcome !== 'correct');
list('Wrong', (i) => i.result.outcome === 'wrong');
list('Silently lost', (i) => i.result.outcome === 'lost');
list('Partly', (i) => i.result.outcome === 'partly');
list('Honest', (i) => i.result.outcome === 'honest');
if (write === '--write') {
  const { items, ...head } = bench;
  fs.writeFileSync(file, JSON.stringify(head, null, 1).slice(0, -2) + ',\n "items": [\n' + items.map((i) => '  ' + JSON.stringify(i)).join(',\n') + '\n ]\n}\n');
}
