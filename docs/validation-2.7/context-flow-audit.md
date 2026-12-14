# Context flow audit (Phase 2.7, Part C §11–12)

> Written from a code reading on 2026-12-14. The safety gaps below are being checked against the code one by one; until a gap says "verified", treat it as a lead, not a finding.

2026-12-14

Read-only audit of how what the athlete tells ATHLE reaches the plan. Every claim cites the code as it stands on master
today. "Wired" means a reader in the planner path was found by grep; "stored only" means no such reader exists. Tell
phrasings were traced by reading `TellParser`, not by running it (the Swift harness was not run for this audit).

## Summary

- `WeekDevelopment` changes one planning decision: aerobic "development required" raises the week's conditioning
  target (`WorkoutEngine.swift:1002-1004`). The planner does not read expected, confirmed or no-opportunity at all.
  "Confirmed" is set only for speed, and only from a level-3 sprint report made today or yesterday (`WeekDevelopment.swift:168`).
  Power is never confirmed in the app. The simulation counts a whole week of reports instead (`Simulation.swift:1612`).
- Practice reports do reach planning, but through `AthleteContext`, not `WeekDevelopment`. Sprinting, conditioning and
  jumping reports add reasons and avoids for today and tomorrow (`AthleteContext.swift:320-322`, `WorkoutEngine.swift:653-654`).
  They also lower the week's capacity priority (`AthleteContext.swift:354-359`, `WorkoutEngine.swift:1089-1090`).
- The most structured practice data is stored only. `PracticeLog.types` ("Speed", "Jumps", "Attacking"…) feeds only stats.
  `tiredMuscles` and `intent` have no reader at all outside their own edit sheet (`ProgressModels.swift:92,101,106`).
- Ranked gaps:
  1. Safety: the Watch check-in's sleep, energy and soreness never reach the phone. Only pain crosses
     (`PhoneWatchBridge.swift:44-80`). A check-in "ill: yes" only blocks today's added training (`KnowledgeSystem.swift:199-203`).
     It does not start a sick status or the illness return.
  2. Volume: practice jumps never count toward the weekly landing cap (`TodayEngine.swift:385-393`). A told report with no
     volume word is saved as level 2, "normal" (`TellParser.swift:480`). It still counts as a full exposure that lowers
     the development priority (`AthleteContext.swift:354-359`).
  3. Competition: a game result and its rating feed the twin's load and the hub. They change no planning rule directly.
  4. Recovery: the reflection "very tired" body answer and Health "very hard" answers are wired. The practice log's tired
     muscles are not.

## §11 WeekDevelopment and its neighbours

### What each piece is and who reads it

| Piece | What it holds | Read by the planner? |
|---|---|---|
| `WeekDevelopment.status` (`WeekDevelopment.swift:91-115`) | Per quality: required / maintain / expected (`addressedThroughSport`) / confirmed / no opportunity / deprioritized / restricted / unknown | Only `status(.aerobic) == .developmentRequired`, in `conditioningRemaining` (`WorkoutEngine.swift:1002-1004`). `statuses()` is called only by the simulation (`Simulation.swift:1620,1625`). |
| `WeekDevelopmentFacts(day:)` (`WeekDevelopment.swift:161-169`) | Practice days = `recent.conditioningPracticeDays` + today. Restrictions come from pain and illness. A lighter week = taper or exam. `confirmed` = `[.speed]` when `context.recentSprinting` | Built only for the aerobic check above |
| `RecentLoad` (`WorkoutEngine.swift:321-353`) | Seven `DayLoad`s: capacities trained, practice intensity and whether it was reported, heavy legs, conditioning minutes | Yes: `priority` exposure multiplier (`:1089-1090`), `conditioningRemaining` (`:996-1010`), `daysSinceHeavyLower` (`:638`), `reportedHardPracticeYesterday` (`:828`), weekly heavy legs (`:849`) |
| `TodayEngine.recentLoad` (`TodayEngine.swift:164-198`) | Fills `RecentLoad` from logged sessions, `practiceRead` and `AthleteContext.pastLoads` | Builds `TrainingDay.recent` (`:261`) |
| `SportDemands` (`SportDemands.swift:98-129`) | Practice conditioning, practice leg load, need, weekly minutes, capacity weights | Planner: weights in `priority` (`WorkoutEngine.swift:1078`); leg load in the leg budget (`:836-839`); ×0.6 on speed, coordination and deceleration for leg-load-3 sports in and pre-season (`:1092-1094`) — an "expected through sport" rule of its own, and it doesn't cover power |
| Athlete goals (`TodayEngine.goals`, `:15-22`) | `Struggles.selected` → `Capacity` | `priority` +0.6 / +0.35 (`WorkoutEngine.swift:1079`), `fastHasPurpose` (`:1105`), +20 conditioning minutes (`:1006-1008`), conditioning type (`:1018`). `WeekDevelopment.status` never reads goals |
| Practice reports | `PracticeLog` (`ProgressModels.swift:86-114`), `AthleteContext` exposures (only Tell writes them: `TellView.swift:769-775`) | Intensity via `practiceRead` (`TodayEngine.swift:41-74`); qualities via `ContextSignals` and `pastLoads` |
| Completed activity | `Session` / `SetLog`, Health answers | `recentLoad`, `GymHistoryBuilder.history` (`GymStore.swift:164-330`), kit landings (`TodayEngine.swift:385-393`) |
| Twin steers | `TwinSteer` (`WorkoutEngine.swift:235-255`) via `TodayEngine.twinSteers` (`:338`) | Rules at `WorkoutEngine.swift:619-637`, duration `:1038-1050`, `priority` `:1081`. Steers only ease; they never read WeekDevelopment |

