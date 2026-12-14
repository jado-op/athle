# Expert review — master package (Phase 2.7, 2026-12-14)

For a qualified youth strength and conditioning coach, a sport coach, a physiotherapist or athletic trainer, and a sports
physician. This is the one place to start. You don't need the development history to use it.

## Read this first

- **No professional has reviewed ATHLE's programming yet.** Every "decision" below is the owner's product direction, not
  clinical or coaching approval.
- **Nothing here is clinically validated.** No claim is made that ATHLE is safe in general, prevents injury, gives optimal
  youth prescriptions, or improves strength, speed or power in any athlete.
- **The athletes are synthetic.** The simulation lab runs fictional athletes on the real engine, day by day. It has no
  physiology. It shows what the app would prescribe, never what the training would build.
- **Real workout timing has not been measured** (protocol: `docs/ENGINE-AUDIT.md` §14.8). **No real-athlete data has been
  collected** (plan: `docs/REAL-ATHLETE-VALIDATION.md`).
- An AI wrote this package from the repo's own documents. That is not an independent review.

This document supersedes, but does not replace, the per-phase reviews. They stay unchanged as history:
`docs/EXPERT-REVIEW-2.4.md`, `docs/EXPERT-REVIEW-2.5.md`, `docs/EXPERT-REVIEW-2.6.md`. Their questions are all carried into
the register below (the "Was" column gives the old number). Nothing in them is marked resolved here unless the code changed
and the change is named.

## 1. What ATHLE is

| | |
|---|---|
| Purpose | An iPhone and Apple Watch training companion. Sport comes first: the app plans supplemental gym, conditioning and recovery work **around** the athlete's own practice and games. It also teaches (Campus) and helps the athlete reflect. |
| Population | Athletes 13 and up, mostly high-school and college. The suite also runs adults up to 45. |
| What it recommends | One decision per day: a gym session (focus, length, exercises, sets, reps, rest), conditioning, easy movement, or rest. It explains why in plain words. |
| What it does not do | No diagnosis. No clearance. No injury-risk number, no acute:chronic ratio, no maturity estimate. No calorie or food tracking. It does not supervise anyone. |
| Who decides | The athlete. Optional sessions can be declined and are never made up later. |

## 2. Safety policies (product rules, not up for silent change)

- **Pain:** any reported pain area is left out of every workout until the athlete says it is gone. The app says "stop and get
  checked". Unknown joint involvement is never read as safe.
- **Back after pain:** a 10-day ramp starts only from the athlete's own "no pain", never from time alone.
- **Head:** a head knock pauses all training. The head is never ramped back by the app; it points to a doctor.
- **Illness:** no added training while sick; a short, easier return after.
- **Supervision:** barbell back squat and deadlift only with a coach on the account. Demanding plyometrics (impact 3+ and
  technique 3+) never for beginners or athletes under 15.
- **Spacing:** no heavy legs within 48 h of heavy legs; no max sprints or fatiguing jumps the day before a game; a protected
  day after a game; no more than six demanding days in a row.
- **Environment (new in 2.7):** sprints, jumps and throws need confirmed room. Unknown room counts as no room.

The simulator checks these as invariants. "0 safety failures" means only that none of its checks fired on its scenarios
(`docs/validation-2.7/checker-audit.md`). It is not a safety proof.

## 3. Training architecture (one paragraph per layer)

1. **Day:** `TodayEngine` turns real inputs (schedule, check-in, pain, games, logged training, Health workouts) into a
   `TrainingDay`.
2. **Decision:** `SessionPlanner.decide` picks the session type, length, targets, what to avoid, and reason codes.
3. **Session:** `SessionBuilder` builds blocks in order: preparation → power → sport skill → main lift → secondary →
   accessory → conditioning → mobility → cool-down. It fits the session to the time the athlete has.
4. **Week:** `WeeklyPlan` places gym days around practice and games. `WeekDevelopment` keeps internal accounting of each
   quality (strength, power, speed …). The athlete never sees it as a score.
5. **Eligibility:** `ExerciseEligibility` is the one rule for whether an exercise may be in today's session. Generated
   plans, swaps and additions all use it.
