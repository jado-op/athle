# Stage 2 · Decision architecture

2026-12-22. Read from commit `b480e8a` (line numbers refer to it; another session is editing production files). Paths are in `app/Shared/Sources/` unless
stated. Labels: **read** (from code, the default), **computed** (a small port of the placement code was run), **unverified**. No simulator run and no
device run was made for this document. Findings A1–C11 in [01](../01-foundational-journeys.md) are referred to by number, not repeated.

## In short

- There really is one decision function (`SessionPlanner.decide`) and one daily entry point (`TodayEngine.todaysPick`). Keep both.
- The disagreement is **before** and **after** them. Before: each caller gathers "is there practice", "is there a game", "how long" on its own. After: at
  least six text builders explain the result from different inputs.
- The largest new problems: gym-day length ignores most of the reasons shown for it (D1); correcting a past day can delete a future gym session (D2);
  scheduled practice is missing from the calendar before the season starts (D3); a cancelled game can still block training (D4); the existing
  decision log uploads pain and illness unencrypted (D5); two places compute a week-against-usual load ratio, which rule A28 forbids (D6).
- Recommendation: build one `DayFacts` value per day, with a source for each fact, and pass it to every reader. Start with tests that pin today's disagreements.

## 1. Components

Authority: **D** decides the plan · **C** constrains it · **S** shapes the content · **V** display only.

### 1.1 Today's decision

| Component | Inputs → output | Auth. | Assumptions and missing data | Safety · overridden by | Tells the athlete | Conflicts |
|---|---|---|---|---|---|---|
| `TodayEngine.todaysPick` (`TodayEngine.swift:506`) | status, day answer, game, `BusyDays`, gate, week, practice → mode + session, or nil | D | No reason is returned with nil, so each screen invents one | Sick, head injury, game, rest, busy day stop it (511–514). Overridden by the athlete's own version of a gym day (543) | Through the session | Asks "practice?" with a different function than the planner (534 vs 246) |
| `TodayEngine.trainingDay` (202) | about 25 stores → `TrainingDay` | D (inputs) | Experience missing = intermediate (243). Readiness missing = normal (212). Practice intensity on future days = normal unless said (246) | Pain, illness return and readiness are read for today only (218–230) | – | Illness answered "yes"/"unsure" is **not** an input |
| `TodayEngine.twinDecisions` (342) → `TwinAgent.decide` (`TwinAgent.swift:37`) | insights, nights, body signs → steers + one line each | C | Needs 3 recent + 14 earlier nights (81–90), otherwise silent | `strengthNotSpeed` adds emphasis; the others only ease | One line each | Cache has no expiry and its key lacks heart data (D12) |
| Gate: `PlanningRules.evaluate` (`KnowledgeSystem.swift:267`), facts from `KnowledgeLink.swift:54` | 19 facts, 13 rules → 5 levels | C, runs before the planner | Unknown is listed as "uncertainty", which changes nothing. Schedule unknown = no practice | `SAFE-` rules can't be switched off by the server (268); others can | Rule sentence on Home and Workout | Ignores the day answer for games (71); own reason codes; guards only `todaysPick`, not the other start buttons |
| `SessionPlanner.decide` (`WorkoutEngine.swift:566`) | `TrainingDay` + optional request → `SessionDecision` | **D** | Pure. Missing inputs already replaced by defaults | Pain return, illness, soreness, games, fatigue; `mustRecover` (669) | Reason codes | Computes a duration, then replaces it on gym days (892–898, D1) |
| `SessionBuilder` (`SessionBuilder.swift:69`), `ExerciseEligibility` (`:53`) | decision + day + kit → exercises, sets, minutes | S, C | Unknown exercise profile refused on swaps | One eligibility test for builder, swap and add | Effort line, rationale | None found inside; depends on correct tags (A2) |
| `ConditioningEngine.prescribe` (`:37`) | type, minutes, impact, age → intervals | S | No usable exercise → easy movement (`SessionBuilder.swift:88`) | Low-impact list | Interval sentence | Instructions differ (B8) |
| `GymAdvisor.advise` (`GymFocus.swift:252`) | day + `GymHistory` → focus, length, reason, "not today" | D for focus | Region never trained counts as 14 days ago (322) | Blocks legs/upper for pain, games, fatigue, recency. Overridden by the athlete's pick | The first sentence on a gym day | Its length can be replaced while its sentence stays (D1) |
| `GymHistoryBuilder` (`GymStore.swift:161`) | 6 weeks of sessions, told workouts, push-ups → recency, stalls, week sets | C | Unrated session counts as "not hard" (226) | Twin and push-ups only lengthen rest (248, 322) | – | Includes today's session (167); the kit excludes it (`TodayEngine.swift:381`) |
| `WeekBalance` (`:42`), `PushUpLoad` (`PushUps.swift:191`) | 7 days of sets; 28 days of push-ups | C | No usual push-up day = 100+ counts as hard (218) | Only ever ease | "18 pushing sets, 4 pulling" | B10 |
| `AthleteContext` (`:304`) | told fatigue, practice, equipment, time | C | Open fatigue ends after 4 silent days (236) | Told time and kit win for those days | "You said your legs…" | Fatigue applies to today only (`AthleteContextStore.swift:55`) |

### 1.2 Week, phase and progression

