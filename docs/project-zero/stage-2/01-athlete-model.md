# Stage 2 · 01 · What ATHLE knows about an athlete

2026-12-22, commit `b480e8a`. Everything here was **read from the code**. Nothing was run on a device; anything inferred beyond the lines cited
is marked *(unverified)*. Builds on [Stage 1](../01-foundational-journeys.md); findings A1–C11 are referenced, not repeated.

**Path rule.** A bare file name means `app/Shared/Sources/`. `Watch/` = `app/ATHLEWatch/Sources/`, `backend/` = `backend/`.

## The answer in short

ATHLE keeps about 90 kinds of athlete information in five places: 12 SwiftData models, about 100 UserDefaults keys, 3 files in the App Group,
3 Keychain items and the server. No component owns the picture. `TodayEngine.trainingDay` (TodayEngine.swift:202) comes closest,
but Recovery, the safety gate, the twin, the widget and the Watch each gather their own.

Five problems matter more than the rest:

1. **An answer, a guess and a sensor reading are stored as the same number.** Nothing says which it is, except for one-tap check-ins.
2. **That one exception is half lost in the backup.** Whole one-tap days survive. The marks per answer are stored in a form the backup can't carry, and taking the server's copy deletes them.
3. **Deleting is uneven.** After "Delete twin" on a signed-in phone, any new twin is erased at every sync. After "Log out" or "Delete account",
   the emergency card, the plan record and the Google Health sign-in stay on the phone.
4. **Pain, illness and head-injury facts leave the phone unsealed**, inside the decision history and the day status, although the privacy policy says pain notes are encrypted.
5. **The injury history is asked and then ignored.** The interview asks "Any injuries in the last two years?". No rule reads the answer.

## How to read the tables

- **Kind**: O observed by a sensor · R reported by the athlete · C calculated · A assumed (a default) · I imported (a calendar, a coach).
- **Sync**: *plain* = readable on our server · *sealed* = encrypted on the phone (`CloudSeal.swift:16`: `mindset`, `safety`, `academyTwin`, `campus`) · *phone* = never leaves it.
- **Deleted by**: LO = Log out and Delete account on this phone (`LocalWipe.wipeData`, LocalWipe.swift:59) · T = Delete twin · C = Reset Campus. Every SwiftData row and UserDefaults key goes with LO unless noted.
- **Need**: yes · weak (little or no use today) · no.

---

## 1. Identity and development

| Field | Type · kind | Source | Stored | Freshness | Used by | See / correct | Sync | Need |
|---|---|---|---|---|---|---|---|---|
| Birth date | Date · R | Age gate, athlete must pick (AgeGateView.swift:29,51) | `Athlete.birthDate` AthleteModels.swift:46 | Never re-asked | Age → stage, jump caps, HR effort (TodayEngine.swift:242,389; WearableLoad.swift:9) | Age shown in Me (MeView.swift:81). **No editor exists** | plain, `profile` doc | yes |
| First name | String? · R | Me (MeView.swift:894) | `displayName` :45 | – | Greeting, Watch, PDF report | yes / yes | phone (CloudSync.swift:379) | yes |
| Gender | asked (OnboardingView.swift:70) | – | **Not stored** (comment :33) | – | nothing | – | – | **no: asked and thrown away** |
| Sport, format | slug · R | Setup | `AthleteSport` :92–96 | – | Everything | yes / yes | plain | yes |
| Position | slug? · R | Setup, optional | :94 | – | Demands, drills, guides | yes / yes | plain | yes |
| Which sport is active | Bool · R | Sport switcher | `isPrimary` :99 | – | Only the active sport shapes training; games of all sports count (MainTabView.swift:542) | yes / yes | plain | yes |
| Season start, end | Date · **A until edited** | `SeasonDefaults` (SetupComponents.swift:34) | :97–98 | No rollover (C6) | Phase → days per week, sets, conditioning | yes / yes, but the screen can't say "never confirmed" | plain | yes |
| Pre-season start | Date? · R | Tell only (TellView.swift:786) | `season.preSeasonStart` SeasonPhase.swift:140 | Ignored once past, never cleared by the year | `PhaseCalculator` :108 | Not shown in the season editor | plain | yes |
| Training experience | enum? · **A = intermediate** | Me only (A3) | `profile.trainingExperience` TrainingExperience.swift:12,21 | No date, never re-asked | Stage, sets, exercise choice, jump caps, progression | yes, "Not set" / yes | plain | yes |
| "Trains under a coach" | Bool · **A = false** | Never asked in setup (SetupFlowView.swift:28,384), Me switch (MeView.swift:570) | `Athlete.trainsUnderCoach` :48 | – | Unlocks coached lifts (ExerciseEligibility.swift:59) | yes / yes | plain | yes |
| Development goals (≤3) | [Struggle] · R | Me, Tell | `profile.struggles` ProgressModels.swift:444 | **No date** | Plan weights (:460), `TodayEngine.goals` :15 | yes / yes | plain | yes |
| Goal and motivation in setup | String | SetupFlowView.swift:19–20 | **Not stored** | – | Preview card only | – | – | no (Stage 1, pattern 1) |
| Season goal, free text | String · R | Interview question `goal` | `AcademyState.intake` AcademyModels.swift:217 | One date for the whole interview (`intakeDoneAt`) | Shown only, no rule reads it | yes / yes | sealed · T | weak |
| Who they are: drive, feedback, teammates, school-night sleep | String · R | Interview | same | same | **Shown only.** Rules read `mistake`, `pressure`, `confidence` (TwinAnalysis.swift:523,551) | yes / yes | sealed · T | weak |
| **Injury history**, free text | String · R | Interview question `injuries` (`content/src/academy/intake.js:95`) | same | same, never re-asked | **Nothing.** Not the exercise filter, the safety gate, the sport's prevention work or the twin | yes / yes | sealed · T | Only if used or honestly labelled. Telling an app about an injury suggests it will act on it |
| Test goal with a date | struct · R | Tests page | `benchmark.goals` Benchmarks.swift:386 | `by` date | Tests page only. **The plan never reads it** | yes / yes | plain | weak |
| Account ID, Pro until | String, Date? | Apple, Google, App Store | :44, :52 | – | Sync, gates | status only | server | yes |
| Graduation year, height, school | R | Pro recruiting PDF | `profile.recruiting` Reports.swift:124 | none | The PDF only | yes / yes | plain | weak: keep on the phone |
| Tracking devices worn | Set · R | Setup | `setup.trackingDevices` TrackingDeviceSetup.swift:11 | none | **Nothing reads it back** | no | phone | no |
| Competitive level (school team, club, elite) | – | – | **does not exist** | | | | | A real gap: volume and maturity are guessed from age alone |
| Maturity, growth, body height for training | – | – | **does not exist** (height only for the PDF) | | | | | Don't collect without professional advice |
| Importance of a competition, end date | – | – | **does not exist** (C4) | | | | | yes, needed |