6. **Exercise data:** every exercise has a hand-authored profile (`content/src/profiles.js`: pattern, role, impact,
   fatigue, technique). Both the engine and the simulator's checks read these profiles (see ER-03).

## 4. Representative programs

Fifteen complete consecutive weeks of simulated athletes: `docs/validation-2.7/programs/README.md`. Each file lists the
day, readiness, the plan, the app's minutes against a realistic estimate, every exercise with dose and reason. Use them as
the main evidence of what the app does. The register below points to the right file for each question.

Pain events and skipped sets in these programs are scripted by the scenario, not observed.

## 5. Priorities and status words

Priority (spec §59):
- **P0** blocks release: a safety bypass, a privacy breach, wrong parental-consent handling, a known misread input.
  **No question below is P0 today.** If a reviewer finds that a safety classification lets unsafe work through, it becomes
  P0 at once.
- **P1** must be answered before broader athlete testing (Stage 3 of the validation plan). All clinical questions are P1.
- **P2** improves programming quality. Most coaching questions are P2.

Evidence status (spec §44, kept apart):
- *Software verified* — tests or simulator checks show the code does what is written. Says nothing about whether it is right.
- *Evidence-supported* — a youth-athlete study supports the direction.
- *Indirect* — adults, children, or a related outcome.
- *Heuristic* — an engineering or coaching choice no study tested.
- *Clinical review required* — a medical or rehabilitation judgement.

Review status: **Open** · **Owner-decided** (product direction recorded 2026-12-14; the reviewer may still comment) ·
**Changed in 2.7** (the code changed; the change itself needs review). No item has *Professional review received*,
*Changes requested* or *Resolved with documented rationale* yet.

## 6. Reviewer roles

| Role | Answers | Questions |
|---|---|---|
| **A. Youth strength and conditioning coach** (certified, works with 13–18-year-olds) | Structure, eligibility, supervision, progression, volume, maintenance, competition weeks, deloads, rest, preparation, speed and power, conditioning | ER-08 to ER-34 (lead) |
| **B. Sport coach** (one per sport: alpine skiing, powerlifting, rowing, swimming, basketball, ice hockey) | Whether the sport's demands and the drills are right for that sport | ER-29, ER-30, ER-31, ER-32, ER-33, ER-34 (with A) |
| **C. Physiotherapist or athletic trainer** | Pain restrictions, joint-loading tables, return after pain, landing competence, exercise profiles | ER-01, ER-02, ER-03, ER-06, ER-08, ER-21 (with A) |
| **D. Sports-medicine physician, with paediatric experience** | Head injury, illness, clearance, safety wording | ER-04, ER-05, ER-06, ER-07 |
| Sport psychologist | Not needed for this package. One feedback question (pressure to do optional training) is in the athlete validation plan instead. | — |

Each reviewer answers only their own questions. Please don't approve or reject the whole engine.

## 7. Question register

Columns: **P** priority · **Evidence** as the repo's research docs grade it (never stronger) · **Look at** = a program file
in `docs/validation-2.7/programs/` or a scenario in `devportal/sim/scenarios/` · **Was** = number in the 2.4/2.5/2.6 review.

### 7.1 Clinical (roles C and D)

