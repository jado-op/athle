// Joins recorded planner answers into one file the page reads first, stamped with the planner build they came from; a page with another build ignores them.
// Usage: node merge.mjs <page folder> <in.json>...
import fs from 'node:fs'; const [page, ...files] = process.argv.slice(2), out = page + '/data/answers.json', { build } = JSON.parse(fs.readFileSync(page + '/engine/about.json')), all = Object.assign({}, ...files.map((f) => JSON.parse(fs.readFileSync(f))));
fs.writeFileSync(out, JSON.stringify({ build, answers: all })); console.log(Object.keys(all).length, 'answers', fs.statSync(out).size);
