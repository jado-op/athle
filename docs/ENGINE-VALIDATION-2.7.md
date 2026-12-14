# Engine validation — Phase 2.7 (2026-12-14)

This report covers what Phase 2.7 changed, what was tested, and what is still not known. It is an engineering report.
**Nothing in it is clinical validation.** No claim is made that ATHLE is safe in general, prevents injury, improves
strength, speed or power, or is endorsed by any professional. Every simulated athlete is synthetic. Real workout timing has
not been measured. No real athlete has been studied. No professional has reviewed the programming yet.

After this phase the engine is frozen for expansion (spec Part T). Next comes review, real-device testing and the
real-athlete plan, not new rules.

Related pages: `docs/validation-2.7/` (the evidence for each section), `docs/EXPERT-REVIEW-MASTER.md`,
`docs/REAL-ATHLETE-VALIDATION.md`, `docs/ENGINE-AUDIT.md` §16, `docs/SIMULATION-BASELINE.md` ("Phase 2.7 against Phase 2.6").

## 1. Versions

| What | Version |
|---|---|
| Code | master, Engine 2.7 commits 6af63b4, a2df6d1, 5d482f0, c38d513, a72cd87, dc41f26, 921ed0f, and the sim-fidelity commit that adds this report |
| Simulator | `devportal/engine/Sources/aos-engine` built from the same tree with `tools/engine-sources.sh` |
| Swift (harness and sim) | Docker `swift:6.0`, `SWIFT_DETERMINISTIC_HASHING=1` |
| App build toolchain (CI) | macos-26 runner, Xcode 26.6 (iOS 26.5 SDK, as Apple reports it) |
| Newest TestFlight build | 273, code 282b493 (Phase 2.5). **Phase 2.6, the legal pass and all of 2.7 are not in any build yet** (§28) |
| Baselines | Phase 2.6 = results-26 (42 scenarios). Phase 2.7 = results-28 (111 scenarios). Both are local run outputs. The scenarios that produce them are in the repo. |

## 2. Scenario inventory

There are **111 scenarios** in `devportal/sim/scenarios/` (written by `devportal/sim/make-scenarios.mjs`). Phase 2.6 had 42.
- They cover all 60 sports.
- 23 runs are 12 weeks or longer; 5 of them are 24 weeks.
- 27 + 12 fault fixtures in `devportal/sim/selftest/`.

The full list, with the purpose and length of each, is `docs/validation-2.7/coverage-matrix.md` (generated, not edited by hand).

## 3. Coverage matrix

`docs/validation-2.7/coverage-matrix.md` counts scenarios by:
- age band, experience, season phase, equipment, room to move;
- wearable or none;
- pain, head and illness events;
- games and congestion, practice kinds;
- behaviour (skips, partial, declines).

**Thin spots:**
- 40+: 2 scenarios.
- Post-season: 2.
- 13–14: 8.

The matrix measures how many rules the scenarios reach. It is not evidence about real populations.

## 4. Purposes and durations

Each scenario states one purpose in the matrix, and its length matches it. For example:
- the safety stories (head, then illness) are 6–8 weeks;
- the progression and deload stories are 12–24 weeks.

The Phase 2.6 report mixed up scenario lengths, for example a "twelve-week powerlifter" that never existed. Those numbers are
corrected in `docs/validation-2.7/reporting-reconciliation.md`, and the old tables carry a dated correction note.

## 5. Fidelity audit

`docs/validation-2.7/mirror-inventory.md` lists every place where the simulator reimplements app glue instead of calling
shared code: day assembly, gym history, recent load, week construction, today's pick, practice context, pain persistence,
twin steers, kit, progression references, substitutions and performed-work accounting. Each gap is ranked by whether it can
change a plan.

`docs/validation-2.7/context-flow-audit.md` follows every input from where the athlete gives it to where the planner reads it.
- **Verified gaps, now fixed:** (1) the Watch check-in never reached the phone; (2) a well morning after an ill one did not
  start the illness return.
- **Verified, left as a review question:** (3) a Tell message with unknown volume is read as level 2.
- **Leads, not verified:** the rest of the audit.

## 6. Shared logic improvements (2.7)

| Was mirrored | Now shared | Commit |
|---|---|---|
| Readiness: the sim used a scenario-event level of its own | `ReadinessRule.readiness` (Foundation), called by `DailyLoop` in the app and by the sim | sim-fidelity commit |
| Pain follow-up reason | `ReadinessRule.painFollowUpReason` | same |
| Readiness → engine level mapping (in `TodayEngine`) | `ReadinessLevel.init(TodayReadiness?)` | same |
| Progression short-sleep rule (inline in `LiveSessionView`) | `ProgressionEngine.shortSleep(lastNight:average:)` | same |
| Sim progression step 5 kg, pain flag never set | 2.5 kg like the app; pain today passed | same |
| Pain: the sim used `today ?? followUp` | the union of open areas (`openPainAreas`), like `TodaysPain.areas` | c38d513 |