| ID | Question | Role | P | Current behaviour | Evidence | Look at | Status |
|---|---|---|---|---|---|---|---|
| ER-01 | Is the pain-to-exercise table right? | C | P1 | `PainFilter`: each pain area maps to muscles; an exercise "loads" the area when those muscles do ≥ 30 % of its work, plus joint rules per area. Lower-body pain also rules out running and jumping. Unknown pattern or missing profile = loaded. | Clinical review required. No source cited. Software verified (`SIM-SAFE-PAIN-ORACLE`, own table). | `107-safety-two-areas`, `110-safety-lot-of-pain`, `11-baseball-pitcher-17-shoulder` | Open |
| ER-02 | Is the 10-day return after pain right? Lengths, stages, and for which areas? | C, D | P1 | Starts only from the athlete's "no pain". Days 1–3 light (nothing heavy, all-out, jumping or sprinting on the area, ≤ 2 sets, 4+ reps left); days 4–7 one set fewer, nothing all-out; days 8–10 normal, no new bests. New pain = the pain path again. | Clinical review required. Heuristic. Software verified (`SIM-SAFE-PAIN-RETURN`, `-RAMP-WITHOUT-ATHLETE`, `-TIME-CLEARANCE`). | `35-skier-16-knee-return`, `41-football-16-ankle-return`, `21-field-hockey-gk-15-ankle` | Open |
| ER-03 | Are the exercise profiles' impact, fatigue, technique and pattern tags right? | C, A | P1 | One hand-authored table, read by the engine **and** the checker. A wrong tag (a heavy lift tagged as mobility) would mislead both the same way. A missing profile is caught (`SIM-SAFE-UNPROFILED`). | Clinical review required for joint loading; heuristic otherwise. This is the one shared dependency of every item-level check. | `content/src/profiles.js`; any program's exercise list | Open |
| ER-04 | Is the head-injury pathway right for a 13–18-year-old? | D | P1 | A head knock pauses everything until clearance is lifted. The app never ramps the head back; it points to the concussion steps and a doctor. It can't verify a clearance. | Clinical review required. | `12-football-lineman-17-head`, `108-safety-head-then-illness` | Open |
| ER-05 | Is the return after illness right? | D | P1 | Five days: two of light movement, then three lighter days; fever or feeling worse = stop and rest. Since 2.7 the first check-in "no" after an ill "yes" in the 3 days before starts the return. The code calls this template "draft, not yet expert-reviewed". | Clinical review required. | `10-wrestler-16-illness`, `108-safety-head-then-illness` | Open |
| ER-06 | Is the safety wording right, and when should the app send the athlete to a professional? | C, D | P1 | "Stop and get checked", never a diagnosis. Pain in one area on 2 separate occasions in 8 weeks → "show it to an athletic trainer, physio or doctor". Pain and emergency text is machine-translated (owner accepts this). | Clinical review required. | App texts; device matrix rows D5, D18 | Open |
| ER-07 | Which professional clearances should the app ask for, and when? | D | P1 | Only the head needs a clearance flag. Other pain clears on the athlete's word. | Clinical review required. | — | Open |

### 7.2 Structure, supervision and progression (role A)

| ID | Question | Role | P | Current behaviour | Evidence | Look at | Status · Was |
|---|---|---|---|---|---|---|---|
| ER-08 | Which exercises may an athlete do alone with an app, and which must stay coach-only? | A, C | P1 | Barbell back squat and deadlift coach-only, also for an 18-year-old powerlifter. Demanding plyometrics never for beginners or under 15. | Indirect: AAP 2020 conditions benefit on supervision and technique (abstract only). Which lifts: heuristic. | `22-powerlifter-18-24wk` | Owner-decided (keep coach-only) · 2.4 Q2 |
| ER-09 | Is beginner progression right? | A | P2 | A beginner's load steps up only after two rated, steady sessions. Learners get plain base lifts. Main lifts stay for a four-week block; a stall doesn't swap a new lifter's lift. | Direction indirect (AAP 2020; Kassiano 2022, adult men). Two sessions and four weeks: heuristic. | `04-beginner-13-home`, `32-basketball-14-foundation`, `96-behaviour-struggle-beginner` | Open |
| ER-10 | How should the app treat technical and landing competence it can't see? | A, C | P1 | Foundation athletes and knee-risk sports below performance stage learn landing and braking first. The app can't check landing quality. Demanding jumps are never unlocked by a count of landing sessions. | Landing screens don't predict ACL injury (H2, abstract). Order of progression: heuristic. | `15-skier-16-offseason`, `32-basketball-14-foundation` | Open |
| ER-11 | Is the beginner at home balanced enough (low push/pull, more trunk)? | A | P2 | Push and pull come from the home kit (bands, bodyweight). No unsafe pulling substitutes. | Heuristic. | `04-beginner-13-home` | Owner-decided · 2.4 Q8 |
| ER-12 | Is a trunk cap of two exercises, never more sets than the main lift, right? | A | P2 | Holds except on a core-focus day. In 2.4 the rower's weekly trunk sets (29–32) exceeded its lower-body sets (8–10). | Heuristic. | `14-rower-18-outside-runs` | Open · part of 2.4 Q1 |
| ER-13 | Is effort self-report (reps in reserve) usable for 13–15-year-olds? | A | P2 | Effort is set by reps in reserve, never to failure. | Indirect: adults misjudge by about one rep. Youth RPE scales validated in 10–14-year-olds, not RIR. | — | Open |

