# Speed, power and athletic movement — evidence review (phase 2.6, 2026-12-14)

Scope: the engine's "fast work" for athletes 13 and up — acceleration, max velocity, vertical / horizontal / lateral
jumps, rotational and upper-body throws, reactive hops, deceleration and landing, change of direction, repeated effort.
This review checks what the research really says about each, and what it does not say. Section 7 maps it to what the engine
does after phase 2.6 — every rule there is labelled direct, indirect or heuristic.

Companion docs (not repeated here): `docs/TRAINING-RESEARCH.md` §3 (jumps, sprints, order),
`docs/GYM-ALGORITHM-RESEARCH.md` Part 2 rules A1, A10–A17 (maturation, plyometric dose, strength + plyo, weightlifting,
contrast pairs, sprint exposure, sleds), `docs/SESSION-CONSTRUCTION-RESEARCH.md` §2 rest, §4 order, §5 youth construction,
`docs/EXERCISE-INTELLIGENCE-RESEARCH.md` S1–S2 (AAP 2020, Lesinski 2016). Sources those docs already verified are marked
**(already in repo)**; they are re-read here only where this topic needs a detail they did not quote.

---

## 1. How to read this

**How sources were read.** Every source below was matched to its PubMed / Europe PMC record (PMID and DOI given) and its
abstract was read on 2026-12-14 through the Europe PMC REST API. **No full text was read for any source** — publisher
pages for the NSCA and AAP statements returned HTTP 403. So every card is "abstract only" unless it says otherwise, and
numbers come from abstracts only. Where an abstract was cut off by the database, the card says so. Two sources were only
confirmed to exist (Crossref metadata, no abstract): they are listed but not used for any claim.

**Evidence levels used in the cards and syntheses.**

- **Direct** — youth (13–18) athletes, the outcome the engine cares about, from a controlled trial or a meta-analysis of them.
- **Indirect** — right outcome but a different population (adults, children under 12, non-athletes, elite seniors), or
  right population but an outcome one step away (a lab measure, a correlation, a match description).
- **Heuristic** — coaching practice, authors' recommendations, consensus wording, or an engineering choice inside the
  evidence. Useful for the code, but not a research finding.

**Effect sizes.** "ES", "SMD" and "g" are standardised mean differences; ~0.2 small, ~0.5 moderate, ~0.8+ large (the
conventional reading — individual reviews use slightly different cut-offs). For sprint and change-of-direction *times*, a
negative ES means faster. A "95 % CI" crossing zero means the effect could be nil.

**Two warnings that run through everything.**

1. Most youth trials are small (10–20 per group), short (4–16 weeks), mostly boys in soccer, and compare a training
   group with a control that does *less*, not with a different good programme. "It works vs. doing nothing extra" is
   the usual finding; "this dose beats that dose" rarely is.
2. Meta-analysis moderator results ("≥ 10 weeks worked better", "≤ 2 sessions/week worked better") compare *different
   studies*, not the same athletes on two doses. They are hypotheses, not prescriptions.

---

## 2. Source cards

Card fields: citation · design · n / ages / sex · duration · findings (with effect sizes / CI where the abstract gives
them) · certainty as reported · limitations · applicability to ATHLE · supports directly / indirectly · heuristic ·
needs professional review.

### Required sources (R1–R7)

#### R1 — Ramirez-Campillo et al. 2023 (already in repo)
Ramirez-Campillo R, Sortwell A, Moran J, Afonso J, Clemente FM, Lloyd RS, Oliver JL, Pedley J, Granacher U.
*Plyometric-jump training effects on physical fitness and sport-specific performance according to maturity: a
systematic review with meta-analysis.* Sports Med Open 2023;9:23. doi:10.1186/s40798-023-00568-6. PMID 37036542.
Abstract only.
- **Design:** systematic review + random-effects meta-analysis; PEDro for quality, GRADE for certainty. Studies needed a
  control group and ≥ 2 maturity groups given the same programme.
- **n / ages / sex:** 11 studies, n = 744, healthy under-18s; 7 studies male, 4 female. Maturity by age at peak height
  velocity (PHV; −2.3 to +2.5 years) in 7 studies, Tanner stage in 4.
- **Duration:** programmes 4–36 weeks, 1–3 sessions/week.
- **Findings:** vs controls, pre-PHV and post-PHV youth both improved most outcomes (sport-specific performance, maximal
  dynamic strength, linear sprint, horizontal jump, reactive strength index) by small-to-moderate amounts (ES 0.35–0.80,
  all p < 0.05). Pre- vs post-PHV: similar for most outcomes; change of direction favoured pre-PHV. Similar benefit in
  males and females. "Minimal exercise dosage" reported: 4 weeks (8 sessions) and 92 weekly jumps.
- **Certainty:** low study heterogeneity, but **low to very low certainty (GRADE) for all outcomes**. 3 studies PEDro 6
  ("high"), 8 PEDro 5.
- **Limitations:** small samples; pooled maturity categories (authors say this "precludes more robust recommendations");
  the 92 jumps/week is a lower bound seen in effective studies, not a tested optimum or a target.
- **Applicability:** good — healthy under-18s, includes girls. ATHLE's 13+ users are mostly mid- to post-PHV; the result
  that both groups respond means jump training need not wait for any maturity stage.
- **Supports directly:** jump training belongs in youth programmes at 1–3 sessions/week; benefits extend to sprint and
  strength, not only jumps; same approach for boys and girls.
- **Supports indirectly:** low weekly jump volumes can already work (relevant for athletes who also jump in practice).
- **Heuristic:** any specific weekly or per-session contact number the app picks.
- **Needs professional review:** whether the pre-PHV COD advantage matters for a 13-year-old early in puberty; how to
  read maturity without measurement.

#### R2 — Moran et al. 2017, Int J Sports Med
Moran J, Sandercock G, Rumpf MC, Parry DA. *Variation in responses to sprint training in male youth athletes: a
meta-analysis.* Int J Sports Med 2017;38:1–11. doi:10.1055/s-0042-111439. PMID 27793062. Abstract only.
(Note: this is **not** the same paper as "Moran2017" in GYM-ALGORITHM-RESEARCH A1 — that one is Moran et al., J Sports Sci
2017, about *resistance* training; card M2 below.)
- **Design:** meta-analysis of sprint-training interventions.
- **n / ages / sex:** healthy male athletes in organised sport, group mean age 10–18 years. The number of studies and
  participants is not stated in the abstract.
- **Duration:** interventions 4–16 weeks.
- **Findings:** sprint training was moderately effective overall (ES 1.01, 95 % CI 0.43–1.59). By maturity: POST-PHV
  ES 1.39 (0.32–2.46), MID-PHV 1.15 (0.40–1.90), PRE-PHV −0.18 (−1.35–0.99) — the pre-PHV estimate is imprecise and
  includes zero. Authors' recommendation: twice-weekly sessions of up to 16 sprints of ~20 m, work-to-rest 1:25 or
  > 90 s.
- **Certainty:** not graded in the abstract. Wide CIs.
- **Limitations:** boys only; very wide intervals; the dosing sentence is the authors' synthesis from included studies,
  not a dose comparison. A later trial by the same group (M3) found the *opposite* maturity pattern.
- **Applicability:** good for 13–18 boys; extrapolated for girls.
- **Supports directly:** sprint training improves straight-line speed in male youth athletes, particularly mid/post-PHV.
- **Supports indirectly:** short sprints (~20 m) with long rest (> 90 s) as a reasonable default. ATHLE's current
  acceleration rule (≤ 20 m, 2 min rest) sits inside this.
- **Heuristic:** "up to 16 sprints, twice a week" as a ceiling.
- **Needs professional review:** maturity-based sprint prescription (R2 and M3 disagree).

#### R3 — Luo et al. 2025 (PubMed 40469857)
Luo H, Zhu X, Nasharuddin NA, Kamalden TFT, Xiang C. *Effects of strength and plyometric training on vertical jump,
linear sprint, and change-of-direction speed in female adolescent team sport athletes: a systematic review and
meta-analysis.* J Sports Sci Med 2025;24:406–452. doi:10.52082/jssm.2025.406. PMID 40469857. Abstract only.
- **Design:** systematic review + random-effects meta-analysis of RCTs only; Cochrane RoB-2; GRADE.
- **n / ages / sex:** 26 RCTs, 705 female adolescent team-sport athletes, 10–19 years.
- **Duration:** interventions ≥ 4 weeks (range not stated in abstract).
- **Findings:** strength training (ST) and plyometric training (PT) both improved vertical jump (ST ES 0.74, PT 0.87),
  linear sprint (ST −1.26, PT −1.23) and change-of-direction speed (ST −1.16, PT −1.20). Subgroups: for ST, ≥ 10 weeks,
  ≤ 2 sessions/week or ≤ 20 sessions looked more effective; older/taller/heavier athletes (> 15 y for sprint) and
  handball players responded more. For PT, > 9 weeks, > 14 sessions (VJ) or ≥ 18 sessions (COD) looked more effective.
