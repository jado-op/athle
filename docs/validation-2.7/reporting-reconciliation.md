# Reporting reconciliation (Phase 2.7, part H)

Dated 2026-12-14. This page corrects numbers in the Phase 2.6 report (`docs/SIMULATION-BASELINE.md`, "Phase 2.6 against
Phase 2.5", and `docs/EXPERT-REVIEW-2.6.md`).

- The old tables are **not rewritten**. Each one now carries a dated correction note that points here.
- Every number below was recomputed from the stored Phase 2.5 and Phase 2.6 results with `devportal/sim/metrics.py`.
  Definitions are in `metric-dictionary.md`.
- The regression tests are `devportal/sim/test_metrics.py`, run in CI on every simulation run.

## 1. Powerlifter core-only days

The claim "19 core days" is right for scenario 22, the powerlifter without a power goal: **24 weeks** (168 days), with
19 performed gym days whose focus was core.

The report never had a twelve-week powerlifter. The other powerlifter, scenario 36 (power goal), is **8 weeks**, with
15 core days. Core days per scenario, Phase 2.6 results:

| Scenario | weeks | core-focus days |
|---|---|---|
| 22-powerlifter-18-24wk | 24 | 19 |
| 36-powerlifter-18-power-goal | 8 | 15 |
| 06-volleyball-middle-18-perf | 12 | 25 |
| 27-variant-volleyball-outside | 12 | 18 |
| 37-hockey-forward-17-offseason | 8 | 16 |

The Phase 2.7 change Q1 ("core-only fallback days") is measured against these numbers; see `ENGINE-VALIDATION-2.7.md`.

## 2. Scenario durations

"12–24 weeks each" in the 2.6 report is **wrong**. The 42 Phase 2.6 scenarios ran:

| Weeks | Scenarios |
|---|---|
| 4 | 1 (18) |
| 6 | 7 (11, 12, 21, 38, 39, 40, 42) |
| 8 | 12 (08, 10, 14, 17, 25, 31, 32, 33, 34, 36, 37, 41) |
| 10 | 5 (13, 19, 20, 29, 35) |
| 12 | 16 (01–07, 09, 15, 16, 23, 24, 26–28, 30) |
| 24 | 1 (22) |

All twelve new 2.6 scenarios (31–42) ran 6–10 weeks. Every report table now takes the length from the result
(`weeks`), and a test checks it against the scenario file's `days`.

## 3. Fast-work sets that the table did not show

The 2.6 table's "direct" column listed only three families: speed / power / movement. The data has a **fourth family,
conditioning**. These are repeated-effort intervals that `PowerType` counts as fast work. They were in the data and
missing from the table:

| Scenario | fast sets | speed | power | movement | conditioning | preparation | unclassified |
|---|---|---|---|---|---|---|---|
| 01-basketball-16-inseason | 20 | 0 | 2 | 0 | **18** | 0 | 0 |
| 20-no-wearable-goal-change | 35 | 0 | 0 | 0 | **35** | 0 | 0 |
| 23-variant-basketball-skips | 20 | 0 | 2 | 0 | **18** | 0 | 0 |

- **Cause:** a counting definition left out of the report. It was not a missing profile, a block misclassification or an
  accounting defect.
- **Check:** in every one of the 42 results, total = direct (four families) + preparation.
- **No set was dropped.** 32-basketball-14-foundation has 0 fast sets in total, so nothing there is unexplained.
- **Since 2.7:** a fifth category, `fastSetsUnclassified`, makes any power-block set without a fast-work type visible.
  It is 0 everywhere.

## 4. Landings

The 2.6 "landings" column counted only `jump-*` group exercises, at a fixed 5 per set. The skier's landing work is in
the `landing` group (drop landing and stick, lateral hop to stick, single-leg hop and hold), so the column read **0**
while the skier did 75 landing sets. This was a **reporting defect**: the checker's own landing count already included
contacts-dosed hops.

**Since 2.7:** `jumpContacts` counts ground contacts from the prescribed dose:
- the contacts of a contacts dose;
- the reps of a jump- or landing-group exercise dosed in reps;
- per side counts double.

The old formula stays only as `jumpContactsPhase26`, to reproduce the old tables. The checker's back-to-back jump rule
is unchanged.

## 5. Working sets in the 2.5 and 2.6 tables

The two tables used different definitions. For 01-basketball, for example, 2.5 showed 136 and 2.6 showed 226:

| Column | Definition | 01-basketball | 22-powerlifter (2.5) |
|---|---|---|---|
| 2.5 "Sets" | **prescribed** sets in the six working blocks, gym and after-practice sessions only | 136 | 2133 |
| 2.6 "working sets" | **every performed set**, warm-up, mobility and cool-down included | 226 | 2637 |
| 2.7 `workingSets` | performed sets in the six working blocks, every performed session | 162 | 2153 |

- The 2.6 column was mislabelled: preparation and cool-down sets were inside it.
- Both baselines reproduce exactly from the stored results: `phase25GymSets` and `allPerformedSets`.
- From now on, working sets never include preparation or mobility.

## 6. Powerlifter 2637 → 2430

The report said the drop was "the 254 fast sets gone". The total fell by 207, and it is made of four parts (all
performed sets, Phase 2.5 → 2.6):

| Block | 2.5 | 2.6 | change |
|---|---|---|---|
| power (fast work, owner Q3) | 254 | 0 | −254 |
| primary strength | 616 | 600 | −16 |
| accessory | 977 | 1003 | +26 |
| cooldown | 90 | 127 | +37 |
| prep, skill, conditioning | 700 | 700 | 0 |
| **total** | **2637** | **2430** | **−207** |

**Why the other blocks moved:**
- Removing the power block changed how full each session was. That changed which gym days had time for the extra set
  and which focus the advisor picked.
- Gym days by length and focus, 2.5 → 2.6:
  - 60-min upper 36 → 34;
  - 60-min lower 30 → 26;
  - 30-min core 18 → 19;
  - 30-min upper 11 → 13;
  - 30-min lower 8 → 11.
- Shorter days mean 3 main-lift sets instead of 4 (−16 main sets). Sessions with spare time filled it with an accessory
  or a cool-down (+26, +37).

**The corrected statement:** the strength work moved, it was not unchanged. Main-lift sets fell by 16 (2.6 %), and the
working sets (2.7 definition) fell from 2153 to 1909.

## 7. Warnings

The 2.6 text and table used different counts. The text gave the `SIM-FEAS-ESTIMATE-LOW` count. The table gave **all**
warnings:

| Scenario | all warnings 2.5 → 2.6 | of which `SIM-FEAS-ESTIMATE-LOW` | other |
|---|---|---|---|
| 22-powerlifter-18-24wk | 13 → 36 | 13 → 35 | 1 `SIM-BAL-NO-POWER` |
| 05-soccer-gk-17 | 6 → 14 | 6 → 14 | – |
| 06-volleyball-middle-18-perf | 5 → 16 | 5 → 13 | 3 `SIM-FEAS-LONGER-THAN-SAID` |

The 2.6 text "volleyball middle 5 → 16" was the total, not the estimate warnings (5 → 13). Reports now print `warningsTotal`
and `warningsByRule` side by side.

## 8. Tests that keep this from coming back

`devportal/sim/test_metrics.py` checks each of these:
- identical input gives an identical report;
- the dictionary names every metric the code reports, under the code's metrics version;
- direct + preparation = total fast sets;
- unclassified fast sets and unknown blocks stay visible;
- the duration is whole weeks and equals the scenario file;
- planned work is not counted as performed;
- preparation never enters working sets;
- missing exposure is not "confirmed absent";
- unknown sport activity stays unknown;
- total warnings are kept apart from per-rule warnings.

With a results directory, every real result must also reconcile.