| Component | Inputs → output | Auth. | Assumptions and missing data | Overridden by | Tells the athlete | Conflicts |
|---|---|---|---|---|---|---|
| `PhaseCalculator` (`SeasonPhase.swift:32`) | two dates + optional pre-season date → 4 phases | D | Dates are assumed right; a past season reads as off-season for good (C6). The pre-season date is one value for all sports | – | "In season" | Week uses the first day's phase, the session its own day's (D9) |
| `PlanGenerator` (`:119`) | sport, phase, stage → gym dates + an old-style session | D for the count and raw dates; its exercises are discarded when V6 content exists | Fixed days: first, fourth (two) or first, third, fifth (three) of the calendar week (175–182). In the US that week starts on Sunday | Plan settings (502) | – | Raw dates are used before placement (D7) |
| `TaperApplier` / `TaperCalculator` (`:9`, `:26`) | raw dates, games → drops or cuts sessions | D for the count; cuts only the athlete's own versions and old packs | Free: last and next game. Pro: every game (`ProGate.swift:177`) | – | "Last heavy session before game day" | A second taper with other rules than the planner (D7, D8) |
| `WeekPlacement.placed` (`:33`), `BusyDays.moveOff` (`DayStatus.swift:262`) | whole week's practice and games → gym days | D | Past days are treated like future ones; without any practice day it returns the raw dates (40) | Chosen weekdays replace it (`MainTabView.swift:555`) | Strip, Edit week | D2 |
| `ExamWeek`, `Deload` (`ProgressionEngine.swift:192`) | exam flag; weeks since sign-up | C | Every fifth week from account creation, whatever was trained | One reduction at a time in the builder (`SessionBuilder.swift:1005`) | "Lighter week" | D9 |
| `WeekDevelopment` (`:86`, `:174`) | phase, sport table, reasons → intent and purpose | S; also raises the conditioning target (`WorkoutEngine.swift:1013`) | Practice is assumed to give what the sport table says | – | Not shown | Its header says accounting only |
| `PlanStore.rebuild` (`:51`) → `PlanRecord`, `PlanChanges` | athlete → 2 weeks + 8 days in words | D (record) | A record from another day is ignored (127) | – | Tomorrow, evening message, change card | Changes of length or focus stay silent on purpose |
| `ProgressionEngine.next` (`:43`) | last two normal sessions, effort → weight, reps | D for load | No effort given counts as 7, i.e. "fine" (51) | Pain today, short sleep, reduced, maintain | "One step heavier" | Not told about "returning" sessions (D10) |
| `OptionalSessions` (`:108`) | offers and outcomes → pause | C | "Trained elsewhere" also counts as not done | The athlete's answer | "Extra sessions paused" | – |
| `SkillMenuEngine` (`:82`) via `SavedSkillPlans.days` (`Guidance.swift:572`) | skill, game date → a second daily session | **D, outside the brain** | Built from the plan as saved; no readiness, pain or practice input | Hidden only when sick or head-injured (`WorkoutTabView.swift:735`) | "… drills · 20 min" | D11 |

### 1.3 Readings, words and copies

| Component | Role | Auth. | Missing data | Conflicts |
|---|---|---|---|---|
| `ReadinessEngine.score` (`:52`) | Four answers against own 28 days → green/amber/red | C, one input of the rule | Nil under 7 days | This band alone goes to coach and parent pages (`backend/src/routes/teams.js:602`, `parent.js:168`), not the readiness the app shows |
| `ReadinessRule` (`:76`) via `DailyLoop.today` (`CheckInCard.swift:9`) | Most careful of answers, band, pain, sleep, workout, last night | C | Nil → normal | B1 |
| `HeartSignals`, `WearableRead`, `WearableLoad` | Body signs; a word; a hard workout seen by the watch | Signs: C only together with own answers. Word: V. Load: C | Needs 14 nights | Word and Recovery % can differ (Q5) |
| `BodyScores` (`:65`, `:145`, `:184`) | Recovery %, Strain, muscles 1–4 | V | No watch and no check-in → no score; unrated = effort 4 | C1; own sleep and effort rules |
| `MuscleTraining` (`:82`) | Body map, sets × effort | V | Unrated = effort 5 (`MuscleTrainingViews.swift:17`) | – |
| `TwinAnalysis`, `TwinKnowledge`, `TwinPage.effects` | Patterns; lines; "in your plan" | Insights feed steers; leg days feed the advisor; the rest is V | Minimum counts | B5, B7; "a little shorter" is not guaranteed (D1) |
| `PlanExplanation` (`:20`, `:394`) | Reasons → sentences | V | – | Says some things the builder didn't do (D1) |
| `DailyLoop.whyThisPlan` (`DailyLoop.swift:302`) and `WorkoutTabView.recommendation` (92) | Two more text builders | V | Used when the pick is nil | Q2 |
| `CompetitionCoach.focus` (`:263`) | Focus points before a game | V | "Keep what works" | Says "two strength sessions before the next game, the last at least two days out" (294) without reading the plan |
| `LessonPicker` (`CampusToday.swift:52`), `CampusRecommend` (`CampusGrowth.swift:280`), `CampusGraph` (`:124`) | What to read | V | Next lesson | Home uses the first, Campus and the Watch the second: two "today's read" answers |
| `ProGate` | Access; also the taper input | C (by accident) | – | D7 |
| `TellParser` → `TellView.apply` (693) | Writes facts to about 12 stores | D (inputs), after confirmation | "Nothing" can be silent (A5) | Its "before / after" uses `decision()`, which knows neither gate, status nor busy days (902) |
| `WatchTodayPayload.make` (212), `WidgetSnapshotWriter` (78) | Copies of the pick | V | – | Own answers for weight, muscles, game day, override, sessions done |