- **Certainty:** overall risk of bias moderate; **certainty moderate to high (GRADE)** — the strongest certainty rating
  of any youth source in this review.
- **Limitations:** moderator analyses are between-study comparisons; "fewer sessions worked better" for ST is
  counter-intuitive and likely confounded (study length, population). The "more mature athletes adapt better" line in
  the conclusion is the authors' explanation (muscle mass, hormones), not something measured. CIs not in the abstract.
- **Applicability:** high — exactly ATHLE's female team-sport population.
- **Supports directly:** girls in team sports gain jump, sprint and COD from either strength or plyometric training;
  neither has to replace the other.
- **Supports indirectly:** programmes need weeks (≈ 9–10+) to show their best effect → consistency over novelty.
- **Heuristic:** reading the moderator cut-offs as dose rules.
- **Needs professional review:** whether ≤ 2 ST sessions/week is a real ceiling for girls or a study artefact.

#### R4 — Zhang et al. 2026 (PubMed 41647156)
Zhang F, Liu Y, Liu J, Yeremenko O, Shi L. *The effects of plyometric training on physical fitness in adolescent team
sports: a systematic review and meta-analysis.* Front Physiol 2026;17:1760239. doi:10.3389/fphys.2026.1760239.
PMID 41647156. PROSPERO CRD420251034889. Abstract only.
- **Design:** systematic review + meta-analysis; Cochrane RoB-2.
- **n / ages / sex:** 31 studies, 1,033 adolescent team-sport athletes (906 male, 127 female).
- **Duration:** not stated in abstract; ≥ 8 to < 10 weeks highlighted.
- **Findings:** plyometric training improved CMJ (ES 0.89), CMJ with arms (1.00), squat jump (0.48), standing long jump
  (1.10), sprint ≤ 10 m (−0.59), 20 m (−0.42), 30 m (−0.97) and change of direction (−0.73). Athletes 16–18.99 y may gain
  more; 8–10-week programmes gave more consistent gains. **"Increasing the total number of jumps was not consistently
  associated with greater training effects."**
- **Certainty:** not stated in the abstract (no GRADE reported there).
- **Limitations:** 88 % male; CIs not in abstract; moderator findings between-study.
- **Applicability:** high for male adolescent team-sport athletes; thin for girls (use R3).
- **Supports directly:** plyometrics transfer to short sprints and COD, not only jumps.
- **Supports indirectly:** more jumps ≠ more benefit → no reason to chase a high contact count; low caps are not a
  performance cost.
- **Heuristic:** any specific contact number.
- **Needs professional review:** —

#### R5 — Lloyd et al. 2016, NSCA LTAD position statement (already in repo)
Lloyd RS, Cronin JB, Faigenbaum AD, Haff GG, Howard R, Kraemer WJ, Micheli LJ, Myer GD, Oliver JL. *National Strength
and Conditioning Association position statement on long-term athletic development.* J Strength Cond Res
2016;30(6):1491–1509. doi:10.1519/JSC.0000000000001387. PMID 26933920. **Abstract only, and the Europe PMC abstract is
truncated** before the end; the "10 pillars" themselves were **not** read (full text 403).
- **Design:** position statement (narrative synthesis by an author team, ratified by the NSCA board). No pooled data.
- **n / ages / sex:** not applicable; all youth.
- **Findings (abstract):** all youth should be treated as "athletes" and helped to develop athleticism in an
  individualised, holistic, child-centred way; programmes should develop physical fitness, prevent injury and build
  lasting activity habits; young athletes with high competition volume and no preparatory conditioning are at risk of
  overuse injury; youth are often ill-prepared for the demands of sport. 10 pillars are presented (not read here).
- **Certainty:** expert consensus.
- **Limitations:** consensus, not trial evidence; the specific pillars must not be quoted from this draft.
- **Applicability:** high as a framing; it addresses ATHLE's exact users.
- **Supports directly:** nothing quantitative.
- **Supports indirectly:** preparatory conditioning alongside sport; individualisation.
- **Heuristic:** stage-based emphasis (movement competence → strength → power).
- **Needs professional review:** the 10 pillars should be read in full by a qualified reviewer and mapped to rules.

#### R6 — Stricker, Faigenbaum, McCambridge 2020, AAP clinical report (already in repo as S1)
Stricker PR, Faigenbaum AD, McCambridge TM; AAP Council on Sports Medicine and Fitness. *Resistance training for children
and adolescents.* Pediatrics 2020;145(6):e20201011. doi:10.1542/peds.2020-1011. PMID 32457216. Abstract only (full text
403).
- **Design:** clinical report; revision of the 2008 AAP policy statement; narrative review.
- **Findings (abstract):** resistance training is increasingly part of sport training, PE and after-school fitness;
  secular declines in youth muscular fitness mean both athletes and non-athletes need it; the report reviews benefits
  and risks. The supervision and technique conditions quoted in EXERCISE-INTELLIGENCE S1 come from the AAP news item,
  not this abstract.
- **Certainty:** consensus.
- **Limitations:** no numbers in the abstract; dose, progression, plyometric or sprint guidance not read.
- **Applicability:** high (US paediatric authority, ages match).
- **Supports directly:** resistance training is appropriate for adolescents.
- **Supports indirectly:** muscular fitness is a general youth need, not only for elite athletes.
- **Needs professional review:** the full text's supervision wording and anything it says about plyometrics.

#### R7 — Lesinski, Prieske, Granacher 2016 (already in repo as S2)
Lesinski M, Prieske O, Granacher U. *Effects and dose-response relationships of resistance training on physical
performance in youth athletes: a systematic review and meta-analysis.* Br J Sports Med 2016;50:781–795.
doi:10.1136/bjsports-2015-095497. PMID 26851290. Abstract only.
- **Design:** systematic review + random-effects meta-analysis; only studies with an *active* control group.
- **n / ages / sex:** 43 studies, youth athletes 6–18 y (EXERCISE-INTELLIGENCE S2 gives outcome Ns: strength 278, VJ
  702, sprint 527; mostly boys, team sports).
- **Findings:** moderate effects on strength and vertical jump (SMDwm 0.8–1.09); **small effects on linear sprint,
  agility and sport-specific performance (SMDwm 0.58–0.75)**. Effects moderated by sex and RT type. Independently
  computed best bins for *strength*: > 23 weeks, 5 sets, 6–8 reps, 80–89 % 1RM, 3–4 min rest (SMDwm 2.09–3.40).
- **Certainty / limitations:** see S2 — high risk of bias, each parameter analysed alone, I² 41–81 %.
- **Applicability:** high.
- **Supports directly:** strength training is worth its place for jump; transfer to sprint and agility is real but
  smaller.
- **Supports indirectly:** speed needs its own specific work (compare Rumpf, card S1).
- **Heuristic:** the "best bin" dose as a target for teens without supervision.
- **Needs professional review:** —

### Maturation, development, supervision

#### M1 — Kozieł & Malina 2018
Kozieł SM, Malina RM. *Modified maturity offset prediction equations: validation in independent longitudinal samples of
boys and girls.* Sports Med 2018;48:221–236. doi:10.1007/s40279-017-0750-y. Abstract only.
- **Design:** validation study against observed age at PHV (Preece–Baines model) in longitudinal growth data.
- **n / ages / sex:** Wrocław Growth Study, 193 boys (8–18 y), 198 girls (8–16 y).
- **Findings:** the new equations approximated observed age at PHV only in **average-maturing boys near PHV**; no clear
  window for girls. Predicted age at PHV was consistently **later in early maturers and earlier in late maturers**
  (both sexes). Considerable within-person variation. "Major limitations with early and late maturing boys and girls."
- **Applicability:** decisive for ATHLE: even with height and sitting height, a maturity estimate is unreliable for
  exactly the athletes for whom it would matter (early and late maturers).
- **Supports directly:** do **not** compute maturity offset from age and height in the app; age is not maturity.
- **Needs professional review:** whether any self-reported growth signal (e.g. "grew a lot this year") is worth asking.

