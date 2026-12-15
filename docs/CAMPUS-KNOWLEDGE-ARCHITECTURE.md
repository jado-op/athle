# Campus knowledge architecture — proposal (Project 3)

**Status: a proposal.** Nothing in this document is built, apart from what section 1 calls "today". It belongs to
Phase 3.1 (knowledge architecture) and is the base Phases 3.2–3.7 read from. Written 2026-12-15.

## 1. Today

- **Concepts:** 156 in `content/src/campus/curriculum.js`, each with `id` (`athle.concept.<subcategory>.<slug>`),
  `subcategory`, `title`, `objective`, `transfer` (a question that applies the idea somewhere new) and the `lessons` that
  teach it.
- **Lessons:** 122 full lessons (`content/src/campus/batches/*.js`, `lessons-*.js`) listing their `concepts`, `related`
  ids, `tags`, a stage, an age band and blocks (explain, example, visual, evidence, scenario, retrieve, reflect); 125 old
  short Swift lessons, classified in `docs/CAMPUS-INTEGRITY-3.0.md`.
- **Evidence:** sources → claims → evidence blocks, checked by `validate.js`.
- **Links between lessons:** hand-picked `CampusLinks` plus shared tags. There are no typed relations between *concepts*;
  "Read next" can't say *why* one lesson follows another.
- **Eligibility:** one door (`CampusCatalog.visibleTopics`), so every new reader of the graph must go through it too.

## 2. What the graph adds

A concept graph lives in content (`content/src/campus/graph.js`), is validated at build time and travels in the signed pack.
The app only reads it; nothing about the athlete is stored in it.

### Nodes

| Node | Holds | Comes from |
|---|---|---|
| Concept | id, title, objective, transfer question, subcategory, age band, review state | curriculum.js (exists) |
| Learning objective | one observable thing the athlete can do after ("explain why…", "pick the better plan when…"), Bloom-style verb, the retrieval and scenario items that check it | new: 1–3 per concept |
| Misconception | the wrong idea in the athlete's own words, the concept it belongs to, the scenario choices tagged `misconception` that show it | new; seeded from the 90 `misconception` choices |
| Lesson | as today; teaches ≥ 1 concept | exists |
| Claim / source | as today | exists |
| Skill of reading science | sample size, randomisation, averages vs one person, association vs cause, publication bias | new: ~8 scientific-literacy concepts, reused across areas |

### Typed edges (each with a one-line reason the app can show)

| Edge | Meaning | Rule |
|---|---|---|
| `builds_on` | B is easier after A | no cycles; at most 3 per concept; never a gate (Campus is never compulsory) |
| `deepens` | B goes further into A | level of B ≥ level of A |
| `contrasts` | A and B are often confused | symmetric |
| `applies_in` | concept → a sport situation or ecosystem moment (a game eve, a short night, a hard week) | the moment names the app signal that may surface it; never a body number on a lock screen |
| `corrects` | lesson → misconception | the lesson has a scenario choice with that misconception |
| `uses_literacy` | concept → a scientific-literacy skill | its evidence block shows that skill |
| `supported_by` | objective → claims | already implied by evidence blocks; made explicit |

### Pathways

A pathway is an ordered, optional walk through the graph for one purpose ("first season of gym work", "sleep when
school is busy", "reading a supplement ad"). Content-authored, 4–8 concepts, each step explains why it's next. A pathway
never hides other lessons, never locks, has no streak, no percentage complete and no badge (product rules). A step whose
lesson is hidden (held, revoked) is skipped and the pathway says so.

## 3. Rules the validator will enforce

1. Every concept has ≥ 1 objective; every objective is checked by ≥ 1 retrieval or scenario item.
2. Edges point to existing concepts; `builds_on` has no cycles.
3. A pathway step must be a concept with a published lesson, else it is marked "held" at build time.
4. A misconception is stated as a belief, never as a person ("people who…").
5. `applies_in` moments come from a fixed list the app knows; unknown moments fail the build.
6. Nutrition, supplement, substance and pain concepts can't be `applies_in` to a body reading (no "your HRV is low → read
   about supplements"), and never to food intake (there is none).
7. The eligibility door applies to every graph read; a test fails if a graph reader bypasses it.

## 4. The old lessons inside the graph (unified legacy strategy)

- **superseded (56):** no node; the full lesson is the node.
- **duplicate (12):** merged into the full lesson's concept; each gets a recorded decision: retire, or keep as a short
  "quick version" layer of the full lesson (layered depth, Phase 3.4).
- **unmapped (21):** each is either mapped to an existing concept, made a new concept (with objective + transfer), or
  retired. A list with a proposed decision per id comes in 3.1; the owner decides retirements.
- **held / needs-review (36):** stay hidden; the graph keeps their concept nodes so pathways know a step is waiting.
- Review history follows the concept, not the old id: an athlete who learned `mistakes` keeps it as the concept it merges into.

## 5. How later phases use it

| Phase | Reads |
|---|---|
| 3.2 Learning intelligence | objectives (what is reviewed), misconceptions (what wrong answers mean), revisions (re-ask after a lesson changes) |
| 3.3 Contextual intelligence | `applies_in` moments, through one recommendation service |
| 3.4 Educational quality | objectives without enough items; lessons without a `corrects` edge |
| 3.5 Interactive science | `uses_literacy` |
| 3.6 Applied learning | transfer questions per concept |
| 3.7 Knowledge discovery | concept titles, misconceptions and objectives as search words; Tell's question answers |

## 6. Privacy

The graph is content. What the athlete has learned (Phase 3.2) is a separate record in the sealed `campus.` group, on the
phone and in their own encrypted backup only, deletable with Reset Campus progress. No concept or misconception an athlete
holds is ever shown to a coach, parent or other user, and nothing in it changes a workout.