So the information that already shapes planning is: practice intensity, the sprint, conditioning and jump flags,
capacity exposures, goals, sport weights and twin steers. What exists only in reports: every `DevelopmentStatus` except
aerobic "required", the `confirmed` set, `PracticeLog.types`, `tiredMuscles` and `intent`.

### Example 1: a volleyball athlete reports lots of jumping in practice

Trace, for "We did lots of jumping at practice":
1. `isReport` is true ("did" + "practice", `TellParser.swift:441-455`). `trainingReport` adds `"jumping"` (`:494-495`).
   "lots of" with a quality sets level 3 (`:506-507`). Without a past verb or a "made of" word ("Lots of jumping in
   practice") `isReport` is false: "jumping" is not in the `made` list (`:452`), so nothing is proposed.
2. On confirm, Tell saves an exposure event (`practice: true`, level 3, `TellView.swift:769-772`). It also writes the
   day's answer and a told `PracticeLog` (`:773-775`, `:595-610`).
3. Next day: `signals` sets `jumpedYesterday` (`AthleteContext.swift:322`). `kit.jumpedYesterday` (`TodayEngine.swift:406`)
   then sets `contactsLeft = 0` (`SessionBuilder.swift:159`), so no jump block, and the reason is `jumpsYesterday`
   (`SessionBuilder.swift:1197`). The morning check-in asks about the legs once (`AthleteContext.swift:446-460`).
4. For 1–7 days: `pastLoads` puts `.power` on that day (`AthleteContext.swift:358`). The power priority is then ×0.75,
   or ×0.5 after two such days (`WorkoutEngine.swift:1089-1090`).
5. Same day (an after-practice session): `jumpedYesterday` needs `on == yesterday`, so the report does not block jumps.
   Only `hardPractice` → `.hard` intensity (`TodayEngine.swift:65`) lowers the leg budget (`WorkoutEngine.swift:836-839`).
6. WeekDevelopment: power is never in `confirmed` (`WeekDevelopment.swift:168`). With 2+ practices pre-season or in
   season, power reads "expected through sport" (`:103-106`), but nothing reads that.

Missing:
- Practice landings never count toward the weekly contact cap (`TodayEngine.swift:385-393` counts logged sets only).
- A jump report from today does not hold jumps in an after-practice session.
- A plain "we did jumps" (level 2, no volume word) still lowers the power priority (step 4). It does not set
  `jumpedYesterday`, which needs level 3. That is unknown volume treated as a known exposure.
- The practice log sheet's "Attacking" and "Blocking" types (`ProgressModels.swift:198`) say the same thing and are
  never read.

### Example 2: a sprinter — real high-speed track work, or technical-only

- "Real high-speed track work": none of the sprint words match (`TellParser.swift:486-487`: sprint, sprints, sprinted,
  shuttles, accelerations…). "track" is not a session word in `isReport` (`:444-448`), so nothing is saved.
  "We sprinted a lot at training" does match: sprinting, level 3.
- With a level-3 sprint report today or yesterday: `recentSprinting` (`AthleteContext.swift:320`) gives
  `RECENT_HIGH_SPRINT_EXPOSURE` and avoids max sprinting and hard conditioning (`WorkoutEngine.swift:653`). It also puts
  `.speed` into `confirmed` (`WeekDevelopment.swift:168`), but only the aerobic status is read, so that has no effect.
  `pastLoads` adds speed and acceleration exposure for 7 days (`AthleteContext.swift:356`). That happens at any level,
  so a level-2 report lowers speed priority too.
- "Mostly technique": skill + lowRunning, level 1 (`TellParser.swift:497-501`). That sets `lightPractice`
  (`AthleteContext.swift:324`, same day only) → practice `.light` (`TodayEngine.swift:66`). The day then drops out of
  `conditioningPracticeDays` (`WorkoutEngine.swift:335`). This is right: technique practice is not counted as conditioning.
- "Technique and drills" (no "mostly/just/only") gets skill at level 2: no capacity, practice "normal" (`AthleteContext.swift:362`).
  That is correct. Unknown stays unknown, though the level is still written as 2.
- The track practice log offers "Starts & acceleration", "Speed", "Speed endurance", "Technique" (`ProgressModels.swift:202`).
  A sprinter who ticks "Speed" in the log tells the engine nothing.

Missing: track words in Tell ("flys", "block starts", "max velocity", "speed day", "top speed"). These lists are hard-coded,
not lexicon-extendable (lexicon keys are only `words/areas/regions/goals/equipment/workout`). The log types should
become exposures. `confirmed` should follow the same rule as the simulation (a report in the week).

### Example 3: a skier says dry land was mostly balance work

- "Dry land was mostly balance work": `isReport` is true ("was" + "dry land"). In `trainingReport`, "balance" matches no
  quality list. "mostly" only lifts the level when a quality was found (`TellParser.swift:506`). So qualities stay empty
  at level 2 and the guard returns nil (`:512`). No training proposal is made, so `logToldPractice` never runs, and with
  it the kind is not set (`TellView.swift:604-608`).
- If the kind is known another way (the evening, the weekday's usual, or `PracticeSchedule.kind`, which falls back to
  the sport's first kind, `WorkoutModes.swift:68-72`): today only, `practiceCovers = .dryLand` (`TodayEngine.swift:304-306`).
  That gives `DRY_LAND_TODAY`, a mobility session and avoids hard conditioning, max sprinting, impact and heavy legs
  (`WorkoutEngine.swift:700-707`).
- Is it confirmed aerobic or lateral power? No. `confirmed` is never aerobic or power (`WeekDevelopment.swift:168`), and
  no dry-land rule writes a capacity. But on later days a dry-land practice counts like any non-light practice in
  `conditioningPracticeDays` (`WorkoutEngine.swift:335`). It feeds `SportDemands.conditioningMinutes` (skiing practice
  conditioning 1 → half the weekly minutes, `SportDemands.swift:122`) and the "expected" aerobic status
  (`WeekDevelopment.swift:94-97`). So balance-only dry land lowers the week's programmed conditioning as if it had been
  fitness work. `PracticeLog.kind` is never read by `practiceRead`.

Missing: a way to say "balance / technique" counts as low-running practice. The skier's log types
(`ProgressModels.swift:212`) have no dry-land entries.

### Recommended minimal changes for §11 (none done)

1. Feed `PracticeLog.types` into the exposure path that already exists. Add a fixed table, per sport, from log type to
   `ContextQuality` (Jumps / Attacking / Blocking → jumping; Speed / Starts & acceleration → sprinting; Conditioning /
   Tempo run → conditioning; Technique alone → skill). Have `TodayEngine.recentLoad` merge them as `pastLoads` does
   (`TodayEngine.swift:185-197`). Level comes from the log's rpe/hard only; with no effort, no level-3 flags.
2. Unknown volume stays unknown. Add `level 0 = not said` for reports with no volume or effort word. In `pastLoads`,
   count only level ≥ 2 that the athlete stated. Leave the capacity off for unstated levels, so a report alone never
   lowers a priority.
3. Confirmed never suppresses a priority. Keep `confirmed` as accounting only. Do not wire it into `priority`. The
   existing context flags (`RECENT_HIGH_SPRINT_EXPOSURE`, `jumpsYesterday`) stay the only planning effects: they hold
   today's dose and never cancel a development day.
4. Same-day jumps: in `signals`, set a `jumpedToday` for a level-3 practice jump report `on == day`. Make
   `TodayEngine.kit` treat it like `jumpedYesterday` for an after-practice session. Practice landings stay uncounted
   (unknown number) — the flag holds, it doesn't invent contacts.
5. Line `WeekDevelopmentFacts(day:)` up with the simulation. Make confirmed speed or power = a level-3 report in the
   7 days (`pastLoads`), plus `.power` from jumping. It remains a report, never a measurement.
6. Dry land: count a practice whose stated kind covers `.dryLand` and whose report is balance or technique as `.light`
   in `practiceRead`, as "mostly technique" already is. Add "balance", "stability", "core" to the skill/lowRunning words.
7. Add the track words above to `trainingReport`'s sprint list. Better: route those lists through the lexicon, like
   `goals` and `areas`.

## §12 Information flow, input by input

Columns: where it is kept · confirmation · how it becomes structured · what reaches `TrainingDay` / `GymHistory` · which
decisions use it · how long it lasts · whether it can be corrected.

| Input | Kept in | Confirm? | Structured as | Reaches the model | Used by | Lasts | Correctable |
|---|---|---|---|---|---|---|---|
| Morning check-in | `CheckIn` (SwiftData, `CheckInCard.swift:704-707`), `PainStore` `safety.pain` (`:710-717`), `IllnessStore` `safety.illness` (`:724`, `KnowledgeLink.swift:29-45`), `DayChoiceStore` (`:700`), context answers (`:695-697`) | Next/Save per step; no auto-continue | Scales 1–5; `OneTapCheckIns.setItems` marks assumed items (`:688`) | `readiness` via `DailyLoop` (`TodayEngine.swift:221-226`); `soreLegs` = soreness ≥ 5 (`:228`); `painAreas` (`:230`, today only); `said` / practice (`:239-250`); fatigue via context answers | Readiness rules, `mustRecover` (`WorkoutEngine.swift:659`), leg budget (`:843`), gate SAFE-PAIN-03/04 (`KnowledgeSystem.swift:204-211`), twin (flat days, `TwinAgent`) | One day; pain until said gone (`PainFollowUp`) | Reopen the check-in (starts empty) |
| — illness answer | `safety.illness`, 60 days | as above | `IllnessAnswer` yes/no/unsure | Not on `TrainingDay`. `illnessReturnDay` reads `DayStatusStore` "sick" only (`SeasonPrograms.swift:17-30`) | Gate only: SAFE-ILLNESS-02 → no added training (`KnowledgeSystem.swift:199-203`), `todaysPick` nil (`TodayEngine.swift:518`) | Today only | Reopen; no sick status or return is started |
| Evening reflection | `MindsetStore.saveEvening` (`MindsetViews.swift:677-682`); `PracticeLog` (`:618-655`); `GameEvening` (`:657-662`); pain (`:605-613`); exam week (`:688`) | Save | hardness 1–4, body 1–4, practice rpe 0–10, kind | `reflection` (yesterday's, `TodayEngine.swift:231-233`); practice intensity via `practiceRead` (`:54-60`); body 3 → fatigue event, whole body level 2 (`MindsetViews.swift:699-707`); `examOrLongDay` (`TodayEngine.swift:258`) | `REFLECTION_VERY_HARD`, readiness capped (`WorkoutEngine.swift:559,584`); somethingHurt → `mustRecover` (`:659`); exam week `lighterWeek`; twin load (`TwinInputBuilder.swift:40-60`) | Reflection: next day. Fatigue: until answered, or 4 days (`AthleteContext.swift:236,254`) | Reopen the evening; Tell "remembered" removes the fatigue (`TellView.swift:182`) |
| Tell ATHLE | Per proposal (`TellView.swift:661-845`): context events, `PainStore`, `DayStatusStore.schedule`, `BusyDays`, `NoGymDays`, `Competition`, `CompetitionStore`, `PushUpStore`, goals, season | Yes, every proposal (confirm-to-apply) | `TellParser.Proposal` cases (`TellParser.swift:32-37`…) | `context` (`TodayEngine.swift:215,276`), `recent` via `pastLoads` (`:185`), `said`, `painAreas`, status, competitions, goals | Context reasons (`WorkoutEngine.swift:642-655`), told minutes (`:887`, `TodayEngine.swift:324-329`), told equipment (kit `:399-400`), regionDays for the advisor (`GymStore.swift:236-240`) | Exposures 7 days (`AthleteContext.swift:238`), signals today/yesterday; equipment and time until their last day | Tell list "remembered" (3 days for exposures, `AthleteContextStore.swift:83-95`); told workouts in history |
| Health workout follow-up | `health.workoutAnswers` (`HealthWorkoutInbox.swift:16,519-521`); sets added to the `Session` (`:509-516`); cardio log; practice (`:568`) | The check sheet; the session is logged at import before any answer | `WorkoutTagging.Answer`: effort, regions or exercises, activity, distance, hurt | `recent` (`TodayEngine.swift:144-158`), `GymHistory.recoveryOverride` and `legCardio` (`GymStore.swift:207-224`) → `TrainingDay.legCardio`, `setsFull` (`TodayEngine.swift:312-315`); "very hard" → fatigue event (`HealthWorkoutInbox.swift:525-531`); hurt → pain (`:518`) | `HARD_LEG_CARDIO` (`WorkoutEngine.swift:820-823`), advisor recency, `WEEK_SETS_FULL`, comeback (`TodayEngine.swift:289-297`), twin | Session: kept; fatigue 4 days | Pencil → `WorkoutCheckSheet(editing:)`; `save(replacing:)` |
| Logged gym session | `Session` / `SetLog` via `SessionLogger` (`SessionLogger.swift:28,83`) | Each set saved, with Undo | Sets with reps, weight, time, RPE | `recent` (`TodayEngine.swift:174-182`); landings (`:385-393`); `GymHistory` (bests, daysSince, week balance); `gymComeback` | Heavy-legs spacing (`WorkoutEngine.swift:638`), capacity exposure, advisor, stalled anchors, push-up load, twin load | 7 days for `recent`, 6 weeks for history | `SessionEditSheet` (`SessionEditView.swift:8`) |
| Team practice | `PracticeLogStore` `progress.practiceLogs` (`ProgressModels.swift:160-168`); `PracticeSchedule` weekdays, kinds, `PracticeOverride`; `EveningPractice.skipped` | Log sheet, Home card or evening | intensity (rpe or hard), kind, types, tiredMuscles, intent | `practice` (`TodayEngine.swift:250`); `practiceConfirmed` (`:308`); `practiceCovers` (`:304-306`, today only); `recent.practice` | Leg budget, `HARD_PRACTICE_YESTERDAY` (`WorkoutEngine.swift:828`), after-practice rules, conditioning target, `DRY_LAND_TODAY` | 600 logs | Log sheet edit. `types`, `tiredMuscles`, `intent` are stored only |
| Competition result | `CompetitionStore` results and evenings (`CompetitionCoach.swift:132-187`) | Hub form or Tell (confirm) | outcome, score, place, rating 1–5, rpe, played | Not on `TrainingDay` | Twin game load and insights (`TwinInputBuilder.swift:47-60`, `TwinKnowledgeStore.swift:45`); hub focus (`CompetitionCoach.swift:263`). The game date itself drives `gameYesterday` / `twinHoldsLegsAfterGame` | Kept | Hub form |
| Calendar changes | `ScheduleStore.imported` (phone or feed, `CalendarImport.swift:452-487`); games inserted as `Competition` (`CalendarSync.swift:75`); `BusyDays` `schedule.busyDays` (`DayStatus.swift:244-256`); Edit week games (`WeekBendView.swift:144-169`) | Edit week: tap, one-tap undo; calendar import: none | events with kind, cancelled, practice character | `practice` via `hasPractice` (`WorkoutModes.swift:25-30`) and character (`TodayEngine.swift:67-71`); games → `daysToNextGame` (`:208-210`); exam weeks; BusyDays → `todaysPick` nil (`:516`), week placement (`MainTabView.swift:530`) | Game rules (`WorkoutEngine.swift:607-617`), taper, practice rules | BusyDays 14 days back; imports per sync | Edit week; calendar settings |
| Equipment change | Profile `athlete.equipmentAvailable` (`MeView.swift:807`); temporary via Tell context (`TellView.swift:788-791`) | Profile save; Tell confirm | tag sets | kit equipment (`TodayEngine.swift:400`); `context.equipment` | Exercise eligibility, `LIMITED_EQUIPMENT` (`WorkoutEngine.swift:655`) | Profile: kept; Tell: until the last day | Profile; Tell list |
| Declined optional training | `OptionalSessionStore` offers and answers (`OptionalSessionStore.swift:9-40`) | Home question (`HomeView.swift:1410`) | Offer outcomes, answer reason | `optionalPaused` (`TodayEngine.swift:281`) | `OPTIONAL_PAUSED` → rest on a free conditioning day (`WorkoutEngine.swift:759-762`) | `pausedThrough` | Not directly; it lapses |
| Pain reports | `PainStore` `safety.pain` (`DailyLoop.swift:72-76`) from check-in, evening, Health check, live workout, voice, Watch, Tell | Yes (the area picker) | areas + level | `painAreas` = today's report ∪ open follow-up (`PainFilter.swift:173-176`, `TodayEngine.swift:230`); `painReturn` (`:283`) | Pain rules, `PAIN_RETURN`, gate SAFE-PAIN, head → concussion pause everywhere | Until the athlete's own "no pain", then 10 days of return | Only by answering "gone" (by design) |
| Illness reports | `DayStatusStore` sick via Home status sheet (`HomeView.swift:468-472`) or Tell (`TellView.swift:843`); check-in answer (row above) | Sheet / Tell confirm | status + days | `todaysPick` nil when sick (`TodayEngine.swift:515`); `illnessReturnDay` after it ends (`:257`) | Illness return easing; `WeekDevelopment.restricted` (day ≤ 2, `WeekDevelopment.swift:163`) | Status days; return period | Status sheet, Tell "well again" (`TellView.swift:818-819`) |
| Watch | Pain and evening (only when the phone has none) via `PhoneWatchBridge.apply` (`PhoneWatchBridge.swift:58-80`); push-up total (`:53`); check-in into the Watch's own store (`WatchCheckInView.swift:111-122`); live sets in the Watch store (`WatchSessionView.swift:94-276`) | Tap | as the phone | Pain, reflection, push-ups: yes. Watch check-in values: no — the bridge carries no check-in fields. Watch sets: the phone sees the HK workout only (`HealthWorkoutInbox.swift:430`), then asks the check | as their phone twins | as their phone twins | On the phone |
| Voice in a workout | Live state; pain → `PainStore` (`LiveSessionView.swift:1159-1171`) | None (on-device words) | `WorkoutVoiceCommand` (`WorkoutVoice.swift:8-20`) | Lighter, heavier and more sets change only the open set (`LiveSessionView.swift:1105-1128`); pain → `painAreas` | Pain path; logged sets as usual | Session / pain rules | Undo a set; pain only by "gone" |

### Notes on the table

- Told practice through Tell writes both a context exposure and a `PracticeLog` with `went: 0` (`TellView.swift:595-610`).
  `practiceRead` then reads the day's said intensity, not the log (`TodayEngine.swift:59-62`). Correct, but two stores now
  hold the same fact.
- `painAreas`, `soreLegs`, `reflection` and `illnessReturnDay` are set only when `isToday` (`TodayEngine.swift:219-233,257`).
  Days ahead in `PlanStore` are planned without them, by design. They are rebuilt each morning.
- The planner never reads the twin's own inputs directly. It reads steers (`TodayEngine.swift:267`). Steers only ease.
- `PracticeLog.kind` is written by the evening, Tell and the Health check (`MindsetViews.swift:642-645`,
  `TellView.swift:604-608`, `HealthWorkoutInbox.swift:585`). The plan reads `PracticeSchedule.kind(on:)`, today only.

## Gaps and recommended minimal fixes

Status (2026-12-14): 1 and 2 were verified in the code and fixed (see each). 3 was verified as described; whether a bare
mention of sprints should count as a week's speed exposure is left as an expert-review question (it only lowers a
priority on a reported exposure, it never adds load). The rest are leads until verified.

1. **Watch check-in never reaches the phone engine** (safety, recovery). Sleep, energy and soreness answered on the Watch
   stay in the Watch's store (`WatchCheckInView.swift:111-122`). Only pain crosses (`PhoneWatchBridge.swift:44-80`).
   Consequence: the phone plans as if no check-in happened, and readiness stays "normal". Fix: add the five answers to
   `sendToPhone` and submit a `CheckIn` in `apply` when the phone has none for that day, as the reflection already does.
   **Fixed:** the Watch sends sleep, sleep hours, soreness, energy and stress with the pain flag in one transfer
   (`WatchCheckInView.save` → `sendToPhone(checkIn:)`). The phone keeps it in `WatchCheckInInbox` (`safety.watchCheckIns`)
   and `MainTabView` files it as today's `CheckIn` only when the phone has none (on arrival and when the app becomes
   active), then plans again. An older day's entry is dropped. The phone's own check-in always wins.
2. **Check-in "ill: yes" stops at today's gate** (safety). `IllnessStore` is read only by the planning rules
   (`KnowledgeLink.swift:57`). No sick status starts, so there is no illness return and tomorrow plans normally.
   Fix: after "yes", offer the existing day status sheet ("Sick, for how long?"). Never set it silently.
   **Fixed differently (no silent status):** every "yes" morning still holds added training through the gate. The first
   check-in "no" after a "yes" in the 3 days before (an "unsure" is skipped) starts the existing illness return
   (`IllnessCheckIn.endsIllness`, `IllnessStore.set` → `IllnessReturn.markRecovered`), so the next days ease back instead
   of planning normally. Test: `PainSafetyTests.testTheFirstNoAfterAnIllMorningStartsTheReturn`.
3. **Unknown volume becomes level 2** (volume). `TellParser.swift:480` defaults to 2, and `pastLoads` counts any level
   (`AthleteContext.swift:349-365`). A bare "we did sprints" lowers speed priority for a week. Fix: level 0 = not said,
   and `pastLoads` skips capacities at level 0.
4. **Practice landings are uncounted, and a same-day jump report doesn't hold jumps** (volume, safety for jumpers).
   `TodayEngine.swift:385-393`, `AthleteContext.swift:322`. Fix: a `jumpedToday` flag from a level-3 practice jump report,
   read by `kit` like `jumpedYesterday`. No invented contact counts.
5. **Practice log types, tired muscles and intent are stored only** (volume, recovery). `ProgressModels.swift:92,101,106`.
   Fix: a fixed log-type → `ContextQuality` table merged in `recentLoad`. `tiredMuscles` → a fatigue event, as the
   evening's "very tired" does. `intent == "walkthrough"` → `.light` in `practiceRead`.
6. **Dry land counts as conditioning practice whatever it was** (volume). `WorkoutEngine.swift:335`, `SportDemands.swift:122`.
   Fix: balance/technique words → lowRunning. A stated light dry-land day → `.light`, so it leaves the conditioning count.
7. **Track and balance words are missing from Tell reports** (volume). `TellParser.swift:486-501`. Fix: add the words,
   and move the report lists into the server lexicon so they can grow without a build.
8. **WeekDevelopment "confirmed" disagrees with the simulation and is unread** (reporting). App: level-3 sprint report
   today or yesterday only (`WeekDevelopment.swift:168`). Simulation: any sprint report in the week (`Simulation.swift:1612`).
   Power is never confirmed. Fix: derive it from `pastLoads` (7 days, sprint → speed, jump → power). Keep it accounting
   only: confirmed must never lower a priority by itself.
9. **Game results don't reach planning** (competition). Ratings and rpe feed only the twin (`TwinInputBuilder.swift:47-60`).
   That is acceptable as is: the game date already drives the game rules. If anything, a played game's rpe ≥ 8 could set
   a level-3 exposure the next morning, through the same `AthleteContext` path. Low priority.
10. **Watch live sets reach the phone only as a Health workout** (volume). The phone asks the check again, and set detail
    is lost for progression. Fix: send finished Watch sessions' sets with `transferUserInfo`. Larger change; note only.