#### M2 — Moran et al. 2017, J Sports Sci (already in repo as GYM "Moran2017")
Moran J, Sandercock GR, Ramírez-Campillo R, Meylan C, Collison J, Parry DA. *A meta-analysis of maturation-related
variation in adolescent boy athletes' adaptations to short-term resistance training.* J Sports Sci 2017;35:1041–1051.
doi:10.1080/02640414.2016.1209306. Abstract only.
- **Design / n:** meta-analysis, 19 studies, boy athletes 10–18 y, 4–16-week programmes.
- **Findings:** strength rose overall (ES 0.98, CI 0.70–1.27); during PHV 1.11 (0.67–1.54), after 1.01 (0.56–1.46),
  before 0.50 (−0.06–1.07).
- **Applicability:** boys only; strength, not speed.
- **Supports indirectly:** strength work pays off well from mid-puberty on — most of ATHLE's users.

#### M3 — Moran et al. 2018, J Sci Med Sport
Moran J, Parry DA, Lewis I, Collison J, Rumpf MC, Sandercock GRH. *Maturation-related adaptations in running speed in
response to sprint training in youth soccer players.* J Sci Med Sport 2018;21:538–542. doi:10.1016/j.jsams.2017.09.012.
Abstract only.
- **Design:** quasi-experimental (not randomised), two professional academies.
- **n / ages / sex:** male soccer players; pre-PHV training 12 / control 13; mid-PHV training 7 / control 10. Ages not in
  abstract.
- **Duration / dose:** 16 × 20 m sprints, 90 s recovery, **once a week for 8 weeks** (the dose R2 recommended).
- **Findings:** between-group ES larger in pre-PHV (10 m 1.54, CI 0.74–2.23; 20 m 1.49, 0.75–2.23; 5-10-5 0.92,
  0.23–1.61) than mid-PHV (10 m −0.00, 20 m −0.12, 5-10-5 −0.41; all CIs cross zero). Within-group, both improved
  somewhat (CIs mostly crossing zero).
- **Limitations:** very small mid-PHV groups (7 vs 10); non-random allocation.
- **Applicability:** contradicts R2's maturity pattern → maturity-based sprint dosing is not settled.
- **Supports directly:** one weekly session of 16 × 20 m with 90 s rest is enough to change speed in some youth.
- **Needs professional review:** yes — whether to vary sprint dose by maturity at all.

#### M4 — Lloyd & Oliver 2012, Youth Physical Development model (already in repo; existence only here)
Lloyd RS, Oliver JL. *The Youth Physical Development model: a new approach to long-term athletic development.* Strength
Cond J 2012;34(3):61–72. doi:10.1519/SSC.0b013e31825760ea. Crossref record confirmed; **no abstract available, not
re-read**. Use only as cited in TRAINING-RESEARCH §1.

#### M5 — Myer, Ford, Palumbo, Hewett 2005
Myer GD, Ford KR, Palumbo JP, Hewett TE. *Neuromuscular training improves performance and lower-extremity biomechanics
in female athletes.* J Strength Cond Res 2005;19(1):51–60. doi:10.1519/13643.1. PMID 15705045. Abstract only.
- **Design:** controlled trial, **not randomised** (matched controls).
- **n / ages / sex:** 41 female basketball, soccer, volleyball players (15.3 ± 0.9 y) trained; 12 matched controls.
- **Duration:** 6 weeks; plyometric/movement, core/balance, resistance and speed training combined.
- **Findings:** predicted 1RM squat +92 %, bench +20 %; single-leg hop +10.4 / +8.5 cm; vertical jump 39.9 → 43.2 cm;
  9.1 m sprint 1.80 → 1.73 s. Landing: knee flexion range +5–6°, knee valgus torque −28 %, varus −38 %. Controls
  unchanged.