## 2. The real flow

```mermaid
flowchart TD
  subgraph IN[Stored facts]
    CAL[Team calendar] ; WK[Practice weekdays] ; OV[Practice override / extra practice]
    ANS[Day answer from check-in] ; COMP[Competitions] ; STAT[Day status, busy, no gym]
    CI[Check-in, pain, illness] ; LOG[Sessions, practice logs, evening] ; HK[Watch data]
    SET[Plan settings, gym sheet choice] ; CTX[Told context]
  end
  CAL --> HP[PracticeSchedule.hasPractice] ; WK --> HP ; OV --> HP
  HP --> PR[TodayEngine.practiceRead] ; ANS --> PR ; LOG --> PR
  ANS --> GO[TodayEngine.gameOn] ; COMP --> GO

  CI --> GATE[PlanningRules gate] ; HP --> GATE ; COMP --> GATE ; STAT --> GATE
  CI --> RDY[ReadinessRule] ; HK --> RDY ; LOG --> RDY
  LOG --> HIST[GymHistoryBuilder] ; HK --> TWIN[TwinAgent] ; LOG --> TWIN

  GEN[PlanGenerator: count and raw days] --> TAP[TaperApplier] --> PLACE[WeekPlacement, BusyDays] --> WEEK[Week]
  HP --> PLACE ; COMP --> TAP ; COMP --> PLACE

  GATE --> PICK[todaysPick] ; GO --> PICK ; HP --> PICK ; WEEK --> PICK
  PICK --> DAY[trainingDay] ; PR --> DAY ; RDY --> DAY ; TWIN --> DAY ; HIST --> DAY ; CTX --> DAY
  HIST --> ADV[GymAdvisor] --> DAY ; SET --> DAY
  DAY --> DEC{{SessionPlanner.decide}} --> BUILD[SessionBuilder] --> SESSION[Session]
  SESSION --> EXP[PlanExplanation]
  SESSION --> LIVE[Live workout] ; LOG --> PROG[ProgressionEngine] --> LIVE

  EXP --> HOME[Home and Workout] ; EXP --> LOCK[Watch, widget]
  RDY -. second path .-> HOME
  GATE -. second path .-> HOME
  COMP -. second path: game day .-> HOME
  WHY[whyThisPlan, recommendation] -. second path .-> HOME
  HP -. second path .-> CALV[Calendar, strip, Tomorrow] ; WEEK --> CALV
  HK -. second path .-> SCORE[Recovery, Strain, muscles] --> HOME
  LOG -. second path: last weight .-> LOCK
  SKILL[SkillMenuEngine] -. separate session .-> HOME
  GYM[Gym sheet and other workouts] -. skips the gate .-> DEC
```

Dotted lines are the second paths. `todaysPick` is used by Home (`HomeView.swift:199`), Workout (`WorkoutTabView.swift:126`), the calendar
(`ProgressTabView.swift:80`), the Watch and the widget. The **session** agrees everywhere. What surrounds it does not.

## 3. New defects found while mapping

