/**
 * The Campus knowledge graph (Project 3, Phase 3.1 "The Architecture of Knowledge").
 *
 * Nodes: the 156 concepts of `curriculum.js` (key = id without `athle.concept.`), the misconceptions lessons
 * already address (`misconceptions.js`), and optional pathways. Lessons hang off concepts (`concept.lessons`
 * plus every rich lesson's `concepts`). Edges are typed and directed, each with the educational reason a
 * learner gains from it. The reasons are authoring data: the app gets ids and edge types only, so the shipped
 * graph has nothing to translate and nothing that could describe the athlete.
 *
 * What the graph is not: it never changes a workout, holds no athlete data, makes no score, and never makes a
 * lesson compulsory. Read next and pathways are offers.
 */
import { LESSONS } from './all.js';
import { CONCEPTS } from './curriculum.js';
import { EDGES as AUTHORED_EDGES } from './graph-edges.js';
import { MISCONCEPTIONS } from './misconceptions.js';
import { BANNED } from './validate.js';
import { eligibility } from './legacy.js';
import { HELD_BY_NAME, HELD_DOMAINS, isConceptHeld, isPublished } from './publication.js';

export const GRAPH_VERSION = 1;

export const NODE_TYPES = ['concept', 'misconception', 'pathway'];

/**
 * Edge types. `foundational` edges say "read `to` first"; `acyclic` ones may never loop (together);
 * undirected ones are listed once.
 */
export const EDGE_TYPES = {
  builds_on: { directed: true, foundational: true, acyclic: true, label: 'Builds on' },
  deepens: { directed: true, acyclic: true, label: 'Goes deeper' },
  applies: { directed: true, label: 'In practice' },
  same_mechanism: { directed: false, label: 'Same mechanism' },
  contrasts: { directed: false, label: 'Easily confused' },
};

/** At most this many foundational edges leave a concept; at most this many edges touch one. */
export const MAX_FOUNDATIONAL = 3;
export const MAX_DEGREE = 8;

/** Concepts in these subcategories (and the pain concept) never reach the app's graph: their lessons need domain review. */
export const HELD_SUBCATEGORIES = HELD_DOMAINS;
export const HELD_CONCEPTS = HELD_BY_NAME;

/**
 * The context vocabulary (Part L): situations a concept is used in. Ids are code keys; the app names them
 * itself. A concept lists the contexts where it changes what a learner would do, not every place it could matter.
 */
export const CONTEXTS = [
  'game-day', 'tournament', 'travel', 'in-season', 'off-season', 'exam-week', 'after-a-hard-day',
  'returning-after-a-break', 'new-to-the-gym', 'team-practice', 'evening', 'growth-spurt',
];

export const APPLIES_IN = {
  'training-science.stimulus-recovery-adaptation': ['after-a-hard-day', 'off-season'],
  'training-science.progression-is-conditional': ['new-to-the-gym', 'returning-after-a-break', 'off-season'],
  'training-science.effort-and-reps-in-reserve': ['new-to-the-gym', 'in-season'],
  'training-science.taper-and-competition': ['tournament', 'in-season'],
  'training-science.practice-already-counts': ['team-practice', 'in-season'],
  'training-science.why-this-plan-today': ['team-practice', 'after-a-hard-day'],
  'training-science.variation-and-consistency': ['off-season'],
  'sleep.soreness-is-not-the-objective': ['after-a-hard-day', 'new-to-the-gym'],
  'sleep.rest-days-are-training-decisions': ['after-a-hard-day', 'tournament'],
  'sleep.one-poor-night': ['game-day', 'exam-week'],
  'sleep.pre-game-nerves-at-night': ['game-day', 'evening'],
  'sleep.travel-and-unfamiliar-rooms': ['travel', 'tournament'],
  'sleep.sleep-regularity': ['exam-week', 'evening'],
  'sleep.naps-and-context': ['tournament', 'travel'],
  'digital.the-bedtime-scroll': ['evening'],
  'digital.study-and-retrieval': ['exam-week'],
  'psychology.acting-with-nerves': ['game-day', 'tournament'],
  'psychology.a-pre-performance-routine': ['game-day'],
  'psychology.after-a-mistake': ['game-day'],
  'psychology.competition-debrief': ['game-day', 'tournament'],
  'psychology.injury-and-identity': ['returning-after-a-break'],
  'long-term.patience-and-time-horizons': ['returning-after-a-break', 'growth-spurt'],
  'long-term.school-money-and-time': ['exam-week'],
  'injury-anatomy.growth-and-changing-movement': ['growth-spurt'],
  'injury-anatomy.technique-feedback': ['new-to-the-gym'],
  'body-signals.your-usual-has-context': ['travel', 'after-a-hard-day'],
  'tactics.video-without-hindsight': ['game-day'],
};