`TrainingStage` (foundation, development, performance) is calculated from age and experience (WorkoutEngine.swift:493), so an unanswered experience moves the stage too.

## 2. Lifestyle and constraints

| Field | Type · kind | Source | Stored | Freshness | Used by | See / correct | Sync | Need |
|---|---|---|---|---|---|---|---|---|
| Practice weekdays | Set · R | Schedule page, offered from logs (PracticeRoutine.swift:35) | `schedule.practiceWeekdays`, `schedule.isSet` WorkoutModes.swift:7–8 | Never expires, not tied to a season | Week placement, day type | yes / yes | plain | yes |
| Practice kind per weekday, per day | [String:String] · R | Schedule page, evening, Tell | `schedule.practiceKinds`, `…KindOnDay` WorkoutModes.swift:32–33 | per day kept ~80 days | Dry-land rule (MainTabView.swift:559) | yes / yes | **not backed up, erased by a restore** (see E2) | yes |
| Practice times per weekday | A–R | **No screen writes it** (Stage 1); demo only | `schedule.practiceTimes` ProgressModels.swift:297 | – | Load minutes, watch matching, reminders | no | plain | yes, but unreachable |
| Extra practices | R | Schedule page | `schedule.extraPractices` :329 | past ones kept forever | `hasPractice` | yes / yes | plain | yes |
| Practice yes/no that day | R | Check-in, evening, Tell, Home card | `schedule.dayOverrides` DailyLoop.swift:222 | 60 days | `hasPractice` first | indirectly | plain | yes |
| "What's on today?" | R | Check-in, Home | `schedule.dayChoices` DayChoiceStore.swift:7 | 60 days | The engine's first word on the day (TodayEngine.swift:45) | yes / yes | plain | yes |
| "Didn't go" | R | Evening | `mindset.eveningNoPractice` Mindset.swift:238 | 30 days | `practiceRead` :51 | in the evening form | sealed | yes |
| Calendar links | URL · R | Schedule page | `calendar.feeds` CalendarImport.swift:506 | until removed | Games, practices, exams | yes / yes | **plain**, a private team link | yes |
| Calendar contents | I | Download | `calendarCache.v1` :507 | re-read after 3 h (CalendarSync.swift:12); a failed download keeps the old copy with no age shown | same | yes / hide not wired (A8) | phone | yes |
| Exam or busy weeks | [Double] · R | Schedule page, Sunday evening, Tell | `schedule.examWeeks` :508 | 60 days | Two shorter sessions | yes / yes | plain | yes |
| When school ends | R | Schedule page (ScheduleViews.swift:46) | `schedule.schoolEnds` SeasonPrograms.swift:44 | **never expires, also counts in holidays** | "Long day" from 16:30 (:59) | yes / yes | plain | yes |
| Days you can't train | R | Edit week, Tell | `schedule.busyDays` DayStatus.swift:245 | 14 days back | Moves gym days | yes / yes | plain | yes |
| No gym that day | R | Tell only | `schedule.noGymDays` :218 | 14 days back | Kit = bodyweight (TodayEngine.swift:392) | **no list of them** | plain | yes |
| Sick, travel, holiday, head injury | R | Home chip, Safety, Tell | `dayStatus.v1` :60 | end day or "until changed" | Stops or replaces training | yes / yes | **plain, though it holds illness and head injury** | yes |
| The same, told ahead | R | Tell | `dayStatus.planned.v1` :100 | until its last day | same | in the calendar | **not backed up** (missing from CloudSync.swift:28) | yes |
| Free time on a gym day, gym weekdays, days per week | R | Training setup sheet | `plans.custom` PlanCustomization.swift:149 | none | Session length, week shape | yes / yes | plain | yes |
| Minutes today | R | Tell only (C11) | `AthleteContextEvent.minutes` AthleteContext.swift:114 | the day | Gym length (TodayEngine.swift:320) | in Tell / remove | sealed | yes |
| Last gym length picked | **R once, then A forever** | Gym sheet | `gym.lastLength` GymStore.swift:120 | none | Every later gym day (:338) | not shown as a setting | phone | yes, but unclear |
| Usual equipment and spaces | [String] · R | Setup, Me | `Athlete.equipmentAvailable` :49 | none | All exercise choice | yes / yes | plain | yes |
| Equipment for some days | R | Tell | context event | ends by itself | replaces the usual kit (:396) | in Tell / remove | sealed | yes |
| Usual game time | Int · **A = 17:00** | Schedule page | `gameStartMinutes` GameTime.swift:8,10 | none | Fills a game without a time | yes / yes | plain | yes |
| Destination time zone | String · R | Travel page | `travel.timeZone` SeasonPrograms.swift:111 | none | Text on that page only | yes / yes | phone | weak |
| The day's time zone | – | – | **not stored on any record** | | | | | yes (section d) |
| Named training places (home, school gym, club) | – | – | **does not exist**: one kit for everything | | | | | yes, useful |
| Work, family commitments, commute | – | – | **does not exist** | | | | | no need seen |

## 3. Training

