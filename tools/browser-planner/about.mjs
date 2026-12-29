// Writes which app this planner was built from. The page refuses recorded answers of another build.
//   node about.mjs <app checkout> <about.json> [--release <file or address of /knowledge/release>]
import { execFileSync } from 'node:child_process'; import { createHash } from 'node:crypto'; import fs from 'node:fs'; import path from 'node:path';
const [app, out] = process.argv.slice(2), git = (...a) => execFileSync('git', ['-C', app, ...a], { encoding: 'utf8' }).trim();
const hash = createHash('sha256'), here = path.dirname(new URL(import.meta.url).pathname);
const files = [...fs.readdirSync(path.join(app, 'app/Shared/Sources')).filter((f) => f.endsWith('.swift')).sort().map((f) => path.join(app, 'app/Shared/Sources', f)), path.join(here, 'Bridge.swift')];
for (const f of files) hash.update(path.basename(f)).update(fs.readFileSync(f));
for (const f of fs.readdirSync(path.join(app, 'content/dist')).filter((f) => f.endsWith('.json')).sort()) hash.update(f).update(fs.readFileSync(path.join(app, 'content/dist', f)));
const at = process.argv.indexOf('--release'), from = at > 0 ? process.argv[at + 1] : null;
const release = from ? JSON.parse(from.startsWith('https:') ? await (await fetch(from)).text() : fs.readFileSync(from, 'utf8')) : null;
const about = { experimental: true, build: hash.digest('hex').slice(0, 16), commit: git('rev-parse', '--short', 'HEAD'), changed: git('status', '--porcelain', '--', 'app', 'content') !== '', builtAt: new Date().toISOString(),
  release, releaseReadAt: release ? new Date().toISOString() : null };
fs.writeFileSync(out, JSON.stringify(about, null, 1)); console.log(about);
