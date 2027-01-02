// Quality checks for multiple-choice questions. They find surface clues; they can't say whether a question is good.
// Input: [{ id, prompt, best, wrong: [..] }].
export const ABSOLUTE = /\b(always|never|only|just|all|every|nothing|must|whatever|anyway|ignore|skip|double|twice|any|nobody|everyone)\b/i;
export const HEDGE = /\b(can|may|might|could|usually|often|probably|some|but|more|less)\b/i;
const STOP = new Set('a an the and or but so if of to in on at for from with by is are was were be been it its this that these those you your i my me he she they his her their them do does did not no yes as than then what which who how when where will would can could may might has have had one two three there here because about into up out more most much many'.split(' '));
export const words = (s) => s.toLowerCase().replace(/[’']/g, "'").match(/[\p{L}\d']+/gu) ?? [];
const stem = (w) => w.replace(/'s$/, '').replace(/(ing|ed|es|s)$/, '');
export const content = (s) => new Set(words(s).filter((w) => !STOP.has(w)).map(stem));

// ---------- statistics ----------
/** Exact distribution of the number of hits when question i is hit by chance with p[i]. */
export function poissonBinomial(p) {
  let d = [1];
  for (const x of p) { const n = new Array(d.length + 1).fill(0); d.forEach((v, k) => { n[k] += v * (1 - x); n[k + 1] += v * x; }); d = n; }
  return d;
}
export function twoSided(p, k) { const d = poissonBinomial(p); const at = d[k]; return Math.min(1, d.filter((v) => v <= at * (1 + 1e-9)).reduce((a, b) => a + b, 0)); }
export function upper(p, k) { return poissonBinomial(p).slice(k).reduce((a, b) => a + b, 0); }
/** Exact (Clopper-Pearson) 95 % interval of a share. */
export function interval(k, n, alpha = 0.05) {
  const cdf = (q, m) => poissonBinomial(new Array(n).fill(q)).slice(0, m + 1).reduce((a, b) => a + b, 0);
  const solve = (f) => { let lo = 0, hi = 1; for (let i = 0; i < 50; i++) { const mid = (lo + hi) / 2; if (f(mid)) lo = mid; else hi = mid; } return (lo + hi) / 2; };
  return [k === 0 ? 0 : solve((q) => 1 - cdf(q, k - 1) < alpha / 2), k === n ? 1 : solve((q) => cdf(q, k) > alpha / 2)];
}
/** Chance that a check with threshold for false alarm <= alpha notices a true share q, n questions with chance 1/3. */
export function power(n, q, p0 = 1 / 3, alpha = 0.05) {
  let c = 0; while (upper(new Array(n).fill(p0), c) > alpha) c++;
  return { threshold: c, power: upper(new Array(n).fill(q), c) };
}

// ---------- clue rules: each picks the option a person who knows nothing might tap ----------
const pick = (score) => (q) => { const o = [q.best, ...q.wrong]; const s = o.map((x) => score(x, q)); const m = Math.max(...s); const top = s.filter((x) => x === m).length; return s[0] === m ? 1 / top : 0; };
export const RULES = {
  longest: pick((x) => x.length),
  shortest: pick((x) => -x.length),
  'no absolute word': pick((x) => (ABSOLUTE.test(x) ? 0 : 1)),
  'careful word (can, may, but …)': pick((x) => (HEDGE.test(x) ? 1 : 0)),
  'most words shared with the question': pick((x, q) => { const c = content(q.prompt); return [...content(x)].filter((w) => c.has(w)).length; }),
  'fewest words shared with the question': pick((x, q) => { const c = content(q.prompt); return -[...content(x)].filter((w) => c.has(w)).length; }),
};
export function ruleScores(qs) {
  const chance = qs.reduce((s, q) => s + 1 / (1 + q.wrong.length), 0);
  return Object.entries(RULES).map(([name, f]) => ({ name, right: qs.reduce((s, q) => s + f(q), 0), chance, n: qs.length }));
}
export function lengthRanks(qs) {
  const three = qs.filter((q) => q.wrong.length === 2); const r = [0, 0, 0];
  for (const q of three) { const longer = q.wrong.filter((w) => w.length > q.best.length).length; const same = q.wrong.filter((w) => w.length === q.best.length).length; for (let i = 0; i <= same; i++) r[longer + i] += 1 / (same + 1); }
  return { three: three.length, longest: r[0], middle: r[1], shortest: r[2] };
}
export function lengthTest(qs) {
  const k = qs.filter((q) => q.best.length > Math.max(...q.wrong.map((w) => w.length))).length;
  const p = qs.map((q) => 1 / (1 + q.wrong.length));
  return { longest: k, n: qs.length, expected: p.reduce((a, b) => a + b, 0), p: twoSided(p, k), interval: interval(k, qs.length) };
}
/** Longest option divided by shortest, per question. */
export const spread = (q) => { const l = [q.best, ...q.wrong].map((x) => x.length); return Math.max(...l) / Math.min(...l); };

// ---------- does the option set carry the answer? ----------
/** The best score a person could reach who sees only the options and always taps the best option for that set.
 *  "single" = sets used once: there this can't be computed, only tested with readers. */
export function setAnswer(qs) {
  const sets = new Map(); for (const q of qs) { const k = [q.best, ...q.wrong].sort().join('|'); if (!sets.has(k)) sets.set(k, new Map()); const m = sets.get(k); m.set(q.best, (m.get(q.best) ?? 0) + 1); }
  let ceiling = 0, single = 0, neverRight = 0; for (const [k, m] of sets) { const n = [...m.values()].reduce((a, b) => a + b, 0); ceiling += Math.max(...m.values()); if (n === 1) single++; neverRight += k.split('|').filter((o) => !m.has(o)).length; }
  return { sets: sets.size, single, neverRight, ceiling, chance: qs.reduce((s, q) => s + 1 / (1 + q.wrong.length), 0) };
}

// ---------- a small learner that sees the options only (never the question) ----------
const feats = (x, q) => { const o = [q.best, ...q.wrong], mean = o.reduce((s, y) => s + y.length, 0) / o.length; return [x.length / mean - 1, x.length === Math.max(...o.map((y) => y.length)) ? 1 : 0, x.length === Math.min(...o.map((y) => y.length)) ? 1 : 0, ABSOLUTE.test(x) ? 1 : 0, HEDGE.test(x) ? 1 : 0, /because|so that|since/i.test(x) ? 1 : 0, /[,:;.].+/.test(x) ? 1 : 0, /\bnot?\b|n't|n’t/i.test(x) ? 1 : 0]; };
export function train(qs, steps = 400) {
  const w = new Array(8).fill(0);
  for (let s = 0; s < steps; s++) { const g = new Array(8).fill(0);
    for (const q of qs) { const f = [q.best, ...q.wrong].map((x) => feats(x, q)); const e = f.map((v) => Math.exp(v.reduce((a, b, i) => a + b * w[i], 0))); const z = e.reduce((a, b) => a + b, 0); f.forEach((v, j) => v.forEach((b, i) => { g[i] += ((j === 0 ? 1 : 0) - e[j] / z) * b; })); }
    g.forEach((v, i) => { w[i] += 0.5 * (v / qs.length - 0.01 * w[i]); }); }
  return w;
}
export const guess = (w, q) => pick((x) => feats(x, q).reduce((a, b, i) => a + b * w[i], 0))(q);
export function leaveGroupOut(qs, group) { let s = 0; for (const g of new Set(qs.map(group))) { const w = train(qs.filter((q) => group(q) !== g)); for (const q of qs.filter((x) => group(x) === g)) s += guess(w, q); } return s; }

// ---------- order ----------
/** A new order each time: depends on the question and on how often it was shown. */
export function present(options, id, occasion) {
  let h = 2166136261; for (const ch of `${id}|${occasion}`) { h ^= ch.charCodeAt(0); h = Math.imul(h, 16777619); }
  const rnd = () => { h = (h + 0x6d2b79f5) | 0; let t = Math.imul(h ^ (h >>> 15), 1 | h); t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t; return ((t ^ (t >>> 14)) >>> 0) / 4294967296; };
  const o = options.map((_, i) => i); for (let i = o.length - 1; i > 0; i--) { const j = Math.floor(rnd() * (i + 1)); [o[i], o[j]] = [o[j], o[i]]; } return o;
}

// ---------- wording ----------
const syllables = (w) => { const x = w.replace(/[^a-z]/g, ''); const n = (x.match(/[aeiouy]+/g) ?? []).length; return Math.max(1, n - (x.endsWith('e') && !x.endsWith('le') && n > 1 ? 1 : 0)); };
export const sentences = (s) => s.split(/(?<=[.!?:])[”"]?\s+/).filter(Boolean);
export function grade(s) { const w = words(s), n = sentences(s).length; return 0.39 * w.length / n + 11.8 * w.reduce((a, x) => a + syllables(x), 0) / w.length - 15.59; }
export const longestSentence = (s) => Math.max(...sentences(s).map((x) => words(x).length));
export function repeated(texts, n = 5) { const seen = new Map(), out = []; for (const [id, t] of texts) { const w = words(t); for (let i = 0; i + n <= w.length; i++) { const g = w.slice(i, i + n).join(' '); if (seen.has(g) && seen.get(g) !== id) out.push([g, seen.get(g), id]); else seen.set(g, id); } } return out; }
/** Sayings that don't survive translation, and sport words that must be explained. */
export const IDIOMS = /\b(piece of cake|on fire|in the zone|go for it|hang in|butterflies|nail(ed)? it|game changer|step up|gut feeling|ballpark|in the bag|choke|clutch)\b/i;
export const SPORT_TERMS = ['zone defence', 'zone defense', 'libero', 'set play', 'toss', 'wide serve', 'tackle', 'rebound', 'offside', 'baton', 'cue', 'spike', 'power play', 'bend', 'taper', 'interval', 'drill'];
export const HELD_WORDS = /\b(pain\w*|hurt\w*|injur\w*|ill|illness|sick|concussion|doctor|supplement\w*|protein|creatine|caffeine|alcohol|nicotine|calorie\w*|diet\w*|weight loss|medicine)\b/i;
