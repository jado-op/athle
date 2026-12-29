// EXPERIMENTAL, internal. Writes how each sport speaks (practice, game, race, meet…) for the prototype, asked from the app's own SportLanguage.
//   node words.mjs <linux binary> <checkout> <page folder>
import fs from 'node:fs'; import path from 'node:path'; import { spawnSync } from 'node:child_process';
const [bin, app, page] = process.argv.slice(2), sports = fs.readFileSync(page + '/js/sports.js', 'utf8').split('export const SPORTS')[1].split('];')[0].match(/"slug":"[^"]+"/g).map((s) => s.slice(8, -1));
const de = JSON.parse(fs.readFileSync(page + '/data/de.json')), now = { y: 2026, m: 10, d: 6, h: 15, min: 40 };
const plan = (sport) => 'plan\t' + JSON.stringify({ now, days: 1, athlete: { id: 'w', sport, age: 20, experience: 'beginner', place: 'none', practiceDays: [], finished: 0, joinedDaysAgo: 0 }, today: {} });
const ask = (lang) => { const lines = [['core', ...sports].map((n) => `file\tpack\t${n}\t${app}/content/dist/${n}.json`), 'ready\t{}', 'language\t' + JSON.stringify(lang === 'de' ? { code: 'de', ...de } : { code: 'en', ui: {}, content: {} }), ...sports.map(plan)].flat();
  return spawnSync(bin, { input: lines.join('\n') + '\n', maxBuffer: 1 << 30, encoding: 'utf8', env: { ...process.env, LD_LIBRARY_PATH: path.dirname(path.resolve(bin)) + '/lib' } }).stdout.trim().split('\n').slice(-sports.length).map((x) => JSON.parse(x)); };
const en = ask('en'), ger = ask('de'), pick = (w) => [w.practice, w.Practice, w.event, w.Event];
const out = sports.map((s, i) => { if (!en[i].words || !ger[i].words) throw new Error(s + ' ' + JSON.stringify(en[i]).slice(0, 200)); return `  ${JSON.stringify(s)}: ${JSON.stringify({ en: pick(en[i].words), de: pick(ger[i].words) })},`; });
fs.writeFileSync(page + '/js/words.js', `// How each sport speaks, written by tools/browser-planner/words.mjs from the app's own SportLanguage: practice, Practice, game, Game.\nexport const WORDS = {\n${out.join('\n')}\n};\n`);
console.log(sports.length, 'sports');
