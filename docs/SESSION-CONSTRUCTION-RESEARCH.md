# Session construction — evidence (Phase 2.5, 2026-12-14)

How a single session and the weeks around it are put together: deloads and tapers, rest between sets, warm-up,
exercise order, youth-specific session rules, effort self-report, and session length. Same rules as
`docs/EXERCISE-INTELLIGENCE-RESEARCH.md`: a study, a consensus or a **heuristic** (an engineering choice no study
tested); nothing here lets the app tell an athlete a rule is "proven".

**Status.** Evidence notes for Phase 2.5. What the engine took from them is listed at the end ("What the engine does
with this"); everything else waits for owner and expert review. Nothing here is shown to the athlete as a rule.

## How this was read

- Abstracts from PubMed (NCBI E-utilities, 2026-12-14). Full text only where open on PMC, and marked "full text".
  Paywalled full texts (NSCA 2009, Lloyd 2014) were **not** read here; numbers from Lloyd 2014 come from
  `docs/GYM-ALGORITHM-RESEARCH.md`, which read it.
- Sources already in the repo are **cross-referenced, not repeated**: Bell2023, Rogerson2024, Bell2022,
  Bosquet2007, Bosquet2013, Spiering2021, Lloyd2014, Lloyd2016, Halperin2022, Zourdos2016, Helms2018, Larsen2021,
  Iversen2021, Murlasits2018, Schumann2022, Steib2017, Soligard2008 (`GYM-ALGORITHM-RESEARCH.md`); Simão2012,
  Wilson2012 (`TRAINING-RESEARCH.md`); Eddens2018, Spiering2021 R1 (`STRENGTH-CONDITIONING-RESEARCH.md`);
  Lesinski2016, Stricker2020 (S1–S2 in `EXERCISE-INTELLIGENCE-RESEARCH.md`). Where one was re-opened to answer a
  question it did not answer before, only the new detail is given.
- "Adult extrapolation" marks every finding whose study population had no one under 18.
- Effect sizes are copied from abstracts; none are recomputed.

Legend for "Applicability to ATHLE": **direct** = tested in adolescents/youth athletes and the outcome is one the
engine acts on; **supporting** = adults, but the mechanism is unlikely to reverse in teens; **heuristic** = only a
direction, the number would be ours.

---

## 1. Deloads, reduced volume, maintenance, cessation and tapers

### Question: is a fixed every-4-weeks deload evidence-based? Were adolescents included?

**Short answer: no and no.** No trial compares deload frequencies. The only trial of a deload (Coleman 2024) put a
single one-week break in a 9-week programme and found *worse* strength gains, not better. The expert Delphi
(Bell2023) explicitly agreed that frequency should depend on the athlete's response and other sport training, not
a fixed number of weeks; "every 4–6 weeks" appears only in the paper's background, not as a panel statement. The
survey figure (5.6 ± 2.3 weeks, Rogerson2024) describes what adult competitive lifters *do*. No deload study found
included anyone under 18.

### Sources

**D1. Bell L, Strafford BW, Coleman M, Androulakis Korakakis P, Nolan D (2023).** Integrating deloading into
strength and physique sports training programmes: an international Delphi consensus approach. *Sports Med Open*
9(1):87. doi:10.1186/s40798-023-00633-0, PMID 37730925, PMC10511399. Already cited as Bell2023; **full text
(first ~two-thirds) re-read** for frequency.
- Population: expert strength and physique coaches; 34 → 29 → 21 across three rounds; panel mean age ~33–35.
- New detail (round 3, ≥ 70 % = consensus): "Deloading could be included in each mesocycle" (100 %); frequency
  depends on "the athlete's response to training" (100 %) and on other sport training (100 %); may be pre-planned,
  autoregulated, or both (100 % each); "could occur when athletes feel physically and mentally fatigued regardless
  of training week" (100 %). Volume cut by days, sets, reps or exercises (95–100 %); "Training intensity could
  remain the same during the deload, but the volume may drop" (95.2 %). Rejected: deloads remove power exercises
  (85.7 % disagree). No consensus on a fixed duration, or on whether technical sports need deloads (50/50).
- Adolescents: not mentioned. "Volume and intensity may change depending on experience, age, and level" (100 %)
  is the only age statement.
- Limits: expert opinion; 21 finishers; strength/physique sport only.
- Applicability: **heuristic**. Supports "a lighter week when the athlete's own data says so, or where the calendar
  gives one" (GYM A25) over a fixed calendar count. Gives no number.

**D2. Coleman M, Burke R, Augustin F, Piñero A, Maldonado J, Fisher JP, et al. (2024).** Gaining more from doing
less? The effects of a one-week deload period during supervised resistance training on muscular adaptations.
*PeerJ* 12:e16777. doi:10.7717/peerj.16777, PMID 38274324, PMC10809978. Abstract read.
- Population: 39 resistance-trained young adults (29 men, 10 women); RCT, 9 weeks, high-volume programme; DELOAD
  group stopped resistance training completely for 1 week at the midpoint.
- Findings: no appreciable group difference in lower-body muscle size, local endurance or power; **continuous
  training gained more isometric and dynamic lower-body strength**; continuous group also slightly better on a
  readiness-to-train questionnaire. Upper-body training was unsupervised.
- Limits: "deload" here = full cessation, not reduced volume; one placement only; 9 weeks; adults.
- Adolescents: no. **Adult extrapolation.**
- Applicability: **supporting** (against adding a full week off by default). It does not test a reduced-volume week.

**D3. Rogerson2024** (survey, n = 246 adult competitive lifters: 6.4 ± 1.7 days every 5.6 ± 2.3 weeks) — already
cited in GYM Part 1 rule 13; nothing new. It describes practice, not effect.

**D4. Bickel CS, Cross JM, Bamman MM (2011).** Exercise dosing to retain resistance training adaptations in young
and older adults. *Med Sci Sports Exerc* 43(7):1177–87. doi:10.1249/MSS.0b013e318207c15d, PMID 21131862.
Abstract read.
- Population: 70 untrained adults, young 20–35 y and old 60–75 y. Phase 1: 16 weeks, 3 d/wk. Phase 2: 32 weeks,
  randomised to detraining, 1/3 dose or 1/9 dose.
- Findings: both maintenance doses preserved muscle hypertrophy in the young (not the old); the 1/3 dose even added
  myofibre size in the young. Strength gained in phase 1 "was largely retained throughout detraining with only a
  slight reduction at the final time point". No effect sizes in the abstract.
- Limits: untrained adults; abstract gives no per-dose strength numbers.
- Adolescents: no. **Adult extrapolation.**
- Applicability: **supporting** for low in-season strength doses (with Spiering2021: 1 session/wk, 1 set per
  exercise, load kept — already in STRENGTH-CONDITIONING R1).

**D5. Nunes ACCA, Cattuzzo MT, Faigenbaum AD, Mortatti AL (2021).** Effects of integrative neuromuscular training
and detraining on countermovement jump performance in youth volleyball players. *J Strength Cond Res*
35(8):2242–7. doi:10.1519/JSC.0000000000003092, PMID 31453943. Abstract read.
- Population: 32 novice volleyball players, cluster-randomised; INT 13.1 ± 0.4 y, control 12.8 ± 0.7 y; 12 weeks
  of supervised integrative neuromuscular training, then 8 weeks detraining.
- Findings: CMJ height improved to 12 weeks and the gains were **maintained after 8 weeks of detraining**.
- Limits: small, novices, one outcome; detraining = the programme stopped, volleyball continued.
- Adolescents: **yes** (early adolescence).
- Applicability: **direct but narrow** — jump gains in young novices survived 8 weeks without the extra programme.

**D6. Faigenbaum AD, Farrell AC, Fabiano M, et al. (2013).** Effects of detraining on fitness performance in
7-year-old children. *J Strength Cond Res* 27(2):323–30. doi:10.1519/JSC.0b013e31827e135b, PMID 23222078.
Abstract read.
- Population: 39 children aged 7, cluster-randomised; 8 weeks training in PE (15 min), then 8 weeks detraining.
- Findings: curl-up and single-leg-hop gains kept; long jump and balance regressed. "Detraining in children is
  complex."
- Adolescents: no (children). Shown only because it is the youth detraining evidence found; **not applicable** to
  13+ beyond "different qualities decay at different rates".

**D7. Bosquet2007** (taper meta-analysis, 27 studies, competitive athletes) — already cited (GYM A9). Recap for
this section only: best taper 2 weeks (overall effect 0.59 ± 0.33), volume cut exponentially by 41–60 %
(0.72 ± 0.36), intensity and frequency kept. Abstract gives no ages; populations were endurance-dominated.
**Adult/endurance extrapolation** for team-sport teens.

**D8. Travis SK, Mujika I, Gentles JA, Stone MH, Bazyler CD (2020).** Tapering and peaking maximal strength for
powerlifting performance: a review. *Sports (Basel)* 8(9):125. doi:10.3390/sports8090125, PMID 32917000,
PMC7552788. Abstract read.
- Narrative review. Key statement: evidence for peaking strength/power athletes "is lacking"; practitioners "must
  use trial and error". No pooled numbers.
- Applicability: **heuristic only** — confirms there is no strength-specific taper rule to copy.

**D9. Travis SK, Zwetsloot KA, Mujika I, Stone MH, Bazyler CD (2021).** Skeletal muscle adaptations and performance
outcomes following a step and exponential taper in strength athletes. *Front Physiol* 12:735932.
doi:10.3389/fphys.2021.735932, PMID 34777004, PMC8582352. Abstract read.
- Population: 16 powerlifters, 24.0 ± 4.0 y; 6-week programme; 1-week overreach then 1-week step taper vs 3-week
  exponential taper.
- Findings: 1RM squat, bench, deadlift and total rose over time in both; fibre-level changes favoured the step
  taper; "an exponential taper may favor neuromuscular performance". No between-group performance difference is
  stated in the abstract.
- Adolescents: no. **Adult extrapolation.** Applicability: **heuristic**.

**D10. Travis SK, Pritchard HJ, Mujika I, et al. (2021).** Characterizing the tapering practices of United States
and Canadian raw powerlifters. *J Strength Cond Res* 35(Suppl 2):S26–35. doi:10.1519/JSC.0000000000004177,
PMID 34846328. Abstract read.
- Survey, n = 364 adult powerlifters: step taper over 7–10 days, volume −41–50 %; last heavy (> 85 % 1RM) squat
  and deadlift 7–10 days out; complete cessation 2.8 ± 1.1 days before competition.
- Applicability: practice description, **heuristic**.

**D11. Winwood PW, Keogh JWL, Travis SK, Pritchard HJ (2023).** The tapering practices of competitive
weightlifters. *J Strength Cond Res* 37(4):829–39. doi:10.1519/JSC.0000000000004324, PMID 35976755. Abstract read.
- Survey, n = 146, 29.2 ± 8.7 y: 99 % taper; 8.0 ± 4.4 days; volume −43.1 ± 14.6 %; all training stopped
  1.5 ± 0.6 days out. Practice, not effect. Adults.

**D12. Pritchard HJ, Barnes MJ, Stewart RJC, Keogh JWL, McGuigan MR (2018).** Short-term training cessation as a
method of tapering to improve maximal strength. *J Strength Cond Res* 32(2):458–65.
doi:10.1519/JSC.0000000000001803, PMID 29369954. Abstract read.
- Population: 8 resistance-trained men, 23.8 ± 5.4 y; two 4-week blocks, then 3.5 or 5.5 days off.
- Findings: CMJ height and isometric bench peak force higher after the break than before training (ES 0.30 and
  0.21); no other differences; no difference between 3.5 and 5.5 days reported.
- Limits: n = 8, crossover, small effects. Adults. Applicability: **supporting** (a few easy days before a key
  event does not cost strength).

**D13. Burke BI, Carroll KM, Travis SK, Stone ME, Stone MH (2023).** Two days versus four days of training
cessation following a step-taper in powerlifters. *J Strength Cond Res* 37(12):e625–32.
doi:10.1519/JSC.0000000000004564, PMID 37639652. Abstract read.
- Population: 12 powerlifters, 22.3 ± 2.1 y; 6 weeks, overreach week, 1-week step taper, then 2 or 4 days off.
- Findings: after 2 days, bench (g = 0.10), total (g = 0.11) rose; after 4 days, deadlift rose (g = 0.11) but bench
  fell (g = −0.13). Squat, mood and body composition unchanged. Effects trivial.
- Adults. Applicability: **heuristic** (2–4 days off before an event is neutral to slightly positive in adults).

### Section verdict
- A fixed 4-week deload is **not** evidence-based; neither is any other fixed interval. Current GYM rule 13.3 /
  A25 (calendar-placed easy weeks, data-triggered deloads) is consistent with D1–D3; its numbers remain heuristic.
- Maintenance at a small dose with load kept: **supporting** evidence in young adults (D4, Spiering2021); one
  narrow adolescent study shows jump gains surviving 8 weeks without the programme (D5).
- Tapers: the only meta-analysis (Bosquet2007) is endurance-led; strength-sport data are adult surveys and small
  trials. Nothing tests tapering in adolescent team-sport athletes.

---

## 2. Rest intervals between sets

### Sources

**R1. de Salles BF, Simão R, Miranda F, Novaes JdS, Lemos A, Willardson JM (2009).** Rest interval between sets in
strength training. *Sports Med* 39(9):765–77. doi:10.2165/11315230-000000000-00000, PMID 19691365. Abstract read.
- Narrative review of 35 acute and chronic studies.
- Findings: at 50–90 % 1RM, 3–5 min allowed more repetitions over multiple sets; chronically, 3–5 min produced
  greater absolute strength gains "due to higher intensities and volumes"; power over multiple sets higher with 3
  or 5 min than 1 min; for hypertrophy, 30–60 s suggested (reasoning: acute growth hormone — a mechanism later
  reviews do not support, see R4); endurance evidence "less clear", 20 s–1 min.
- Limits: narrative; the hypertrophy rationale is outdated. Ages not given in abstract (adult literature).
- Applicability: **supporting** for longer rests on heavy/power work. **Adult extrapolation.**

**R2. Grgic J, Schoenfeld BJ, Skrepnik M, Davies TB, Mikulic P (2018).** Effects of rest interval duration in
resistance training on measures of muscular strength: a systematic review. *Sports Med* 48(1):137–51.
doi:10.1007/s40279-017-0788-x, PMID 28933024. Abstract read.
- 23 studies, 491 participants (413 men, 78 women); quality good to moderate.
- Findings: robust strength gains even with < 60 s; **> 2 min seems required to maximise strength in trained
  people; 60–120 s sufficient for untrained people**. No pooled effect sizes (no meta-analysis).
- Adolescents: not stated in abstract. **Adult extrapolation.**
- Applicability: **supporting**. Most ATHLE foundation athletes are "untrained" in this sense.

**R3. Grgic J, Lazinica B, Mikulic P, Krieger JW, Schoenfeld BJ (2017).** The effects of short versus long inter-set
rest intervals in resistance training on measures of muscle hypertrophy: a systematic review. *Eur J Sport Sci*
17(8):983–93. doi:10.1080/17461391.2017.1340524, PMID 28641044. Abstract read.
- 6 studies; short ≤ 60 s vs long > 60 s; ≥ 4 weeks, ≥ 2 d/wk.
- Findings: both can work; trained participants with sensitive measures suggest "a possible advantage" for long.
- Limits: 6 studies. Adults. Applicability: **supporting** (hypertrophy is not ATHLE's main aim).

**R4. Singer A, Wolf M, Generoso L, et al. (2024).** Give it a rest: a systematic review with Bayesian
meta-analysis on the effect of inter-set rest interval duration on muscle hypertrophy. *Front Sports Act Living*
6:1429789. doi:10.3389/fspor.2024.1429789, PMID 39205815, PMC11349676. Abstract read.
- 9 randomised studies, 19 measurements, healthy adults.
- Findings: "a small hypertrophic benefit" for rests > 60 s; **no appreciable difference beyond 90 s**. Controlled
  short-vs-longer SMDs: arm 0.13 (95 % CrI −0.27 to 0.51), thigh 0.17 (−0.13 to 0.43), whole body −0.08
  (−0.45 to 0.29). Training to failure or not did not change this.
- Adults. Applicability: **supporting** (60–90 s+ is enough for accessory/hypertrophy-type work).

**R5. Schoenfeld BJ, Pope ZK, Benik FM, et al. (2016).** Longer interset rest periods enhance muscle strength and
hypertrophy in resistance-trained men. *J Strength Cond Res* 30(7):1805–12. doi:10.1519/JSC.0000000000001272,
PMID 26605807. Abstract read.
- Population: 21 young resistance-trained men; 8 weeks, 3 full-body sessions/wk, 3 × 8–12RM × 7 exercises;
  1 min vs 3 min rest.
- Findings: 1RM squat and bench significantly greater with 3 min; anterior thigh thickness greater; endurance equal.
- Limits: small; trained men only. **Adult extrapolation.** Applicability: **supporting**.

**R6. Faigenbaum AD, Ratamess NA, McFarland J, et al. (2008).** Effect of rest interval length on bench press
performance in boys, teens, and men. *Pediatr Exerc Sci* 20(4):457–69. doi:10.1123/pes.20.4.457, PMID 19168922.
Abstract read.
- Population: boys n = 12 (11.3 ± 0.8 y), **teens n = 13 (13.6 ± 0.6 y)**, men n = 17 (21.4 ± 2.1 y); acute
  crossover, 3 sets of bench press at 10RM with 1, 2 and 3 min rest.
- Findings (total reps over 3 sets, boys / teens / men): 1 min 27.9 / 26.9 / 18.2; 2 min 29.6 / 27.8 / 21.4;
  3 min 30.0 / 28.8 / 23.9. Boys and teens kept performance better than men at every rest length.
- Limits: one exercise, moderate load (10RM), acute only; teens were young (13–14); training status and sex beyond
  "boys/men" not in abstract; no strength-adaptation outcome.
- Adolescents: **yes** (early adolescents).
- Applicability: **direct but narrow** — at moderate loads young teens recover between sets faster than adults, so
  1–2 min does not cost them repetitions the way it does adults. It says nothing about heavy (≥ 85 %) sets, late
  adolescents (16–19), or long-term gains.

**R7. Lesinski2016** (cross-reference, EXERCISE-INTELLIGENCE S2): the youth-athlete meta-analysis's best single
bin for strength included 3–4 min rest — one parameter analysed alone, high risk of bias. Not repeated.

**R8. Naclerio F, Faigenbaum AD, Larumbe-Zabala E, et al. (2014).** Effectiveness of different postactivation
potentiation protocols with and without whole body vibration on jumping performance in college athletes. *J
Strength Cond Res* 28(1):232–9. doi:10.1519/JSC.0b013e318295d7fb, PMID 23591951. Abstract read.
- 15 male college athletes, 20.3 ± 1.3 y; parallel squat at 80 % 1RM, 1 × 3 or 3 × 3, then 1 or 4 min rest.
- Findings: CMJ height improved after **4 min** following the low-volume (1 × 3) protocol, regardless of vibration.
- Applicability: **heuristic** for "fast work after heavy work needs minutes, not seconds". Adults (college).

### Section verdict (rest)
- Heavy multi-joint strength work in trained lifters: **> 2 min** (R2), 3 min > 1 min (R5), 3–5 min in older
  narrative review (R1). Untrained: **60–120 s** suffices (R2).
- Hypertrophy/accessory work: > 60 s small benefit, nothing gained past ~90 s (R4).
- Power/fast sets: longer rests keep power across sets (R1); PAP-style pairing needs ~4 min (R8). No youth data.
- Youth: one acute study (R6) shows 11–14-year-olds recover faster than adults at moderate loads. **No study
  tests long-term rest-interval effects in adolescents.** Applying adult "≥ 2–3 min for heavy sets" to older
  teens is an extrapolation; using shorter rests for young teens on moderate loads has narrow direct support.

---

## 3. Warm-up and preparation

### Sources

**W1. Behm DG, Chaouachi A (2011).** A review of the acute effects of static and dynamic stretching on performance.
*Eur J Appl Physiol* 111(11):2633–51. doi:10.1007/s00421-011-1879-2, PMID 21373870. Abstract read.
- Narrative review.
- Findings: static stretching < 90 s total and below discomfort often shows no impairment; dynamic stretching has
  no effect or improves performance. Recommended sequence: **submaximal aerobic activity → large-amplitude dynamic
  stretching → sport-specific dynamic activities**.
- Limits: narrative; mixed populations. Applicability: **supporting** for the warm-up structure.

**W2. Fradkin AJ, Zazryn TR, Smoliga JM (2010).** Effects of warming-up on physical performance: a systematic
review with meta-analysis. *J Strength Cond Res* 24(1):140–8. doi:10.1519/JSC.0b013e3181c643a0, PMID 19996770.
Abstract read.
- 32 high-quality studies (PEDro 6.5–9). Warm-up improved performance in **79 % of criteria examined**; little
  evidence of harm. Few RCTs. Ages not in abstract.
- Applicability: **supporting** (warm up; it rarely hurts).

**W3. Faigenbaum AD, McFarland JE, Schwerdtman JA, Ratamess NA, Kang J, Hoffman JR (2006).** Dynamic warm-up
protocols, with and without a weighted vest, and fitness performance in high school female athletes. *J Athl
Train* 41(4):357–63. PMID 17273458, PMC1748418. Abstract read.
- Population: **18 high-school female athletes, 15.3 ± 1.2 y**; randomised counterbalanced crossover; 5 min jog then
  static (5 × 2 × 30 s) vs 9 dynamic exercises (± 2 % or 6 % body-mass vest).
- Findings: vertical jump 41.3 cm (dynamic) and 42.1 cm (dynamic + 2 % vest) vs 37.1 cm (static); long jump
  180.5 vs 160.4 cm (2 % vest vs static); no differences in medicine-ball toss or 10-yard sprint.
- Adolescents: **yes**. Applicability: **direct** (dynamic over static before jumping in teen girls).

**W4. Faigenbaum AD, McFarland JE, Kelly NA, Ratamess NA, Kang J, Hoffman JR (2010).** Influence of recovery time
on warm-up effects in male adolescent athletes. *Pediatr Exerc Sci* 22(2):266–77. doi:10.1123/pes.22.2.266,
PMID 20567047. Abstract read.
- Population: **19 male adolescent athletes, 16.5 ± 1.1 y**.
- Findings: vertical jump greater after dynamic than static warm-up at 2, 6, 10, 14 and 18 min; **+2.6–3.9 % vs
  baseline at 2 and 6 min** after dynamic; static **−3.2 to −7.0 %** at 2–18 min. No difference for medicine-ball
  toss.
- Adolescents: **yes**. Applicability: **direct** — do fast/jump work within ~the first quarter hour after a dynamic
  warm-up; static stretching right before jumps cost jump height in this sample.

**W5. Thompsen AG, Kackley T, Palumbo MA, Faigenbaum AD (2007).** Acute effects of different warm-up protocols with
and without a weighted vest on jumping performance in athletic women. *J Strength Cond Res* 21(1):52–6.
PMID 17313270. Abstract read.
- 16 athletic women, 19.7 ± 1.4 y; 10-min warm-ups. VJ 43.6 cm (dynamic) vs 41.7 cm (cycling + static).
- Late-adolescent/young adult. Applicability: **supporting** (same direction as W3–W4).

**W6. Faude O, Rössler R, Petushek EJ, Roth R, Zahner L, Donath L (2017).** Neuromuscular adaptations to multimodal
injury prevention programs in youth sports: a systematic review with meta-analysis of randomized controlled
trials. *Front Physiol* 8:791. doi:10.3389/fphys.2017.00791, PMID 29075200, PMC5643472. Abstract read.
- 14 RCTs, 704 participants, **10–19 y**, organised sport (71 % soccer); 4 weeks–4.5 months, 12–57 sessions.
- Findings (Hedges' g): balance 0.37 (0.17–0.58), leg power 0.22 (0.07–0.38), isokinetic hamstring/quadriceps
  strength and H:Q ratio 0.38 (0.21–0.55), sprint 0.80 (0.50–1.09), sport skills 0.83 (0.34–1.32). Larger in
  high-level, male, older athletes and in studies with more sessions.
- Adolescents: **yes**. Applicability: **direct** — injury-prevention warm-ups (FIFA 11+ type) also improve
  performance; dose (number of sessions) matters. Injury reduction itself: Steib2017 / Soligard2008, already cited.

**W7. Abad CC, Prado ML, Ugrinowitsch C, Tricoli V, Barroso R (2011).** Combination of general and specific
warm-ups improves leg-press one repetition maximum compared with specific warm-up in trained individuals. *J
Strength Cond Res* 25(8):2242–5. doi:10.1519/JSC.0b013e3181e8611b, PMID 21544000. Abstract read.
- 13 trained participants. Specific warm-up = **1 set × 8 at ~50 % est. 1RM + 1 set × 3 at ~70 %** (two sets).
  Adding 20 min cycling at 60 % HRmax → leg-press 1RM **+8.4 %** (p = 0.002).
- Adults. Applicability: **supporting** for "two ramp sets"; the 20-min general part is long for ATHLE sessions.

**W8. Barroso R, Silva-Batista C, Tricoli V, Roschel H, Ugrinowitsch C (2013).** The effects of different
intensities and durations of the general warm-up on leg press 1RM. *J Strength Cond Res* 27(4):1009–13.
doi:10.1519/JSC.0b013e3182606cd9, PMID 22692116. Abstract read.
- 16 strength-trained men; general warm-up after the specific one: 5 or 15 min at 40 % or 70 % VO2max.
- Findings: 15 min at 40 % → 1RM ~3 % higher; 15 min at 70 % → ~4 % lower; 5-min versions = no general warm-up.
- Adults. Applicability: **heuristic** (a long, hard general warm-up can cost max strength).

**W9. Ribeiro AS, Romanzini M, Schoenfeld BJ, Souza MF, Avelar A, Cyrino ES (2014).** Effect of different warm-up
procedures on the performance of resistance training exercises. *Percept Mot Skills* 119(1):133–45.
doi:10.2466/25.29.PMS.119c17z7, PMID 25153744. Abstract read.
- 15 men; 4 sets to failure at 80 % 1RM in bench, squat, curl after control, specific, aerobic or combined warm-up.
- Findings: **no difference** in total reps or fatigue index between any conditions.
- Adults. Applicability: **supporting** that for multi-set work at 80 % to failure, warm-up type changed nothing.

**W10. Ribeiro B, Pereira A, Neves PP, et al. (2020).** The role of specific warm-up during bench press and squat
exercises: a novel approach. *Int J Environ Res Public Health* 17(18):6882. doi:10.3390/ijerph17186882,
PMID 32971729, PMC7558980. Abstract read.
- 40 resistance-trained men, 19–30 y; 3 × 6 at 80 % 1RM after (i) 2 × 6 at 40 % and 80 % of the training load,
  (ii) 1 × 6 at 80 % of the training load, (iii) 1 × 6 at 40 %.
- Findings: squat velocity higher after 6 @ 80 % than 6 @ 40 % (2nd set ES 0.80; 3rd set 0.51); bench best after
  the two-set ramp (time to peak velocity ES 0.69; total work ES 0.54). "Warming-up with few repetitions and low
  loads is not enough."
- Adults (19 included). Applicability: **supporting** — one or two specific sets, the last one near the working
  load, beat one light set.

**W11. McCrary JM, Ackermann BJ, Halaki M (2015).** A systematic review of the effects of upper body warm-up on
performance and injury. *Br J Sports Med* 49(14):935–42. doi:10.1136/bjsports-2014-094228, PMID 25694615.
Abstract read.
- 31 RCTs (21 good quality). Strong evidence: high-load dynamic warm-ups enhance upper-body power and strength;
  short static stretching has no effect on power. **No study measured injury prevention.**
- Applicability: **supporting**.

**W12. Iversen2021** (cross-reference; full text partly read for this question). New detail: recommends restricting
the warm-up to exercise-specific sets when time is short, "especially above 80 % of 1RM"; **gives no number of
warm-up sets**.

### How many preparation sets did studies use?
- Abad 2011 (W7): **2** (8 @ ~50 %, 3 @ ~70 %).
- Ribeiro 2020 (W10): **1 or 2** (2 × 6 at 40 % and 80 % of the working load; 1 × 6 at 80 % best for squat).
- Ribeiro 2014 (W9): one specific condition (detail not in abstract); no effect at 80 % to failure.
- No study found compares 1 vs 2 vs 3+ ramp sets, and none in adolescents. Iversen2021 gives no number. A rule such
  as "two ramp sets before the first heavy lift, one before later lifts of the same pattern" is a **heuristic**.

### Section verdict (warm-up)
- General → dynamic → specific (W1). Dynamic beats static before jumping in 15–16-year-old athletes (W3, W4), and
  the advantage lasts up to ~18 min (W4) — **direct**.
- Multimodal injury-prevention warm-ups improve youth performance (W6, direct) and reduce injury (cross-ref).
- Specific ramp sets: 1–2 sets, last near the working load (W7, W10) — adult data; count is heuristic.
- A long, hard general warm-up can lower max strength (W8, adult).

---

## 4. Exercise order and concurrent sequence

### Sources

**O1. Simão2012** (cross-reference, TRAINING-RESEARCH; abstract re-read). Reaffirmed: total repetitions are greater
for an exercise placed first "regardless of the relative amount of muscle mass"; untrained subjects gained more
strength in the first exercise of a sequence; order by **priority for the goal**, not by muscle size.

**O2. Nunes JP, Grgic J, Cunha PM, Ribeiro AS, Schoenfeld BJ, de Salles BF, Cyrino ES (2021).** What influence
does resistance exercise order have on muscular strength gains and muscle hypertrophy? A systematic review and
meta-analysis. *Eur J Sport Sci* 21(2):149–57. doi:10.1080/17461391.2020.1733672, PMID 32077380. Abstract read.
- 11 good-to-excellent studies; random-effects, Hedges' g.
- Findings: all strength tests pooled — no difference (ES −0.11, p = 0.306). **Multi-joint strength favoured
  multi-joint-first (ES 0.32, p = 0.034); single-joint strength favoured single-joint-first (ES −0.58,
  p = 0.032).** Hypertrophy unaffected (ES 0.03). "Increases in muscular strength are the largest in the exercises
  performed at the beginning of an exercise session."
- Adolescents: not stated (included trials include older adults, e.g. Tomeleri 2020, older women). **Adult
  extrapolation.** Applicability: **supporting** — whatever the session is for goes first.

**O3. Power before fatigue.** No trial was found that compares placing jumps/throws/sprints before vs after
strength work for long-term power gains. Support is indirect: O1/O2 (first exercise gains most), W4 (fast work
soon after a dynamic warm-up), R1 (power across sets drops with short rest), Schumann2022 (explosive strength is
the quality most hurt by fatigue from same-session endurance). Current engine order ("fast work before strength",
`BuildState.fastRank`) is a **well-motivated heuristic**, not a tested rule.

**O4. Concurrent sequence** — Murlasits2018, Eddens2018, Schumann2022, Wilson2012 are already cited (GYM A26,
STRENGTH-CONDITIONING R5). Abstracts re-read; only the numbers this section needs:
- Murlasits2018: strength-first → lower-body 1RM +3.96 kg (95 % CI 0.81–7.10); VO2max unaffected (0.39 ml/kg/min,
  −1.03 to 1.81).
- Eddens2018 (10 studies, healthy adults, ≥ 5 weeks): resistance-first → lower-body dynamic strength +6.91 %
  (1.96–11.87); no effect on hypertrophy, static strength, VO2max, body fat.
- Schumann2022 (43 studies, adults): maximal strength SMD −0.06, hypertrophy −0.01 (no interference); **explosive
  strength −0.28 (−0.48 to −0.08)**, worse when in the same session than when ≥ 3 h apart; running vs cycling,
  frequency, training status and age (< 40 vs > 40) did not moderate.
- Wilson2012 (21 studies, 422 ESs): running (not cycling) alongside strength reduced hypertrophy and strength;
  endurance frequency and duration correlated negatively with strength/power (r −0.26 to −0.75).
- All adults. **Adult extrapolation.** Teen team-sport athletes do their "endurance" in practice, which the engine
  already treats as load.

### Section verdict
Priority work first (supporting); strength before conditioning in one session (supporting, adult); separate them
by ≥ 3 h where explosive gains matter (supporting, adult). Power-first is a heuristic with indirect support.

---

## 5. Youth resistance training session construction

**Y1. Faigenbaum AD, Kraemer WJ, Blimkie CJR, et al. (2009).** Youth resistance training: updated position
statement paper from the National Strength and Conditioning Association. *J Strength Cond Res* 23(5 Suppl):S60–79.
doi:10.1519/JSC.0b013e31819df407, PMID 19620931. **Abstract/intro only** (full text paywalled; returned 402).
- What was read: resistance training "can offer unique benefits for children and adolescents when appropriately
  prescribed and supervised"; the paper covers risks, benefits, "types and amount of resistance training", and
  program design. **None of its sets/reps/rest/frequency numbers were read here; none are cited.**
- Applicability: **consensus** for "prescribed and supervised", same condition as Stricker2020 (S1).

**Y2. Lloyd2014** (cross-reference; GYM read the full text): competent technique → 2–4 sets × 6–12 reps at
≤ 80 % 1RM; experienced adolescents may go heavier "on the proviso that technical competency remains"; warns
against insufficient recovery. BJSM full text returned 403 here; not re-read.

**Y3. Faigenbaum AD, Lloyd RS, MacDonald J, Myer GD (2016).** Citius, Altius, Fortius: beneficial effects of
resistance training for young athletes: narrative review. *Br J Sports Med* 50(1):3–7.
doi:10.1136/bjsports-2015-094621, PMID 26089321. Abstract read.
- Narrative review. Calls for "qualified instruction; targeted movement practice; and strength and conditioning
  activities that are developmentally appropriate, progressive and technique driven", integrated with motor-skill
  development; notes early specialisation as a reason to build general fitness.
- Applicability: **consensus/heuristic** — supports technique-led progression and general athletic work beside the
  sport; gives no numbers.

**Y4. Lesinski2016** (cross-reference): no significant difference between 1, 2 and 3 sessions/wk in youth athletes;
one session may maintain for some weeks. **Y5. Stricker2020** (cross-reference): supervision and technique;
training age over chronological age.

**Y6. Minimal effective dose for youth.** No verified youth study gave a minimal per-session dose. What exists: Y4
(frequency), D5 (gains held 8 weeks without the programme in 13-year-olds), W6 (more sessions → larger
neuromuscular effects). Adult maintenance doses (D4, Spiering2021) are **adult extrapolation**.

**Supervision.** Every youth source read (Y1, Y3, Stricker2020, Lloyd2014) makes benefit conditional on qualified
supervision and instruction. None tests app-delivered, unsupervised training. Supervision ratios were not read
(paywalled full texts). This keeps the existing rule: an app does not claim safety, heavy barbell lifts stay
coach-only.

---

## 6. Autoregulation and RIR self-report accuracy

**A1. Helms ER, Cronin J, Storey A, Zourdos MC (2016).** Application of the repetitions in reserve-based rating of
perceived exertion scale for resistance training. *Strength Cond J* 38(4):42–9. doi:10.1519/SSC.0000000000000218,
PMID 27531969, PMC4961270. Abstract read.
- Practitioner article (no data): RIR-based RPE "may be a more precise tool", adjusts loads "automatically to match
  athlete capabilities on a set-to-set basis", may be more accurate "at near-limit loads".
- Applicability: **heuristic** (how-to; no trial).

**A2. Zourdos2016** (cross-reference, GYM rule 12). Re-read detail: 29 adults (24.0 ± 3.4 y), experienced
(training age 5.2 ± 3.5 y) vs novice (0.4 ± 0.6 y) squatters; RPE vs velocity r = −0.88 (experienced),
r = −0.77 (novice). Adults.

**A3. Halperin2022** (cross-reference; abstract re-read for numbers). 12 studies, 414 participants: people
**underpredicted reps to failure by 0.95 reps (95 % CI 0.17–1.73), I² = 97.9 %**; more accurate closer to failure,
with ≤ 12-rep sets (β 0.06 vs 0.47 for > 12 reps) and in later sets (β −0.07); **training status did not affect
accuracy**; between-person SD 1.45 reps. Adults (abstract gives no ages under 18).

**A4. Emanuel A, Har-Nir I, Obolski U, Halperin I (2022).** Seeing effort: assessing coaches' prediction of the
number of repetitions in reserve before task-failure. *Sports Med Open* 8(1):132. doi:10.1186/s40798-022-00526-8,
PMID 36273064, PMC9588140. Abstract read.
- 259 certified coaches watched videos of 8 trainees to failure (squat, curl at 70/80 % 1RM; mean 13.9 reps).
- Absolute errors **4.8, 2.0 and 1.2 reps** at 33 %, 66 % and 90 % of the set; worse for curls; better with
  heavier loads and in the second set; coaching experience barely mattered.
- Applicability: **supporting** — even coaches are ~1–2 reps off until late in the set; an app reading the
  athlete's own RIR should expect similar error.

**A5. Robertson RJ, Goss FL, Andreacci JL, et al. (2005).** Validation of the Children's OMNI-Resistance Exercise
Scale of perceived exertion. *Med Sci Sports Exerc* 37(5):819–26. doi:10.1249/01.mss.0000162619.33236.f1,
PMID 15870636. Abstract read.
- 50 children/young adolescents **10–14 y** (25 F, 25 M); biceps curl and knee extension at 50 % 1RM, 6/10/14 reps.
- RPE vs total weight lifted r = 0.72–0.88; no sex difference.
- Adolescents: **yes (young)**. Applicability: **direct for a 0–10 effort scale after a set**; it does not validate
  RIR prediction.

**A6. Petro JL, Ferrari G, Cardozo LA, et al. (2025).** Validity of rating of perceived exertion scales in relation
to movement velocity and exercise intensity during resistance-exercise: a systematic review. *Sports Health*
17(3):621–8. doi:10.1177/19417381241260412, PMID 38910451, PMC11569527. Abstract read.
- 18 studies, participants **15–31 y**, trained and untrained; OMNI-RES and RIR show "moderate positive
  correlations" with velocity and %1RM; recommends familiarisation.
- Adolescents: lower bound 15 y; the abstract does not say how many were under 18. Applicability: **supporting**.

**A7. Steele J, Malleron T, Har-Nir I, et al. (2022).** Are trainees lifting heavy enough? Self-selected loads in
resistance exercise: a scoping review and exploratory meta-analysis. *Sports Med* 52(12):2909–23.
doi:10.1007/s40279-022-01717-9, PMID 35790622. Abstract read.
- 18 studies, 368 participants: self-selected loads averaged **53 % 1RM (95 % CrI 49–58 %)**; little moderation by
  experience, age or sex; vague instructions in most studies.
- Applicability: **supporting** — left alone, people pick light loads; prescriptions with a target effort matter.

### Section verdict
RIR self-report is usable but imprecise (≈ 1 rep under, huge heterogeneity), better near failure, with lower-rep
sets and later sets. **No study of RIR prediction accuracy in adolescents was found**; youth evidence covers a 0–10
RPE scale in 10–14-year-olds (A5). Using RIR with teens is an adult extrapolation; a simple 3-word scale for
foundation athletes (GYM rule 12) remains a heuristic.

---

## 7. Session duration and time-efficient structures

**T1. Iversen2021** (cross-reference; full text partly read). New details for this question: traditional programmes
"often exceed an hour"; supersets, drop sets and rest-pause "roughly halves training time" while keeping volume,
"probably better at inducing hypertrophy than muscular strength"; minimum 4 weekly sets per muscle group; rest
1–2 min untrained, ≥ 2 min trained, longer for heavy multi-joint lifts. It also summarises an 8-week paired-set
trial by Robbins et al. (bench 1RM +2.4 % vs +2.3 %) — **seen only through Iversen; the trial itself was not
opened**, so it is not cited as a primary source.

**T2. Robbins DW, Young WB, Behm DG (2010).** The effect of an upper-body agonist-antagonist resistance training
protocol on volume load and efficiency. *J Strength Cond Res* 24(10):2632–40. doi:10.1519/JSC.0b013e3181e3826e,
PMID 20847705. Abstract read.
- 16 trained men; 4RM bench pull + bench press, 3 sets each in ~10 min: traditional (2 min between sets) vs paired
  (alternating, ~4 min between same-exercise sets).
- Findings: paired sets kept **more volume load per set and per session** and were more efficient (VL/time). Even
  2 min (traditional) or 4 min (paired) did not fully maintain VL at 4RM.
- Adults. Applicability: **supporting** for push/pull pairing in a short gym session.

**T3. Weakley JJS, Till K, Read DB, et al. (2017).** The effects of traditional, superset, and tri-set resistance
training structures on perceived intensity and physiological responses. *Eur J Appl Physiol* 117(9):1877–89.
doi:10.1007/s00421-017-3680-3, PMID 28698987, PMC5556132. **Full text read** for participants and durations.
- Population: 14 male **university rugby union players, 20.8 ± 1.2 y**, training age 4.1 ± 1.2 y; crossover; six
  exercises × 3 × 10 at 65 % 3RM, 2 min rest between sets/groupings.
- Durations: **traditional 42.3 ± 1.3 min, superset 24.0 ± 1.2 min, tri-set 17.7 ± 1.6 min**; efficiency 275 vs
  483 vs 657 kg/min.
- Costs: higher lactate with supersets/tri-sets; CK raised at 24 h; **CMJ back to baseline at 24 h after
  traditional but still possibly-to-likely reduced after superset and tri-set** (magnitude-based inference).
- Adults (athletes). Applicability: **supporting** — supersets cut time ~40–60 % but leave more next-day fatigue;
  relevant before a practice or game day.

**T4. Weakley JJS, Till K, Read DB, et al. (2020).** The effects of superset configuration on kinetic, kinematic,
and perceived exertion in the barbell bench press. *J Strength Cond Res* 34(1):65–72.
doi:10.1519/JSC.0000000000002179, PMID 28796130. Abstract read.
- 10 participants (details not in abstract); agonist–antagonist vs alternate peripheral vs similar-biomechanics
  supersets.
- Findings: agonist–antagonist pairing had the lowest RPE rise and smallest loss of bench velocity/power; same-
  pattern pairing the largest losses. Magnitude-based inference.
- Applicability: **supporting** — if pairing, pair opposing patterns (push/pull), never two of the same pattern.

**Real-world session timing.** No study was found that measures how long real athletes' (or teens') gym sessions
actually take against the plan. Duration numbers above are protocol times. ATHLE's 30/60/90-min tiers remain a
**heuristic** checked by the simulator, not by evidence.

---

## Summary table — what each finding supports

| Topic | Finding | Population | Grade for ATHLE |
|---|---|---|---|
| Deload frequency | No trial; Delphi: response- and sport-dependent, no fixed interval | Adult coaches | Consensus, no number |
| Deload as full week off | Strength gains smaller than continuous (D2) | Trained adults | Supporting (against default week off) |
| Maintenance | ⅓–1/9 dose kept size in young adults 32 wk (D4) | Untrained adults | Supporting |
| Youth detraining | Jump gains held 8 wk in 13-y novices (D5) | Youth | Direct, narrow |
| Taper | 2 wk, volume −41–60 %, intensity kept (Bosquet2007) | Endurance athletes | Supporting (cross-ref) |
| Rest, strength | > 2 min trained; 60–120 s untrained (R2); 3 > 1 min (R5) | Adults | Supporting |
| Rest, hypertrophy | > 60 s small gain, none past 90 s (R4) | Adults | Supporting |
| Rest, youth | Teens 13–14 lose fewer reps than men at 1–3 min (R6) | Early adolescents | Direct, acute, narrow |
| Warm-up type | Dynamic > static before jumps; effect ≤ 18 min (W3, W4) | Teens 15–16 | Direct |
| Injury-prevention warm-up | Sprint g 0.80, balance 0.37, power 0.22 (W6) | 10–19 y | Direct |
| Ramp sets | 1–2 specific sets, last near working load (W7, W10) | Adults | Supporting; count heuristic |
| Order | First exercise gains most strength (O2: MJ ES 0.32, SJ −0.58) | Adults | Supporting |
| Power first | No direct trial | — | Heuristic |
| Strength before endurance | +3.96 kg / +6.91 % lower-body strength (O4) | Adults | Supporting |
| RIR accuracy | −0.95 reps, I² 97.9 % (A3); coaches 1.2–4.8 reps off (A4) | Adults | Supporting |
| Youth RPE | Children's OMNI-RES r 0.72–0.88 (A5) | 10–14 y | Direct (RPE, not RIR) |
| Supersets | 42 → 24 min, more next-day CMJ fatigue (T3) | Rugby players ~21 y | Supporting |

---

## Not verified — not used

- **Pritchard H et al. (2015), "Effects and mechanisms of tapering in maximizing muscular strength"** (Strength Cond
  J): not found in the PubMed searches run; not opened; not cited.
- **Robbins et al. 8-week paired-set training study**: only seen as described in Iversen2021; not opened.
- **Prestes (rest-pause), Ozaki (drop sets), Marshall (rest-pause) timing figures**: only via Iversen2021; not opened.
- **NSCA 2009 (Y1) and Lloyd 2014 full-text numbers** (sets, reps, rest, supervision ratio): paywalled here (HTTP
  402/403). Lloyd2014 numbers used only as already cited in GYM-ALGORITHM-RESEARCH.
- **An adolescent RIR-accuracy study**: searched ("repetitions in reserve" × adolescent/youth × accuracy); none found.
- **A long-term rest-interval trial in adolescents**: searched; none found beyond the acute R6.
- **A trial comparing numbers of warm-up ramp sets**: none found.
- **A trial placing power work before vs after strength (chronic)**: none found.
- **Steib2017, Soligard2008, FIFA 11+**: not re-opened in this pass; cross-referenced only.
- **"Bickel 2011" detraining**: the paper is about maintenance dosing (D4); there is no separate "detraining" paper
  by these authors in 2011 that was found.
- **Coleman 2024 survey / Bell2022 interviews**: not re-opened (Bell2022 already cited in GYM A25).

---

## What the evidence does not settle (for a qualified youth S&C professional)

1. **Deload rhythm for teen team-sport athletes.** No study tests any interval in adolescents. Is a calendar-placed
   easy week (exams, tournaments, holidays — GYM A25) enough, or do development-stage teens need data-triggered
   deloads too? What should trigger one (stalls, readiness, sleep)?
2. **What a deload is for teens.** Coleman 2024 suggests a full week off can cost strength in adults; the Delphi
   prefers cutting volume and keeping intensity. Which is right for a 15-year-old in season?
3. **Taper before a key event.** Bosquet's 2-week, −41–60 % volume taper is endurance-based. For a teen with a
   tournament, how many days and how much reduction in gym work? Should the last heavy session be ~7–10 days out
   as adult powerlifters do?
4. **Rest periods by age and maturity.** R6 suggests young teens recover faster at moderate loads. Should
   foundation athletes (13–15) rest 1–2 min on main lifts while 16+ performance athletes rest 2–3+ min? What about
   girls (R6 tested boys and men only)?
5. **Rest after fast work.** How long between sets of jumps, throws and sprints for teens, and should the clock
   default differ from strength sets?
6. **Number of ramp sets.** Studies used 1–2 specific sets. Is "2 ramp sets before the first main lift, 1 before
   later main lifts, none for accessories" sensible for teens, and should foundation athletes (light loads) skip
   them?
7. **General warm-up length.** W8 shows a long, hard general warm-up can lower max strength. Is a 5–8-min dynamic
   warm-up enough before a 30-min session? Should an injury-prevention warm-up (11+ type) replace it on gym days?
8. **Power placement.** Is "fast work first" right for every athlete, or should some sessions (e.g. after practice)
   skip fast work altogether?
9. **Supersets for teens.** T3 shows more next-day fatigue. Are push/pull pairs acceptable the day before practice
   or a game, and are they suitable for beginners still learning technique?
10. **Effort self-report.** Can 13–15-year-olds give a usable RIR, or should they use a 0–10 RPE / 3-word scale
    until a training age threshold? What error should the engine tolerate before changing load (adults are
    ~1 rep off, I² 97.9 %)?
11. **Supervision.** Every youth statement conditions benefit on qualified supervision. Which exercises and loads
    are acceptable for an athlete training alone with an app, and which must stay coach-only?
12. **Minimal in-season dose for teens.** Adult data say 1 session/wk, 1 set, load kept; youth data say frequency
    1–3/wk made no significant difference. Is one short session a week enough for a 14-year-old in season?

---

## What the engine does with this (Phase 2.5)

- **Deload (§1).** The five-week rhythm stays a **heuristic** (no trial supports a fixed interval; the Delphi
  consensus prefers cutting volume and keeping intensity over a week off). What changed is that it is applied
  once: one set fewer on the work, 40 % fewer jumps, about 10 % less weight, the session not refilled with extra
  exercises; warm-up, mobility and cool-down whole. Not stacked on a taper, a lighter day or a return after pain or
  illness, which keep their own reduction. Progression never reads the lighter week as the athlete's level.
- **Rest (§2), warm-up (§3), order (§4), effort (§6), length (§7)** feed the duration model and the session
  construction steps of Phase 2.5; each rule there names the finding it rests on or says it is a heuristic.