/**
 * The reference neighbourhood (Part F): progressive overload, written and read by hand as the model for
 * every other neighbourhood. Kept here, apart from the first-pass edges, so it can't be overwritten by a re-run.
 */
export const REFERENCE_EDGES = [
  { from: 'training-science.progression-is-conditional', to: 'training-science.stimulus-recovery-adaptation', type: 'builds_on',
    reason: 'Adding load only makes sense once you know the body adapts to a stimulus during the recovery after it.' },
  { from: 'training-science.progression-is-conditional', to: 'training-science.effort-and-reps-in-reserve', type: 'builds_on',
    reason: 'Reps left in the tank are the signal that tells you a step up is ready, so read effort first.' },
  { from: 'training-science.progression-is-conditional', to: 'injury-anatomy.technique-feedback', type: 'builds_on',
    reason: 'A step up only counts while the movement still looks the same, which needs a way to judge technique.' },
  { from: 'training-science.effort-and-reps-in-reserve', to: 'training-science.stimulus-recovery-adaptation', type: 'builds_on',
    reason: 'Effort is how big the stimulus is; the adaptation cycle explains why more is not always better.' },
  { from: 'sleep.rest-days-are-training-decisions', to: 'training-science.stimulus-recovery-adaptation', type: 'builds_on',
    reason: 'A rest day is the recovery half of the cycle, so it reads as a decision only once the cycle is clear.' },
  { from: 'sleep.soreness-is-not-the-objective', to: 'training-science.stimulus-recovery-adaptation', type: 'applies',
    reason: 'Soreness is a side effect people mistake for the stimulus; the cycle shows what actually drives change.' },
  { from: 'training-science.variation-and-consistency', to: 'training-science.progression-is-conditional', type: 'deepens',
    reason: 'Once progression is conditional, the next question is what to keep the same long enough to progress.' },
  { from: 'training-science.testing-and-measurement-noise', to: 'training-science.progression-is-conditional', type: 'deepens',
    reason: 'Deciding that you progressed needs a change bigger than the normal day-to-day wobble of a test.' },
  { from: 'training-science.testing-and-measurement-noise', to: 'body-signals.your-usual-has-context', type: 'same_mechanism',
    reason: 'A lift test and a heart reading are judged the same way: against your own usual spread, not one day.' },
  { from: 'long-term.patience-and-time-horizons', to: 'training-science.progression-is-conditional', type: 'applies',
    reason: 'Steps that wait for the body to be ready add up over months, which is where patience pays off.' },
  { from: 'injury-anatomy.technique-feedback', to: 'training-science.strength-and-skill', type: 'applies',
    reason: 'Feedback on a lift is skill practice; strength and skill grow together when the movement is coached.' },
  { from: 'training-science.strength-and-skill', to: 'training-science.stimulus-recovery-adaptation', type: 'builds_on',
    reason: 'Strength and skill are two answers to a stimulus, so the adaptation cycle comes first.' },
];

/**
 * Optional pathways (Part I): a suggested order through related concepts. Never required, never counted, no
 * streak or completion badge. Steps whose concept has no lesson the app can show are left out of what ships.
 */
