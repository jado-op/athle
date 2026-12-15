# Project 3 — the intelligent Campus

From an educational library to a personal athlete-development academy. Written 2026-12-15. **Phase 3.0 is implemented**
(`docs/CAMPUS-INTEGRITY-3.0.md`). Phases 3.1–3.8 are architecture and plans only: nothing in them is built.

Fixed rules for every phase: no new scores, injury risk or acute:chronic ratio; no nutrition tracking, calories, food log or
personal supplement dosing; no XP, badges or leaderboards, the one streak stays as it is; learning is never compulsory and
never guilt-driven; no external LLM; population numbers never describe the athlete; no diagnosis; Campus never changes a
workout; privacy and parental consent as today; three free lessons a day, safety information always free.

## 1. Architecture

```
content (Node)                                   app (Swift)
──────────────                                   ───────────
sources → claims → lessons ─┐                    CampusPack (decode, requires, last-known-good)
curriculum (156 concepts) ──┼─ build ─ signed ─→ ContentL10n (whole-lesson language)
legacy classification ──────┤   pack            CampusCatalog  ← the one door: eligibility, review, questions
scenario kinds ─────────────┤                      │
[3.1 graph: objectives,     │                      ├─ library · search · reader · review
 edges, misconceptions,     │                      ├─ recommender (today: LessonPicker + CampusRecommend;
 pathways]                  ┘                      │   3.3: one service)
                                                   ├─ Tell (questions → lessons; never a plan change)
                                                   └─ Watch Campus page
                           private, on the phone:  campus.* (sealed, own backup only, Reset Campus progress)
                           [3.2: concept-based learning record]
```