**Effect on results-28 vs results-27:**
- Session counts: no change in any scenario.
- Readiness changed in 12 scenarios, on pain days. No session type changed.
- Lower-body loads now climb half as fast in 81 result files. For example, scenario 22's goblet squat path went from
  60 → 115 kg to 60 → 87.5 kg.
- So the kg paths quoted in the Phase 2.3–2.6 baseline reports were too steep. Set counts are unaffected.

## 7. Remaining mirrored logic

The mirror inventory ranks these as still mirrored:
- `TodayEngine.trainingDay`'s assembly;
- `GymHistoryBuilder`;
- `recentLoad`;
- `TodayEngine.kit`;
- `LiveSessionView.prefill`'s reference weight;
- the week rebuild in `PlanStore`.

**The equivalence fixtures proposed in spec §15 were not built in 2.7.** They would feed one input through both the app glue and
the sim glue and compare the `TrainingDay`. This is the largest open fidelity item (P1, §30). Until they exist, a difference
between app and sim glue is found only by reading the code.

## 8. Resolved defects (2.7)

| # | Defect | Found by | Fix |
|---|---|---|---|
| 1 | A newer pain report hid an older open area, in both the sim glue and the checker | checker audit | union of open areas (c38d513) |
| 2 | Lighter (deload) week fitted on its own doses: sometimes more work than the normal week | `SIM-DELOAD-OMITTED` on 69-boccia-35-off | lighter week = the normal session minus one set (dc41f26); `SubstitutionTests.testTheLighterWeekAlwaysTakesASetOffTheMainLifts` |
| 3 | Two new checks compared unlike days (first-sessions-back; post-season volume) | 111-scenario run | like-for-like comparison (c38d513) |
| 4 | Watch check-in never reached the phone | context-flow audit | `WatchCheckInInbox` (921ed0f) |
| 5 | A well morning after an ill one didn't start the illness return | context-flow audit | `IllnessCheckIn.endsIllness` → `IllnessReturn.markRecovered` (921ed0f) |
| 6 | Sim readiness and progression differed from the app | mirror inventory | shared rules (§6) |
| 7 | App-only engine tests' athletes had no confirmed room (after Q21) | CI run 496 | a72cd87 |

**Owner decisions applied:**
- Q1: rest instead of purposeless core days (6af63b4).
- Q18: one easy landing/start drill in quick foundation leg sessions (6af63b4).
- Q19: the foundation stage alone no longer justifies throws (6af63b4).
- Q21: environment eligibility (a2df6d1).
- Q20: expected vs confirmed practice wording (5d482f0).
- Q16: the twin's speed steer only from real speed data (5d482f0).
- Q17 is a professional-review question (`EXPERT-REVIEW-MASTER.md`), not changed.

## 9. Remaining defects

| Id | Issue | Class |
|---|---|---|
| R1 | The app's minutes are low against the sim's realistic time model: `SIM-FEAS-ESTIMATE-LOW` 487 findings in 40 scenarios, 2 cases of `LONGER-THAN-SAID` | Software defect, contained. Waits for measured timing (§22). |
| R2 | Optional aerobic conditioning is offered to athletes who don't need it. Total 62 → 93 on the 42 shared scenarios after Q1. | Programming weakness (ER-38) |
| R3 | Pull/push drift over a block: `SIM-BAL-PULL`, 15 scenarios | Minor |
| R4 | Exercise packs have no schema or minimum-build gate. An older app drops a pack it can't decode; for "core" that means an empty catalogue. | Content compatibility (§27) |
| R5 | A server animation set with the same pose model can replace newer built-in animations | Content compatibility (§27) |
| R6 | The Campus pack's `minimumAppBuild` is always 0; the app's signature check has no unit test | Content compatibility (§27) |
| R7 | No CI check that the l10n files match the sources | Tooling |
| R8 | §15 equivalence fixtures not built | Fidelity (§7) |

The full warnings register, each item classified by hand, is in `docs/validation-2.7/warnings-register.md`.

## 10. Safety-check inventory

`docs/validation-2.7/checker-audit.md` lists every simulator check with its class (invariant / reference / equivalence /
warning / accounting / review), what it depends on in production, and its limits.