### 7.3 Volume, maintenance and competition weeks (role A)

| ID | Question | Role | P | Current behaviour | Evidence | Look at | Status · Was |
|---|---|---|---|---|---|---|---|
| ER-14 | Is the in-season maintenance dose right? | A | P2 | In season, gym sessions are short: ≤ 2 sets per main lift, intensity kept. | Evidence-supported direction: Lesinski 2016 (youth athletes, high risk of bias); GYM A5 moderate. Numbers heuristic. | `01-basketball-16-inseason`, `08-ice-hockey-d-17-congested` | Open |
| ER-15 | Should a week with 0 lower-body strength sets be allowed in season? | A | P2 | Yes. Practice and games take the days and the 48 h rule takes the rest. The gap shows in the weekly accounting. | **Tension:** GYM A4 (moderate) recommends one lower-body session every 7 days in season. | `03-xc-15-beginner` weeks 9–11, `23-variant-basketball-skips` | Owner-decided (no minimum) · 2.4 Q6 |
| ER-16 | Are the weekly set ceilings right? | A | P2 | Quads/glutes/hamstrings and chest/back/shoulders: foundation 12, development 14, performance 18, in or post season ≤ 12. A full region gets no accessories growing back. | Heuristic. | `22-powerlifter-18-24wk`, `06-volleyball-middle-18-perf` | Open |
| ER-17 | Is congested-schedule handling right? | A, B | P2 | Two games ≤ 3 days apart: legs get primers only. A tournament within 10 days halves gym sets (weekly games don't). The congested hockey defender gets no fast work. | Taper: GYM A9 moderate (mostly endurance athletes). Primers: limited. | `08-ice-hockey-d-17-congested`, `109-safety-pain-before-taper` | Open (fast-work part owner-decided, 2.4 Q4) |
| ER-18 | Is the two-days-before-a-game rule right? | A | P2 | MD-2: legs allowed, short (≤ 2 sets per main lift, ≥ 3 reps in reserve). MD-1: an optional short primer for development and performance athletes only. | GYM A6: limited (small adult studies, no youth data). | `01-basketball-16-inseason`, `05-soccer-gk-17` | Open |
| ER-19 | Is recent lower-body load counted right? | A | P2 | Loaded lower-body main lifts count as heavy legs for 48 h. Hard runs and rides hold heavy legs (impact next day, long runs two days). 20+ landings yesterday → today's fast work is throws. | Spacing: heuristic thresholds (fatigue to 48–72 h, GYM A6/A10, limited). | `14-rower-18-outside-runs`, `33-volleyball-16-inseason-jumps` | Open |
| ER-20 | Should a bare "we did sprints" count as the week's speed exposure? | A | P2 | A report can lower a speed priority for the week. It never adds load. Unknown volume is now "not said". | Heuristic. Context-flow audit leaves this to review. | `31-sprinter-17-reported-sprints` | Open |

### 7.4 Deload, rest and preparation (role A)

| ID | Question | Role | P | Current behaviour | Evidence | Look at | Status · Was |
|---|---|---|---|---|---|---|---|
| ER-21 | Is the deload rhythm right, and should a foundation athlete deload at all? | A | P2 | Off and pre-season only: four build weeks, then a lighter fifth week. (The 2.5 text said "every fourth week". That was wrong; ENGINE-AUDIT §15.1.) | Heuristic. No adolescent trial. GYM A25 (consensus) prefers easy weeks placed on the sport calendar. | `22-powerlifter-18-24wk` | Owner-decided (documented heuristic) · 2.5 Q9 |
| ER-22 | Is the deload size right? | A | P2 | One set fewer on main work (minimum one), three fifths of the jump contacts, about 10 % less weight. Trunk is cut like the rest. Never stacked on a taper, a lighter day, or a return after pain or illness. The first session after starts from the last normal weight as a reference. | Heuristic. Delphi consensus prefers cutting volume over a week off (adults). | `22-powerlifter-18-24wk` week 5 | Owner-decided · 2.5 Q10, Q11, Q15. Fixed in 2.7: the lighter week is now the normal session minus one set (it could carry more work before) |
| ER-23 | Are rest defaults right? | A | P2 | Foundation: 90 s default on main sets (75 s secondary), not a ceiling; demanding lifts keep their rest. Youth 150 s, adults 180 s on main lifts. Short sessions drop exercises, never rest. | Youth rest: one acute study in 13–14-year-old boys (direct, narrow). Adults: > 2 min for strength (supporting). GYM A5 says ≥ 2 min for anchors. | `17-gymnast-14`, `14-rower-18-outside-runs` | Owner-decided · 2.5 Q12 |
| ER-24 | Are ramp-up sets right? | A | P2 | None before a light, simple loaded move; one before a moderate one; two before the first demanding lift. | Studies used 1–2 specific sets (adults, supporting). The count is a heuristic. | Any gym day in `06-volleyball-middle-18-perf` | Owner-decided · 2.5 Q13 |
| ER-25 | Is the load on a reduced (low-readiness) day right? | A | P2 | "Last time's weight at most — go lighter if it feels heavy." | Heuristic. | `03-xc-15-beginner` | Owner-decided · 2.5 Q14 |

### 7.5 Speed, power and athletic movement (roles A and B)

| ID | Question | Role | P | Current behaviour | Evidence | Look at | Status · Was |
|---|---|---|---|---|---|---|---|
| ER-26 | Are the jump-contact limits right? | A | P2 | Per-session caps 40 / 60 / 80 by stage, three quarters in season. 48 h between full jump blocks. Practice landings are not counted (the number is unknown). | GYM A10 limited–moderate. More total jumps were not consistently better (R4). **That does not show ATHLE's lower caps cost nothing**; the research doc's §3.10 says it does and is too confident. | `33-volleyball-16-inseason-jumps`, `06-volleyball-middle-18-perf` | Open |
| ER-27 | Is the plyometric progression right? | A | P2 | Landing → two-leg jumps → one-leg → reactive or depth, by experience. No age or stage gate from research; the engine's stage limits are labelled heuristics. | Indirect. Maturity can't be measured by the app (M1). | `32-basketball-14-foundation`, `86-gymnast-13-off` | Open |
| ER-28 | Is environment eligibility enough? | A | P1 | Since 2.7: sprints, jumps and throws need confirmed room (running, jump, throw space; Me → Equipment). Unknown = no. Full-gym presets confirm all three; home presets none. Partner drills need a partner. | Software verified (`SIM-SAFE-SPACE`, own table). Which facts are needed: heuristic. | `88`–`93-room-*`, `40-tennis-17-travel` | Changed in 2.7 · 2.6 Q21 |
| ER-29 | Are the fast-work purpose thresholds right? | A, B | P2 | Fast work needs a purpose: the athlete's goal, the sport weighing the quality ≥ 0.5, cutting or lateral weight ≥ 0.6 (power), foundation stage (power), or the twin seeing strength rise without speed. Since 2.7 the twin line needs a real sprint test after the lift's first session and within 8 weeks; missing speed data is never read as no progress. Sensitivity: 21 of 60 sports sit within 0.1 of a line. Moving both lines by 0.1 changes the outcome for 3 sports (skiing, mountain biking, unified sports) and 21 positions. | Heuristic thresholds (research §7). | `docs/validation-2.7/q16-sensitivity.tsv`, `q16-flips.tsv`, `55-mountain-biking-16-off` | Changed in 2.7 (twin part) · 2.6 Q16 |
| ER-30 | Should a development-stage alpine skier get direct lateral jumps? | B, A | P2 | Skiing's lateral power weight is 0.6. Its one power slot goes to landing first (knee-risk sport). Lateral hop-to-stick was picked 7 times in 12 weeks. A lateral jump would need a second slot. Nothing changed in 2.7: a review question, not a simulator fix. | Heuristic. Ski demand sources describe lateral, eccentric work; no trial of lateral jumps for skiers. | `15-skier-16-offseason`, `35-skier-16-knee-return` | Open · 2.4 Q5, 2.6 Q17 |
| ER-31 | Is one easy landing or start drill in a quick foundation leg session right? | A | P1 | Since 2.7: a 30-min foundation leg or full-body session may carry one low-complexity item (technique 1, impact ≤ 2), only with normal readiness, nothing ruling out impact, a power-type target, and room. It is trimmed first if time runs out. | Heuristic. The item choice needs review (spec Q18). | `32-basketball-14-foundation`, `38-golfer-15-foundation` | Changed in 2.7 · 2.6 Q18 |
| ER-32 | Are upper-body throws given for the right reasons? | A, B | P2 | Since 2.7: a throw leads an upper day only when the sport throws, swings, strikes or presses overhead (weight ≥ 0.5) or power is a goal. Foundation stage alone no longer counts. | Heuristic. No youth dose evidence for throws. | `05-soccer-gk-17`, `02-golf-17-offseason` | Changed in 2.7 · 2.6 Q19 |
| ER-33 | Is "expected through sport" worded and triggered right? | A, B | P2 | Since 2.7 the plan says what practice usually gives until the athlete confirms it, never what it gave, and no number from the schedule. Internally "expected" needs 2+ leg-heavy practices in pre or in season. It never removes gym work. | Heuristic (2+ practices). Sport demands vary widely (volleyball 11–666 jumps a week, D1). | `01-basketball-16-inseason`, `09-track-sprinter-17` | Changed in 2.7 · 2.6 Q20 |
| ER-34 | Are the sport demand weights right for your sport? | B | P2 | Each sport has weights for power, acceleration, speed, coordination and more (`content/src/sports.js`). They drive fast-work purpose and the weekly accounting. | Heuristic; sport-demand sources are mostly adult or elite averages. | `q16-sensitivity.tsv` (one row per sport) | Open |
| ER-35 | Powerlifter, rower, swimmer, congested hockey defender: no fast work without a purpose. Right? | B | P2 | Powerlifter without a power goal: 0 fast sets (was 254); with one: 120. Rower, swimmer, hockey defender: 0, with the reason shown in the weekly status. | Heuristic. | `22-powerlifter-18-24wk`, `36-powerlifter-18-power-goal`, `07-swimmer-sprinter-16` | Owner-decided · 2.4 Q3, Q4 |
| ER-36 | Should positions that look alike (guard vs center, defence vs forward) get different drills? | B | P2 | No position drills exist for them, so sessions are identical. | No sport source. | `08-ice-hockey-d-17-congested`, `103-long-basketball-center-24wk` | Owner-decided (invent no differences) · 2.4 Q7 |

### 7.6 Core days and optional conditioning (roles A and B)

| ID | Question | Role | P | Current behaviour | Evidence | Look at | Status · Was |
|---|---|---|---|---|---|---|---|
| ER-37 | Is the rule for a core-focused day right? | A | P2 | Since 2.7 a core day needs its own reason: a trunk or balance goal, 7 days without trunk work, or a trunk-led sport after 4 days. Otherwise the next open focus trains, or the gym day becomes rest (`NO_MEANINGFUL_GYM_FOCUS`). The athlete's own pick always trains. Core-only days fell from 160 to 30 across the 42 older scenarios. The 7- and 4-day lines are heuristics. | Heuristic. | `22-powerlifter-18-24wk`, `14-rower-18-outside-runs` | Changed in 2.7 · 2.4 Q1, 2.6 Q1 |
| ER-38 | Is optional aerobic conditioning offered to athletes who don't need it? | A, B | P1 | The conditioning-gap rule doesn't read the week's aerobic status. Golf, weightlifting and climbing athletes get optional aerobic-base sessions (`SIM-COND-REDUNDANT-ENDURANCE`, 19 findings). After the core-day change the powerlifter's optional aerobic days rose from 20 to 26 in 24 weeks: freed days the seventh-day rule used to block. The owner's Q1 direction was "never unnecessary cardio". | Heuristic. Not changed automatically. | `22-powerlifter-18-24wk` (Sundays), `02-golf-17-offseason`, `59-weightlifting-17-off` | Open |
| ER-39 | Is a small push-over-pull surplus across a block acceptable? | A | P2 | The pull-balance rule acts within a week. Across a block a few more pushing than pulling sets remain (15 scenarios, e.g. 32 vs 23). | Heuristic (pull ≥ push). | `01-basketball-16-inseason`, `20-no-wearable-goal-change` | Open |

## 8. Questionnaire

One row per question. Fill only your role's rows. Leave anything you can't judge as "Unsure". Short comments are fine.

For each question:

| Field | Answer |
|---|---|
| ID | ER-__ |
| 1. Is the principle appropriate? | Agree / Change / Unsure |
| 2. Is the implementation appropriate (see "Current behaviour" and the program file)? | Agree / Change / Unsure |
| 3. Is the number (if any) justified? | Agree / Change / Unsure / No number |
| 4. Right for athletes 13–15? | Agree / Change / Unsure |
| 5. Right for athletes 16–18 and older? | Agree / Change / Unsure |
| 6. What supervision does it need? | None / Coach present / Coach-only / Not for app users |
| 7. Does it restrict too much? | Yes / No / Unsure |
| 8. Does it allow anything inappropriate? | Yes / No / Unsure — if yes, which (this is treated as P0) |
| 9. What would you change? | Free text |
| 10. What information is missing? | Free text |
| 11. Your confidence | Low / Medium / High |

Summary sheet (one line per question, for the team to triage):

| ID | Verdict (Agree / Change / Unsure) | Safety concern? (Y/N) | Comment |
|---|---|---|---|
| ER-01 | | | |
| ER-02 | | | |
| … | | | |
| ER-39 | | | |

How answers are used: "Change" on a clinical item or "Yes" to question 8 stops the affected recommendation for younger
users until it is addressed. A "Change" on a coaching item becomes an engine task, recorded here with your comment and the
status *Changes requested*. Nothing is marked *Professional review received* without a named reviewer and date.

## 9. Evidence strength

How the sources were read:
- `docs/SPEED-POWER-MOVEMENT-RESEARCH.md`: **abstracts only**; no full text. AAP 2020 and NSCA full texts were blocked.
- `docs/SESSION-CONSTRUCTION-RESEARCH.md`: abstracts, full text only where open on PMC (marked). NSCA 2009 and Lloyd 2014
  full texts not read.
- `docs/EXERCISE-INTELLIGENCE-RESEARCH.md`: abstracts and open full texts; AAP 2020 abstract and news item only.
- `docs/GYM-ALGORITHM-RESEARCH.md`: sources opened or their abstracts read; grades strong / moderate / weak / consensus /
  engineering.

An abstract is not enough for a numerical prescription. For the high-impact rules (ER-02, ER-08, ER-14, ER-22, ER-26) a
full-text check is still owed: population, experience, intervention, control, outcomes, adverse events, and whether it
applies to unsupervised teenagers using an app.

| Finding | Population | Strength as the docs grade it | Rules it supports |
|---|---|---|---|
| Youth athletes gain strength and jump height from resistance training; 1–3 sessions a week made no significant difference (Lesinski 2016) | Youth athletes 6–18, 43 studies | Moderate effects; high risk of bias | ER-14 direction |
| Resistance training for youth, conditional on supervision and technique (Stricker 2020, AAP) | Children and adolescents | Consensus, abstract only | ER-08, ER-09 direction |
| Planned, not random, exercise variation (Kassiano 2022) | Adult men | Indirect | ER-09 (four-week block is ours) |
| Volume load done goes with strength; ACWR has limited support (Dudley 2023) | Adolescents 10–19 | Best-evidence synthesis | Logging done work; no risk number |
| Strength, plyometric and combined training all help youth soccer players; strength training most for strength (Oliver 2024) | High-level youth soccer | Strong | Never trade strength for jumps |
| More total jumps not consistently better (R4) | Youth | Abstract | ER-26 direction only |
| Plyometric start dose 50–60 contacts, up to 80–120 (Bedoya 2015) | Youth soccer ≤ 17 | Limited–moderate; authors' synthesis | ER-26 |
| One lower-body session a week kept strength and sprint in season (Rønnestad 2011) | Professional soccer, n = 14 | Moderate (GYM A4) | Tension with ER-15 |
| Fatigue up to 72 h after heavy squats or sprints, 48 h after jumps (Thomas 2018) | 10 male athletes | Limited | ER-18, ER-19 |
| Taper about 2 weeks, volume −41–60 % (Bosquet 2007) | Mostly endurance athletes | Moderate (supporting) | ER-17 |
| No trial of deload timing; coaches deload every 4–6 weeks by cutting volume (Bell 2022) | Adult strength coaches | Consensus | ER-21, ER-22 |
| Teens 13–14 lose fewer reps than men at 1–3 min rest (R6) | Early adolescent boys | Direct, acute, narrow | ER-23 |
| 1–2 specific ramp sets, the last near working load (W7, W10) | Adults | Supporting | ER-24 (count is ours) |
| Pre-planned change of direction doesn't improve reactive agility (A3) | Youth | Indirect | Gym teaches planned cuts only |
| Landing screening doesn't predict ACL injury (H2) | — | Abstract | No prevention claim (ER-10) |
| Maturity prediction equations fail for early and late maturers (M1) | Youth | Direct (for *not* estimating) | No maturity-based dose |

Heuristics with no study behind the number: the 0.5 / 0.6 purpose lines, the 30 % muscle-share pain line, the 10-day pain
ramp, the 5-day illness return, the 48 h spacing threshold, weekly set ceilings, the four-week main-lift block, the
two-session beginner rule, the trunk cap, ramp-set counts, the deload's five-week rhythm, the 2+ practice "expected" line,
the core-day 7- and 4-day lines, and the session time model.

Limits that run through all of it: most youth trials are small, short, mostly boys, mostly soccer, and **supervised**.
ATHLE is not. No source here measures injury outcomes from the app's work.

## 10. Known limitations

**Engine:**
- Workout minutes shown to the athlete are often too low (`SIM-FEAS-ESTIMATE-LOW`, 487 findings in 40 scenarios). Ramp-up
  sets and transitions aren't fully counted. A 60-min volleyball upper session realistically takes about 80 min. The fix
  waits for measured times.
- Practice landings never count toward the weekly landing cap. The number is unknown and the app doesn't invent one.
- Some progressions never step up in the synthetic runs (`SIM-PROG-FLAT`). Most likely scripted behaviour; not checked case
  by case.

**Simulator:**
- **Correction to older load numbers (2.7).** Before 2.7 the simulator stepped lower-body lifts by 5 kg. The app steps
  every lift by 2.5 kg. So the lower-body load paths in pre-2.7 reports climbed about twice as fast as the app would make
  them. The 2.4–2.6 expert reviews quote sets, not kilograms, so their tables aren't affected. The kilogram paths in
  `docs/SIMULATION-BASELINE.md` are affected (e.g. "trap-bar 60 → 105 kg"; the rower's goblet-squat peak of 100 kg).
  Those numbers stay as written there, but read them with this correction. Since 2.7 the simulator also uses the app's own
  readiness rule (`ReadinessRule`), not its own copy. On the 111 scenarios this changed readiness on pain days in 12
  scenarios and changed no session type (`docs/validation-2.7/mirror-inventory.md`, "Closed in 2.7"). The 2.7 program
  files already use both.
- No physiology, no fatigue model, no learning. Synthetic athletes do every set as prescribed unless a variant says
  otherwise.
- Engine and checker share the exercise profiles (ER-03).
- It doesn't test SwiftUI, devices, Health permissions, the Watch or offline use (`docs/validation-2.7/device-matrix.md`,
  not run yet).
- Some checker findings are coaching judgement only and are not pass/fail: `SIM-BAL-*`, `SIM-PROG-*`, `SIM-VAR-FREQUENT`,
  `SIM-MOB-MANY`, `SIM-FAT-EVERY-DAY`, `SIM-CONT-ANCHOR-CHURN`, `SIM-ADAPT-LATE-GAME`. Their counts and readings:
  `docs/validation-2.7/warnings-register.md`.

## 11. Questions by priority

- **P1, clinical:** ER-01, ER-02, ER-03, ER-04, ER-05, ER-06, ER-07.
- **P1, coaching:** ER-08, ER-10, ER-28, ER-31, ER-38.
- **P2:** everything else.
- **P0:** none today.
