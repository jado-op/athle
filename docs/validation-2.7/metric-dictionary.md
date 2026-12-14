# Metric dictionary (Phase 2.7, metrics version 2.7.0)

Every number in the Phase 2.7 reports comes from `devportal/sim/metrics.py`, which reads one simulation result
(`aos-engine simulate`). `devportal/sim/test_metrics.py` checks that this page names every metric the code reports, and
that the totals add up on every real result (CI: `simulation.yml`, step "Reporting metrics reconcile").

These are engineering counts from a simulator with synthetic athletes. None of them measures adaptation. None of them
is added to another into a "training benefit" number.

**Common rules**
- **Performed** means the synthetic athlete did it (`performedSets`). A session that did not happen counts nowhere.
- **Prescribed** means what the engine wrote for a session that happened.
- **Preparation** (the `prep` block) and **mobility** (the `mobility` and `cooldown` blocks) are always counted apart from
  working sets.
- **Sport activity** (practices and games) is never counted as ATHLE sets. What the sport gives is a status per week
  (confirmed, expected, not from sport, or unknown), never a number of sets.

## Duration and volume

| Metric | Definition and calculation | Unit | Source | Included | Excluded | Planned / performed | Prep? | Sport? | Known limitations |
|---|---|---|---|---|---|---|---|---|---|
| `weeks` | Number of simulated weeks: `len(weeks)` | weeks | result `weeks` | every simulated week | – | – | – | – | Equals the scenario's `days` / 7. The 2.6 report said "12–24 weeks"; the real range is 4–24. |
| `days` | Simulated days: `len(days)` | days | result `days` | every day | – | – | – | – | Must equal the scenario file's `days`. |
| `sessionsPerformed` | Days with a performed ATHLE session | sessions | `days[].performed` | gym, after-practice, conditioning, recovery, primer | rest days, skipped and declined sessions | performed | – | no | A recovery session counts as a session. |
| `exerciseCount` | Items with at least one performed set | items | `days[].items` | every block | items with 0 performed sets | performed | yes | no | Counts one item once per session, not per set. |
| `workingSets` | Performed sets in the blocks power, skill, primaryStrength, secondaryStrength, accessory and conditioning, in any performed session | sets | `items[].performedSets` | the six working blocks | prep, mobility, cooldown | performed | **no** | no | Includes sport-skill drills (`skill` block) and conditioning intervals. Not the same as the 2.6 "working sets" column (see the reconciliation). |
| `workingSetsByBlock` | `workingSets` split by block | sets | as above | as above | as above | performed | no | no | – |
| `preparationSets` | Performed sets in the `prep` block | sets | `items[].performedSets` | warm-up drills | everything else | performed | only prep | no | – |
| `mobilitySets` | Performed sets in the `mobility` and `cooldown` blocks | sets | `items[].performedSets` | mobility and cooldown | – | performed | no | no | Breathing and stretches are "sets" by the engine's dose. |
| `otherBlockSets` | Performed sets in a block not named above | sets | – | – | – | performed | – | – | Must be 0. A non-zero value is a reconciliation failure, so it can never be dropped silently. |
| `allPerformedSets` | Sum of performed sets over every block | sets | `items[].performedSets` | all blocks | – | performed | yes | no | Equals the weekly `performedSets` sum. It equals the 2.6 table's "working sets" column. |
| `prescribedSets` | Sum of prescribed sets in performed sessions | sets | `items[].sets` | all blocks | sessions that did not happen | planned (of what happened) | yes | no | `allPerformedSets ≤ prescribedSets` always. |
| `phase25GymSets` | The Phase 2.5 "Sets" column: prescribed sets in the six working blocks, only in gymDevelopment and afterPractice sessions | sets | `items[].sets`, `sessionType` | gym and after-practice | conditioning-only, recovery and primer sessions; prep and mobility | prescribed | no | no | Kept only to compare with 2.5 tables. |

## Fast work

