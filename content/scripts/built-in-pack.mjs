// The twenty bodyweight exercises the app carries itself, so a first workout works without internet (#40, change 11).
// Copied word for word from the built core pack: `node content/scripts/built-in-pack.mjs` after `npm run build` when one of
// them changed. `BuiltInPackTests` fails while the two differ.
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const SLUGS = `bodyweight-squat push-up single-leg-glute-bridge dead-bug bird-dog side-plank plank-shoulder-tap split-squat
lateral-lunge superman-hold prone-i-raise prone-y-t-w-raise cat-camel worlds-greatest-stretch 90-90-hip-switch
hip-circles-standing thoracic-open-book single-leg-balance-reach bear-crawl-hold mobility-flow-series`.split(/\s+/);

const root = path.join(path.dirname(fileURLToPath(import.meta.url)), '..', '..');
const core = JSON.parse(fs.readFileSync(path.join(root, 'content/dist/core.json'), 'utf8'));
const bySlug = new Map(core.items.map((item) => [item.slug, item]));
const items = SLUGS.map((slug) => {
  const item = bySlug.get(slug);
  if (!item) throw new Error(`${slug} is no longer in the core pack`);
  return item;
});
const pack = {
  slug: 'core', version: 0, generatedAt: '2026-12-23T00:00:00.000Z',
  qualityModelVersion: core.qualityModelVersion, muscleModelVersion: core.muscleModelVersion, poseModelVersion: core.poseModelVersion,
  items: null,
};
const json = JSON.stringify(pack).replace('"items":null', `"items":[\n${items.map((i) => JSON.stringify(i)).join(',\n')}\n]`);

const file = path.join(root, 'app/Shared/Sources/BuiltInPack.swift');
const swift = fs.readFileSync(file, 'utf8');
const start = swift.indexOf('#"""\n') + 5;
const end = swift.indexOf('\n"""#');
if (start < 5 || end < 0) throw new Error('BuiltInPack.swift has no JSON block');
fs.writeFileSync(file, swift.slice(0, start) + json + swift.slice(end));
console.log(`${items.length} exercises, ${Math.round(json.length / 1024)} KB`);