| # | What happens | Evidence | Severity |
|---|---|---|---|
| D1 | **Gym-day length ignores most of its own reasons.** `durationTarget` subtracts time for low readiness, exams, illness, big week, short sleep, a game in two days, and applies the athlete's free-time setting. Then the gym request (always set in the app, `TodayEngine.swift:317–326`) replaces the result with 30, 60 or 90. Only told time and the comeback survive. The free-time setting has no other reader, so "A 25-min session" (`WorkoutCustomizeViews.swift:480`) can become up to 60, explained by "you have limited time". Reduced days still end earlier because sets are cut and nothing is added back (`SessionBuilder.swift:1110`); the time setting gets not even that. The length used last wins over the advisor for good (`GymStore.swift:338`), and **merely opening the gym sheet saves one** (`GymSetupView.swift:287–294`). So "You slept 5.5 h — shorter today" can sit above a 60 or 90-minute plan | `WorkoutEngine.swift:892–898`, `1078`; `GymFocus.swift:371–379` | High |
| D2 | **Correcting the past can delete a future session.** The week is placed again over all seven days, past ones included. Practice Mon–Thu, game Saturday, two gym days: Monday and Wednesday. On Tuesday evening the athlete says "Didn't go". Tuesday is now a "free day", so the gym days become Monday and **Tuesday**. Wednesday's session is gone | computed; `WeekPlacement.swift:46–63`; `MindsetViews.swift:626` | High |
| D3 | **Scheduled practice is invisible before the season.** The calendar shows it only from the season start. The week strip, the plan record, Home's Tomorrow and the evening message all read the calendar. The engine still plans around it. With A1, a January joiner sees no practice for months | `ProgressTabView.swift:81, 102`; `PlanStore.swift:135` | High |
| D4 | **A removed game keeps blocking training.** The check-in's suggested answer on game day is "game", stored as the athlete's word. Tell "cancelled", Edit week, and a calendar cancellation after the check-in delete the competition but not that answer. Result: no workout; Workout says "Game day: just loosen up" while Home shows no game | `DayChoice.swift:114`; `TellView.swift:841`; `TodayEngine.swift:83, 511`; `WorkoutTabView.swift:113` | High |
| D5 | **The decision log leaves the phone readable.** It stores pain area and level, illness and head injury under `progress.decisionTraces`. `progress.` is backed up and is not a sealed group; `safety.` is. The rule on private body data is broken by a copy. `dayStatus.v1` (sick, head injury) is in the unsealed `app` group too | `KnowledgeLink.swift:110–113`; `KnowledgeSystem.swift:333`; `CloudSync.swift:29, 34`; `CloudSeal.swift:16` | High (privacy) |
| D6 | **Two load ratios**, one shown as a percentage. See section 9 | `LoadCalculator.swift:71–76`; `TwinAnalysis.swift:614` | High (written rule) |
| D7 | **How many gym days you get depends on the weekday of the game.** Sessions on the generator's raw days are dropped if a game falls on them, before days are moved. Two gym days, weeks starting Monday: a Monday or Thursday game leaves one, any other day two. Pro counts every game in the week, free only the next, so a **Pro athlete can get fewer sessions** | computed; `MainTabView.swift:546–556`; `TaperApplier.swift:29`; `ProGate.swift:177` | Medium–High |
| D8 | **"Yours stays exactly yours" isn't true near a game.** The athlete's own version of a gym day is cut to two exercises and half the sets on raw day −3, and then moved to another date | `MainTabView.swift:526–548` against `:532`; `TaperApplier.swift:32` | Medium |
| D9 | **Lighter week and taper add up.** In off- and pre-season the live workout takes 10 % off the weight in every fifth week, whatever the session decided. In a taper the text promises "half the sets at the same weights". In a week where the phase changes, the strip's label, the session and the weight can give three answers | `LiveSessionView.swift:1229–1233, 1255`; `WorkoutTabView.swift:728`; `TodayEngine.swift:314`; `PlanExplanation.swift:226` | Medium |
| D10 | **Weights may step up while an area eases back in.** Progression is told "reduced" and "maintain", not "returning". Days 8–10 promise "no new bests". Its pain check means *any* pain reported *today*: a sore knee stops the bench press, an open knee from Monday doesn't stop the squat. Same cause as A6 | `LiveSessionView.swift:1248, 1257–1260`; `WeekDevelopment.swift:179` | High (safety) |
| D11 | **Some start buttons skip the gate.** "I'm ill" in the check-in stops the daily workout. The gym sheet, the other workout tiles and skill drills still offer full sessions; illness isn't an input of `TrainingDay`. "Not sure if you're ill … today stays light" changes nothing at all, because that level still allows training and no builder reads it | `TodayEngine.swift:437–456`; `KnowledgeSystem.swift:230`, `:117`; `GymSetupView.swift:295` | High (safety) |
| D12 | **Late watch data may not reach the plan.** The twin's decisions are cached until check-ins, sessions or similar counts change; heart data isn't in the key. The Twin page's own cache includes it. The page can say "easier days may help" while the plan is unchanged | `TodayEngine.swift:348–352`; `TwinKnowledgeStore.swift:29–31` | Medium |
| D13 | **The Watch never shows muscle readiness** and offers another weight | `WatchPayload.swift:248` (no history passed), `:260` | Medium |

## 4. Contradiction register

"See" is what the athlete can notice. Severity: **H** changes training wrongly, loses a session or affects safety · **M** visible disagreement · **L** rare or cosmetic.