| Field | Type · kind | Source | Stored | Freshness | Used by | See / correct | Sync | Need |
|---|---|---|---|---|---|---|---|---|
| Logged workout | `Session` · R | Live workout, Watch | AthleteModels.swift:301 | start time | History, recency, plan | yes / pencil, delete | plain | yes |
| Workout from Health | O, then R | Import (HealthWorkoutInbox.swift:429) | `Session`, `syncedAt` set at once so it never uploads | last 3 days (:158) | same | yes / pencil | phone | yes |
| Told workout | R | Tell | `Session`, also `syncedAt: now` (:319) **and** a context event | – | same | yes / pencil | **phone only: gone on a new phone**, although nothing in it came from Health | yes |
| Sets: reps, weight, seconds, metres, contacts | R | One tap logs the **planned** values | `SetLog` :347 | with the session | Progression, records, twin | yes / yes | plain | yes |
| Which side a set was | String? | **never written** | `SetLog.side` :356 | – | – | – | plain, empty | no today (C9 would need it) |
| Effort 0–10 | Int? · R, **A = 6** (A7), O or C from heart rate, told = 3/5/8 | five sources, one field | `Session.sessionRPE` :305 | – | Strain, leg rest, progression, week load | yes / pencil | plain | yes, with its source |
| Minutes | C or R | Clock; **3 min per set** for one closed by itself (SessionLogger.swift:72) | :306 | – | Load | yes / pencil | plain | yes |
| Kind of session | enum | App | `progress.sessionKinds` ProgressModels.swift:22 | 1500 | "Training done", streaks | colour | plain | yes |
| Health answer: regions, exercises, distance, hurt | R | Workout check | `health.workoutAnswers` HealthWorkoutInbox.swift:16 | no limit | Leg rest, body map | yes / pencil | phone | yes |
| Runs and rides | O | Import | `health.cardioLog.v1` :129 | 6 months | Twin lines | in the twin | phone | yes |
| Game load from a watch | O | Import | `health.gameWorkouts` :70 | no limit | Week load, strain | no | phone | yes |
| Practice log | struct · R, O | Evening, Home card, form, Tell, watch | `progress.practiceLogs` ProgressModels.swift:161 | 600 | Day intensity, week load, twin | yes / yes | **plain, with mood and a free-text note** | yes |
| – its mood, enjoyment, tired muscles, type of session (`intent`) | R | Practice form (ProgressTabView.swift:956–960) | same | – | **read only to refill the form** | yes / yes | plain | **no, or use them** |
| Movement exposure | C | From sets; Tell | not stored: `RecentLoad` (TodayEngine.swift:164), context event :92 | 7 days | Fatigue budget | no | – | yes |
| Weekly sets, push/pull, leg load | C | `GymHistoryBuilder` GymStore.swift:164 | not stored | 7 days | Advisor, caps | partly | – | yes |
| Push-ups | R | Counter, workout sets, Watch | `progress.pushUps`, `…WorkoutSets`, `…WatchTaps` PushUps.swift:87,101,129 | log forever | Upper-body rest | yes / −10 | the first plain, **the other two not backed up** | yes |
| How the body responds (leg recovery days) | C | Twin | not stored (TwinKnowledgeStore.swift:155) | – | Longer leg rest | yes / hide | – | yes |
| Stalled lifts | C | GymStore.swift:252 | not stored | 6 weeks | Swaps the anchor | in words | – | yes |
| Familiarity with an exercise | – | – | **does not exist**: a first-time exercise is treated like a known one, except the library's fixed difficulty | | | | | yes |
| Good-technique confirmation | – | – | **does not exist** ("good technique" is only in the wording of *Experienced*) | | | | | professional question |
| Test results | R, O (jump video) | Tests | `benchmark.results` Benchmarks.swift:432 | best per day only (:445) | Twin, records | yes / delete | plain | yes |
| Own performances | R | Twin | `AcademyState.performances` | dated | Records | yes / yes | sealed · T | yes |
| Competitions | R, I | Hub, Edit week, Tell, calendar | `Competition` AthleteModels.swift:119 | date; midnight = "time unknown" (CompetitionViews.swift:642) | Taper, legs, eve rules | yes / yes | plain, **with the note** (opponent, place) | yes |
| Results, own rating, minutes played | R | Hub, evening | `mindset.competitionResults`, `mindset.gameEvenings` CompetitionCoach.swift:128,158 | per game | Best-games lines, load | yes / yes | sealed | yes |
| Own chance of winning | Int · R | Slider at 50 (CompetitionViews.swift:22,268) | `progress.competitionOutlooks` :130 | per game | **Shown on the same card only** | yes / yes | plain | weak |
| Exposure to matches: minutes over a season | – | – | **does not exist** as a number | | | | | yes, later |

## 4. Recovery and wellbeing