New in 2.7:
- SAFE-SPACE (an independent room table);
- SAFE-UNPROFILED;
- SAFE-RECOVERY-CONTENT;
- FIT-GAME-AFTER;
- DELOAD-OMITTED;
- PLAN-CATCH-UP;
- ACC-PARTIAL.

The pain oracle now checks older open areas every day.

**Shared blind spot:** every item-level check reads the same hand-authored exercise profiles as the engine. A wrong
profile misleads both.

## 11. Fault injection

Twelve new fixtures cover the spec §23 examples:
- hanging-shoulder, older-pain-hidden, shoulder-open-late;
- game-after, recovery-heavy, unprofiled-pain;
- space-missing, partner-missing;
- deload-omitted, partial-complete, catch-up, …

The 27 earlier fixtures are kept unchanged.

`aos-engine suite devportal/sim/selftest` exits 0 only when **every fixture fires its expected rule**. It exits 0 on results-28.

Three §23 cases can't be reached in the sim, because it has no swap UI, no cached plans and no Health import:
- the manual swap;
- a cached workout after a restriction;
- a duplicate import.

They are covered by app tests (`SubstitutionTests`, `HealthWorkouts.distinct`) and by the device matrix.

## 12. Determinism

- The sim is run with `SWIFT_DETERMINISTIC_HASHING=1`.
- Production determinism (fixed ordering and seeded choices in the engine) was made and tested in Phase 2.2b.
- Every 2.7 comparison was run from a clean rebuild, and unchanged scenarios gave byte-identical results.
- 2.7 added no random or time-of-day input to the engine.

## 13. Production equivalence

**Equivalence-class checks:**
- `SIM-SAFE-PAIN-AREA` and `OPEN-PAIN` call `PainFilter`.
- `PAIN-RETURN` calls `PainReturn`.
- `FAST-EQUIPMENT` calls `PlanGenerator.isEligibleForEquipment`.

These confirm that the glue passes the right inputs to the production rule. They cannot catch a wrong rule; that is what the
reference checks are for (the pain oracle, the space table).

What is shared, and what is not:
- **Shared:** the engine itself (planner, builder, week plan, deload, progression, readiness), the same source files in the
  app and the sim.
- **Not shared:** the glue listed in §7.

## 14. Test results

| Suite | Result |
|---|---|
| Linux harness (`tools/engine-harness.sh`, Foundation engine tests) | 631 tests, 0 failures (run on the final 2.7 tree) |
| Simulator suite, 111 scenarios | exit 0: no fail-severity finding |
| Simulator selftest, 39 fault fixtures | exit 0: every fixture fires |
| `devportal/sim/test_metrics.py` | 11 tests OK |
| CI `check.yml`, Xcode build + iOS unit tests | green on a72cd87 (run 498). Later commits: see §28. |
| CI UI tests and Watch build | last green on b86d2e1 (run 493). Later runs were cancelled because no macOS runner was available. |

## 15. Representative programs

`docs/validation-2.7/programs/` has complete consecutive weeks of 15 simulated athletes:
- a 13-year-old at home, a cross-country runner, a basketball player, a goalkeeper, a volleyball player;
- a congested hockey season, a swimmer, a rower, a skier, a sprinter, a golfer, a gymnast;
- a powerlifter over 24 weeks, a multi-sport athlete, an athlete without a wearable.

They are written by `devportal/sim/programs.py` and show software behaviour only.

## 16. Before / after (Phase 2.6 → 2.7)

On the 42 scenarios that exist in both baselines (results-26 → results-28; totals over every day simulated):

| Measure | 2.6 | 2.7 | Why |
|---|---|---|---|
| Core-only gym days | 188 | 33 | Q1: rest instead of a purposeless core day |
| Development gym sessions | 828 | 695 | The same core days counted here |
| After-practice sessions | 376 | 376 | — |
| Optional conditioning | 62 | 93 | Freed days now offer aerobic work (R2, ER-38) |
| Recovery / mobility sessions | 12 / 5 | 15 / 6 | — |
| Fail-severity findings | 0 | 0 | — |
| Warn findings | 323 | 314 | — |

Lower-body load paths differ because of the 2.5 kg step (§6). The per-scenario table is in `docs/SIMULATION-BASELINE.md`.

## 17. Metric definitions

`docs/validation-2.7/metric-dictionary.md` defines every reported number:
- what counts as a session, a core day, a demanding day, a fast-work exposure, a working set;
- over which days each is counted.

`devportal/sim/metrics.py` computes them, and `test_metrics.py` tests them.

## 18. Reporting corrections