- **Limitations:** small, unbalanced control group; multi-component (can't isolate what worked); "predicted" 1RM;
  biomechanics "related to ACL risk" is the authors' framing — see H1/H2 on prediction.
- **Applicability:** high (ages, sex, sports match).
- **Supports directly:** landing mechanics and performance can change together in 6 weeks in teen girls.
- **Supports indirectly:** combined programmes are reasonable for girls in jumping sports.
- **Does not support:** any claim that the app reduces ACL injury risk.

### Speed

#### S1 — Rumpf et al. 2016 (already in repo)
Rumpf MC, Lockie RG, Cronin JB, Jalilvand F. *Effect of different sprint training methods on sprint performance over
various distances: a brief review.* J Strength Cond Res 2016;30:1767–1785. doi:10.1519/JSC.0000000000001245.
Abstract only.
- **Design:** "brief review" with effect sizes pooled across 48 studies, 1,485 subjects, mixed athletic backgrounds (not
  youth-specific).
- **Findings:** specific sprint training (free, resisted, assisted) moderate effect (ES −1.00, −3.23 %); effect tended to
  fall with distance, though 31+ m showed the largest. Non-specific training (strength, plyometric) best at 31+ m
  (ES −0.43, −1.65 %). Combined specific + non-specific best at 0–10 m (ES −0.59, −2.81 %).
- **Limitations:** not a formal systematic review; mixed ages and levels; no certainty rating.
- **Supports indirectly:** sprinting is the most direct way to get faster; gym strength/power adds, especially when
  combined with sprinting for the first 10 m.

#### S2 — Haugen et al. 2019 (already in repo)
Haugen T, Seiler S, Sandbakk Ø, Tønnessen E. *The training and development of elite sprint performance: an integration
of scientific and best practice literature.* Sports Med Open 2019;5:44. doi:10.1186/s40798-019-0221-0. Abstract only.
- **Design:** narrative review integrating research with elite practice.
- **Findings:** sprint performance is heavily genetic; year-to-year change in elite sprinters is smaller than typical
  variation and the smallest worthwhile change; power, technique and sprint-specific endurance are trainable. Most
  studies use young team-sport athletes doing brief maximal sprints with short recoveries, whereas elite sprinters use
  a broad range of distances, intensities and recoveries chosen for the session's purpose ("a considerable gap between
  science and best practice").
- **Applicability:** for track sprinters, the gym is a support act; the sprint coach's programme leads.
- **Supports indirectly:** the purpose of a sprint session decides its rest and distance — no one-size rest rule.
- **Heuristic:** everything about elite periodisation.

#### S3 — Balsom et al. 1992
Balsom PD, Seger JY, Sjödin B, Ekblom B. *Maximal-intensity intermittent exercise: effect of recovery duration.* Int J
Sports Med 1992;13:528–533. doi:10.1055/s-2007-1021311. PMID 1459748. Abstract only (truncated at 250 words by the
database).
- **Design:** crossover, 3 conditions. **n:** 7 men (adult; ages not in abstract).
- **Protocol:** 15 × 40 m sprints with 30, 60 or 120 s rest.
- **Findings:** speed over the last 10 m fell in all conditions — after 11 sprints (120 s), 7 (60 s), 3 (30 s). The
  0–15 m acceleration slowed only with 30 s rest (2.58 → 2.78 s). Lactate higher with 30 s; oxygen uptake during rest
  rose to 52 / 57 / 66 % of max.
- **Limitations:** tiny, adult, old; 40 m only.
- **Supports indirectly:** short rest turns a speed session into a fatigue/conditioning session; max-velocity quality is
  lost before acceleration quality; even 2 min rest does not hold top speed past ~10 repetitions of 40 m.

#### S4 — Girard, Mendez-Villanueva, Bishop 2011 (RSA part I) and S5 — Bishop, Girard, Mendez-Villanueva 2011 (part II)
Girard O et al. *Repeated-sprint ability — part I: factors contributing to fatigue.* Sports Med 2011;41:673–694.
doi:10.2165/11590550-000000000-00000. Bishop D et al. *Repeated-sprint ability — part II: recommendations for training.*
Sports Med 2011;41:741–756. doi:10.2165/11590560-000000000-00000. Abstracts only.
- **Design:** narrative reviews.
- **Findings:** RSA = best average performance over sprints ≤ 10 s with ≤ 60 s recovery. Fatigue shows as falling speed;
  the decline is inversely related to the first sprint's performance. Mechanisms: phosphocreatine, glycolysis, oxidative
  supply, H⁺ accumulation, and neural factors. No single best training method; two recommendations: some single-sprint
  training (sprint + strength/power) and some high-intensity interval training (80–90 % VO₂max) for recovery between
  sprints.
- **Applicability:** adult literature mostly; the definitions hold.
- **Supports directly (definitionally):** "repeated effort" with short rest is a *conditioning* stimulus, separate from
  speed development with full rest. Single-sprint speed underpins RSA.
- **Needs professional review:** whether youth team-sport athletes need any gym-side RSA work beyond what practice gives.

#### S6 — Li & Xue 2024
Li X, Xue K. *Optimizing short sprint interval training for young soccer players: unveiling optimal rest distributions
to maximize physiological adaptations.* J Sports Sci Med 2024;23:475–486. doi:10.52082/jssm.2024.475. Abstract only.
- **Design:** randomised, 3 groups. **n:** 36 male soccer players ("young"; ages not in abstract).
- **Protocol:** 7 weeks; 4 sets × 6–10 × 6 s all-out runs; work:rest 1:3, 1:6 or 1:9.
- **Findings:** all improved. 1:9 > 1:3 for vertical jump, peak power and hormones; 1:3 > 1:9 for mean power, VO₂max and
  Yo-Yo IR1.
- **Limitations:** small groups (12), ages unclear, one study.
- **Supports indirectly:** rest length steers the adaptation: long rest → power; short rest → endurance/repeat ability.

#### S7 — Seitz, Reyes, Tran, Saez de Villarreal, Haff 2014
Seitz LB et al. *Increases in lower-body strength transfer positively to sprint performance: a systematic review with
meta-analysis.* Sports Med 2014;44:1693–1702. doi:10.1007/s40279-014-0227-1. Abstract only.
- **n:** 15 studies, 510 subjects, 85 effect sizes (population mix not stated in abstract).
- **Findings:** squat-strength ES and sprint ES correlated r = −0.77 (p = 0.0001). Sprint improvement from resistance
  training ES −0.87 (mean 3.11 %). Moderated by level of practice, body mass, sessions/week (r 0.50) and rest between sets
  (r −0.47); **not** by age, height, method, load intensity, duration, sets, reps.
- **Limitations:** correlations across groups; mostly not youth-specific.
- **Supports indirectly:** getting stronger generally makes athletes faster; no single strength method is required.

### Power, direction, plyometrics

#### P1 — Harries, Lubans, Callister 2012
Harries SK, Lubans DR, Callister R. *Resistance training to improve power and sports performance in adolescent athletes:
a systematic review and meta-analysis.* J Sci Med Sport 2012;15:532–540. doi:10.1016/j.jsams.2012.02.005. Abstract only
(the pooled sprint result is cut off in the database's abstract).
- **n:** 34 studies of adolescent athletes; 14 pooled.
- **Findings:** all but 2 studies reported ≥ 1 significant gain in an alactic power outcome (vertical jump in 25, sprint
  in 13). Pooled vertical jump: mean difference **3.08 cm (95 % CI 1.65–4.51)**. Almost half claimed sport-performance
  benefits but "limited objective evidence" supported those claims.
- **Supports directly:** resistance training improves power in adolescent athletes.
- **Does not support:** claims that gym work improves *sport performance* itself.

#### P2 — Moran et al. 2021
Moran J, Ramirez-Campillo R, Liew B, Chaabene H, Behm DG, García-Hermoso A, Izquierdo M, Granacher U. *Effects of
vertically and horizontally orientated plyometric training on physical performance: a meta-analytical comparison.* Sports
Med 2021;51:65–79. doi:10.1007/s40279-020-01340-6. Abstract only.
- **Design:** meta-analysis of studies directly comparing vertical (VPT) and horizontal (HPT) plyometrics. Ages not
  stated in abstract.
- **Findings:** horizontal outcomes: HPT > VPT, ES 0.65 (0.12–1.18). Vertical outcomes: no difference, −0.04
  (−0.33–0.24). Within-group, HPT ≥ VPT on both. For horizontal outcomes, > 7 weeks, > 12 sessions and combined bilateral
  + unilateral looked best.
- **Supports indirectly:** direction specificity is partial: horizontal jumps carry over to vertical, not reliably the
  other way. Sports needing horizontal force (sprinting) should not get only vertical jumps.

#### P3 — Ramírez-Campillo et al. 2015 (bilateral vs unilateral)
Ramírez-Campillo R et al. *Effect of unilateral, bilateral, and combined plyometric training on explosive and endurance
performance of young soccer players.* J Strength Cond Res 2015;29:1317–1328. doi:10.1519/JSC.0000000000000762. Abstract
only.
- **n / ages:** young soccer players, 11.4 ± 2.2 y; control 14, bilateral 12, unilateral 16, combined 12.
- **Protocol:** 6 weeks, 2 sessions/week, **2,160 jumps total** (≈ 180 per session).
- **Findings:** all three PT groups improved all measures, with no significant difference between them; combined group
  beat control on 13 of 21 measures vs 6 (unilateral) and 3 (bilateral).
- **Limitations:** children, mostly pre-teen; small groups; "more significant vs control" is not a direct comparison.
- **Supports indirectly:** mixing bilateral and unilateral jumps is a reasonable default.
- **Note:** the volume used is far above ATHLE's caps — it shows study doses vary widely, not that more is needed (R4).

#### P4 — Slimani et al. 2016
Slimani M, Chamari K, Miarka B, Del Vecchio FB, Chéour F. *Effects of plyometric training on physical fitness in team
sport athletes: a systematic review.* J Hum Kinet 2016;53:231–247. doi:10.1515/hukin-2016-0026. Abstract only.
- **Design:** systematic review (no meta-analysis in abstract).
- **Findings:** 2–3 sessions/week for 4–16 weeks improves jump, sprint and agility in team-sport players; < 8 weeks works
  in children and young adult amateurs, but 6–7 weeks seemed too short for elite men. Non-rigid surfaces (water, grass,
  sand) gave similar gains. Combining exercise types and bilateral + unilateral jumps did better than single drills.
- **Supports indirectly:** variety of jump types; trained athletes need longer blocks.

#### P5 — Markovic 2007 and P6 — Markovic & Mikulic 2010
Markovic G. *Does plyometric training improve vertical jump height? A meta-analytical review.* Br J Sports Med
2007;41:349–355. doi:10.1136/bjsm.2007.035113. Markovic G, Mikulic P. *Neuro-musculoskeletal and performance adaptations
to lower-extremity plyometric training.* Sports Med 2010;40:859–895. doi:10.2165/11318370-000000000-00000. Abstracts only.
- **P5:** 26 studies, healthy individuals (not youth-specific). Jump height gains: SJ 4.7 % (ES 0.44), CMJ 8.7 % (0.88,
  CI 0.64–1.11), CMJ with arms 7.5 % (0.74), drop jump 4.7 % (0.62).
- **P6 (narrative):** short-term plyometrics (2–3/week, 6–15 weeks) changes plantar-flexor tendon stiffness and improves
  strength, power and stretch-shortening function; long-term (3–5/week for 5–12 months) increased bone mass in
  pre/early-pubertal children. Mechanisms: neural drive, coordination, tendon mechanics, muscle size/architecture.
  Non-rigid surfaces: similar gains with less soreness.
- **Supports indirectly:** the classic jump test (CMJ) responds most; reactive (drop-jump) qualities respond, but less.

#### P7 — Asadi, Arazi, Young, Sáez de Villarreal 2016
*The effects of plyometric training on change-of-direction ability: a meta-analysis.* Int J Sports Physiol Perform
2016;11:563–573. doi:10.1123/ijspp.2015-0694. Abstract only (**truncated** — results mostly missing).
- **n:** 24 articles, 46 experimental ES.
- **Findings readable:** participants with good fitness improved more; plyometrics "can be effective" at improving COD.
- **Use:** only the qualitative conclusion.

#### P8 — Seitz & Haff 2016 (already in repo as Seitz2016)
*Factors modulating post-activation potentiation of jump, sprint, throw, and upper-body ballistic performances.* Sports
Med 2016;46:231–240. doi:10.1007/s40279-015-0415-7. Abstract only.
- **n:** 47 studies, 135 groups, 1,954 participants (mostly adults).
- **Findings:** small effects on jump (ES 0.29), throw (0.26), upper-body ballistic (0.23); moderate on sprint (0.51).
  Larger in stronger, more experienced lifters. Plyometric conditioning activity ES 0.47 vs heavy 0.41, moderate 0.19,
  isometric −0.09; plyometric primers work sooner. Weaker individuals respond better to longer rest, multiple sets and
  sub-maximal loads.
- **Supports indirectly:** a light jump primer before sprints is plausible; heavy primers are for strong, experienced
  athletes.

#### P9 — Blazevich & Babault 2019
*Post-activation potentiation versus post-activation performance enhancement in humans.* Front Physiol 2019;10:1359.
doi:10.3389/fphys.2019.01359. Abstract only.
- **Design:** narrative review.
- **Findings:** classic PAP has a half-life of ~28 s; the enhancement seen minutes later (PAPE) may come from muscle
  temperature, water content and activation instead. "Minimal evidence" that PAP matters after a comprehensive active
  warm-up.
- **Supports indirectly:** a good warm-up does most of the work; don't build complex primer protocols for teens.

#### P10 — Gäbler, Prieske, Hortobágyi, Granacher 2018
*The effects of concurrent strength and endurance training on physical fitness and athletic performance in youth.*
Front Physiol 2018;9:1057. doi:10.3389/fphys.2018.01057. Abstract only.
- **n / ages:** children (girls 6–11, boys 6–13) and adolescents (girls 12–18, boys 14–18); study counts per outcome 4–11.
- **Findings:** concurrent (CT) vs endurance-only: small benefit for athletic performance (n = 11, SMD 0.41, p = 0.04),
  trivial for VO₂/economy; trend larger in adolescents (0.52) than children (0.17). CT vs strength-only: small benefit
  for muscle power (n = 4, SMD 0.23, p = 0.04).
- **Supports directly:** in youth, adding strength work to an endurance athlete's programme helps performance, and
  concurrent training did not blunt power vs strength-only — no evidence of meaningful interference in youth.
- **Limitations:** few studies per comparison.

### Change of direction, agility, deceleration, landing

#### A1 — Sheppard & Young 2006
*Agility literature review: classifications, training and testing.* J Sports Sci 2006;24:919–932.
doi:10.1080/02640410500457109. Abstract only.
- Definition proposed: agility = "a rapid whole-body movement with change of velocity or direction **in response to a
  stimulus**". Agility relates to strength, power, technique *and* to cognitive parts (visual scanning, anticipation).
  Most "agility" tests only test change-of-direction speed.
- **Supports directly (definition):** what the gym can do with cones is COD, not agility.

#### A2 — Young, Dawson, Henry 2015
*Agility and change-of-direction speed are independent skills: implications for training for agility in invasion
sports.* Int J Sports Sci Coach 2015;10(1):159–169. doi:10.1260/1747-9541.10.1.159. Abstract read via Crossref (not in
PubMed).
- **Design:** narrative review.
- **Findings:** agility and COD test correlations indicate independent skills; agility tests discriminate higher- from
  lower-standard athletes better than COD tests; strength training transfers to COD, but **this has never been shown for
  agility**; some support for small-sided games for agility.

#### A3 — Young & Rogers 2014
*Effects of small-sided game and change-of-direction training on reactive agility and change-of-direction speed.* J Sports
Sci 2014;32:307–314. doi:10.1080/02640414.2013.823230. Abstract only.
- **Design:** RCT. **n:** 25 elite U-18 Australian Rules football players (sex not stated; elite U-18 AFL is male).
- **Protocol:** in season, 1–2 × 15 min/week, 11 sessions over 7 weeks.
- **Findings:** small-sided games improved reactive agility total time (ES 0.93), entirely through faster decision time.
  Pre-planned COD training gave small-to-trivial changes on everything (ES 0–0.2), including planned COD.
- **Supports directly:** reactive agility comes from sport-like decision practice; low-dose pre-planned COD drills did
  not even improve planned COD in elite U-18 players in season.

#### A4 — Harper et al. 2022
Harper DJ, McBurnie AJ, Santos TD, et al. *Biomechanical and neuromuscular performance requirements of horizontal
deceleration.* Sports Med 2022;52:2321–2354. doi:10.1007/s40279-022-01693-0. Abstract only.
- **Design:** narrative review.
- **Findings:** horizontal decelerations have high impact peak forces and loading rates, highest in early stance
  (< 50 ms), up to 2.7 × those of the first steps of a maximal acceleration. Important: braking force control and braking
  force attenuation; eccentric, concentric, isometric and reactive strength and technique all matter.
- **Supports indirectly:** deceleration is a distinct, high-force quality worth teaching progressively; it is not "free"
  low-load work.
- **Does not support:** any injury-risk number.

#### H1 — Hewett et al. 2005
*Biomechanical measures of neuromuscular control and valgus loading of the knee predict anterior cruciate ligament injury
risk in female athletes: a prospective study.* Am J Sports Med 2005;33:492–501. doi:10.1177/0363546504269591. Abstract
only.
- **Design:** prospective cohort. **n:** 205 female soccer, basketball, volleyball athletes (ages not in abstract;
  high-school). **9** later ruptured the ACL.
- **Findings:** those 9 had different knee posture and loading in a jump-landing task; the authors concluded these
  measures predict risk.
- **Limitations:** 9 events; lab 3-D motion capture; not replicated (H2).
- **Use:** historical context only. **Not** a basis for any screening or prediction claim in ATHLE.

#### H2 — Krosshaug et al. 2016
*The vertical drop jump is a poor screening test for ACL injuries in female elite soccer and handball players.* Am J
Sports Med 2016;44:874–883. doi:10.1177/0363546515625048. Abstract only.
- **Design:** prospective cohort, predefined analysis. **n:** 782 tested, 710 analysed; women 21 ± 4 y; 42 new
  non-contact ACL injuries.
- **Findings:** only medial knee displacement was associated with injury (OR 1.40 per SD) and not among the 643 with no
  previous ACL injury; ROC AUC 0.6 — "poor-to-failed". "VDJ tests cannot predict ACL injuries" in this population.
- **Supports directly:** the app must not claim that landing checks, landing scores or landing drills predict or
  reduce individual injury risk. Landing is taught as a skill.

### Sport demands

#### D1 — Bahr & Bahr 2014 (volleyball, youth)
*Jump frequency may contribute to risk of jumper's knee: a study of interindividual and sex differences in a total of
11,943 jumps video recorded during training and matches in young elite volleyball players.* Br J Sports Med
2014;48:1322–1326. doi:10.1136/bjsports-2014-093593. Abstract only.
- **Design:** observational. **n:** 26 boys, 18 girls, 16–18 y, Norwegian elite volleyball boarding school.
- **Exposure:** 1 week of training (9 sessions boys, 14.1 h; 10 sessions girls, 17.8 h) and 10 matches.
- **Findings:** 11,943 jumps (7,805 training, 4,138 matches). **Training: 50–666 jumps/week (boys), 11–251 (girls)**;
  35.7 jumps/h (boys) vs 13.7 (girls). Matches: 62.2 vs 41.9 jumps/h; 1–339 (boys), 0–379 (girls) per player over the
  matches. Huge differences between players on the same squad.
- **Supports directly:** a youth volleyball player's practice can already contain hundreds of jumps a week, and the
  number varies enormously → the app must not assume a number; it can only ask.
- **Does not support:** the authors' hypothesis (jump volume → jumper's knee) as a finding — it is a hypothesis.

#### D2 — Skazalski et al. 2018 (volleyball, adult)
*A valid and reliable method to measure jump-specific training and competition load in elite volleyball players.* Scand
J Med Sci Sports 2018;28:1578–1585. doi:10.1111/sms.13052. Abstract only.
- 14 professional men; a wearable counted 99.3 % of 3,637 jumps in 3 practices and 2 matches (≈ 52 jumps per player per
  session on average — derived by us, mixing practice and match). Jump height overestimated by 5.5 cm.
- **Supports indirectly:** jump counts are measurable by sensor; ATHLE has none, so any count it uses is an estimate or
  a self-report.

#### D3 — Stojanović et al. 2018 (basketball)
*The activity demands and physiological responses encountered during basketball match-play: a systematic review.* Sports
Med 2018;48:111–135. doi:10.1007/s40279-017-0794-z. Abstract only.
- 25 studies. Players cover 5–6 km in live time of 40-min matches at intensities above lactate threshold and > 85 % HRmax.
  Guards sprint and do high-intensity shuffling more than forwards/centres. Fewer vigorous actions in the 4th quarter.
  Men and women at the same level face similar demands. (Jump counts are not in the abstract.)
- **Applicability:** mostly adult; supports "games already provide intermittent high-intensity and lateral work".

#### D4 — Palucci Vieira et al. 2019 (youth soccer)
*Match running performance in young soccer players: a systematic review.* Sports Med 2019;49:289–318.
doi:10.1007/s40279-018-01048-8. Abstract only.
- 50 studies, 2,615 male players ≤ 20 y. Position and age affect match running output (with fixed speed thresholds);
  congested schedules reduce running; measurement error mostly ignored; data from one population may not transfer to
  another (rules, format). **No HSR or sprint distances given in the abstract.**
- **Supports indirectly:** youth soccer matches give high-speed running, varying by position and age; the app can't
  assume a fixed amount.

#### D5 — Vigh-Larsen & Mohr 2024 (ice hockey)
*The physiology of ice hockey performance: an update.* Scand J Med Sci Sports 2024;34:e14284. doi:10.1111/sms.14284.
Abstract only. (Published 2024; the DOI suffix is not a year.)
- Shifts of ~30–80 s, 15–25 min ice time per player; nearly 50 % of distance at high-intensity skating; forwards more
  intense than defence; heavy aerobic, glycolytic and phosphagen demand; glycogen depletion; repeated-sprint ability
  reduced after games. Recovery pattern poorly described.
- **Applicability:** adult/elite. Skating is not running: on-ice sprinting is not gym sprinting.

#### D6 — Douglas & Kennedy 2020 (ice hockey)
*Tracking in-match movement demands using local positioning system in world-class men's ice hockey.* J Strength Cond Res
2020;34:639–646. doi:10.1519/JSC.0000000000003414. Abstract only.
- 20 world-class men, 5 international matches. Forwards covered more very-fast and sprint skating than defence; skating
  intensity fell in the 3rd period for both.

#### D7 — West et al. 2011 (swimming starts)
*Strength and power predictors of swimming starts in international sprint swimmers.* J Strength Cond Res
2011;25:950–955. doi:10.1519/JSC.0b013e3181c8656f. Abstract only (partly cut).
- 11 male international sprint swimmers, 21.3 ± 1.7 y. 3RM squat, CMJ and start time to 15 m measured. Lower-body
  strength correlated with jump height (r 0.69), power (0.78), peak vertical (0.62) and horizontal (0.71) start force.
  Authors conclude lower-body strength and power matter for starts (the start-time correlations are cut from the abstract).
- **Applicability:** adult, correlational, tiny.

#### D8 — Crowley, Harrison, Lyons 2017 (swimming)
*The impact of resistance training on swimming performance: a systematic review.* Sports Med 2017;47:2285–2307.
doi:10.1007/s40279-017-0730-2. Abstract only (partly cut).
- Most propulsion is from the upper body; for transfer, "specific, low-volume, high-velocity/force" programmes; resisted
  swims best for stroke rate. Long-term effects on swimming performance unclear.

#### D9 — Thiele, Prieske, Chaabene, Granacher 2020 (rowing)
*Effects of strength training on physical fitness and sport-specific performance in recreational, sub-elite, and elite
rowers.* J Sports Sci 2020;38:1186–1195. doi:10.1080/02640414.2020.1745502. Abstract only.
- Meta-analysis (studies with active control). Strength training: small effects on lower-limb maximal strength (SMD 0.42,
  p = 0.05) and on sport-specific performance (SMD 0.32, p = 0.05); non-significant for upper-limb strength, muscular
  endurance, jump and cardiorespiratory endurance. No difference by ST type or expertise. Ages not in abstract.
- **Supports indirectly:** rowers benefit modestly from strength work; jump/plyometric emphasis has no rowing-specific
  support here.

#### D10 — Ehlert 2020 (golf)
*The effects of strength and conditioning interventions on golf performance: a systematic review.* J Sports Sci
2020;38:2720–2731. doi:10.1080/02640414.2020.1796470. Abstract only.
- 25 studies; mostly combinations of strength, plyometrics, stretching, core. Where significant, clubhead speed, ball
  speed and distance rose 4–6.4 % on average; some swing-kinematic and accuracy effects. Training status, skill and age
  effects not settled. Ages not in abstract.
- **Supports indirectly:** general S&C (including power) can raise clubhead speed; specific rotational-throw evidence is
  not separated out in the abstract.

#### D11 — Gilgien et al. 2014 (alpine skiing, discipline differences)
*Mechanics of turning and jumping and skier speed are associated with injury risk in men's World Cup alpine skiing: a
comparison between the competition disciplines.* Br J Sports Med 2014;48:742–747. doi:10.1136/bjsports-2013-092994.
Abstract only.
- Forerunner measured by GNSS in 7 GS, 4 super-G, 5 downhill World Cup races. Kinetic energy, impulse, run time, turn
  radius and speed increased GS → super-G → downhill; **turn ground-reaction forces were largest in giant slalom**; jumps
  doubled from super-G to downhill. Injuries per hour of skiing were about equal across disciplines.
- **Supports indirectly:** technical disciplines load the legs hardest per turn (high, repeated forces); speed
  disciplines add jumps/landings and longer runs. One forerunner, adult men.

#### D12 — Gilgien et al. 2018 (alpine skiing training)
*The training of Olympic alpine ski racers.* Front Physiol 2018;9:1772. doi:10.3389/fphys.2018.01772. Abstract only.
- Descriptive (coach interviews, 4 nations). Harder snow and modern equipment → technical disciplines need more
  pronounced loading–unloading with greater ground-reaction forces. Training must handle interfering stimuli, chronic
  injury, altitude, cold, travel fatigue.
- **Heuristic:** elite practice description, not trial evidence.

#### D13 — Turnbull, Kilding, Keogh 2009 (alpine skiing physiology)
*Physiology of alpine skiing.* Scand J Med Sci Sports 2009;19:146–155. doi:10.1111/j.1600-0838.2009.00901.x. Abstract
only.
- Review of 29 on-snow and 9 off-snow studies: ski racing integrates many physiological systems with none clearly
  dominant; technical ability is the biggest performance factor; a long season needs high capability in all systems.

---

## 3. Topic syntheses

Each ends with **Rules this supports** and **Rules this does NOT support**. "Rules" are candidate engine rules for
review, not changes.

### 3.1 Long-term athletic development and physical literacy
Consensus (R5, R6; Lloyd & Oliver and Lloyd 2014 via the repo docs) frames youth training as individual, holistic,
built on movement competence and strength, and run by qualified coaches. None of it gives numbers ATHLE can compute.
Trial evidence (R1, R3, R4, R7, P1) shows that youth athletes gain from strength, plyometric and sprint training, but
says little about *sequencing across years*.

**Rules this supports:** every athlete gets basic strength and movement work alongside fast work; fast work follows the
athlete's stage (simple, low-complexity jumps and throws first); consistency over weeks matters more than variety.
**Rules this does NOT support:** a fixed age at which power or sprint work "starts"; any stage gate as a research
number; claims that the app develops "physical literacy".

### 3.2 Youth resistance training
Strong-to-moderate: strength and jump improve moderately (R7 SMD 0.8–1.09; P1 VJ +3.1 cm), sprint and agility
improve less (R7 0.58–0.75), and transfer to real sport performance is weakly evidenced (P1). In girls, strength
training improves VJ, sprint and COD (R3, moderate–high certainty). Strength gains rise from mid-puberty in boys (M2).

**Rules this supports:** strength is a base for speed and power, never traded away for more jumps (already A11).
**Rules this does NOT support:** "strength work makes you a better player" as a promise; Lesinski's best-bin dose as a
default for unsupervised teens.

### 3.3 Biological maturation and its limits (age ≠ maturity)
Maturity changes responses (M2 strength; R2 vs M3 sprint — in opposite directions), but the app cannot measure it.
Prediction equations from height and age fail for early and late maturers (M1) — exactly the athletes where it would
matter. Plyometrics work across maturity groups (R1).

**Rules this supports:** age remains a coarse proxy for stage *only for caution* (younger = simpler, fewer contacts);
the athlete's own experience and logged history matter more.
**Rules this does NOT support:** any maturity threshold (e.g. "post-PHV before depth jumps"); computing maturity offset
in the app; telling an athlete their maturity status.

### 3.4 Supervision
Every youth consensus read conditions benefit on qualified supervision and technique (R5, R6; EXERCISE-INTELLIGENCE S1,
SESSION-CONSTRUCTION §5). Nearly every trial in this review was coached. ATHLE cannot see technique.

**Rules this supports:** fast work defaults to low-skill, low-landing-force options; reactive and depth work only for
experienced athletes; "stop when you slow down / lose form" cues; encourage coached sessions.
**Rules this does NOT support:** claiming the app's programme is "safe" or replaces a coach; progressing complexity
because of time alone.

### 3.5 Acceleration vs maximum velocity
Specific sprinting is the most direct speed stimulus (S1); strength/power help, most clearly combined with sprinting
over 0–10 m (S1) and generally (S7, r −0.77). Max-velocity quality fades before acceleration quality when rest is short
(S3). Elite practice matches distance and rest to purpose (S2).

**Rules this supports:** acceleration (≤ 20 m) and max-velocity (build-up + flying, ≤ 30 m) as separate fast-work
types; longer rest for max velocity than acceleration (current 2 min / 2½ min is inside the evidence, a heuristic).
**Rules this does NOT support:** claiming gym strength alone improves top speed; prescribing sled loads (see A16).

### 3.6 Sprint training in adolescents
R2: moderate overall effect (ES 1.01) in male youth, with an author-suggested dose of ≤ 16 × ~20 m, rest > 90 s,
twice a week. M3: once a week at that dose changed speed (pre-PHV more than mid-PHV). Girls: R3 shows sprint gains from
ST and PT; no girls' sprint-training meta-analysis was verified here.

**Rules this supports:** short sprints, few reps, long rest; once a week can be enough to see change; sprint dose well
below 16 reps is a sensible ceiling for gym-day speed work on top of practice.
**Rules this does NOT support:** maturity-specific sprint doses; a weekly sprint *target*; using adult elite sprint
volumes.

### 3.7 Rest between sprints, jumps and throws vs repeated-sprint conditioning
Rest decides the stimulus: long rest keeps quality (speed/power); short rest builds repeat ability and aerobic power
(S3, S6, S4/S5). RSA is defined by short recoveries (≤ 60 s) and depends on single-sprint speed too (S5). Evidence on
rest between *jumps and throws* specifically was not found in what was verified; GYM/SESSION docs cover between-set rest
for lifts.

**Rules this supports:** speed/power reps get near-full rest (≥ 90 s for ~20 m sprints, longer for longer sprints);
"repeated effort" is a separate conditioning type with short rest, never mixed into a speed block; repeated-effort work
counts as conditioning load.
**Rules this does NOT support:** a precise rest number for jumps or throws as research-based (any number is heuristic);
calling repeated sprints "speed training".

### 3.8 Strength–power relationship and transfer limits
Strength gains transfer to sprint (S7) and power (P1); weaker athletes respond differently to primers (P8). Transfer to
sport performance is weakly evidenced (P1, R7 small). Agility (reactive) has never been shown to improve from strength
training (A2).

**Rules this supports:** strength remains every athlete's base; power emphasis grows with strength and experience
(stage).
**Rules this does NOT support:** a squat:bodyweight prerequisite for plyometrics or power (no verified youth threshold;
GYM A14 already says so); "stronger = fewer injuries" as an app claim.

### 3.9 Direction specificity: vertical, horizontal, lateral, rotational, upper-body
Horizontal plyometrics improve horizontal outcomes more and vertical outcomes as much as vertical plyos (P2). Combined
bilateral + unilateral is at least as good as either (P3, P4, P2 moderators). Lateral jumps, rotational throws and
upper-body throws: no youth meta-analysis verified here; golf S&C raised clubhead speed 4–6.4 % (D10) without isolating
rotational work; swimming transfer favours specific, low-volume, high-velocity work (D8).

**Rules this supports:** each sport's fast work includes its main force direction (horizontal for sprinting sports,
vertical for jumping sports, lateral for court/skating sports, rotational for throwing/striking sports) plus at least
some horizontal work; mix bilateral and unilateral.
**Rules this does NOT support:** claiming a lateral or rotational drill "transfers" to a sport movement (heuristic only);
upper-body throw doses as research numbers.