| Field | Type · kind | Source | Stored | Freshness | Used by | See / correct | Sync | Need |
|---|---|---|---|---|---|---|---|---|
| Sleep last night, watch | Double · O | Health, Google | `sleep.measured` GymStore.swift:7 | 120 nights | Readiness, progression, twin, Recovery % | yes / **no** | phone | yes |
| Sleep last night, answered | Double? · R (or O copied in) | Check-in | `CheckIn.sleepHours` :151 | the day | same, by different rules (section b) | today only | **plain** (policy says so) | yes |
| Falling-asleep time, steps | O | Health | `sleep.bedtime`, `health.steps.daily` GymStore.swift:85–86 | 120 days | Twin lines only | in the twin | phone | yes |
| Sleep stages, waking up | O | Health | not stored (snapshot in memory) | 14 nights | Health page only | yes | phone | shown, not used |
| Resting heart rate, HRV, breathing, wrist temperature | O | Health, Google | `health.heart.*`, `health.night.*` HeartStore.swift:9–13 | 100 days, per device | Check-in question, Recovery %, twin steer | yes / no | phone | yes |
| Energy, VO2 max, blood oxygen, body weight and others | O | Health (HealthMetric.swift:31–35) | not stored | on opening | Health page only | yes | phone | **weak: permission is asked for all 17** (HealthKitManager.swift:51) |
| Sleep quality, energy, soreness, mood | Int 1–5 · R, sometimes A or O | Check-in, Watch, one tap | `CheckIn` :150–155 | the day; no expiry needed | Readiness, z-score, twin | list (MeView.swift:924) / **only today can be changed; no day can be deleted** | **plain**, one row a day | yes |
| Which of them were assumed | R–A | App | `safety.oneTapDays`, `safety.assumedItems` DailyLoop.swift:334,340 | 120 days | Leaves guesses out of patterns | "usual" marker | the first sealed, **the second never backed up** | yes, essential |
| Where it is sore | [String] | **never written on the phone or the Watch** | `CheckIn.sorenessAreas` :153 | – | nothing | – | plain, empty | no today |
| Readiness band and z | C | `ReadinessEngine` | `CheckIn.readinessBand`, `readinessZ` | fixed on the day, never recalculated | Recovery %, coach board, parent page | words | **plain** | yes |
| Recovery %, strain, muscle readiness | C | BodyScoresViews.swift:21 | not stored, **no history** | now | Display only (C1) | yes / – | phone, Watch | – |
| Pain: areas, level | R | Check-in, evening, workout, Watch, Tell | `safety.pain` DailyLoop.swift:73 | 60 reports; open until said gone | Overrides everything | Safety, check-in / yes | sealed. **Copied in plain into the decision history (E1)** and, if switched on, to the team | yes |
| Pain said gone | R | Check-in | `safety.painResolved`, `…Areas`, `…Cleared` :93,120,141 | 30–60 | Ten-day return | – | sealed | yes |
| Illness answer | enum? · R | Check-in | `safety.illness` KnowledgeLink.swift:31 | 60 | Gate, return | the day | sealed, copied in plain (E1) | yes |
| End of the last illness | C | App | `dayStatus.lastSickEnd` SeasonPrograms.swift:9 | 5 days | Return after illness | in words | not backed up | yes |
| Concussion step | Int · **A = 1** | Safety Center | `safety.concussionStep` Safety.swift:116 | no date of the step | Text | yes / yes | sealed | yes, with a date |
| Tired regions, practice character | events · R | Tell, evening, check-in | `safety.athleteContext` AthleteContextStore.swift:9 | 4 days without word, 7 days for exposures | Leg and upper budget | Tell list / remove | sealed | yes |
| Evening: how hard, body, went well, to improve, learned | R | Evening | `mindset.reflections` Mindset.swift:69 | 120 | Next day, twin, Campus picks | yes / yes (reopen that day) | sealed | yes |
| "Low energy" warning put off | Double | Home | `safety.lowEnergySnoozedUntil` Safety.swift:36 | 7 days | Hides the card | – | sealed | yes |
| Emergency card: allergies, medicines, contacts | R | Me | `emergency-card.json`, App Group, LifeFeatures.swift:38 | **no "last checked" date** | Helpers, Watch, widget | yes / yes | phone and Watch. **LO does not delete it** | yes |
| Why a health value is missing (no watch, no permission, watch not worn) | – | – | **does not exist** as a state: missing is just missing | | | | | yes |
| Menstrual cycle, hydration, weight goal, diagnosis | – | – | **does not exist**, rightly. Temperature shifts from a cycle are still read as a body sign (C3) | | | | | explain, don't collect |

## 5. Preferences and behaviour

| Field | Kind | Stored | Used by | Comment |
|---|---|---|---|---|
| Own version of a workout | R | `plans.custom`, slot → workout | Replaces the engine's session, **also when the engine would have built something lighter** (TodayEngine.swift:477,543) | plain |
| Own and shared workouts | R | `plans.myWorkouts` | Library | plain, 50 |
| "New plan" | R | `plans.variant` MainTabView.swift:462 | Seed only. Why they wanted another plan isn't asked | plain |
| Preferred or disliked exercises | – | **does not exist** | | Even "skip" and "swap" leave no trace |
| Repeated substitutions | – | **does not exist**: `swap(to:)` LiveSessionView.swift:1121 changes the open workout; which exercise was replaced isn't written anywhere | | Known responsibly for free (section f) |
| Skipped exercises, sessions stopped early | – | **does not exist** | | A logged workout has no link to its plan: `Session.plannedSession` is never set, because no `PlannedSession` is ever created |
| Extra sessions not done, and why | R, C | `schedule.optionalOffers`, `…Answers` OptionalSessionStore.swift:9 | Pauses offers | The best example in the app of learning from behaviour: counts, asks once, explains |
| Usual check-in time | O | `reminders.checkInMoments` ReminderTiming.swift:72 | Reminder time | phone, 60 days |
| "Is practice on Tuesday?" declined | R | `schedule.routineDeclinedUntil` PracticeCards.swift:7 | 6 weeks of quiet | a Date: **not backed up** |
| Recurring schedule conflicts (every Thursday "can't train") | – | **does not exist** | | `busyDays` is kept 14 days, so the pattern is thrown away |
| Mental skills that helped | R | `mindset.skillFeedback` MentalSkills.swift:94 | Hides those that didn't | sealed |
| Reset word, pre-game routines | R, O | `mindset.cueWord`, `mindset.routines` | The routine; the weekly count is not read by a rule | sealed |
| Season review | R | `mindset.seasonReviews` SeasonReview.swift:19 | **Shown only: "too many sessions" never reaches the next plan** | sealed |
| Campus: learned, reviews, last lesson, guides | O | `campus.*` | Campus, day completion | sealed · C |
| "Not true for me" on a twin line | R | `AcademyState.knowledgeHidden` | Hides it; stops leg rest only (B7) | sealed · T |
| Units, language, dark mode | R | `weightUnit`, `ui.*` | Display | `Athlete.unitSystem` is separate and unused (section a) |
| App use counts | O | `usage.counts` UsageCounts.swift:7 | Shared only if the athlete sends them | phone |
| Decision history | C | `progress.decisionTraces` KnowledgeSystem.swift:333 | "How ATHLE decides", export | **plain (E1)** |

## 6. What the server holds

`Athlete` (birth date, coach flag, equipment, Apple token), one `CheckIn` a day, `Session` + `SetLog`, and `SyncedState` documents: `profile`, `sports`,
`competitions`, `skillBlocks`, `summary`, `settings.*`. Also teams, `HealthNote` (only while sharing is on, `backend/src/routes/teams.js:236`), `RtpEntry`, parent email and link,
consent request, shared workouts, push tokens (`backend/prisma/schema.prisma:34–430`). `SkillBlock` rows can rebuild a skill plan from its seed.

