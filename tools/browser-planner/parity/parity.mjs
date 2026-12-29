// EXPERIMENTAL, internal. Does the planner in the browser decide exactly like the same rules built for a computer?
//   node parity.mjs engines <page folder> <linux binary> <checkout>       browser build against native build, same questions
//   node parity.mjs app <page folder> <checkout> <app answers folder>     browser build against the real iPhone app (parity-app.yml)
// Ends with an error when one decision, exercise, set, repetition or minute differs.
import fs from 'node:fs'; import path from 'node:path'; import zlib from 'node:zlib'; import { spawnSync } from 'node:child_process';
import { start } from './wasi.mjs'; import { CASES, digest } from './athletes.mjs';
const [mode, page, ...rest] = process.argv.slice(2);
// <page folder> can also be one .wasm file: a quick look before the slow step that makes it smaller. The packed page is what counts.
const parts = page.endsWith('.wasm') ? null : JSON.parse(fs.readFileSync(page + '/engine/parts.json'));
const bytes = !parts ? fs.readFileSync(page) : zlib.gunzipSync(Buffer.concat(parts.map((p) => Buffer.from(JSON.parse(fs.readFileSync(page + '/engine/' + p.file)), 'base64'))));
const engine = async () => start(await WebAssembly.compile(bytes), (x) => console.error('engine:', x));
const packFile = (n, app) => path.resolve(app, 'content/dist', n + '.json');
const k0 = { release: 'k0', disabledRules: [], quarantinedItems: [], reviewedItems: [], reviewedSports: [] };
const same = (a, b) => JSON.stringify(a) === JSON.stringify(b);
const where = (a, b, at = '') => { if (same(a, b)) return []; if (a && b && typeof a === 'object' && typeof b === 'object') return [...new Set([...Object.keys(a), ...Object.keys(b)])].flatMap((k) => where(a[k], b[k], `${at}/${k}`)); return [`${at}: ${JSON.stringify(a)} | ${JSON.stringify(b)}`]; };
let bad = 0; const report = (name, diff) => { if (diff.length) { bad++; console.log(`DIFFERENT ${name}\n   ` + diff.slice(0, 6).join('\n   ')); } };

if (mode === 'engines') {
  const [binary, app] = rest;
  const nows = [{ y: 2026, m: 10, d: 6, h: 15, min: 40 }, { y: 2026, m: 10, d: 10, h: 7, min: 20 }];
  const plans = CASES.flatMap((c) => nows.map((now) => ({ name: `${c.name} (${now.d}.${now.m}. ${now.h}:${now.min})`, body: { now, days: 8, athlete: c.athlete, today: { checkedIn: true, usualDayKnown: true, ...c.today } } })));
  const sports = [...new Set(CASES.map((c) => c.athlete.sport))]; let e = await engine();
  // The first exercise of the first real answer is withdrawn, then one planning rule is switched off.
  const load = [['core', ...sports].map((n) => ['file', 'pack', n, packFile(n, app)])].flat();
  const boot = (release) => { for (const [, , n, f] of load) e.pack(n, fs.readFileSync(f)); e.call('ready'); e.call('release', release); };
  boot(k0);
  const first = e.call('plan', plans[0].body), gone = (first.today ?? first.other).items.find((i) => i.main)?.slug ?? (first.today ?? first.other).items.at(-1).slug;
  const pulled = { ...k0, release: 'parity', quarantinedItems: [gone] };
  const ask = [...plans.map((p) => ['plan', p.body, p.name]), ['release', pulled], ...plans.map((p) => ['plan', p.body, p.name + ' · one exercise withdrawn'])];
  // Answers the planner must refuse, in both builds: a quietly dropped answer would come back as a plan for somebody else.
  const a = CASES[0].athlete, now = nows[0], wrong = [['unknown pain area', { athlete: a, today: { pain: ['lower back'] } }], ['unknown sport', { athlete: { ...a, sport: 'quidditch' }, today: {} }],
    ['misspelt answer', { athlete: a, today: { illnes: 'yes' } }], ['unknown illness', { athlete: a, today: { illness: 'a bit' } }], ['unknown place', { athlete: { ...a, place: 'moon' }, today: {} }]];
  const refused = ask.length; ask.push(...wrong.map(([name, q]) => ['plan', { now, days: 8, ...q }, name]));
  const web = []; let release = k0; // a crash is a difference, not the end of the check
  for (const [n, b] of ask) { try { if (n === 'release') release = b; web.push(e.call(n, b)); } catch (x) { web.push({ error: 'crashed' }); e = await engine(); boot(release); } }
  const lines = [...load.map((l) => l.join('\t')), 'ready\t{}', 'release\t' + JSON.stringify(k0), 'plan\t' + JSON.stringify(plans[0].body), ...ask.map(([n, b]) => n + '\t' + JSON.stringify(b))];
  const run = spawnSync(binary, { input: lines.join('\n') + '\n', maxBuffer: 1 << 30, encoding: 'utf8', env: { ...process.env, LD_LIBRARY_PATH: path.dirname(path.resolve(binary)) + '/lib' } });
  if (run.status) throw new Error('native build: ' + run.stderr);
  const native = run.stdout.trim().split('\n').slice(-ask.length).map((x) => JSON.parse(x));
  let withdrawnSeen = 0, before = 0;
  ask.forEach(([n, , name], i) => { if (n !== 'plan') return;
    if (i >= refused) return report('REFUSED ' + name, web[i].error === 'not understood' && !where(web[i], native[i]).length ? [] : [JSON.stringify(web[i]).slice(0, 200), JSON.stringify(native[i]).slice(0, 200)]);
    if (web[i].error || native[i].error) return report(name, [`browser: ${web[i].error ?? 'fine'}, native: ${native[i].error ?? 'fine'} ${JSON.stringify(web[i].what ?? native[i].what ?? '')}`]); report(name, where(web[i], native[i]));
    const used = JSON.stringify(digest(web[i])).includes(`"${gone} `); if (name.endsWith('withdrawn')) withdrawnSeen += used; else before += used; });
  if (withdrawnSeen) { bad++; console.log(`WITHDRAWN exercise ${gone} still planned in ${withdrawnSeen} answers`); }
  console.log(`${ask.length - 1} questions (${wrong.length} of them must be refused), ${sports.length} sports, ${CASES.length} athletes: ${bad ? bad + ' different' : 'all the same in the browser build and the native build'}. ` +
    `"${gone}" was in ${before} plans and in ${withdrawnSeen} after it was withdrawn.`);
} else {
  const [app, answers] = rest, e = await engine(); e.pack('core', fs.readFileSync(packFile('core', app)));
  const files = fs.readdirSync(answers).filter((f) => f.endsWith('.json')).sort(), loaded = new Set(); let n = 0;
  for (const f of files) {
    const { name, request, release, app: real } = JSON.parse(fs.readFileSync(path.join(answers, f)));
    if (!loaded.has(request.athlete.sport)) { loaded.add(request.athlete.sport); e.pack(request.athlete.sport, fs.readFileSync(packFile(request.athlete.sport, app))); }
    e.call('release', release ?? k0); e.call('ready');
    const out = e.call('plan', request); n++;
    const { today, days } = out.error ? {} : digest(out); // the app's workouts and days; its gate and phase show in them
    report(name, out.error ? ['the browser planner refused the question'] : where({ today, days }, real));
  }
  console.log(`${n} athletes: ${n - bad} the same in the browser and in the iPhone app, ${bad} different.`);
}
process.exit(bad ? 1 : 0);
