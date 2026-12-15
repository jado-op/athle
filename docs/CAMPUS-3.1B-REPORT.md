# Campus Phase 3.1B — report

Written 2026-12-15. "Done" means committed to master and checked by the tests named; it doesn't mean shipped to athletes
(that needs a green CI, a TestFlight build and, for the pack, a backend deploy from the server — a cloud session can't do
that). Nothing in this phase is expert reviewed, and no number here says anything about what athletes learned.

## Done (in the repository)

| # | Part | What | Where | Checked by |
|---|---|---|---|---|
| 1 | A | Release closure: build numbers come from App Store Connect, `FEATURE_FIRST_BUILD` names the first build per pack feature (280 expected), deploy checklist reads the Campus release from `release.json` instead of copying it | `docs/RELEASES.md`, `docs/BACKEND-DEPLOY.md`, `content/src/campus/index.js` | content tests; **280 not yet confirmed** (no upload since the rule) |
| 2 | B | One publication definition: 37 held concepts, held edges ship as `waitsForReview`, pathways cut to their open steps with a `waiting` count | `content/src/campus/publication.js` | campus tests (35) |
| 3 | C | 328 learning objectives for all 156 concepts (83 on held concepts, never shipped), each mapped to items with a written rationale | `content/src/campus/objectives/`, `objectives-all.js` | `campus-objectives.test.js` |
| 4 | C | Stable item ids (`<lesson>#<node>`, `#retrieval` never scored, `<concept>#transfer` not delivered); 483 items, 9 claimed by no objective (listed) | `assessment-items.js`, `docs/CAMPUS-KNOWLEDGE-3.1.md` | campus tests |
| 5 | C | Honest evidence table: 178 objectives have a scored step, 83 only unscored items, 3 recognition only, 67 nothing yet; transfer mapped 151, delivered 0 | `docs/CAMPUS-KNOWLEDGE-3.1.md` | generated, test fails when stale |
| 6 | D | 128 misconceptions (32 held), written as beliefs about ideas — never as athlete profiles | `misconceptions.js` | campus tests |
| 7 | E | Legacy decisions for the 33 duplicate / unmapped / extra lessons: 21 merge, 4 migrate, 5 retire, 3 hold; originals archived word for word, id mappings kept; restricted lessons 36 → 44 | `legacy-decisions.js`, `docs/CAMPUS-LEGACY-ARCHIVE.md` | content + Swift integrity tests |
| 8 | E | App follows the retirements: the pressure picker and recommendations use `ps-routines` / `ps-burnout` instead of retired or held lessons | `CampusToday.swift`, `CampusGrowth.swift` + tests | CI `check` on 19a5758 green |
| 9 | F | Scientific-literacy audit against 15 skills: 4 covered, 8 partly, 3 missing (regression to the mean, statistical vs practical significance, reading a chart) | `docs/CAMPUS-SCIENTIFIC-LITERACY-3.1B.md` | audit only, no content added |
| 10 | G | Pathways in Campus: 7 authored, all ship (one with a held step shown only as a count); any lesson opens, any can be skipped; no progress, ticks, locks or streaks | `graph.js`, `CampusView.swift`, `CampusPack.swift` | campus tests, `CampusGraphTests` |
| 11 | H | Read next shows the edge's authored reason; empty when nothing fits (never padded) | `CampusReader.swift`, pack `edgeReasons` | `CampusGraphTests` |
| 12 | I | Scenario audit: 74 `potentially_unsafe` choices + 3 borderline + light read of 138 steps; 64 kept, 9 feedback rewrites, 5 relabels, 3 choice-text rewrites; 5 revisions raised; scored set unchanged | `docs/CAMPUS-SCENARIO-AUDIT-3.1B.md` | campus tests |
| 13 | J | Translations of all new content into de, es, fr, pt-BR, it, ja (machine translation, not native or expert reviewed); content complete in 5 languages, es 12809/12811 (two sport-code words left as is on purpose) | `l10n/*.content.json`, `*.lproj/Content.strings` | `l10n.mjs status`, placeholder check on merge |
| 14 | K | Review packages for four domains (nutrition; supplements and substances; clinical sports medicine; psychological and educational), each with the claims, sources and questions for a reviewer, each saying "Nothing in this package has been reviewed" | `docs/review/` | — |
| 15 | L | Devportal "Wissen" tab: search, area and gap filters, concept detail (objectives, items, misconceptions, edges, legacy); no score anywhere | `devportal/public/`, `/api/knowledge` | local smoke test (156 concepts, 7 pathways); Render not redeployed from here |
| 16 | M | Learning-science evidence pass: retrieval, spacing, feedback, transfer, mastery, motivation — every number from the source's own abstract, unverifiable sources left out | `docs/CAMPUS-LEARNING-SCIENCE-3.1B.md` | — |
| 17 | N | Relationship semantics: a test per edge type; audit of the 63 authored `same_mechanism` edges (25 pass, 19 shared principle, 12 shared help route, 5 fit an existing type, 2 weak) | `docs/CAMPUS-RELATIONSHIPS-3.1B.md` | — |
| 18 | O | Campus release raised to 6 with the content; status docs regenerated | `release.json`, `docs/CAMPUS-STATUS.md` | content suite 1932/0, backend 132/0 |