---

## (a) Stored but never read, read but never written, collected without need

**Written, never read by a rule or a screen (beyond refilling its own form)**

- `setup.trackingDevices`. Setup asks and the answer goes nowhere (SetupFlowView.swift:300 is the only use).
- `PracticeLog.mood`, `enjoyment`, `tiredMuscles`, `intent`. The form asks for tired muscles while the plan has a proper place for exactly that (`AthleteContextEvent`).
- Interview answers `injuries`, `drive`, `feedback`, `teammates`, `sleep`, `goal`: shown back, never used. For most that may be fine if the screen says so. For injuries it isn't: either it leads to a clear next step ("ask your trainer before heavy landing work") or the question should go. What it may change in training needs a professional.
- `Athlete.unitSystem` (saved and synced; display reads `weightUnit`, DistanceUnits.swift:14).
- `Session.healthKitWorkoutId` is used, but `Competition.isHome` only decorates.

**Read or modelled, never written**

- `calendar.hiddenGames` (A8) · `schedule.practiceTimes` outside demo data · `CheckIn.sorenessAreas` · `SetLog.side`.
- Four SwiftData models: `Plan`, `PlannedSession`, `PlannedItem`, `CoachReport` are never created. The real plan is `plan-record.json`. The comment that the server has the same fields is out of date.

**Collected without need**

- Gender in the first question after "Get started". The page says it changes nothing, and the code forbids storing it. It costs trust and a screen.
- Setup goal and motivation (Stage 1).
- Health permission for all 17 measurements, when the plan and twin use sleep, resting heart rate, HRV, breathing, wrist temperature, steps and workouts. Body weight and energy are shown only on a page. Splitting the request would match the product rule.
- `profile.recruiting` on our server: it is only printed on the phone.

## E1 and E2: two defects that decide whether the data can be trusted

**E1 · Health facts in the unsealed decision history.** `DecisionTraceStore.record` writes pain areas and level, illness and head injury into `inputs`
(KnowledgeLink.swift:110–113). The key starts with `progress.`, which is not a sealed group (CloudSync.swift:34, CloudSeal.swift:16), and Home records it on every opening
(HomeView.swift:425). The privacy policy says pain notes are "encrypted on your phone before they are backed up" (`backend/src/routes/legal.js`, "Your private notes").
Also in plain: `dayStatus.v1` (sick, head injury), practice mood and free-text notes, and practice effort and minutes that came from a watch when the athlete says "that was my practice"
(HealthWorkoutInbox.swift:575), where the policy says only hours slept leave the phone.

**E2 · The backup can't carry dictionaries or dates.** `CloudSync.SettingValue` handles text, numbers, lists and data blobs (CloudSync.swift:300–320). Other values are skipped on
the way up. On the way down, `applySettings` removes every key of the group that the server copy lacks (:501–503). So these are never backed up **and are deleted** whenever this phone takes
a newer copy: a second phone, a restore, signing in again.

| Lost | Consequence |
|---|---|
| `safety.assumedItems` | Answers filled in as "your usual" turn into real answers: they enter the usual, the low-energy check and the twin's patterns |
| `schedule.practiceKinds`, `practiceKindOnDay` | A dry-land day becomes the sport's first kind ("On snow"), and the plan changes |
| `progress.pushUpWorkoutSets`, `pushUpWatchTaps` | Push-ups can be counted twice, or an undo does nothing |
| `schedule.routineDeclinedUntil` | A declined offer returns |

A test already documents this for Campus as a "known gap" (`CampusSyncBaselineTests.testKnownGapReopenedLessonMarksAreNotBackedUpAndAreErased`). The training and safety groups have the same fault and no test.
Smallest fix: encode these five as data, and never delete a local key the format can't express.

## (b) The same fact, held in several places

| Fact | Held in | Who wins | Where they disagree |
|---|---|---|---|
| **Practice today** | day choice · evening "didn't go" · practice log · override · extra practice · calendar · weekday · context event | Intensity: day choice → log → skipped → schedule (TodayEngine.swift:41–73). Yes/no: override → extra → calendar → weekday (WorkoutModes.swift:25) | Two functions with two orders. `practiceRead` lets the day choice beat a log; `hasPractice` never looks at the log. 30 call sites in 14 files use `hasPractice` directly |
| **How hard practice was** | evening `hardness` · log `rpe` · log `hard` · day choice · context event · calendar title | that order (TodayEngine.swift:54–72) | **"Went · hard" on Home is ignored by the planner.** The card saves `hard: 4, went: 0` (PracticeCards.swift:20) and the planner accepts `hard` only when `went > 0` (:59). The day counts as "normal, not reported". The same happens when the practice form is saved with a picked effort but no "how it went". The twin does use the 4 |
| **Game today** | day choice · `Competition` | The engine: day choice first (:82). Everything else: `Competition` only | Say "Game" in the check-in without adding one: no workout, but the widget, Watch, safety gate and demanding-day count see no game (WidgetSnapshot.swift:99, WatchPayload.swift:237, KnowledgeLink.swift:71, TodayEngine.swift:100). Remove "Game" from today's answer: the reverse |
| **Sleep last night** | `CheckIn.sleepHours` · `sleep.measured` · a live Health read | Readiness and Recovery %: the watch (ReadinessRule.swift:99, BodyScoresViews.swift:79). Twin steers: **the athlete**, when they differ by more than 45 min (TwinInputBuilder.swift:78). Twin knowledge: the watch again (TwinKnowledge.swift:243). Trends and report: check-in only | A watch that died at 2 a.m.: the athlete answers "8–9 h". The twin's plan steer believes them, readiness says "Your watch measured 3h", and the twin's sleep line shows 3 h |
| **Effort** | `sessionRPE`, `WorkoutTagging.Answer.rating`, `PracticeLog.rpe` / `hard`, `GameEvening.rpe`, `gameWorkouts`, evening hardness | each reader its own | Six different stand-ins for "not rated" (section c) |
| **Goals** | `profile.struggles` · interview `goal` · `benchmark.goals` · season review "next" · setup goal (discarded) | only the first changes training | An athlete can write "jump higher" in three places and change nothing |
| **Session length** | today's gym pick · last gym pick · free minutes · Tell minutes · advisor · 60 min for the week plan | GymStore.swift:338, TodayEngine.swift:256,320, MainTabView.swift:500 | One 90-minute pick becomes the default for every later gym day, without saying so |
| **Equipment** | usual kit · days without gym · travel · told kit | told kit → travel/no gym → usual (TodayEngine.swift:392–396) | Clear order. But `modeContext` (:569) and the week generator (MainTabView.swift:497) read only the usual kit |
| **Experience** | setting · stage · "coach" switch · first sessions back · (sessions logged) | the setting | 200 logged sessions never question "Not set" |
| **Workout told in Tell** | a session **and** a context event | counted once by hand-written rules (GymStore.swift:236) | Deleting the session also removes the event (AthleteContextStore.swift:103). Removing the event in Tell leaves the session |
| **Illness** | day status · illness answer · end-of-illness date | gate takes both | "Yes, ill" in the check-in doesn't set the day to sick |
| **How ready am I** | band · readiness word · Recovery % · muscle readiness | see C1 | different inputs, different age of data |