| Q | Question | Who answers | How they differ: a concrete case | See | Sev. |
|---|---|---|---|---|---|
| 1 | Is there practice today? | `hasPractice` (`WorkoutModes.swift:25`): override → extra → calendar → weekday. `practiceRead` (`TodayEngine.swift:41`): answer → log → `hasPractice`. Calendar: log → `hasPractice` after season start (`ProgressTabView.swift:100`). Home and gate: `hasPractice` | Logged practice on an unscheduled day: the pick takes the "no practice" branch, the planner sees practice. Also D3, A4 | "Gym day" or rest with "Practice is today's training" | H |
| 2 | Is there a game today? | Planner and pick: day answer first (`:82, 236`). Gate, Home, calendar, Watch, widget, PrepMoment: competitions only (`KnowledgeLink.swift:71`, `HomeView.swift:113`, `WatchPayload.swift:237`, `WidgetSnapshot.swift:99`, `TodayEngine.swift:565`) | Answer "game" without adding one: engine stops training, Home says "Rest day". Game in the list, answer "gym": the gate still says game day, although the text promises "Your word wins over the schedule" | Two kinds of day on two tabs | H |
| 3 | When is the next game? | Engine: after today (`:209`). Home and Workout: from today (`MainTabView.swift:622`). Taper: only non-"game" kinds (`:269`). Generator: free or Pro list | Saturday tournament and Sunday game (C4, C5) | Rarely visible as such | M |
| 4 | What phase is it? | Same function, different day: week start (`PlanGenerator.swift:122`), session date (`TodayEngine.swift:241`), now (Home, Twin, Campus) | Season starts Thursday: Mon–Sun count from pre-season, Friday's session in season | Three sessions, "in season it's shorter" | L–M |
| 5 | How ready am I? | 1 personal band, 2 rule, 3 planner level, 4 Recovery %, 5 Health word, 6 flat days, 7 advisor's sleep limit | Usual answers and sleep, HRV 20 % down: "Normal", Recovery 36 %, "A bit tired", no change in the plan (computed). Under 7 days the coach sees nothing while the app says "Recovery Focus" | Up to three words at once | H for trust |
| 6 | Does "Train as planned instead" win? | Home and Workout say yes; engine yes (`:221`), but a very hard evening lowers it again (`WorkoutEngine.swift:569`); the widget ignores it (`WidgetSnapshot.swift:101`) | Very hard evening, tap the button: label "Normal load", session still eased, widget "Reduced" | A button that seems not to work | M |
| 7 | Is today lighter? | Label from readiness only (`WorkoutTabView.swift:375`, `HomeView.swift:1738`). Decision: taper, big week, short sleep, comeback, lighter week | Tournament in four days: half the sets, label "Normal load" | Label contradicts the reason below it | M |
| 8 | Are my legs ready? | Advisor: 72 h or own days, games, soreness, sleep < 6 h (`GymFocus.swift:260–286`). Planner: heavy legs blocked one day only (`WorkoutEngine.swift:648`). Muscle score: recency only (`BodyScores.swift:184`), called without week ceilings (`BodyScoresViews.swift:67`). Twin: own days | Day after a game no watch recorded: twin "Legs 1 = Ready", plan "You played yesterday". Two days after heavy legs: a gym day waits, an after-practice session may lift | "Ready" beside "legs stay fresh" | M–H |
| 9 | Are my legs sore? | Check-in asks "How sore are you?" for the whole body; at the top answer the engine sets sore **legs** (`TodayEngine.swift:224`) | Sore shoulders after pull-ups | "Your legs are sore" | M |
| 10 | How hard was yesterday? | `practiceRead` uses the **day's** hardness first (`:54`), which is the hardest of practice, game and gym (`MindsetViews.swift:164`). Practice log: its own effort. Twin: log × 2 | Easy practice at 3 of 10, hard gym at 9: practice becomes "hard, reported"; next day "You said yesterday's practice was hard" | A sentence they never said | M–H |
| 11 | How hard will practice be? | A suggested answer carries "normal" (`DayChoice.swift:118`) and counts as **reported** (`TodayEngine.swift:62`); the calendar title comes after it (68) | "Scrimmage" in the calendar, check-in confirmed without change: hard becomes normal | A harder gym add-on than intended | M |
| 12 | What is an unrated session worth? | Strain 4 (`BodyScores.swift:138`), trends, twin and map 5 (`LoadCalculator.swift:21`, `TwinAnalysis.swift:590`), progression 7 (`ProgressionEngine.swift:51`), leg rest "not hard", games 8 | One unrated 60-min workout: 240 or 300 load on two screens | Numbers don't add up | M |
| 13 | How much did I train this week? | Insight: practice without a length = 90 min, any game = 60 (`TwinAnalysis.swift:591–593`). Chart: such practices left out (`AcademyHomeView.swift:373`). Trends: workouts only (`TrendsViews.swift:46`) | Three practices without length | "About 9 h of training" above a chart of 4 h | M |
| 14 | How long did I sleep? | Rule: watch first (`ReadinessRule.swift:99`). Score: watch always (`BodyScoresViews.swift:79`). Twin: typed value if more than 45 min apart (`TwinInputBuilder.swift:78`) | Watch 5 h, typed 8 h: Home counts 5 h, the twin 8 h | Two numbers for one night | M |
| 15 | Was it a short night? | < 5 h measured, < 6 h, average < 6.5 (`ReadinessRule.swift:94–102`); < 7 h advisor; < 7 h average progression; < 6.5 h lesson; own usual − 1 h twin | A usual 6.5 h sleeper: twin "usual", gym "you slept 6.5 h — shorter today", weight held | Mixed messages every day | M |
| 16 | How many minutes today? | `durationTarget`, gym length, plan setting, told time, last length, built estimate | D1 | Wrong reason beside the number | H |
| 17 | What weight? | Phone: progression. Watch: heaviest of the last session (`WatchPayload.swift:260`). Gym sheet: last best set. After a lighter week the phone returns to the last normal weight, the Watch offers the light one | Two steady sessions at 60 kg: the phone goes one step up, the Watch stays at 60. Returning from pain: D10 | Different load on wrist and phone | H |
| 18 | What is this session called? | Pick mode "After-practice workout"/"Gym day" (`WorkoutModes.swift:91`), session title, type title "Gym development day" (Tell), log kind "Gym workout" (`ProgressTabView.swift:134`) | A free day's easy ride is mode "Gym day", so it is logged as "Gym workout"; the decision log says "Gym day · 30 min" | Plan and history don't match | M |
| 19 | How many sessions this week? | Generator (`:164`), after taper, after placement, after exams. `WeekPlanner.gymSessions` (`WorkoutEngine.swift:1189`) has other rules and is used only by tests. Widget: phone's week. Home: Monday week, practices = weekday count, calendar ignored (`HomeView.swift:1184–1189`) | US phone: a Sunday workout is in one week on the widget, another in the strip. Also D7 | "2/3" and "1 of 2" | M |
| 20 | Is it a deload week? | Strip label (week's phase), session (day's phase and intent), live weight (today, no intent), history | D9 | "Lighter week" with normal sets, or lower weight without a reason | M |
| 21 | Is it a taper? | Planner: ten days before a meet or tournament. `TaperApplier`: three days before any game. Skill plans: own game only. Hub: "two strength sessions" (`CompetitionCoach.swift:294`) | Tournament in a week, last note "strength" | Hub asks for more, plan gives half | M |
| 22 | Is today the day before a game? | Gate: practice today + game tomorrow = nothing (`KnowledgeSystem.swift:238`). Planner: recovery or short add-on. Workout tile: mobility on request | The gate hides what the planner would allow; the tile offers it | Not wrong, but two rules | L |
| 23 | Is this athlete experienced? | `saved` may be nil, `current` says intermediate (`TrainingExperience.swift:21`); the decision log writes "intermediate" as an input (`KnowledgeLink.swift:106`) | Never asked (A3) | "How ATHLE decides" hides that it's a guess | H |
| 24 | Am I in pain? | Planner: today + open pain. Readiness: both. Progression: today only, any area. Skill plans: never. Widget: through readiness | D10, D11 | Weight goes up on an open area | H |
| 25 | Am I ill? | Day status, illness answer, return days: three stores. Planner reads the first and third | Answer "yes" without setting the status: the gate stops today's workout, the gym sheet offers a full one | "No added training" on one tab, a session on the next | H |
| 26 | Is training done? | Engine: finished and not mobility (`:495`). Home: finished **or** any set (`HomeView.swift:1171`). Its comment calls them the same test | A workout left open with sets | Widget "to do", Home counts it done | L |
| 27 | What equipment is there? | Engine: told → travel → usual (`:396`). Old builders and skill plans: usual (`:569`, `Guidance.swift:583`) | Travelling: plan without kit, skill drills with it | Drill they can't do | M |
| 28 | Does the twin change today? | Decisions, `TwinPage.effects`, workout note, "Not right?" | Two days after a game, or today chosen as light: effect text is about the week, the note about the reasons. B7, D12 | "A little shorter" on a full-length day | M |
| 29 | Why does today look like this? | Rule sentence, `PlanExplanation`, `because`, `whyThisPlan`, `recommendation`, Tell's line. Home prints readiness and plan reasons together (`HomeView.swift:2039`) | "You're feeling good — train as planned" followed by "You've trained many days in a row" | Two reasons, opposite tone | M |
| 30 | What should I read? | Home, Campus/Watch (different functions) | HRV low: Campus suggests HRV, Home the next lesson | Two suggestions | L |
| 31 | What changed after I told ATHLE? | Tell's before/after: planner only. Real plan: gate + status + busy | "I can't train today": the day becomes rest, no change line | Seems ignored | M |