### 3.10 Youth plyometrics: contacts, bilateral/unilateral, progression, complexity, landing
Works across maturity, both sexes (R1, R3, R4). Minimal effective dose ~8 sessions / 92 jumps per week (R1, very low
certainty). More total jumps were not consistently better (R4). Study volumes vary hugely (P3: ~180 per session for
11-year-olds). Programmes of ≥ 8–10 weeks look more consistent (R3, R4). Landing mechanics improve with combined training
in teen girls (M5).

**Rules this supports:** low per-session caps are not a performance cost; progress complexity (landing → bilateral jumps
→ unilateral → reactive/depth) by experience; keep a block's jump types stable for weeks; count sport-practice jumps when
known (D1).
**Rules this does NOT support:** a universal weekly contact target; treating contacts as a measure of tissue stress or
injury risk (a contact differs by height, surface, direction, body mass, single vs double leg); the 80–140 "textbook"
tables (already excluded in TRAINING-RESEARCH).

### 3.11 Landing, deceleration, change of direction vs reactive agility
Deceleration is a high-force skill (A4). COD speed and agility are different skills (A1, A2); pre-planned COD drills did
not improve reactive agility — small-sided games did, via decision speed (A3). Landing screening does not predict ACL
injury (H2; H1 did not replicate).

**Rules this supports:** the gym trains *pre-planned* COD and deceleration as movement skills, taught progressively (snap
-downs and stick landings before cuts); label them "change of direction", never "agility"; reactive agility is left to
sport practice.
**Rules this does NOT support:** a landing "score" or knee-valgus check as injury prediction; promising ACL prevention
from the app's landing drills (prevention programmes are a separate, supervised evidence base — see GYM A20 etc.).