Also: Trends still compares the last 7 days with the 28-day average and says "Your training load is up 40% on your four-week average — that's a big jump" (LoadCalculator.swift:26–54, shown at TrendsViews.swift:195). That is the acute-to-chronic comparison rule A28 says never to compute or show, and it counts gym sessions only, not practice or games.

## (c) Defaults that look like answers

The pattern to copy exists: `schedule.isSet`, `TrainingExperience.saved == nil`, results forms that start empty, one-tap marks. The list below is where it is missing.

**Changes training today**

| Default | Where | Why it can't be told apart |
|---|---|---|
| **Watch check-in**: mood is **copied from the last check-in** (else 2), energy comes **from the heart rate**, sleep quality from hours | Watch/WatchCheckInView.swift:112–121 | Filed as a normal check-in (PhoneWatchBridge.swift:182) without a mark. Only soreness and pain were asked. The phone's own rule forbids both: never a guess from the heart, never from hours |
| Effort 6 on the phone (A7) **and on the Watch** | LiveSessionView.swift:57, Watch/WatchSessionView.swift:36 | On the phone it can also silently change to a heart-rate estimate (:283). All saved as the athlete's rating |
| Effort from heart rate on an imported workout | HealthWorkoutInbox.swift:429 | Same field as a rating. "Answered" is known only through a second store that stays on the phone |
| Told workout with no effort word → 5; practice with no word → level 2 | HealthWorkoutInbox.swift:271, TellParser.swift:526,600 | Saved as `sessionRPE` and as context |
| First check-ins, or fewer than three in 14 days: sleep quality, soreness, mood **start as the last answer**, energy as a heart-rate guess; Next confirms | CheckInCard.swift:466–483 | Counts as answered (:391). CLAUDE.md says nothing is preset |
| Experience → intermediate (A3); coach → false; season dates → the sport's usual | TrainingExperience.swift:21, SetupFlowView.swift:384,342 | Coach and season keep no "confirmed" state at all |
| Equipment empty | SetupFlowView.swift:383 | "I have nothing" and "I pressed Continue" are the same empty list, and Me says "Bodyweight only" |
| No practice days | WorkoutModes.swift:12 | The engine gets `practice = nil` for "none" and for "never asked" (B3). The gate notes `schedule_not_set` (KnowledgeSystem.swift:276) but nothing acts on it. **A school calendar alone counts as "schedule known"** (WorkoutModes.swift:21) |
| Practice form: hard 3 of 5, 90 min | ProgressTabView.swift:733,737 | Because of the preset, the planner must distrust `hard`, which is why real answers get lost (section b) |
| Position empty | AthleteModels.swift:94 | "No fixed position" = "skipped" |
| One tap logs the planned reps and weight | LiveSessionView.swift:1209 | A planned set and a performed set are the same. Progression reads it as success |

**Changes a number the athlete sees**

| Default | Where |
|---|---|
| Unrated effort counts as **4** (strain), **5** (week load, trends, body map), **7** (progression), **8** (games), **0** (was the leg day hard?) | BodyScores.swift:138 · TwinAnalysis.swift:590, LoadCalculator.swift:21, MuscleTrainingViews.swift:17 · ProgressionEngine.swift:51 · TwinAnalysis.swift:592 · GymStore.swift:226 |
| Every game with no word counts as **60 min at 8**, also one nobody played | TwinAnalysis.swift:591–594 |
| Practice without minutes = 90 | TwinAnalysis.swift:56,591 |
| A forgotten open workout is closed at 3 min per set, without a mark | SessionLogger.swift:72 |
| Unanswered Health workout: guessed regions light the body map | HealthWorkoutInbox.swift:226 |
| Muscles never trained = "1, ready" (B4) | BodyScores.swift:186 |
| Two-kind sports: the first kind is shown as **selected** although never chosen | ScheduleViews.swift:256 |
| Games from Tell and Edit week = Home; own chance = 50 % until moved; game time 17:00 | TellView.swift:732, CompetitionViews.swift:22, GameTime.swift:10 |

**Safety**

| Default | Where |
|---|---|
| Pain without a level = "quite a bit" from Tell and the Watch, "a little" in one check-in fallback | TellView.swift:737, PhoneWatchBridge.swift:79, CheckInCard.swift:712 |
| Pain on the Watch without a place = "somewhere else" | PhoneWatchBridge.swift:76 |
| Concussion step unset = step 1 | Safety.swift:120 |

The careful direction is right here; the record should still say "level not said".

## (d) Days, weeks and time zones