Checked and consistent: demanding days in a row (one function for gate and planner, `TodayEngine.swift:111`), swap rules (same eligibility as the
builder), one session for Home, Workout, Watch and widget, Lock Screen words (private reasons removed, `PlanExplanation.swift:383`).
**One gap there:** `soreLegs` and `reflectionVeryHard` are not in that private list, but neither has a phrase today, so nothing leaks.

## 5. Precedence: today and proposed

Today there is no single order; it depends on the question.

| Rank | Practice (planner) | Practice (pick, gate, Home) | Game (planner, pick) | Game (gate, screens) | Day status |
|---|---|---|---|---|---|
| 1 | Day answer, unless "auto" | Override | Day answer, unless "auto" | Competitions | Open or dated status for the day |
| 2 | Practice log | Extra practice | Competitions | – | Status told ahead |
| 3 | Skipped in the evening = none | Calendar, if it has any practice that week | – | – | Normal |
| 4 | Override → extra → calendar → weekday | Weekday | – | – | – |

A saved "Let ATHLE decide" also **deletes** the override (`DayChoiceStore.swift:31`), and an unchanged suggestion is saved as if the athlete had said it.

**Proposed: one order for practice, competition and status, per date.**

| Rank | Source | Rule |
|---|---|---|
| 0 | Safety: head injury, illness, pain | Not part of the order. Never lowered by anything below |
| 1 | What happened: logged, "didn't go", played | Beats every plan for that date |
| 2 | The athlete's explicit word for that date, from any door (Tell, Edit week, Home, check-in, one-off override) | One store, one record per date and subject. **Newest wins** |
| 3 | Imported event for that date, cancellations included | If it changed *after* the athlete's word, don't switch silently: ask once |
| 4 | Recurring schedule | – |
| 5 | Unknown | "Not known", never "no practice". The plan may assume, the text must say so |

- "Let ATHLE decide" is **no input**: it removes only an earlier check-in answer of that day, nothing told elsewhere.
- An unchanged suggestion is stored as *confirmed*, with its source, without an intensity nobody chose.
- Removing or moving a game withdraws every answer that came from it.
- The gate and the planner read the same resolved value.

## 6. Time horizons