The corrections are in `docs/validation-2.7/reporting-reconciliation.md`, and the old tables are left as they were, with a
dated note. The main points:
- The Phase 2.6 "19 core days" is scenario 22 over 24 weeks.
- There was never a twelve-week powerlifter.
- Several scenario lengths were wrong.

Also: before 2.7 the sim stepped lower-body lifts by 5 kg (the app steps 2.5 kg). The kg paths in the Phase 2.3–2.6 baseline
sections are therefore steeper than the app would prescribe. Set-based tables, including every expert review, are unaffected.

## 19. Coaching questions

These are open in `docs/EXPERT-REVIEW-MASTER.md` (register ER-08 onward). Among them:
- in-season lower-body minimum;
- deload rhythm (fixed 5-week cycle vs the sport calendar);
- the redundant optional aerobic work (ER-38);
- rest for anchor lifts (90 s foundation default vs ≥ 2 min);
- per-session fast-work caps;
- Q17.

## 20. Clinical questions

These are ER-01 to ER-07 in the master review. Among them:
- the pain ramp lengths;
- what joint involvement each region blocks;
- the head-knock pause and its doctor hand-off;
- the illness return length;
- plyometric age and stage limits;
- the 13–14 population.

All are P1 and need a physiotherapist or athletic trainer and a sports physician. None has been answered.

## 21. Evidence limitations

The research documents grade their own evidence: consensus, moderate or single-study. Several sources were checked against
the abstract only.

Known overstatements, now flagged in the master review:
- "low per-session caps are not a performance cost";
- `SPEED-POWER-MOVEMENT-RESEARCH` §7 predates Q19 and Q21.

Population numbers set starting values only. They never set the athlete's level.

## 22. Timing protocol

The protocol is in `docs/ENGINE-AUDIT.md` §14.8: real sessions, stopwatch per block, against the app's minutes. **No results
yet.** R1 waits on this.

## 23. Real-device results

The matrix is in `docs/validation-2.7/device-matrix.md`. It covers setup, check-in, pain, older + new pain, illness, Watch
check-in, Tell, schedule, offline and more. **Not run.** No 2.6 or 2.7 code is in a TestFlight build yet, so it can't be run
until a new build is uploaded.

## 24. Professional-review package

`docs/EXPERT-REVIEW-MASTER.md` is the one starting point.
- **Roles:** youth S&C coach, sport coach, physio or athletic trainer, sports physician.
- **Register:** ER-01 to ER-39, each with priority, current behaviour, evidence, where to look, status, and its number in the
  older reviews.
- **Also included:** the questionnaire and the simulator's limits.

The 2.4–2.6 reviews stay as history.

## 25. Real-athlete plan

`docs/REAL-ATHLETE-VALIDATION.md` is a plan only. Nothing has been collected.
- **Stages:** from the device matrix up to longer-term evaluation.
- **Start condition:** invited athletes only after ER-01–07 are answered.
- **Supervision and consent:** a supervising coach or athletic trainer for every athlete, and consent for under-18s.
- **Feedback:** optional questions, with no scores.
- **Stop rules:** any pain or safety concern stops the athlete; a broken app safety rule stops the stage as P0.

Open point: the app has no way yet to share timings off the phone.

## 26. Backend deployment status