### 3.12 In-season maintenance, off-season, competition primers / PAPE
In season: low frequencies keep strength in youth athletes (R7: no difference between 1–3 sessions/week; see SESSION
doc). Off-season allows longer blocks (R3/R4 favour ≥ 8–10 weeks). Primers: small acute effects (P8), larger in strong,
experienced lifters; much of the effect may be the warm-up (P9).

**Rules this supports:** in season, keep 1 short fast-work exposure per gym day at low volume; off-season, longer stable
blocks; game-day/eve primers only as a short, light jump/sprint warm-up, never heavy.
**Rules this does NOT support:** heavy contrast pairs or heavy primers for teens without experience; claiming a primer
improves game performance.

### 3.13 Exercise order (fast work fresh)
No new direct evidence verified here beyond TRAINING-RESEARCH §3 (Simão 2012). Indirect: speed quality falls with fatigue
(S3); short rest changes the stimulus (S6).

**Rules this supports:** fast work after the warm-up, before strength and conditioning (current order).
**Rules this does NOT support:** the within-block order (sprints before jumps before throws) as research — it is
coaching practice.

### 3.14 Concurrent training
In youth, concurrent training beat endurance-only for performance and strength-only for power (P10); no sign of
meaningful interference in youth meta-analysis, with few studies.