export const PATHWAYS = [
  { id: 'how-training-works', title: 'How training works', summary: "From what a session asks of the body to why today's plan looks the way it does.", steps: [
    'training-science.stimulus-recovery-adaptation', 'training-science.strength-and-skill', 'training-science.effort-and-reps-in-reserve',
    'injury-anatomy.technique-feedback', 'training-science.progression-is-conditional', 'sleep.soreness-is-not-the-objective',
    'sleep.rest-days-are-training-decisions', 'training-science.practice-already-counts', 'training-science.why-this-plan-today'] },
  { id: 'sleep-as-training', title: 'Sleep as part of training', summary: 'What sleep gives, what one bad night means, and how to protect it on hard days.', steps: [
    'sleep.sleep-is-an-opportunity', 'sleep.one-poor-night', 'sleep.sleep-regularity', 'digital.the-bedtime-scroll',
    'sleep.naps-and-context', 'sleep.travel-and-unfamiliar-rooms', 'sleep.pre-game-nerves-at-night'] },
  { id: 'reading-your-numbers', title: 'Reading your own numbers', summary: 'What a watch measures, what your usual means, and when to look away from the numbers.', steps: [
    'body-signals.your-usual-has-context', 'body-signals.what-hrv-measures', 'body-signals.resting-heart-rate',
    'body-signals.missing-is-not-zero', 'body-signals.feelings-and-devices-disagree', 'body-signals.recovery-and-strain-labels',
    'body-signals.turning-measurement-down'] },
  { id: 'playing-under-pressure', title: 'Playing under pressure', summary: 'Preparing for nerves, staying with the task, and moving on from a mistake or a loss.', steps: [
    'psychology.confidence-from-preparation', 'psychology.acting-with-nerves', 'psychology.a-pre-performance-routine',
    'psychology.instructional-self-talk', 'psychology.attention-under-pressure', 'psychology.after-a-mistake',
    'psychology.losing-without-a-verdict'] },
  { id: 'judging-a-claim', title: 'Judging a claim', summary: 'How sure to be about something you read: studies, effects, noise and who is selling it.', steps: [
    'long-term.confidence-in-a-claim', 'long-term.correlation-and-causation', 'long-term.relative-and-absolute-effects',
    'long-term.reading-a-study', 'long-term.influencers-and-incentives', 'training-science.testing-and-measurement-noise'] },
  { id: 'moving-well', title: 'Moving well', summary: 'How muscles share work, and how the big movement patterns fit together.', steps: [
    'injury-anatomy.bones-joints-and-tendons', 'injury-anatomy.muscles-work-together', 'injury-anatomy.squat-pattern',
    'injury-anatomy.hinge-pattern', 'injury-anatomy.push-and-pull', 'training-science.jumping-and-landing',
    'training-science.deceleration-and-direction'] },
  { id: 'habits-that-last', title: 'Habits that last', summary: 'Turning what you want into plans that survive a busy week and a lapse.', steps: [
    'long-term.your-future-self', 'long-term.if-then-plans', 'long-term.wish-obstacle-plan', 'long-term.discipline-without-punishment',
    'long-term.environment-design', 'long-term.a-lapse-is-information', 'long-term.patience-and-time-horizons'] },
];

export const conceptKey = (c) => c.id.replace(/^athle\.concept\./, '');
const CODE = /^[a-z0-9][a-z0-9._-]*$/;

/** Every authored edge: the reference neighbourhood first, then the first pass. */
export const EDGES = [...REFERENCE_EDGES, ...AUTHORED_EDGES];

/** Held, by the one definition in publication.js (a held domain, held by name, or only held lessons teach it). */
export function isHeld(key, concepts = CONCEPTS, lessons = LESSONS) {
  return isConceptHeld(key, { concepts, lessons });
}

/**
 * The lessons that teach each concept in the app: published rich lessons naming it, then old lessons the
 * curriculum maps to it that aren't restricted or revoked. `appLessonIDs` = the old Swift lessons the app has.
 */
export function lessonsByConcept({ concepts = CONCEPTS, lessons = LESSONS, appLessonIDs = null, elig = eligibility() } = {}) {
  const hidden = new Set([...elig.restricted, ...elig.revoked]);
  const rich = new Map(lessons.map((l) => [l.id, l]));
  const out = {};
  for (const c of concepts) {
    const key = conceptKey(c);
    const ids = lessons.filter((l) => isPublished(l) && (l.concepts ?? []).includes(key)).map((l) => l.id);
    for (const id of c.lessons ?? []) {
      if (hidden.has(id)) continue;
      const r = rich.get(id);
      if (r ? isPublished(r) : (!appLessonIDs || appLessonIDs.has(id))) ids.push(id);
    }
    out[key] = [...new Set(ids)];
  }
  return out;
}

/** A concept's youngest reader: its own `minAge`, else its lessons' youngest, else 13 (Campus's floor). */
export function conceptMinAge(c, lessons = LESSONS) {
  if (Number.isInteger(c.minAge)) return c.minAge;
  const key = conceptKey(c);
  const ages = lessons.filter((l) => (l.concepts ?? []).includes(key) || (c.lessons ?? []).includes(l.id)).map((l) => l.age?.minAge ?? 13);
  return ages.length ? Math.min(...ages) : 13;
}