| What | Status |
|---|---|
| Content packs | Built inside the backend image from the server's checkout. Last rebuild about 13:27 UTC today; exact commit not verified. |
| Since that rebuild | `content/src/profiles.js` and `sports.js` changed. The server needs `git pull` and `docker compose up -d --build` in `backend/` (owner, on the server; cloud sessions can't reach it). |
| Migrations | None since 12-05. They run when the container starts. |
| Campus pack | Signed (release 1). |
| Tell lexicon | Version 3, the same as the repo. |
| `/health` version label | Stale (`APP_VERSION` isn't updated on redeploy) |
| Rollback | No written procedure. Code-only rollback = check out the old commit and rebuild. A DB restore is not scripted. |

## 27. Content compatibility

Each content type ships to the app with these checks:

| Content | Check | Gap |
|---|---|---|
| Exercise packs | sha256 against the manifest | No schema or minimum-app gate; no bundled fallback pack (R4) |
| Animations | Must match the pose model and joints | No "newer than built-in" rule (R5) |
| Campus pack | Ed25519 signature, schema, release | `minimumAppBuild` is 0; the app's signature path is untested (R6) |
| Tell lexicon | `version` ≥ bundled; only known keys | No app test of the version rule |

## 28. TestFlight status

- Newest upload: **build 273**, code 282b493. VALID, in internal testing.
- Build 274 was cancelled: no macOS runner picked it up.
- No build contains Phase 2.6, the legal pass or Phase 2.7.
- The Watch check-in hand-off (921ed0f) broke the app build twice: first a misplaced `#endif`, then an iOS-only call compiled in the Watch target. Both were fixed (36c6ad7 and the commit after it). Neither failure was a test failure.
- A new build is dispatched only when `check.yml` is green (iPhone build, unit tests and UI tests) on the newest code commit.
  The final report for this phase states whether that happened.

## 29. SDK migration

- Builds use Xcode 26.6 on macos-26.
- Apple's upload warning ITMS-90725: from **April 2027** iOS apps must be built with the iOS 27 SDK (Xcode 27). The runner
  image has no Xcode 27 yet.
- Action before April 2027: move the workflows to a runner image with Xcode 27 and fix any new SDK warnings.

## 30. Prioritized remaining issues (§59)

**P0** (safety rule broken, or wrong data reaching athletes): none known.

**P1**
1. Clinical review ER-01–07 (no professional has looked).
2. The §15 equivalence fixtures (R8).
3. Run the real-device matrix on a build that has 2.6 + 2.7.
4. Measured session timing (R1).
5. Exercise pack schema / minimum-build gate (R4).
6. Redundant optional aerobic work (R2 / ER-38).
7. Redeploy the backend so the pack changes reach users.

**P2**
- Pull drift (R3).
- Animation version rule (R5).
- Campus `minimumAppBuild` and signature test (R6).
- l10n staleness check (R7).
- Xcode 27 before April 2027.
- `/health` version label.
- A written rollback procedure.
- Portal validation view (Part O: not built in 2.7; the portal's scenario lab runs single days, and the suite's results are
  read through the docs above).

## Engine status register (§62)

Meaning of the columns:
- **Software tested**: unit or harness tests.
- **Production path**: tested through the code the app runs, including CI app tests.
- **Sim**: rules reached by the suite.
- **Evidence**: an internal research doc grades it.
- **Professional review** and **real world**: pending everywhere.

| Component | Implemented | Software tested | Production path | Sim coverage | Evidence reviewed (internal) | Professional review | Real world | Limitations |
|---|---|---|---|---|---|---|---|---|
| Pain filter + open pain (`PainFilter`, `TodaysPain`) | yes | yes | yes (app tests) | yes, oracle + equivalence | yes | pending | pending | Profiles hand-authored; joint mapping unreviewed |
| Back after pain (`PainReturn`) | yes | yes | yes | yes | yes | pending | pending | Ramp lengths are a review question |
| Head knock pause | yes | yes | yes | yes | yes | pending | pending | No clearance by the app, by design |
| Illness + return (`IllnessReturn`, `IllnessCheckIn`) | yes (2.7: check-in starts the return) | yes | yes | yes | partial | pending | pending | Return length unreviewed |
| Readiness (`ReadinessRule`) | yes (shared 2.7) | yes | yes | yes (2.7) | yes | pending | pending | Sim has no felt answers |
| Session decision (`SessionPlanner`) | yes | yes | yes | yes | yes | pending | pending | — |
| Session build + fit (`SessionBuilder`) | yes | yes | yes | yes | yes | pending | pending | Minutes are estimates (R1) |
| Deload | yes (2.7 fix) | yes | yes | yes | partial | pending | pending | Fixed 5-week cycle (review) |
| Progression (`ProgressionEngine`) | yes | yes | yes | yes (2.5 kg since 2.7) | yes | pending | pending | Reference weight glue mirrored |
| Week placement (`WeeklyPlan`) | yes | yes | yes | yes | yes | pending | pending | Week rebuild glue mirrored |
| Week development accounting | yes | yes | yes | yes | yes | pending | pending | Internal, never shown |
| Exercise eligibility + room (`ExerciseEligibility`, `TrainingSpace`) | yes (2.7 room) | yes | yes | yes, independent table | yes | pending | pending | Room answered once at setup |
| Speed / power / plyometrics | yes | yes | yes | yes | yes (abstract-level) | pending | pending | Per-session caps unreviewed |
| Conditioning | yes | yes | yes | yes | yes | pending | pending | R2 |
| Gym advisor ("you pick") | yes | yes | yes | partial | yes | pending | pending | — |
| Twin steers (`TwinAgent`) | yes | yes | yes | partial | yes | pending | pending | Only ease, never add |
| Context layer (Tell, Watch check-in) | yes (2.7 Watch) | yes | device matrix not run | partial | n/a | pending | pending | Tell unknown volume (review) |
| Duration model | yes | yes | yes | yes | partial | pending | pending | No measured timing |