**Rules this supports:** fast work and conditioning can share a week; on the same day, fast work first, conditioning
last (order rule, heuristic).
**Rules this does NOT support:** dropping speed/power work for endurance athletes because of "interference".

### 3.15 Sport-provided exposure
Practice and games already give jumps (volleyball: up to hundreds a week, enormous spread — D1), high-intensity running
and COD (basketball D3, soccer D4), repeated sprint-like skating (ice hockey D5, D6). The amount varies by player,
position, sex, level and week; the app has no sensor for it (D2 shows sensors are needed to count well).

**Rules this supports:** the gym adds what practice is *least likely* to give and holds back what practice *likely*
gives in volume (e.g. little extra jumping for volleyball/basketball in season); the athlete's own reports (practice
character, "lots of jumping today") override defaults; sport-practice exposure is "expected, not confirmed".
**Rules this does NOT support:** assigning a fixed jump or sprint count to a practice; subtracting an assumed practice
count from a weekly target.

---

## 4. Sport-by-sport demands

"Practice provides" = what the sport is *generally expected* to give; it is **not confirmed for any athlete**. "Gym
plausibly adds" is a candidate emphasis for the fast-work block, mostly heuristic. Confidence: **M** = a verified source
describes the demand; **L** = indirect / adult / elite source; **H-only** = heuristic, no verified source here.

