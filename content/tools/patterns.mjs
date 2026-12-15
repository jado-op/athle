// Dev-only: the working lists for correcting the figure's patterns.
//   node tools/patterns.mjs order exercise          general exercises' patterns, in catalogue order
//   node tools/patterns.mjs order <sport>[,<sport>] the patterns of a sport's drills (skiing, ice-hockey …)
//   node tools/patterns.mjs text slug,slug          what the items using these patterns tell the athlete to do
//   node tools/patterns.mjs changed old.json        patterns whose data differs from a saved content/dist/animations.json
import fs from 'node:fs';
import { BASE_ITEMS } from '../src/catalogue.js';
import { POSE_ASSIGNMENTS } from '../src/poseAssignments/index.js';

const [mode, arg] = process.argv.slice(2);
const patternOf = (i) => POSE_ASSIGNMENTS[i.slug] ?? i.startPose;
if (mode === 'order') {
  const wanted = new Set((arg ?? 'exercise').split(','));
  const items = BASE_ITEMS.filter((i) => (wanted.has('exercise') ? i.kind === 'exercise' : wanted.has(i.sport)));
  console.log([...new Set(items.map(patternOf))].join(','));
} else if (mode === 'text') {
  for (const slug of arg.split(',')) {
    const items = BASE_ITEMS.filter((i) => patternOf(i) === slug);
    if (!items.length) console.log(`## ${slug}: no base item uses it directly (a variant or a partner)`);
    for (const i of items) {
      console.log(`## ${slug} ← ${i.slug} (${i.name})\nSetup: ${i.setup.join(' ')}\nDo: ${i.execution.join(' ')}\nCues: ${i.cues.join(' | ')}\nMistakes: ${i.mistakes.join(' | ')}`);
    }
  }
} else if (mode === 'changed') {
  const read = (file) => {
    const list = JSON.parse(fs.readFileSync(file)).patterns;
    return new Map((Array.isArray(list) ? list : Object.values(list)).map((p) => [p.slug ?? p.id, JSON.stringify(p)]));
  };
  const before = read(arg), after = read(new URL('../dist/animations.json', import.meta.url));
  console.log([...after.keys()].filter((k) => before.get(k) !== after.get(k)).join(','));
} else {
  console.error('order | text | changed — see the top of this file');
  process.exit(1);
}