| Day rule | Used by |
|---|---|
| Text key `YYYY-MM-DD` from the phone's current calendar (`DayKey.of`, ProgressModels.swift:341; three copies: Mindset.swift:73, PushUps.swift:73, CampusExtras.swift:66) | Practice, pain, illness, day choices, measured sleep, one-tap marks, push-ups, reflections |
| An instant (midnight in the zone of that moment) compared with `isDate(inSameDayAs:)` | `CheckIn.date`, `Competition.date`, day status, context events, seasons, exam weeks |
| Until 05:00 it is still yesterday | The evening reflection only (MindsetViews.swift:176) |
| A night = 18:00 to noon, named by its morning | Sleep, heart signs |
| UTC day | The parent page (`backend/src/routes/parent.js`) |
| Week starts by region setting | Plan, widget, exam weeks (MainTabView.swift:484, WidgetSnapshot.swift:84, CalendarImport.swift:556) |
| Week starts Monday | Week strip, calendar, week review, push-ups, Campus (HomeView.swift:1185, ProgressTabView.swift:190) |

What follows, read and **not run**:

1. **Instants move when the athlete flies west; keys don't.** A check-in saved at midnight in Berlin is 18:00 the day before in New York. Its "assumed" mark (a key) no longer matches, so assumed answers count as real. A check-in still waiting to upload is sent with the new zone's day (APIClient.swift:281,307) and would replace the day before on the server, which keeps one row a day.
2. **A game without a time is stored as midnight.** After the same flight it is the previous evening, on the wrong day, and looks like a game with a known time (HealthWorkoutInbox.swift:93).
3. **Exam weeks are matched by the exact second of the week's start** (CalendarImport.swift:561). Another zone or another first weekday, and the mark is gone.
4. **In the US the plan's week is Sunday to Saturday, the strip shows Monday to Sunday.** Counts taken from the plan's week can then cover other days than the strip *(on-screen effect unverified)*.
5. Keys use the phone's calendar system. With a Buddhist or Japanese calendar the year is written as 2569 or 8, also in uploads.
6. No refresh at midnight or on a zone change, except the push-up card (PushUpViews.swift:90). The rest waits for the next app opening *(effect on an app left open overnight unverified)*.
7. **The five-week lighter cycle is counted from `Athlete.createdAt`** (TodayEngine.swift:314). Signing in on a new phone creates the row with today's date (OnboardingView.swift:303), though the server sends the original. The lighter week moves, and two phones of one athlete can disagree.

One rule would settle most of it: store `day` as a key plus the time zone it was said in, and use instants only for things that happened at a moment.

## (e) What deleting really deletes

