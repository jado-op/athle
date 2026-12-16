# Campus evidence and decisions pending

Independent review for [EF1](https://github.com/jado-op/athle/issues/7), 2026-12-16 UTC.
Reproduced against 8901919. Recount on the actual candidate before implementation.
Start with [the 3.1B report](CAMPUS-3.1B-REPORT.md), [its inventory](CAMPUS-KNOWLEDGE-3.1.md),
[the original proposal](CAMPUS-PHASE-3.2-PROPOSAL.md) and [Project 3](CAMPUS-PROJECT-3.md).
All issues below are proposals. Keep the [integrity guarantees](CAMPUS-INTEGRITY-3.0.md).

## Evidence

In content/src/campus join objectives-all.js OBJECTIVES to assessment-items.js assessmentItems by item ID.
Use publication.js conceptStates and only delivered items for runtime coverage. Count distinct items per objective.
Compare to index.js campusPayload and CampusPack.swift reviewItems. The existing authoring report counts scored
items even on held concepts. Recognition-only is a subset of scored. These numbers describe the catalogue only.

| Population | Scored | Only unscored | No associated item |
|---|---:|---:|---:|
| All 328 authored objectives | 178 (3 recognition-only) | 83 | 67 |
| 83 on held concepts | 53 | 14 | 16 |
| 245 visible, delivered evidence only | 125 | 49 | 71 |

20 visible objectives have only undelivered mappings. 111 visible objectives have one scored prompt,
14 have two, none have more. 483 distinct items comprise 205 scenario steps, 122 retrievals and 156 transfer
prompts. 141 scored steps, four unscored steps and 91 retrievals ship. No transfer prompt ships.
Of nine unmapped items, am-deceleration#b, am-single-leg#b and tr-growth-spurts#b are delivered and scored.
tr-practice-counts#a maps to two objectives. One answer must not become two independent observations.

156 concepts, 37 held, 119 in the graph. 128 misconception records including 32 held. 181 edges, 143 shipped
with reasons. Seven pathways, one waiting step. Release 6 contains 91 modern lessons, all source_checked.
31 modern lessons held, 44 old IDs restricted. It does not carry the objective registry. The developer
inspector generator yielded 156 concepts and seven paths. See content/scripts/campus-knowledge.mjs,
devportal/server.mjs and devportal/public/app.js. Production portal behavior remains unverified.

## Proposed corrections and evidence

Each number links to a scoped engineering record. Resolve dependencies before editing.

| Task | Source and action |
|---|---|
| [#19](https://github.com/jado-op/athle/issues/19) | CampusPackUpdater.swift accepts, old readers and [integrity §14](CAMPUS-INTEGRITY-3.0.md). Matrix first. |
| [#20](https://github.com/jado-op/athle/issues/20) | index.js FEATURE_FIRST_BUILD and campus-integrity.test.js assume 280. Verify the binary or provenance before a change. |
| [#21](https://github.com/jado-op/athle/issues/21) | index.js packRequires currently requires eligibility only on revocation. Define safe mandatory features after #19–20. |
| [#22](https://github.com/jado-op/athle/issues/22) | CampusPackUpdater.swift refresh reads release metadata before valid payload recovery. Test same-version repair against CampusPackCache. |
| [#23](https://github.com/jado-op/athle/issues/23) | CampusView.swift play bypasses the gate for help, finish records all first completions. Separate quota from history. |
| [#24](https://github.com/jado-op/athle/issues/24) | CloudSync.resetCampus deletes a row without the twin's durable marker. Stop stale devices restoring it. |
| [#25](https://github.com/jado-op/athle/issues/25) | CloudSync.swift and backend/src/routes/state.js replace whole groups. Test concurrency, 512 KiB document budget, encryption overhead and retries with B. |
| [#26](https://github.com/jado-op/athle/issues/26) | graph-edges.js and CampusGraph.swift. See below. |
| [#27](https://github.com/jado-op/athle/issues/27) | legacy-decisions.js and [archive](CAMPUS-LEGACY-ARCHIVE.md). Jacob to decide the nine calls below. |
| [#28](https://github.com/jado-op/athle/issues/28) | [Literacy review](CAMPUS-SCIENTIFIC-LITERACY-3.1B.md) reports 4 covered, 8 partial, 3 missing. Include partial correlation vs causation. |
| [#29](https://github.com/jado-op/athle/issues/29) | assessment-items.js and objectives/. Pilot independent questions for sparse concepts. |
| [#30](https://github.com/jado-op/athle/issues/30) | curriculum.js and CampusPack.swift. Require genuinely different, voluntary transfer situations. |
| [#31](https://github.com/jado-op/athle/issues/31) | docs/review/ nutrition, supplements-substances, clinical-sports-medicine, psychological-educational. Check translations including emergency language. See also [engine register](EXPERT-REVIEW-MASTER.md). |

## Recommendations for Jacob, awaiting decision

[Relationship audit](CAMPUS-RELATIONSHIPS-3.1B.md) numbers only the 63 authored same_mechanism edges, plus
one reference edge outside the audit. In-memory validation of the five proposed retypes and removal of 54/55
gave 179 edges and zero graph errors. Semantic review still needed. Prefer applies for 14, 23 and 46.
42 and 47 describe support, not necessarily foundations. Prefer shared_principle or applies after reviewing reasons.
Drop generic planning link 54. Consider resource constraints as shared_principle for 55, still held.
Distinguish shared_action for a common response that has no shared mechanism. Update direction, edge keys,
reason translations, graph/pack feature versions and older clients together. Unknown relations currently get
skipped. CampusGrowth.swift supplements Graph with explicit links lacking reasons. Test both directions and empty results.

Legacy proposals preserve original read IDs, never infer credit and never show restricted history in review.
Seven of the nine remain visible, two are held. Keep the archive. Verify sources before moving any claims.

- sc-own-session: migrate session sequencing into its own concept. Avoid unsupported universal set or exercise counts.
- sc-reading-body: merge observation into ts-soreness and bs-trends. Omit the unsourced warm-up readiness test.
- sc-season-plan and ts-off-season: teach calendar-first season phases together, no new program or load prescription.
- sleep-power: merge into sr-how-much and sr-consistency. Review risk statistics and keep caffeine guidance held.
- sr-after-games: keep held. Separate general recovery for rest-days from nutrition and universal timing.
- sr-routine: merge routine examples into sr-consistency and sr-downshift. Refer clinical techniques for review.
- ts-relative-strength: keep held pending youth body-image and nutrition review, retain protective context.
- warm-up: migrate sequencing. Check evidence for duration, static stretching and the percentage claim first.

See [learning science §2](CAMPUS-LEARNING-SCIENCE-3.1B.md) for spacing limits. Self-checks are
self-reports. Distinguish reading from answering, and repeated questions from new evidence. A schedule is
a design default. Educational effects and clinical validity require separate evaluation.
