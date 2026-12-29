// Prepares what the page reads beside the planner: the app's own exercise figures as flat shapes, the content packs and the
// German texts. Usage: node data.mjs <checkout with built content> <page/data>
import fs from 'node:fs';
import path from 'node:path';
const [app, out] = process.argv.slice(2);
const R = path.resolve(app, 'content/src') + '/', D = path.resolve(app, 'content/dist') + '/';
const { POSE_PATTERNS } = await import(R + 'poses.js');
const { cycleSeconds, frameAt, placeFixture, placeKeyframes } = await import(R + 'rig3d.js');
const { sceneShapes } = await import(R + 'rigDraw.js');
const { stillsFor } = await import(R + 'stills.js');
const read = (f) => JSON.parse(fs.readFileSync(f));
const poses = read(D + 'animations.json').itemPoses;
const packs = fs.readdirSync(D).filter((f) => f.endsWith('.json') && !['animations.json', 'tell-lexicon.json'].includes(f))
  .map((f) => [f, read(D + f)]).filter(([, p]) => Array.isArray(p.items));
fs.mkdirSync(out + '/packs', { recursive: true });
fs.mkdirSync(out + '/figures', { recursive: true });
const names = new Set(), used = {};
for (const [f, p] of packs) {
  fs.copyFileSync(D + f, `${out}/packs/${f}`);
  if (p.sport) { names.add(p.sport.name); for (const x of p.sport.positions ?? []) names.add(x.name); }
  for (const i of p.items) { names.add(i.name); if (poses[i.slug]) used[i.slug] = poses[i.slug]; }
}
const positionOf = (p, i) => {
  const moves = p.loop ? p.keyframes.length : p.keyframes.length - 1;
  let at = 0;
  for (let k = 0; k < i; k++) at += (p.keyframes[k].hold ?? 0) + (k < moves ? p.keyframes[k].move ?? 0.6 : 0);
  return Math.min((at + 1e-6) / cycleSeconds(p), 0.999999);
};
const wanted = new Set(Object.values(used)), chunks = {}, where = {};
let n = 0;
for (const p of POSE_PATTERNS) {
  if (!wanted.has(p.slug)) continue;
  const placed = placeKeyframes(p);
  const o = { scheme: 'light', implement: p.implement, fixture: p.fixture, fixturePlace: placeFixture(p, placed), ball: p.ball, prosthetic: p.prosthetic, wear: p.wear };
  const frames = stillsFor(p).slice(0, 2).map((i) => sceneShapes(frameAt(p, positionOf(p, i), placed), o).filter((s) => s.points.length > 1));
  const all = frames.flat().filter((s) => s.depth > -1e5 && !s.isBall).flatMap((s) => s.points), xs = all.map((q) => q[0]), ys = all.map((q) => q[1]);
  const x = Math.min(...xs) - 4, y = Math.min(...ys) - 4, box = [x, y, Math.max(...xs) - x + 4, Math.max(4, ...ys) + 4 - y].map((v) => +v.toFixed(1));
  const c = n++ % 48;
  where[p.slug] = c;
  (chunks[c] ??= {})[p.slug] = { box, frames: frames.map((f) => f.map((s) => [s.points.map((q) => q[0].toFixed(1) + ',' + q[1].toFixed(1)).join(' '), s.fill, s.opacity ?? 1, s.stroke || 0, s.width || 0])) };
}
for (const [c, v] of Object.entries(chunks)) fs.writeFileSync(`${out}/figures/${c}.json`, JSON.stringify(v));
fs.writeFileSync(out + '/figures/index.json', JSON.stringify({ of: used, in: where }));
const ui = read(path.resolve(app, 'l10n/de.json')), content = read(path.resolve(app, 'l10n/de.content.json'));
const table = (o) => o.strings ?? o;
fs.writeFileSync(out + '/de.json', JSON.stringify({ ui: table(ui), content: Object.fromEntries(Object.entries(table(content)).filter(([k]) => names.has(k))) }));
console.log(`${n} figures, ${packs.length} packs, ${names.size} names`);
