# Exercise intelligence — evidence per rule (Phase 2.4, 2026-12-14)

What each Phase 2.4 engine rule rests on: a study, a consensus, or a heuristic (a sensible engineering choice that no
study tested). Software behaviour (what the engine does, checked by tests and the simulator) is kept apart from athletic
claims (what training does to an athlete). Nothing in the app tells the athlete a rule is "proven".

## Sources checked for this phase

Read on 2026-12-14 from PubMed (abstracts via NCBI E-utilities) and, where open access, the full text on PMC. The AAP
report's full text is paywalled; only its abstract and the AAP's own news item were read.

| # | Source | Type | Population, n | What it found (only what was read) | Limits | Fit for ATHLE (13+) |
|---|---|---|---|---|---|---|
| S1 | Stricker PR, Faigenbaum AD, McCambridge TM; AAP Council on Sports Medicine and Fitness. *Resistance Training for Children and Adolescents.* Pediatrics 2020;145(6):e20201011. DOI 10.1542/peds.2020-1011, PMID 32457216 | Clinical report (narrative consensus, revision of the 2008 statement) | Children and adolescents, athletes and non-athletes; no n | Supports resistance training for youth. The AAP news item: "with proper supervision", "proper technique"; training age (experience and competence), not age alone, describes readiness. No numbers in the abstract. | Narrative, no pooled data; dose, progression and starting-age figures are **not** in what was read | Strength training belongs in a teen athlete's week, **conditional on supervision and technique**. An app can't supervise, so no "safe" claim without that condition. |
| S2 | Lesinski M, Prieske O, Granacher U. *Effects and dose-response relationships of resistance training on physical performance in youth athletes: a systematic review and meta-analysis.* Br J Sports Med 2016;50(13):781-95. DOI 10.1136/bjsports-2015-095497, PMID 26851290 | Systematic review + meta-analysis | Youth athletes 6–18; 43 studies (strength outcome N = 278, vertical jump 702, sprint 527); mostly boys, team sports | Moderate effects on strength and vertical jump (SMDwm 0.8–1.09), small on sprint, agility, sport-specific performance. No significant difference between 1, 2 and 3 sessions/week; one a week may maintain for some weeks. Best single bins for strength: > 23 weeks, 5 sets, 6–8 reps, 80–89 % 1RM, 3–4 min rest. | High risk of bias (4 of 43 studies PEDro ≥ 6); each dose parameter analysed alone (the "best" combination was never tested); I² 41–81 % | Good support that youth athletes gain strength and jump from resistance training, and that low frequencies keep it. The best-bin dose is a long-term ceiling for experienced, supervised lifters, not a default. |
| S3 | Kassiano W, Nunes JP, Costa B, Ribeiro AS, Schoenfeld BJ, Cyrino ES. *Does varying resistance exercises promote superior muscle hypertrophy and strength gains? A systematic review.* J Strength Cond Res 2022;36(6):1753-62. DOI 10.1519/JSC.0000000000004258, PMID 35438660 | Systematic review, no meta-analysis | 8 studies, N = 241, all young (adult) men | Some systematic variation helps regional hypertrophy and dynamic strength; "excessive, random variation may compromise muscular gains"; frequent rotation may hinder adaptations. | Small, men only, adults, no effect sizes in the abstract | Supports stable main lifts with planned variation over rotating everything. Applying it to teens and girls is an extrapolation; the four-week block length is ours. |
| S4 | Dudley C, Johnston R, Jones B, Till K, Westbrook H, Weakley J. *Methods of monitoring internal and external loads and their relationships with physical qualities, injury, or illness in adolescent athletes: a systematic review and best-evidence synthesis.* Sports Med 2023;53(8):1559-93. DOI 10.1007/s40279-023-01844-x, PMID 37071283 | Systematic review, best-evidence synthesis (vote counting) | Athletes 10–19, 59 articles | Moderate evidence: resistance-training volume load goes with strength gains; throw count goes with injury. Other load relationships limited or inconsistent. ACWR: "limited evidence … to guide decisions around injury risk". More training time goes with more injury, likely through exposure. | Vote counting, inconsistent injury definitions, mostly univariate | Supports logging what was **done** (sets × reps × load, session RPE × minutes) as monitoring. Doesn't support any injury-risk number or ACWR (already never shown, rule A28). |

## Rules and their basis