| Horizon | Really computed | Only shown or written | Carries over |
|---|---|---|---|
| Today | Session, readiness, pain, steers, time of day | – | – |
| Last 24 h | Yesterday's practice, game, landings, last evening, late workout | – | One day |
| Week | Set ceiling, push/pull, gym count, streak of days | "This week" labels | Rolling 7 days, so the new week starts with last week's load |
| Next week | Full plan (`PlanStore.swift:56`); today's readiness, pain and fatigue left out on purpose, but the twin's steers are applied to every day (`TodayEngine.swift:263`) | Tomorrow and 7 days | Rebuilt from scratch |
| 4 weeks | Own usual: sleep, heart, answers; load comparison; lifts fixed per block (`GymFocus.swift:230`) | "Anchor lifts stay the same for four weeks" | Stalled lifts (6 weeks), last weights (all history) |
| Block | None as an object. The four-week block changes on fixed calendar dates, the same for everyone; the lighter week every fifth week from sign-up. The two are not coordinated | "Lighter week of your cycle" | Lift, weight and stall only; **no block goal, no review, no planned difference to the next block** |
| Competition | Day −2, −1, 0, +1, +2; ten days for meets and tournaments | Hub focus points | Nothing |
| Phase | Four phases from two dates | `SeasonPhase.focus` (never shown, C6) | Nothing |
| Seasons | None. A past season becomes off-season for good | Season review (`SeasonReview.swift`): the athlete's words, no effect on the plan found | Nothing |
| Long term | Training stage from birthday and a setting; `experienced` never follows from two logged years | "More as your training age grows" | – |

## 7. Decision trace

**What exists.** 71 reason codes in `SessionDecision` (rebuilt, not stored) · `PlanRecord` with one short because per day, overwritten at every rebuild
· a real log, `DecisionTraceStore` (90 days, 300 records), visible under Me → How ATHLE decides and in the export.

**What is lost.** The log holds the *gate's* reasons, not the planner's, so a taper or a twin change never appears. It is written only when Home loads
or the number of sessions and check-ins changes (`HomeView.swift:412`), so a new game, pain told by Tell or an edited week can go unrecorded. Nothing
records where a fact came from, that a value was assumed, which rule removed which work, or what was rejected. The stored `Session` has no field for its
decision, so a finished workout can't say why it looked that way.

**Proposed record**, one per *changed* decision per day:

| Part | Content | Already available? |
|---|---|---|
| Known | About 12 facts, each with value, source and the source it beat | No: needs `DayFacts` |
| Changed | Difference to the day's previous record ("practice: yes → no, you said so") | No |
| Mattered | Reasons that changed type, minutes, sets or exclusions; the rest listed as "also true" | Partly. The planner adds reasons without saying what each changed |
| Rejected | Next best focus and why ("Legs: trained two days ago"), session type refused | Yes: `GymAdvice.notToday`, thrown away today |
| Uncertain | Assumed or missing facts in plain words | Partly: the gate's list |

| Point | Proposal |
|---|---|
| Size | A typical current record is about 0.7 KB, the proposed one about 1.1 KB (computed from sample JSON). Three per day ≈ 3.5 KB, 90 days ≈ 300 KB |
| Storage | A protected file, not `UserDefaults`: the current store decodes and rewrites the whole list each time |
| Retention | 28 days in full, then one line per day up to 90; removed by "Delete twin" and account deletion |
| Privacy | Phone only by default. If backed up, only in a sealed group (`safety.`). Never on the Lock Screen, in notifications, coach or parent views, or analytics. **Move today's log first (D5)**, and delete the readable copy on the server |
| Performance | Written once when the plan changes, off the main thread; nothing during drawing. Not measured |
| On screen | "Why this?" stays as short as today. "What changed since this morning?" and "What ATHLE wasn't sure about" one tap below |