| Action | Removes | Leaves behind |
|---|---|---|
| **Delete twin** (CloudSync.swift:586) | `academyTwin.state.v3` here and on the server: interview, reads, performances, hidden lines, first-seen dates, letter | Everything the twin was built from (the dialog says so). The page **writes a new state at once**: `reload()` calls `noteFirstSeen` (AcademyHomeView.swift:362), so the portrait is back immediately and "Delete twin" with it. Calculated steers keep running |
| **…and afterwards, signed in** | **Any new twin is deleted at every sync.** The marker `deleted.academyTwin` stays on the server and nothing removes it. While no new twin is on the server, `sync` deletes the local one *before* exporting it (CloudSync.swift:94–97), so it never gets there. A repeated interview, new performances and "not true for me" answers are lost each time the app comes to the front or goes back | Read, not run. No test covers the marker. The mirror image of the Campus reset problem (#24): that one brings data back, this one never lets it return |
| **Reset Campus** (:566) | `campus.*` here and the server copy | See #24 for other phones |
| **Log out** | All rows, all settings, the session token, the widget snapshot, reminders | **`emergency-card.json`** (allergies, medicines, a parent's phone) · **`plan-record.json`** with private reasons, also in memory as `PlanStore.shared` · **the Google Health sign-in** in the Keychain: `disconnect()` isn't called, so if Google was connected, the next athlete on this phone gets the previous one's sleep and heart data (GoogleHealthSync.swift:17,141) · the backup key (by design) · on the **Watch** `watch-today.json` with the emergency card, body values and **session token** (WatchPayload.swift:192), plus the Watch's own rows · workouts written to Apple Health |
| **Log out, what is lost without a word** | Told workouts, Health answers, runs, heart and sleep history, planned sick days, the last gym length. The dialog says "get it all back" (MeView.swift:330) | |
| **Delete account** | Server rows by cascade, reports, partner sessions, web logins (`backend/src/lib/accountDeletion.js:22–27`), then the same wipe as Log out | The same leftovers on the phone and Watch. The policy says it "removes the copy on your device" |
| **Delete one workout** (SessionHistoryView.swift:90) | The session, its sets, the server copy if online (best effort), the told event | Its push-ups stay in the counter (`removeWorkoutSet` is called for undo, edit and discard, not here), so upper-body rest stays. Its answer, kind and run entry stay as unused remains |
| **Remove one check-in** | **Not possible.** Only today's can be answered again | Bands stored on later days were calculated with it and are never recalculated |
| **Correct an old answer** | A set, effort, a practice, a game rating: yes | Later `readinessZ` values, stored decision history |
| **Delete a competition** | From the hub also its result (`CompetitionStore.forget`, CompetitionViews.swift:38) | From Edit week, Tell, a calendar sync or removing a sport the result, rating and notes stay behind as orphans (WeekBendView.swift:152, TellView.swift:845, CalendarSync.swift:64, SportsViews.swift:290) |
| **Hide a twin line** | The line | The steer (B7). The plan's cached twin decisions don't look at hidden lines (TodayEngine.swift:348) |

**Export.** "Everything you've logged, in a file you own" (MeView.swift:1059) contains sport, check-ins **without sleep hours**, workouts, game dates, decisions and pain. It leaves out profile, seasons, practice logs, reflections, results, tests, push-ups, goals, the interview, own workouts, context and schedule. The policy promises export of "your data".

## (f) What ATHLE could know responsibly that it does not use today

Already on the phone, no new question, no new permission. Ordered by value for the athlete.

| It could know | From | Responsible use | Limit |
|---|---|---|---|
| Practice was hard, when told with one tap | Home card | Lighter legs the next day | Repairs a lost answer, not a new idea |
| Which exercises get swapped, and for what | `swap(to:)`, once written down | After three times: "Use split squats instead from now on?" | Ask, never decide. A swap can mean pain or no equipment |
| Which weekday never works | `busyDays`, kept 14 days today | "Thursdays have been off three times. Plan without them?" | Same offer pattern as practice days |
| Real training experience | Months of logged sets | "You've trained 6 months here. Is 'Some experience' right?" | Suggest upwards only by asking. Outside training is unknown |
| Days since each lift | `SetLog` dates | Restart lower after a gap (A6) | Already loaded in `prefill()` |
| Planned against done | `PlanRecord` and `Session`, linked | Session length that fits real life, no guilt | Never a score for sticking to it |
| Real session length | `Session.minutes` against the plan | Better time estimates | Interrupted ones are distorted (C8) |
| Tired muscles after practice | `PracticeLog.tiredMuscles` | Same path as Tell's tired legs | Or stop asking |
| "Too many sessions" | Season review | Offer fewer gym days next season | Ask |
| Match minutes in a tight period | `GameEvening.played`, watch minutes | Say "three games in eight days" plainly | No injury claim, no ratio |
| Seasons compared with themselves | Tests, lifts, phases | "Your jump: this pre-season against last" | Needs dates kept, declines shown too |
| Injury history | Interview | Ask once whether it still matters, then point to the sport's prevention work and a trainer | No diagnosis, no automatic clearance or ban without professional review |
| Whether the watch was worn | Gaps in `sleep.measured` and heart days | "No sleep data for three nights" instead of silence | Missing is unknown, not bad |
| Who recorded a value | `sessionRPE` source, sleep source | Say "from your watch" next to a number | Precondition for the rest |

Not recommended although possible: illness hints from heart data, injury risk, predictions of results, conclusions from cycle-like temperature patterns, or comparing athletes.

## (g) Options for one coherent, versioned athlete state

The problem isn't storage size. An active athlete's settings are small enough for documents of at most 512 KB (`backend/src/routes/state.js:9`). The problems are: no origin per value, no shared order of precedence, and four hand-written cache keys (TodayEngine.swift:348 and :413, GymStore.swift:168, TwinKnowledgeStore.swift:26) that must list every input. Some miss edits: the twin's plan key counts tests and nights instead of reading them.

| | 1 · Origin per value | 2 · One read-only snapshot | 3 · Event log |
|---|---|---|---|
| Idea | `Known<T>`: `answered(value, when)`, `measured(value, source, when)`, `assumed(value, rule)`, `unknown` | `AthleteSnapshot.make(facts, day)` resolves every conflict once; the plan, gate, twin, scores, widget and Watch read it | Everything said or measured is appended; state is calculated from it |
| Solves | Section c, wording such as "you said" | Section b, the caches, part of d; every screen agrees; one place to test | History, corrections, "why did it change" |
| Doesn't solve | Which of two sources wins | An origin that was never stored | Deletion gets harder, not easier |
| Against today's code | Experience, coach, season, equipment, effort, practice effort and check-in items are bare values; only one-tap days are marked | `trainingDay` is most of it, but in app code and not used by the gate, scores, widget or Watch | `AthleteContext` is already a small, working event log with expiry, replacement and removal |
| Migration | New optional fields beside the old ones. Old values read as "origin unknown". One optional column for effort's source on the server, or a phone-only side table | **No data migration.** Move the reads: `athlete.competitions` 50 places in 24 files, `hasPractice` 30 in 14, today's check-in 30 in 13, day status 36 in 18. Can go one reader at a time with old and new compared in tests | Every writer (about 100 keys), sync merge per event, sealing, compaction, and a real delete across phones |
| Risk | Low, spread over many files | Low to medium: decisions change wherever two readers disagreed. That is the point, and must be listed | High |
| Verdict | Do it for about ten fields | **Do it first** | Not justified. Extend `AthleteContext` where history matters |

### Recommendation

**Option 2 as the frame, option 1 inside it for the few values that steer training, no new database.**

```
stores (as today) → facts gathered once → AthleteSnapshot(version, day, timeZone) → TrainingDay · safety gate · twin · scores · widget · Watch
```

- Foundation only, so the harness, the simulator and the app use the same resolver. Today the simulator has to mirror the app's glue by hand, which is why Stage 1's defects stayed invisible.
- Each contested fact has one function with a written order: *the athlete's latest word about that day → measured → planned → usual → unknown*. "Unknown" is a result the engine must handle.
- `version` is the format; a hash of the contents replaces the four cache keys and lets a decision record say which snapshot it used, without copying health facts into it (fixes E1's cause).
- The snapshot is never synced. Only its sources are.

**Order of work**, each step useful alone:

1. Repairs that need no new structure: E1 (seal or stop storing), E2 (dictionaries), the twin marker, the wipe leftovers, "Went · hard". Each with a failing test first.
2. Snapshot with practice, game and sleep, the three facts with the most sources. Compare it with today's readers in the simulator and list every changed day before switching.
3. Origin for effort, check-in items, experience, coach, season and equipment. The Watch check-in stops filling gaps.
4. Day key plus time zone for new records. Old ones stay as they are.
5. Later, only if a feature needs it: a link from a workout to its plan, and swap events.

**Alternative if time is short**: steps 1 and 3 only. The screens would become honest, but could still disagree with each other.

## What needs a person

- **Jacob**: the Trends load sentence against rule A28. Is "the athlete's word beats the watch" right for sleep? Should told workouts be backed up? Is plain storage of check-in scores still wanted, given that pain is sealed (coaches and the parent page need the band)? How long may the decision history hold health facts?
- **Dominik**: remove the gender and goal questions from setup, or give them a use? Which of the unused practice questions stay? Should the injury question stay before it leads to anything?
- **Privacy review**: E1, the leftovers after deletion, and the export promise.

## Limits of this map

Read at one commit; simulated and real devices were not used. The time-zone effects, the twin deletion loop and the Google leftover follow from the code and need a test each before they are called confirmed.
Campus lesson content, coach-side screens, billing and the admin panel were left out unless they hold athlete data. Another session was editing production files while this was written; those changes are not included.