| Rule (where in code) | Behaviour (tested) | Basis | Evidence or heuristic |
|---|---|---|---|
| Loaded lower-body main lifts count as heavy legs for 48 h spacing (`RecentLoad.heavyLower`) | `testLoadedLowerPrimariesCountAsHeavyLegs` | The spacing rule itself (`docs/GYM-ALGORITHM-RESEARCH.md` A-rules). This change only closes a gap: two loaded squat sets counted as "not heavy" before. | **Heuristic** in its threshold (primary role + ≥ 2 loaded sets). Only ever adds rest. |
| A beginner's load never steps up on reps alone; it needs two rated, steady sessions (`ProgressionEngine.next(learning:)`) | `testBeginnerLoadNeverStepsUpOnRepsAlone` | S1: technique and training age before load (qualitative). | **Heuristic** (the two-session rule). S1 gives the direction, no number. |
| Learners get plain base lifts before variants; a stall never swaps a new lifter's anchor (`PrimaryRanking`, `pickAnchor`) | `testBeginnerFoundationGetsPlainBaseLifts`, `testAStallDoesNotSwapANewLiftersAnchor` | S1 (competence first); S3 (stable exercises over random change). | Direction from S1/S3; the ranking order is a **heuristic**. S3 is adult men. |
| Main lifts stay for a four-week block; choices are deterministic (`pickAnchor`, seeded) | `testAnchorsStayAcrossSessionsInABlockAndBuildsAreDeterministic`; simulator: 30 of 30 runs identical with random hash seeds | S3 (planned, not random, variation). | Direction from S3 (adults); **four weeks is a heuristic**. Determinism is software behaviour, no athletic claim. |
| An experienced powerlifter's bench is the competition bench (`PrimaryRanking.competitionLifts`) | `testExperiencedPowerlifterGetsTheCompetitionBench` | Specificity: the lift trained is the lift tested. No source read in this phase. | **Heuristic** (well established in coaching practice, not verified here). |
| The barbell squat and deadlift stay coach-only, also for a powerlifter (`isCoached`) | `testSupervisionStaysAuthoritativeOverTheSportsOwnLifts` | S1: supervision. | Follows S1's condition; the choice of which lifts need a coach is ours. |
| Fast work follows the sport's power type (golf rotational throws, not chest passes) (`PrimaryRanking.powerOrder`) | `testGolfPowerIsRotationalNotAChestPass`, `testPowerIsNamedByType` | Specificity of movement direction. No source read in this phase. | **Heuristic.** |
| Two trunk exercises at most, never more sets than the main lift (except a core focus) (`SessionBuilder.pick/planned`) | `testTrunkNeverFillsASession` | None: a session-design choice so trunk work doesn't fill time. | **Heuristic.** |
| Yesterday's reported practice changes today (`RecentLoad.reportedHardPracticeYesterday`, earlier in 2.4) | tests from step 1 | S4: session RPE × minutes is the most used load measure in adolescents; logging it is supported. | Monitoring is supported; **what the engine does with it is a heuristic**. |
| A declined optional session isn't made up (`OptionalSessions`) | tests from step 2 | None needed: behaviour, no athletic claim. | Software behaviour. |
| In-season and congested weeks keep strength at a low dose (`WeekDevelopment.intent`) | Phase 2.3 tests | S2: one session a week may maintain for several weeks; no significant frequency difference. | Supported in youth athletes, with S2's bias limits. |
| Week accounting counts performed sets, not prescribed (simulator) | simulator output (`performedSets`) | S4: volume load done goes with strength gains. | Monitoring direction supported; the simulator still claims no adaptation. |
| No ACWR, no injury-risk number (A28, unchanged) | — | S4. | Supported. |

## Language corrected in this phase

- `docs/TRAINING-RESEARCH.md`: "resistance training is safe for youth" now carries S1's own condition (proper supervision
  and technique) — an app can't supervise, so the plan keeps the heavy barbell lifts coach-only.
- Nothing here claims an exercise "builds", "prevents" or "is proven" for the athlete; where a rule is ours, it says so.

## Not settled (for the expert review, `docs/ENGINE-AUDIT.md` §13.12)

Whether the heuristics above are right for each athlete is a coaching question, not a research finding: the four-week
anchor block, the two-session beginner rule, the trunk cap, the power-type order, and the questions in §13.12.