function findCycle(keys, edges) {
  const out = new Map(keys.map((k) => [k, []]));
  for (const e of edges) if (EDGE_TYPES[e.type]?.acyclic && out.has(e.from)) out.get(e.from).push(e.to);
  const state = new Map();
  const stack = [];
  const visit = (k) => {
    state.set(k, 1); stack.push(k);
    for (const n of out.get(k) ?? []) {
      if (state.get(n) === 1) return [...stack.slice(stack.indexOf(n)), n];
      if (!state.has(n)) { const c = visit(n); if (c) return c; }
    }
    state.set(k, 2); stack.pop();
    return null;
  };
  for (const k of keys) if (!state.has(k)) { const c = visit(k); if (c) return c; }
  return null;
}

/** Problems with the authored graph; an empty list means it may be built. */
export function validateGraph({
  concepts = CONCEPTS, edges = EDGES, misconceptions = MISCONCEPTIONS, pathways = PATHWAYS,
  appliesIn = APPLIES_IN, lessons = LESSONS,
} = {}) {
  const problems = [];
  const keys = concepts.map(conceptKey);
  const known = new Set(keys);
  const byKey = new Map(concepts.map((c) => [conceptKey(c), c]));
  const seen = new Set();
  const foundational = new Map();
  const degree = new Map();
  for (const [i, e] of edges.entries()) {
    const at = `edge ${i} ${e.from} → ${e.to}`;
    const t = EDGE_TYPES[e.type];
    if (!t) { problems.push(`${at}: unknown type ${e.type}`); continue; }
    if (!known.has(e.from) || !known.has(e.to)) { problems.push(`${at}: unknown concept`); continue; }
    if (e.from === e.to) problems.push(`${at}: points at itself`);
    const id = t.directed ? `${e.type}|${e.from}|${e.to}` : `${e.type}|${[e.from, e.to].sort().join('|')}`;
    if (seen.has(id)) problems.push(`${at}: listed twice${t.directed ? '' : ' (undirected: list once)'}`);
    seen.add(id);
    if (t.directed && edges.some((o) => o !== e && o.from === e.to && o.to === e.from && EDGE_TYPES[o.type]?.directed && o.type === e.type)) {
      problems.push(`${at}: the same ${e.type} edge also runs the other way`);
    }
    if (typeof e.reason !== 'string' || e.reason.length < 30 || e.reason.length > 160) problems.push(`${at}: needs an educational reason of 30–160 characters`);
    else {
      for (const [re, what] of BANNED) if (re.test(e.reason)) problems.push(`${at}: reason has ${what}`);
      if (/\bmust\b|\bcauses?\b|\bguarantee/i.test(e.reason)) problems.push(`${at}: reason claims too much (must / cause / guarantee)`);
    }
    if (t.foundational) {
      foundational.set(e.from, (foundational.get(e.from) ?? 0) + 1);
      const from = byKey.get(e.from), to = byKey.get(e.to);
      if (conceptMinAge(to, lessons) > conceptMinAge(from, lessons)) problems.push(`${at}: the prerequisite is for older readers than the concept`);
      // An open concept may only rest on a held one when the edge says so on purpose: it stays authored (the
      // relationship is real), is never shipped, and the inventory lists it as waiting for review.
      if (!isHeld(e.from, concepts) && isHeld(e.to, concepts) && !e.waitsForReview) problems.push(`${at}: an open concept can't rest on a held one (mark waitsForReview if intended)`);
    }
    if (e.waitsForReview && !(isHeld(e.from, concepts) || isHeld(e.to, concepts))) {
      problems.push(`${at}: waitsForReview but neither end is held`);
    }
    degree.set(e.from, (degree.get(e.from) ?? 0) + 1);
    degree.set(e.to, (degree.get(e.to) ?? 0) + 1);
  }
  for (const [k, n] of foundational) if (n > MAX_FOUNDATIONAL) problems.push(`concept ${k}: ${n} foundational edges (at most ${MAX_FOUNDATIONAL})`);
  for (const [k, n] of degree) if (n > MAX_DEGREE) problems.push(`concept ${k}: ${n} edges (at most ${MAX_DEGREE}: over-connected)`);
  const cycle = findCycle(keys, edges);
  if (cycle) problems.push(`graph: builds_on/deepens loop ${cycle.join(' → ')}`);

  const mcIDs = new Set();
  for (const m of misconceptions) {
    const at = `misconception ${m.id}`;
    if (!/^mc\.[a-z0-9-]+$/.test(m.id ?? '')) problems.push(`${at}: id must be mc.<kebab>`);
    if (mcIDs.has(m.id)) problems.push(`${at}: duplicate id`);
    mcIDs.add(m.id);
    if (typeof m.belief !== 'string' || m.belief.length < 8 || m.belief.length > 90) problems.push(`${at}: belief must be one short sentence (8–90 characters)`);
    else for (const [re, what] of BANNED) if (re.test(m.belief)) problems.push(`${at}: belief has ${what}`);
    if (!Array.isArray(m.concepts) || m.concepts.length < 1 || m.concepts.length > 3) problems.push(`${at}: belongs to 1–3 concepts`);
    for (const k of m.concepts ?? []) if (!known.has(k)) problems.push(`${at}: unknown concept ${k}`);
    if (!Array.isArray(m.sources) || !m.sources.length) problems.push(`${at}: needs the lesson parts that address it`);
    const heldDomain = (m.concepts ?? []).some((k) => isHeld(k, concepts));
    if (heldDomain && !m.held) problems.push(`${at}: belongs to a held domain, mark it held`);
  }
  const allSources = misconceptions.flatMap((m) => m.sources ?? []);
  if (new Set(allSources).size !== allSources.length) problems.push('misconceptions: a lesson part is listed under two beliefs');

  const pIDs = new Set();
  for (const p of pathways) {
    const at = `pathway ${p.id}`;
    if (!CODE.test(p.id) || pIDs.has(p.id)) problems.push(`${at}: id must be a unique code key`);
    pIDs.add(p.id);
    if (p.steps.length < 4 || p.steps.length > 10) problems.push(`${at}: 4–10 steps`);
    if (typeof p.title !== 'string' || p.title.length < 4 || p.title.length > 40) problems.push(`${at}: needs a title (4–40 characters)`);
    if (typeof p.summary !== 'string' || p.summary.length < 20 || p.summary.length > 120) problems.push(`${at}: needs a one-sentence summary (20–120 characters)`);
    for (const [re, what] of BANNED) if (re.test(`${p.title ?? ''} ${p.summary ?? ''}`)) problems.push(`${at}: title or summary has ${what}`);
    if (new Set(p.steps).size !== p.steps.length) problems.push(`${at}: a step repeats`);
    for (const k of p.steps) {
      if (!known.has(k)) problems.push(`${at}: unknown concept ${k}`);
    }
    // Held steps stay in the authored pathway (the sequence is real) and ship as a count, never silently dropped.
    if (p.steps.filter((k) => known.has(k) && !isHeld(k, concepts)).length < 3) problems.push(`${at}: fewer than 3 open steps`);
    for (const e of edges) {
      if (!EDGE_TYPES[e.type]?.foundational) continue;
      const a = p.steps.indexOf(e.from), b = p.steps.indexOf(e.to);
      if (a >= 0 && b >= 0 && b > a) problems.push(`${at}: ${e.from} comes before what it builds on (${e.to})`);
    }
  }
  for (const [k, ctx] of Object.entries(appliesIn)) {
    if (!known.has(k)) problems.push(`applies_in: unknown concept ${k}`);
    for (const c of ctx) if (!CONTEXTS.includes(c)) problems.push(`applies_in ${k}: unknown context ${c}`);
  }
  return problems;
}