| Sport | Practice is expected to provide | Gym fast work plausibly adds | Source | Confidence |
|---|---|---|---|---|
| Volleyball | Many vertical jumps and landings; huge spread between players (youth 11–666/week in training) | Little extra jumping in season; landing/deceleration skill; horizontal and upper-body/rotational throws; strength | D1, D2, P2 | M (demand), H-only (gym) |
| Basketball | Intermittent high intensity, sprints, lateral shuffling (guards most), jumps (count not verified) | Acceleration and deceleration skill, lateral power, horizontal jumps; modest extra jumping in season | D3, A4, P2 | L |
| Soccer (youth) | High-speed running and sprints in matches, by position and age; COD and decision-making in small-sided games | Max-velocity exposure when practice/games lack it (GYM A15), acceleration, horizontal jumps, deceleration | D4, A3, S1, R2, M3 | L–M |
| Ice hockey | Repeated ~30–80 s high-intensity skating shifts; forwards more sprint skating than defence | Lateral and horizontal power, single-leg strength, repeated-effort conditioning only if practice doesn't cover it; on-foot sprinting is not skating | D5, D6 | L (adult/elite) |
| Swimming | Most volume; starts and turns are the land-like power moments | Low-volume vertical/horizontal jumps for starts/turns, upper-body power, strength | D7, D8 | L (adult) |
| Rowing | High aerobic and strength-endurance volume on water/erg | Lower-limb strength; jumps not specifically supported | D9 | L–M (meta-analysis, ages unclear) |
| Alpine skiing — technical (SL, GS) | On snow: high, repeated turn forces (GS highest per turn) | Leg strength, eccentric and isometric strength, lateral power, landing skill; dry-land season vs on-snow season differs | D11, D12, D13 | L (adult World Cup, one forerunner) |
| Alpine skiing — speed (super-G, downhill) | Longer runs, higher speeds, twice the jumps of super-G in downhill | Landing and deceleration capacity, strength endurance, leg strength | D11, D12 | L |
| Golf | Rotational speed skill; little running or jumping | Rotational and general power, strength; clubhead speed +4–6.4 % from S&C | D10 | L (ages unclear) |
| Track sprints / jumps | Coach-led sprint and jump volume, full rest | Strength and general power; *no* extra sprints unless the coach wants them | S2, S1, S7 | L (elite narrative) |
| Strength sports (weightlifting, powerlifting) | Heavy, high-velocity lifting in the sport itself | Little extra fast work; jumps as variety at most | — | H-only |
| Other court / field team sports (handball, field hockey, lacrosse, rugby) | Sprints, COD, contact; handball players responded well to ST and PT in girls | Acceleration, deceleration, horizontal/lateral power, upper-body throws (throwing sports) | R3, R4, S1 | L–M |

---

## 5. Limitations

1. **Abstracts only.** No full text was read; numbers come from abstracts, some truncated (R5, P1, P7, S3, D7, D8).
   Protocol details (sets, rest, surfaces, coaching ratio) are mostly unknown.
2. **Mostly boys, mostly soccer.** R4 is 88 % male; R2, M2, M3 are boys only. R3 is the only large girls' source.
3. **Short studies.** 4–16 weeks; long-term development is inferred, not shown.
4. **Supervised trials.** Almost every intervention was coached; ATHLE is not.
5. **Between-study moderators.** Dose findings (weeks, sessions, jumps) are associations across studies.
6. **Maturity evidence conflicts** (R2 vs M3) and can't be measured by the app (M1).
7. **Adult and elite data** for sprint rest (S3), PAPE (P8, P9), strength–sprint transfer (S7), sport demands (D2, D3,
   D5–D7, D11–D13). Adult data ≠ adolescent programming.
8. **No injury outcomes.** Nothing here shows that the app's fast work reduces or raises injury risk; contacts are not a
   tissue-stress measure.
9. **Sport demands are averages** with large individual spread (D1); ATHLE has no sensor and relies on the athlete's
   answers.
10. **Lateral, rotational and upper-body throw** evidence is thin and indirect.
11. **Certainty** was graded in only two reviews (R1 low–very low; R3 moderate–high).

---

## 6. Not used (unverified or metadata only)

- **Hydren JR, Volek JS, Maresh CM, Comstock BA, Kraemer WJ 2013**, *Review of strength and conditioning for alpine ski
  racing*, Strength Cond J 35(1):10–28, doi:10.1519/SSC.0b013e31828238be — existence confirmed via Crossref; **no
  abstract available**, content not read, not cited for any claim.
- **Lloyd & Oliver 2012** YPD model — existence confirmed; not re-read here (used only as cited in TRAINING-RESEARCH).
- **NSCA LTAD "10 pillars"** (R5) and **AAP 2020 full text** (R6) — full texts blocked (HTTP 403); only abstracts used.
- **Volleyball / basketball jump counts for basketball, soccer HSR distances in metres, ice hockey youth data, swimming
  starts/turns in youth, strength-sport fast work** — no verified source with numbers; nothing quoted.
- **Rest intervals between plyometric sets or between throws** — no primary source verified.

---

## 7. What the engine does with this (phase 2.6)

Nothing here is a new score, a risk number or a maturity estimate. The engine has one brain (`SessionPlanner` →
`SessionBuilder`); fast work is chosen inside it, never by a separate speed engine.

| Engine rule (file) | Evidence | Level |
|---|---|---|
| Fast work is named by type: acceleration, max velocity, vertical, horizontal, lateral, rotational, upper-body throw, reactive, loaded power, landing, deceleration, change of direction, reactive agility (`PowerType`, `ExerciseIntelligence.swift`), grouped into speed / power / movement / conditioning (`FastFamily`) | §3.5, §3.9, §3.11 (A1–A3: change of direction ≠ agility) | indirect |
| Preparation drills (prep block, sprint mechanics, acceleration drills in the warm-up) count as **preparation**, never as speed or power exposure (`FastExposure`) | §3.7 (stimulus decided by effort and rest), S2 | heuristic |
| Fast work is only added when it has a purpose for this athlete: their goal, the twin's "strength, not speed" line, the sport's demand ≥ 0.5, a coordination-heavy sport for power, or a foundation-stage athlete learning to jump and land (`SessionPlanner.fastHasPurpose`) — so a rower, swimmer or powerlifter with no fast goal may get none (owner Q3, Q4) | §3.8 (transfer limits), §3.15, §4 | heuristic (thresholds) |
| Upper-body throws in an upper session only with a purpose (power goal, foundation stage, a power or overhead/rotational sport) (`SessionBuilder.upperPowerHasPurpose`) | §3.9 (no youth dose evidence for throws) | heuristic |
| Skiing's quality profile carries lateral power 0.6 (`content/src/sports.js`) | D11–D13 describe lateral, eccentric demands; no trial of lateral jumps for skiers | heuristic — coach review |
| Landings are capped per week and per session; 20+ landings yesterday → no jumps today, the fast work is throws (`AthleteKit.jumpedYesterday`) | R1, R4 (no dose–response for more jumps), A10 in GYM doc | heuristic (numbers) |
| High-impact, high-technique plyometrics (depth jumps…) need a coach for beginners; the sim checks no beginner or athlete under 15 gets impact ≥ 3 with technique ≥ 3 (`SIM-FAST-PLYO-STAGE`) | R5/R6 supervision (abstract only), M5, §3.10 | indirect |
| No maturity estimate, no maturity-based dose | M1 (prediction equations fail for early and late maturers), R2 vs M3 disagree | direct (for *not* doing it) |
| Repeated sprints are conditioning, never speed (`ConditioningEngine`) | S3–S6 | indirect |
| No max-velocity sprints and no demanding jumps the day before a game (`SIM-FAST-GAME-EVE`) | §3.12 (primers are short and low volume) | heuristic |
| Sport exposure is accounting, not prescription: `confirmed through sport` only when the athlete reported it (e.g. sprints at practice), `expected through sport` when the sport and week make it likely, `no appropriate opportunity` when the week had no development day (`WeekDevelopment`) | D1 (volleyball jumps 11–666 a week: the app can't assume a count) | heuristic |
| A conditioning day with no option that is safe for the pain, the area easing back, the kit and the age becomes easy movement (`NO_SAFE_CONDITIONING`) | pain overrides everything (product rule) | product rule |
| Foundation athletes: 90 s is a default rest for light lifts, never a ceiling; short sessions cut work, never rest (owner Q12) | SESSION-CONSTRUCTION §2 | heuristic |
| Ramp-up sets by the lift's fatigue: none for light work, one, two for the first heavy lift (owner Q13) | SESSION-CONSTRUCTION §2 | heuristic |

**Deliberately not built:** a weekly sprint or contact *target*; sprint space/environment eligibility beyond the one
labelled open-air item a gym session may hold (`placeFits`); a lower-body minimum (owner Q6); position-specific fast work
without a sport source (owner Q7); any claim that a drill prevents injury (H2: landing screens don't predict ACL injury).

