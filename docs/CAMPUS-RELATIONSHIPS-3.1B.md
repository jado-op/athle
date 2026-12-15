# Campus relationships — what each edge type means (Phase 3.1B audit)

Written 2026-12-15. Content only: the graph links concepts, never athletes. Nothing here is expert reviewed.
Machine-assisted first pass, every edge read by hand.

## The five types

| Type | Direction | Means | Test before using it |
|---|---|---|---|
| `builds_on` | from → to | Reading *to* first makes *from* easier to understand. Foundational: at most 3 leave a concept, no loops. | Would an athlete who skipped *to* misread *from*? |
| `deepens` | from → to | *from* goes further into the same idea as *to*. No loops. | Is *from* the same topic, one level further? |
| `applies` | from → to | *from* is a concrete situation where the idea in *to* is used. | Can you point to the moment in *from* where *to*'s idea is used? |
| `same_mechanism` | undirected | Both concepts rest on **one shared physiological, cognitive or statistical process**. | Can you name that process in one noun phrase (force absorption, day-to-day noise, attentional capacity)? |
| `contrasts` | undirected | Two ideas that are easy to confuse or lump together. | Do athletes actually mix them up? |

Every edge carries an authored `reason`. **The app shows only that reason** (Read next), never the type label, so a
mistyped edge doesn't mislead an athlete today; it does mislead the devportal inspector and any later logic that reads types.
Edges with a held end (nutrition, supplements, substances, pain, emergency) ship as `waitsForReview` and are never shown.

## Counts

181 edges: 169 authored (`content/src/campus/graph-edges.js`) and 12 in the reference neighbourhood (`graph.js`).

| Type | Authored | Reference | Total |
|---|---|---|---|
| builds_on | 51 | 6 | 57 |
| same_mechanism | 63 | 1 | 64 |
| applies | 30 | 3 | 33 |
| deepens | 13 | 2 | 15 |
| contrasts | 12 | 0 | 12 |

## Audit of `same_mechanism`

At 64 of 181 edges, `same_mechanism` had become the catch-all for "these two are related". Each authored edge was read
against the test above. The reference edge (measurement noise ~ your usual has context) passes.