/**
 * What the app gets (inside the signed Campus pack): only concepts it can show (not held, with a lesson it
 * can open), only edges between two of those, pathways cut to those steps (and dropped under 3), and no
 * free text at all — ids, lesson ids, edge types and context keys.
 */
export function shippedGraph({ concepts = CONCEPTS, edges = EDGES, pathways = PATHWAYS, appliesIn = APPLIES_IN, appLessonIDs = null, elig } = {}) {
  const lessonMap = lessonsByConcept({ concepts, appLessonIDs, ...(elig ? { elig } : {}) });
  const open = new Set(concepts.map(conceptKey).filter((k) => !isHeld(k, concepts) && lessonMap[k].length > 0));
  const shownConcepts = {};
  for (const k of [...open].sort()) {
    shownConcepts[k] = { lessons: lessonMap[k], ...(appliesIn[k] ? { contexts: [...appliesIn[k]].sort() } : {}) };
  }
  const shownEdges = edges.filter((e) => open.has(e.from) && open.has(e.to))
    .map((e) => (EDGE_TYPES[e.type].directed ? [e.from, e.to, e.type] : [...[e.from, e.to].sort(), e.type]))
    .sort((a, b) => a.join('|').localeCompare(b.join('|')));
  // A step that is held (or has no eligible lesson) is left out, and the pathway says how many it left out,
  // so the app can say "one step waits for an outside review" without showing anything of it.
  const shownPathways = pathways.map((p) => {
    const steps = p.steps.filter((k) => open.has(k));
    const waiting = p.steps.length - steps.length;
    return { id: p.id, steps, ...(waiting ? { waiting } : {}) };
  }).filter((p) => p.steps.length >= 3);
  return { version: GRAPH_VERSION, concepts: shownConcepts, edges: shownEdges, pathways: shownPathways };
}