| Metric | Definition and calculation | Unit | Source | Included | Excluded | Planned / performed | Prep? | Sport? | Known limitations |
|---|---|---|---|---|---|---|---|---|---|
| `fastSetsTotal` | Performed sets of items with a fast-work type (`PowerType.of`) | sets | weekly `powerTypes` | every block | items without a fast type | performed | yes | no | `fastSetsTotal = sum(fastSetsDirect) + fastSetsPreparation`, checked on every result. |
| `fastSetsDirect` | Fast sets that develop the quality (`FastExposure.direct`), by family: speed, power, movement, **conditioning** | sets | weekly `fastFamilies` | power, accessory and conditioning blocks | warm-up drills | performed | no | no | The 2.6 table showed only speed, power and movement. The conditioning family (repeated-effort intervals) was left out of the table, not out of the data. |
| `fastSetsPreparation` | Fast sets that only prepare (a sprint drill in the warm-up) | sets | weekly `powerTypesPreparation` | prep block | – | performed | only prep | no | – |
| `fastSetsUnclassified` | Performed sets in the power block whose exercise has no fast-work type | sets | weekly `fastUnclassifiedSets` (2.7) | power block | – | performed | no | no | Kept visible, never dropped. 0 in every 2.7 result so far. |
| `unprofiledSets` | Performed sets of exercises with no authored profile (the engine guessed one) | sets | weekly `unprofiledSets` (2.7) | all blocks | – | performed | yes | no | – |
| `jumpContacts` | Ground contacts: `contactsPerSet × performedSets` over every item. `contactsPerSet` is the dose's contacts for a contacts dose; for a reps dose of a jump- or landing-group exercise it is the reps; per side doubles it | contacts | weekly `landings` (2.7 definition) | jumps, hops, landings, bounds, sport drills dosed in contacts | everything else | performed | yes (a prep hop counts) | no | Uses the prescribed dose, so a deload's ×3/5 is included. Practice jumps are not counted (unknown). |
| `jumpContactsPhase26` | The 2.6 formula: performed sets of jump-group items × 5 | – | weekly `landingsV26` | jump-group only | landing-group drills and contacts-dosed hops | performed | yes | no | Kept only to reproduce old tables. It read 0 for the skier, whose landing work is in the `landing` group. |
| `sprintEfforts` | Sprint-group items: reps × performed sets, or one effort per set for time or distance doses | efforts | weekly `sprintEfforts` (2.7) | sprint groups | sprint drills in other groups | performed | yes | no | Sprints in practice are not counted. A reported sprint practice confirms speed through the sport status instead. |
| `throwReps` | Throw-group items: reps × performed sets (one per set when not dosed in reps) | throws | weekly `throwReps` (2.7) | throw groups | – | performed | yes | no | Sport throwing (pitching) is not counted. |
| `mobilityItems` | Items in the mobility, cooldown and prep blocks | items | weekly `mobilityItems` | those blocks | – | performed sessions | yes | no | An item count, not time and not sets. |

## Sport activity and status

| Metric | Definition and calculation | Unit | Source | Included | Excluded | Planned / performed | Prep? | Sport? | Known limitations |
|---|---|---|---|---|---|---|---|---|---|
| `practicesTold` | Practices the scenario's athlete had (scheduled or reported) | practices | weekly `practices` | scheduled and reported practices | – | as told | – | yes | Content and intensity are not known unless reported. |
| `gamesPlayed` | Games in the scenario | games | weekly `games` | – | – | as told | – | yes | – |
| `sportSpeed`, `sportPower`, `sportAerobic` | Weeks by how that quality stood from sport: **confirmed** (the athlete reported it, e.g. sprints in practice), **expected** (the sport usually gives it; nobody confirmed it), **not from sport** (any other status: development required, maintenance, restricted…), **unknown** (no status for the week) | weeks | weekly `development` | – | – | accounting | – | yes | Expected is not confirmed. Unknown is never turned into 0 or into "absent". |

## Findings

| Metric | Definition and calculation | Unit | Source | Included | Excluded | Planned / performed | Prep? | Sport? | Known limitations |
|---|---|---|---|---|---|---|---|---|---|
| `warningsTotal` | All findings with severity "warn" | findings | result `findings` | every warning rule | fails | – | – | – | Not the same as one rule's count: the powerlifter's 36 warnings in 2.6 are 35 `SIM-FEAS-ESTIMATE-LOW` + 1 `SIM-BAL-NO-POWER`. |
| `warningsByRule` | Warnings counted per rule | findings | result `findings` | – | – | – | – | – | Report the rule's own count when one rule is meant. |
| `failsTotal` | Findings with severity "fail" | findings | result `findings` | – | – | – | – | – | Any non-zero value fails the suite. |

## Distinctions the reports keep

- Exercise count ≠ working sets ≠ repetitions.
- Jump contacts, sprint efforts and throws are separate counts in their own units.
- Direct development exposure (`fastSetsDirect`, strength working sets) and supporting exposure (`fastSetsPreparation`,
  `preparationSets`, `mobilitySets`) are counted apart.
- Confirmed, expected and unknown sport activity are three different statuses.