| Class | Count | Meaning |
|---|---|---|
| M — shared mechanism | 25 | Passes the test; keep. |
| P — shared principle or stance | 19 | Both apply the same way of thinking (judge a claim by its evidence, an event isn't a verdict, look across a longer horizon). Not a mechanism. |
| H — shared action or help route | 12 | Both end in the same practical step (ask a qualified person, set a boundary, name one observable behaviour). Not a mechanism. |
| R — directed, an existing type fits | 5 | One side clearly comes first or applies the other. |
| W — weak link | 2 | The shared part is generic advice; the reason doesn't hold up as a relationship between ideas. |

So 39 of 64 (61 %) are honest links mislabelled, not wrong links. The reasons themselves read correctly for an athlete.

### Every authored edge

Numbers follow the order in `graph-edges.js` (same_mechanism edges only).

| # | Edge | Class | Proposed change |
|---|---|---|---|
| 1 | deceleration-and-direction ~ scan-before-the-action | M |  |
| 2 | aerobic-capacity ~ resting-heart-rate | M |  |
| 3 | power-is-fast-force ~ effort-and-reps-in-reserve | M |  |
| 4 | jumping-and-landing ~ deceleration-and-direction | M |  |
| 5 | testing-and-measurement-noise ~ resting-heart-rate | M |  |
| 6 | learning-how-to-learn ~ variation-and-consistency | M |  |
| 7 | strength-and-skill ~ muscles-work-together | M |  |
| 8 | stimulus-recovery-adaptation ~ sleep-is-an-opportunity | M |  |
| 9 | taper-and-competition ~ rest-days-are-training-decisions | M |  |
| 10 | single-leg-tasks ~ balance-and-coordination | M |  |
| 11 | recovery-products ~ stretching-claims | P |  |
| 12 | practice-transfer ~ balance-and-coordination | M |  |
| 13 | technique-feedback ~ attention-under-pressure | M |  |
| 14 | growth-and-changing-movement ~ balance-and-coordination | R | applies (growth → balance) |
| 15 | what-hrv-measures ~ resting-heart-rate | M |  |
| 16 | one-poor-night ~ what-hrv-measures | M |  |
| 17 | turning-measurement-down ~ recovery-and-relationships | P |  |
| 18 | your-usual-has-context ~ one-poor-night | M |  |
| 19 | caffeine-and-energy-drinks ~ sleep-regularity | M |  |
| 20 | one-poor-night ~ a-lapse-is-information | P |  |
| 21 | when-sleep-needs-support ~ when-mental-skills-are-not-enough | H |  |
| 22 | recovery-products ~ what-a-supplement-can-promise | P |  |
| 23 | recovery-and-relationships ~ identity-beyond-sport | R | applies (recovery-and-relationships → identity-beyond-sport) |
| 24 | rest-days-are-training-decisions ~ discipline-without-punishment | P |  |
| 25 | the-bedtime-scroll ~ notifications-and-friction | M |  |
| 26 | multitasking-costs ~ attention-under-pressure | M |  |
| 27 | social-comparison ~ values-before-borrowed-ambition | P |  |
| 28 | algorithmic-persuasion ~ influencers-and-incentives | P |  |
| 29 | online-conflict-and-abuse ~ team-belonging | H |  |
| 30 | confidence-from-preparation ~ confidence-in-a-claim | P |  |
| 31 | after-a-mistake ~ acceptance-and-action | P |  |
| 32 | imagery-as-rehearsal ~ video-without-hindsight | P |  |
| 33 | losing-without-a-verdict ~ a-lapse-is-information | P |  |
| 34 | competition-debrief ~ video-without-hindsight | P |  |
| 35 | conflict-with-a-teammate ~ feedback-conversations | H |  |
| 36 | leadership-as-behavior ~ team-belonging | H |  |
| 37 | enjoyment-and-commitment ~ motivation-changes | P |  |
| 38 | burnout-signals-and-support ~ when-mental-skills-are-not-enough | H |  |
| 39 | pressure-from-others ~ values-before-borrowed-ambition | P |  |
| 40 | pressure-from-others ~ body-comments-and-boundaries | H |  |
| 41 | when-mental-skills-are-not-enough ~ asking-for-help-after-a-lapse | H |  |
| 42 | motivational-self-talk ~ confidence-from-preparation | R | builds_on (self-talk needs confidence-from-preparation) |
| 43 | attention-under-pressure ~ scan-before-the-action | M |  |
| 44 | patience-and-time-horizons ~ your-future-self | P |  |
| 45 | becoming-a-beginner ~ feedback-conversations | H |  |
| 46 | transitions-and-endings ~ becoming-a-beginner | R | applies (transitions → becoming-a-beginner) |
| 47 | transitions-and-endings ~ identity-beyond-sport | R | builds_on (transitions needs identity-beyond-sport) |
| 48 | respectful-disagreement ~ conflict-with-a-teammate | H |  |
| 49 | environment-design ~ if-then-plans | M |  |
| 50 | options-and-tradeoffs ~ opportunity-cost | P |  |
| 51 | opponent-patterns ~ testing-and-measurement-noise | M |  |
| 52 | practice-transfer ~ strength-and-skill | M |  |
| 53 | rules-and-fair-play ~ anti-doping-dates | P |  |
| 54 | tournament-logistics ~ travel-and-unfamiliar-rooms | W | remove or reword: shared advice, not a shared idea |
| 55 | food-access-and-cultural-flexibility ~ school-money-and-time | W | remove or reword: shared starting point, not a shared idea |
| 56 | heat-and-help ~ overdose-is-not-sleep | H |  |
| 57 | creatine-literacy ~ repeated-high-intensity | M |  |
| 58 | iron-and-vitamin-d ~ when-sleep-needs-support | H |  |
| 59 | pre-workout-stacking ~ caffeine-and-energy-drinks | M |  |
| 60 | contamination-and-certification ~ anti-doping-dates | P |  |
| 61 | alcohol-and-decisions ~ cannabis-and-coordination | M |  |
| 62 | saying-no-without-a-speech ~ pressure-from-others | H |  |
| 63 | asking-for-help-after-a-lapse ~ a-lapse-is-information | P |  |

## Proposal (not implemented — needs the owner's yes)

1. **Retype the five R edges** to `applies` / `builds_on` as listed. Direction matters: `builds_on` counts toward the
   3-foundational limit and the no-loop check, so the validator must pass afterwards. Read next is unaffected (it shows the reason).
2. **Remove or reword the two W edges** (tournament logistics ~ travel rooms; food access ~ school money and time). Both
   ends are held or near held content, so nothing an athlete sees changes today.
3. **Add one undirected type, `shared_principle`** (label "Same way of thinking"), for the 19 P edges, and decide whether
   the 12 H edges are `shared_principle` too or a separate `shared_action`. Adding a type needs the Swift enum
   (`CampusGraph.Relation`), the validator, the pack schema version and an app build before a pack that uses it may
   ship — an older app must not receive an unknown type. That is pack-schema work, so it belongs in Phase 3.2, not 3.1B.
4. **Validator rule for new edges**: a `same_mechanism` reason must name the shared process (a lint, not a hard fail),
   and no concept may have more `same_mechanism` edges than all other types together.

Until then the types stay as they are; this document is the record of which ones are loose.