/** The key the app uses for an edge: "from|to|type" as shipped (undirected ends sorted). */
export const edgeKey = (e) => (EDGE_TYPES[e.type].directed ? [e.from, e.to, e.type] : [...[e.from, e.to].sort(), e.type]).join('|');

/**
 * The words that go with the shipped graph, kept outside `graph` because they are translated (Content.strings):
 * each shipped edge's authored reason (Read next shows it, Phase 3.1B H) and each shipped pathway's title and
 * summary. Nothing here describes the athlete; held edges and pathways never appear.
 */
export function shippedGraphTexts(graph, { edges = EDGES, pathways = PATHWAYS } = {}) {
  const shipped = new Set(graph.edges.map((e) => e.join('|')));
  const edgeReasons = {};
  for (const e of edges) { const k = edgeKey(e); if (shipped.has(k)) edgeReasons[k] = e.reason; }
  const pathwayTexts = {};
  for (const p of graph.pathways) {
    const a = pathways.find((x) => x.id === p.id);
    pathwayTexts[p.id] = { title: a.title, summary: a.summary };
  }
  return { edgeReasons, pathwayTexts };
}

/** The shipped graph holds code keys only (nothing to translate, nothing personal). */
export function shippedGraphProblems(graph) {
  const problems = [];
  const walk = (v, at) => {
    if (typeof v === 'string') { if (!CODE.test(v)) problems.push(`graph ${at}: "${v}" is not a code key`); }
    else if (Array.isArray(v)) v.forEach((x, i) => walk(x, `${at}[${i}]`));
    else if (v && typeof v === 'object') for (const [k, x] of Object.entries(v)) { if (!CODE.test(k)) problems.push(`graph ${at}: key "${k}"`); walk(x, `${at}.${k}`); }
  };
  walk(graph, '');
  return problems;
}

/** Coverage (Part O): what the graph knows and where it's thin. */
export function graphCoverage({ concepts = CONCEPTS, edges = EDGES, misconceptions = MISCONCEPTIONS, appLessonIDs = null } = {}) {
  const lessonMap = lessonsByConcept({ concepts, appLessonIDs });
  const degree = new Map(concepts.map((c) => [conceptKey(c), 0]));
  const foundational = new Map();
  for (const e of edges) {
    degree.set(e.from, degree.get(e.from) + 1);
    degree.set(e.to, degree.get(e.to) + 1);
    if (EDGE_TYPES[e.type].foundational) foundational.set(e.from, [...(foundational.get(e.from) ?? []), e.to]);
  }
  const keys = concepts.map(conceptKey);
  const misc = new Map(keys.map((k) => [k, 0]));
  for (const m of misconceptions) for (const k of m.concepts) misc.set(k, misc.get(k) + 1);
  const byType = Object.fromEntries(Object.keys(EDGE_TYPES).map((t) => [t, edges.filter((e) => e.type === t).length]));
  const unavailablePrereqs = [];
  for (const [from, tos] of foundational) for (const to of tos) {
    if (lessonMap[from].length && !lessonMap[to].length) unavailablePrereqs.push(`${from} → ${to}`);
  }
  return {
    concepts: keys.length,
    edges: edges.length,
    byType,
    isolated: keys.filter((k) => degree.get(k) === 0),
    noLesson: keys.filter((k) => !lessonMap[k].length),
    held: keys.filter((k) => isHeld(k, concepts)),
    withoutMisconception: keys.filter((k) => misc.get(k) === 0 && lessonMap[k].length > 0 && !isHeld(k, concepts)),
    unavailablePrereqs,
    misconceptions: misconceptions.length,
    heldMisconceptions: misconceptions.filter((m) => m.held).length,
  };
}