Three layers, kept apart:
1. **Content** — what is true and how it's taught. Authored, validated, signed. Same for everyone.
2. **Eligibility** — what may be shown now (review state, revocation, the app's build). Decided once, read everywhere.
3. **The athlete's learning** — private, sealed, deletable, never shared, never touching the plan.

## 2. Dependency map

```
3.0 integrity ──→ 3.1 knowledge architecture ──→ 3.2 learning intelligence ──→ 3.6 applied learning
     │                     │                              │
     │                     ├──→ 3.4 educational quality   │
     │                     ├──→ 3.5 interactive science   │
     │                     └──→ 3.7 knowledge discovery ←─┘
     └──→ 3.3 contextual intelligence (needs 3.1's applies_in for its best form; can start on today's inputs)
                     everything ──→ 3.8 comprehensive validation
```

| Phase | Needs first | Why |
|---|---|---|
| 3.1 Knowledge architecture | 3.0 | the graph must sit behind the one eligibility door |
| 3.2 Learning intelligence | 3.1 | review by objective and misconception needs those nodes |
| 3.3 Contextual intelligence | 3.0 (3.1 for `applies_in`) | one recommendation service over shared inputs |
| 3.4 Educational quality | 3.1 | finds weak lessons by missing objectives and items |
| 3.5 Interactive science | 3.1 | literacy concepts to attach interactions to |
| 3.6 Applied learning | 3.1, 3.2 | transfer questions and the private record |
| 3.7 Knowledge discovery | 3.1 (3.2 helps) | concept-aware search and Tell routing |
| 3.8 Validation | all | — |

Outside dependencies: an outside domain review (nutrition, supplements, substances, pain) unblocks the Nutrition area
whatever phase we're in; translations unblock the whole-lesson rule outside German.

## 3. Phase 3.0 — done

See `docs/CAMPUS-INTEGRITY-3.0.md` for each item with its tests: one eligibility door, 125 old lessons classified (36
hidden), pain on the safety path only, stable review ids with a strict outcome rule, six scenario kinds, Campus data sealed
and plain uploads refused by the server, Reset Campus progress, Delete twin with drafts, whole-lesson language, help lines
for 12 countries, Tell questions that change nothing, pack `requires` / minimum build / last-known-good, revocation.

## 4. Phase 3.1 plan — knowledge architecture

Goal: the graph in `docs/CAMPUS-KNOWLEDGE-ARCHITECTURE.md`, built in content, validated, shipped in the pack, read
through the one door. No change to what an athlete sees except clearer "Read next" reasons and the legacy clean-up.

| Step | Work | Done when |
|---|---|---|
| 3.1-1 | `graph.js` schema: objectives, misconceptions, typed edges, pathways; validator rules 1–7 | content tests cover each rule with a failing fixture |
| 3.1-2 | Objectives for all 156 concepts (1–3 each), each linked to existing retrieval/scenario items; list the objectives with no item | every concept has an objective; the gap list is in CAMPUS-STATUS |
| 3.1-3 | Misconceptions seeded from the 90 `misconception` choices, merged by meaning | each misconception corrected by ≥ 1 lesson |
| 3.1-4 | Edges: `builds_on`, `deepens`, `contrasts` within each subcategory; `uses_literacy` from evidence blocks | no cycles; every edge has a reason line |
| 3.1-5 | Scientific-literacy concepts (~8) written as full lessons to the existing standard | validator-complete, source-checked |
| 3.1-6 | Legacy: a decision per duplicate (12) and unmapped (21) old lesson — map, merge as a quick layer, new concept, or retire — for the owner to approve | owner-approved list; review history moved to concepts |
| 3.1-7 | App: decode the graph (unknown keys ignored by older builds), "Read next" from edges with the reason, pathways as an optional list in Campus | harness tests: hidden steps skipped, door not bypassed |
| 3.1-8 | `applies_in` moment list fixed in Swift and content, used by nothing yet (3.3 reads it) | both lists equal, test |
| 3.1-9 | Translations of the new texts (all seven languages) | `l10n.mjs status` 0 open for UI; content gaps listed |
| 3.1-10 | Docs, status, CI, TestFlight per the usual rules | — |

**State after the first 3.1 pass (2026-12-15):** 3.1-1 built (typed edges, misconceptions, pathways, validator with
fixtures; objectives stay one sentence per concept); 3.1-2 not built (objectives as nodes); 3.1-3 built as a register (128,
not yet shipped); 3.1-4 built (181 edges incl. held; no `uses_literacy`); 3.1-5 not built; 3.1-6 listed for the owner, not
decided; 3.1-7 built except the pathways list and the shown reason; 3.1-8 built in content, no Swift list yet; 3.1-9 UI 0
open, content gaps remain (see CAMPUS-STATUS); 3.1-10 this pass. Details: `docs/CAMPUS-KNOWLEDGE-ARCHITECTURE.md` §0 and the
generated `docs/CAMPUS-KNOWLEDGE-3.1.md`.

Risks: pathways drifting into a curriculum athletes feel they must finish (mitigation: no progress %, no locks, review in
3.8); edge counts growing without meaning (cap 3 `builds_on`, reason lines required); legacy retirement removing something an
athlete liked (owner approves each).

## 5. Phases 3.2–3.8 (architecture only)

- **3.2 Learning intelligence** — a private, concept-based record (sealed `campus.`): objectives seen and answered, the
  misconception a wrong choice showed, the lesson revision read. Review asks objectives, re-asks after a lesson's revision
  changes its content, never advances on unknown. No score is shown.
- **3.3 Contextual intelligence** — one recommendation service replacing `LessonPicker` + `CampusRecommend` + the growth
  recommender: shared inputs (the twin's readings, the day, the season, pain → safety path), a lifecycle (offered, opened,
  dismissed, done), dismissals respected for a set time, the same lesson not repeated, and real moments from the athlete's
  week (`applies_in`). Still never on the Lock Screen with body words; still never changes the plan.
- **3.4 Educational quality** — strengthen weak lessons found by 3.1's gaps: worked examples, deeper scenarios, feedback that
  explains, a short and a deep layer, provenance and uncertainty stated in plain words.
- **3.5 Interactive science** — native interactions (no web views): a first statistical-literacy prototype (why an average
  isn't you; small samples), a first conceptual-training prototype; each tested for meaning, not engagement.
- **3.6 Applied learning** — voluntary "try it this week" applications tied to a transfer question, a later reflection that
  expires if unanswered without guilt, links into the existing ecosystem (the evening reflection, Tell) without new prompts.
- **3.7 Knowledge discovery** — educational intent routing (Tell's questions to concepts, already started in 3.0), search by
  concept, objective and misconception.
- **3.8 Comprehensive validation** — outside review of content and design, accessibility, translations, privacy, and the
  on-phone learning counts in `docs/CAMPUS-LEARNING-SCIENCE.md` §4.

## 6. Owner questions

1. **The Nutrition area is empty** until an outside review: every nutrition, supplement and substance lesson is held, and
   the old unreviewed versions are now hidden too. Keep it empty (and say "being checked"), or show the old short lessons
   again until the review? (The brief's rules point to hidden; it's your call.)
2. **Who reviews** the 31 held lessons (registered dietitian, sports physician), and when? Nothing in nutrition comes back
   without it.
3. **Retire or keep** the 33 still-shown old short lessons (12 duplicates, 21 unmapped)? 3.1-6 will propose a decision per id.
4. **Scenario kinds**: an AI assigned 543 kinds from the feedback text; three are borderline. Accept for now with outside review
   later, or review before the build?
5. **Translations**: Spanish, French, Portuguese, Italian and Japanese miss a few strings in most full lessons, so those
   lessons now show in English with a label. Run the translation batches now (machine translation, as accepted before)?
6. **Help lines**: 12 countries are covered. Any other country where ATHLE has testers?
7. **Pathways** (3.1): fine as an optional list with no progress shown, or not wanted at all?