## Proposed, not done (needs a decision or later work)

| # | What | Why it waits | Who decides |
|---|---|---|---|
| 19 | Nine legacy lessons marked "Owner": `sc-own-session`, `sc-reading-body`, `sc-season-plan`, `sleep-power`, `sr-after-games`, `sr-routine`, `ts-off-season`, `ts-relative-strength`, `warm-up` | Each needs a product call (e.g. carry the warm-up test as a hedged thing to notice, or retire it; where `sr-after-games` and `ts-relative-strength` live once their held lines are reviewed) | owner |
| 20 | Three legacy statements with no source (coordination variety line, the warm-up readiness test, burnout prevalence/stigma numbers) and two studies without source records (reappraisal, the 69-study sleep meta-analysis) | No number is carried without a checked claim; the old sleep CampusFact states an uncontrolled gain — reword or retire with its lesson | content, then owner |
| 21 | Creatine 2026 review (Rubinchuk et al., Cureus) used in held lessons: found and cited, but its weight is for the outside reviewer to judge | Held domain; question 5 in `docs/review/supplements-substances.md` | outside reviewer |
| 22 | Expert questions from the scenario audit (pain, heat, cannabis, nitrate steps) | Held or safety content; nothing marked reviewed | outside reviewer |
| 23 | Translation uncertainties: all seven languages are machine translated, including pain and emergency text (owner accepted this); terms like Strain / Recovery are kept close to the UI word | Native review would be needed before claiming quality | owner, if ever |
| 24 | Edge retyping and a `shared_principle` type (see `docs/CAMPUS-RELATIONSHIPS-3.1B.md`) | A new type needs a pack schema change and an app build first | Phase 3.2 |
| 25 | Learning-science consequences: a self-marked retrieval can't count as mastery; review should follow objectives, not lessons; don't build gating or knowledge-state estimation on today's items. (Checked: `campus.review` is in the sealed `campus` group, `CloudSeal.sealedGroups`, and "Reset Campus progress" clears it on the phone and the server, `CloudSync.resetCampus`; Delete twin leaves it, by design.) | Phase 3.2 design input, see the proposal | Phase 3.2 |

## Release state (checked 2026-12-15, ~21:45 UTC)

- CI `check` on 6902a2c (newest code commit, includes all 3.1B Swift): queued for a runner at the time of writing.
  The last full green `check` was on 19a5758, which already holds the 3.1B Swift changes.
- TestFlight: no successful workflow upload since build 275 (14 Dec). The 06:45 run on 3c8aa4a was refused by Apple (409).
  No build with Phase 3.0/3.1/3.1B content is in TestFlight yet. Build 280 is expected from the first run under the new rule.
- Backend: the Campus pack (release 6) reaches phones only after `docker compose up -d --build` on the server; not done from here.
- Devportal: the Wissen tab is on master; Render redeploys on its own if auto-deploy is on — not checked.