**Against doing nothing.** Nothing new to build or to protect, and the summary sentence is good. But support questions ("why did Wednesday
disappear?") can't be answered, defects like D1–D4 stay invisible in testing, and the current log is both incomplete and exposed. Doing nothing is not an
option for D5. A smaller step is reasonable: fix D5, store the planner's reasons and the assumed facts, and add "rejected" and "changed" later.

## 8. One shared context: options

| | A · Keep, add equivalence tests | **B · One `DayFacts` value** | C · Event-sourced state |
|---|---|---|---|
| Idea | Tests that ask all readers the same question for the same day | Facts for a date resolved once, each with its source; planner, gate, calendar, Watch, widget, texts receive it | Every input is an event; all state is replayed |
| Athlete benefit | Fewer regressions; today's conflicts stay until each is patched | Same answer on every screen; "You said …" is always true; unknown can be said | Same as B, plus full history and undo |
| Safety | Unsafe paths remain possible | A session can't be built without illness, pain and gate facts (closes D10, D11) | Same, but a replay error affects everything |
| Reliability | Test matrix grows with each reader | One pure function, testable on Linux and in the simulator | Hard: old backups, clock changes, two devices, corrections |
| Complexity | Small | Medium: a dozen stores stay, their readers move | Large: storage, sync, migration |
| Main risk | Codifies present behaviour | Becoming one huge object | Months without visible gain |

**Recommendation: B, starting with A's tests.** C solves a problem ATHLE doesn't have yet. B's dated, sourced facts would make C possible later.

`DayFacts(date)`: practice, competition (kind, start, days to next and last), status, busy, illness, pain (open, easing), readiness (value, override),
sleep, equipment, minutes, phase, week kind, experience, done today. Each is `Fact(value, source, saidAt, assumed)`. Unknown is its own case. The
training history (`GymHistory`, `RecentLoad`) stays separate and is not copied in.

| Step | Work | Ends |
|---|---|---|
| 1 | Tests in the harness: 12 day scenarios × the readers of Q1, Q2, Q16, Q24, Q25. Failing ones marked as known | Conflicts are visible in CI |
| 2 | Small fixes that need no new structure: D2 (place only from today, count done sessions), D3, D4, D5, D10, illness as input (D11) | Highest risk gone |
| 3 | `DayFacts` as a pure resolver with section 5's order; stores unchanged; compared silently with today's answers | Known differences listed |
| 4 | Gate, `trainingDay` and `todaysPick` read it; nil pick returns a reason | One answer in the engine; `recommendation` and `whyThisPlan` can go |
| 5 | Calendar, Home, Workout, Watch, widget, Tell, skill plans read it | Second paths removed |
| 6 | One minutes rule: smallest of what the athlete has today, their setting and the planned length; last length only pre-selects the sheet | D1 closed |
| 7 | Trace written from `DayFacts` and the decision | Section 7 |

The simulator mirrors `trainingDay` by hand (`devportal/engine/Sources/aos-engine/Simulation.swift:632–678`) and has the same replaced length. Moving the
resolver into the shared Foundation files would remove that copy and let the suite test inputs, which 01 names as its blind spot.

## 9. Rules that resemble load ratios or injury prediction

A28: "Never compute or show an acute:chronic ratio or injury-risk number."

| Rule | Exact formula | Effect on the plan | Wording shown | A28 |
|---|---|---|---|---|
| `LoadCalculator` (`:61–76`) | Last 7 days ÷ (last 28 days ÷ 4) − 1, workouts only, from 21 days of history. Flag at +30 %. The variables are named `acute` and `chronicWeekly` | None found | Twin → trends: "Your training load is up 42% on your four-week average — that's a big jump. Consider easing the next couple of days." | **Direct conflict**: computed and shown. Also conflicts with "a big week in hours, never a percent" |
| `TwinAnalysis.loadSpike` (`:605–615`) | Last 7 days ÷ mean of the 3 weeks before; needs 2 active ones; ≥ 1.5 (≥ 1.8 "strong"). Load = minutes × effort, practice 90 min and games 60 × 8 when unknown. An empty holiday week lowers the usual and can trigger it | No hard conditioning; duration −10 or −5 (without effect on gym days, D1); "reduced" session: one set fewer, no weight step | "This week was a big one: about 9 h of training." Never the ratio | **Conflict in computing**, not in showing. The comment says "never a ratio"; the next lines compute one |
| `PushUpLoad.isHard` (`PushUps.swift:215`) | One day ≥ 200, or ≥ 100 and ≥ 1.5 × own median day | Upper body gets 48 h | "160 push-ups yesterday — upper body gets its rest" | No conflict: one day's dose. The code comment cites injury from spikes; the app doesn't |
| `WeekBalance.pullBehind` (`:87`) | Push − pull ≥ 6 sets and push ≥ 1.5 × pull | Pulling first | "18 pushing sets this week, 4 pulling" | No: compares movements, not weeks |
| `WeekBalance.fullRegions` (`:135`) | More than ceiling − 4 sets (12, 14, 18; 12 in season) | Extras trimmed | "Quads already had 14 hard sets" | No: a fixed limit |
| `TrainingStreak`, 48/72 h rules | Counts of days | Rest | Plain | No |
| `sportInjuryRisk` (`PlanExplanation.swift:213`) | None | Adds prevention work | "…the exercise that measurably lowers it" | Not a number, but a promise about injury. Say "is used to help prevent" unless the source covers this sport and age |
| `BodyScores.strain` (`:145`) | 10 × (1 − e^(−load ÷ 450)), today only | None | "Strain 6.4" | No ratio. The percentage-like scale has no source for this age |

**Options for Jacob.** (a) Remove the percentage and the four-week message from trends and replace the insight's ratio with plain counts the athlete can check, for
example hard days or hours in seven days against their own highest recent week. (b) Keep the insight and reword A28 to forbid *showing* a ratio. (a) follows the rule as
written, and removes the false alarm after a holiday. Until decided, the trends percentage should go first: it changes nothing in the plan and breaks the clearest wording.

## 10. Keep, change, remove

- **Keep:** `SessionPlanner.decide`, reason codes, `ExerciseEligibility`, one-reduction order in the builder, own-usual comparisons, `PlanRecord`, confirm before Tell applies.
- **Change:** inputs to `DayFacts`; one minutes rule; progression reads the session's own intent and area; placement never touches past days; labels follow the decision.
- **Remove once replaced:** `TaperApplier` in the V6 path (the planner tapers better), `WeekPlanner.gymSessions` (tests only), `LoadCalculator`'s comparison,
  `whyThisPlan` and the reasons in `recommendation`, the Watch's own weight rule.

**Needs a decision.** Jacob: A28 (section 9); whether the calendar or the athlete wins when a calendar changes after an answer; whether the last gym length should persist.
Dominik: order of steps 2–5; cleaning up the readable decision logs on the server.

## Limits

Read from code, not seen on a device. D2 and D7 come from a port of `WeekPlacement` and the generator's raw days, for weeks starting Monday. Line numbers move as
the other session edits. Not examined in depth: coach workouts, tournament mode, live-workout voice commands, notification timing. The register covers every
conflict found in the components of section 1; it can't prove there are no others.
