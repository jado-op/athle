# The 33 bugs of issue #44, checked one by one

Checked on 2 January 2027 at `376c191c` (`claude/project-2c-native-living-week`). **All 33 bugs exist; one of the two open picture questions (N041) is confirmed, the other (BT07) still needs a picture.** In nine cases the report's cause, size or suggested fix needed correcting (3, 4, 6, 8, 9, 19, 21, 30, 31). Four are corrected on `task/technical-excellence-app` (3, 4, 9, 19), 33 on the server branch `task/backend-reliability`, one has a written proposal (5), the rest are for Dominik's session. Seven product-side bugs have a test that fails today, in [regression-tests](regression-tests). Nothing here was tried on an iPhone or a Watch, and no SwiftUI or SwiftData file was compiled: CI and a real device still have to confirm the four corrections.

**Proof:** *test* = a test that ran and failed on today's code. *mirror* = the same, but the view's line had to be copied into the test because the view can't run outside Xcode. *read* = followed in the code only. *render* = seen in a picture made from the code.

**Owner:** J = Jacob's technical side. D = Dominik's product side. *+ safety OK* = the wording or the gate needs Jacob's recorded OK first.

**Other branches:** 17 remote branches were compared. `fix/campus2`, `fix/progress`, `fix/misc`, `fix/safetyrel`, `claude/ux-fixes` and the `project-2a` / `2b` branches hold nothing that isn't already here. Only `fix/checkin2` has open work (5 commits, marked "paused, not reviewed"); `master` has server work only and fixes none of these.

| # | Bug | Exists | Proof | Severity | Owner | Other branch | Status |
|---|---|---|---|---|---|---|---|
| 1 | Watch starts a workout without the pain and illness questions | yes | read | high | D + safety OK | `fix/checkin2` has a page for it, unreviewed | open |
| 2 | "Head" tapped by mistake only clears with "A doctor has cleared me" | yes | read | high | D + safety OK | no | open |
| 3 | Watch workout doesn't reach the iPhone | yes | read, test for the filing rule | high | J | no | corrected, not compiled |
| 4 | Push-up corrections on the Watch don't count | yes | test | medium | J | no | corrected, Watch part not compiled |
| 5 | Games without a time change day when travelling | yes | test | high | J (storage) + D (form) | no | proposal below |
| 6 | US phones: "Exams next week" on a Sunday | yes | mirror | medium | D | no | failing test |
| 7 | Tell ATHLE reads departure and dates as kick-off | yes | test | high | D | no | failing test |
| 8 | First evening "harder than usual", plan "adjusted" | yes | test | medium | D | `fix/checkin2` changes it, unreviewed | failing test |
| 9 | Watch says "Ready" and Recovery when the iPhone holds back | yes | test | high | J | no | corrected, caller not compiled |
| 10 | Muscles "Ready" although the plan holds them back | yes | mirror | medium | D | no | failing test |
| 11 | Counter push-ups missing on the muscle page | yes | read | low | D | no | open |
| 12 | Exact sleep time never given | yes | read | medium | D | no | open |
| 13 | Twin keeps old sleep | yes | read | medium | D | no | open |
| 14 | "13 of 14 nights" counts old nights | yes | mirror | low | D | no | failing test |
| 15 | Interval rounds start by hand | yes | read | medium | D | no | open |
| 16 | Widget tap looks dead under an open page | yes | read | medium | D | no | open |
| 17 | "today" link is unknown | yes | read | low | D | no | open |
| 18 | Siri "Log practice" while the app is open | yes | read | low | D | no | open |
| 19 | Removed Watch workout leaves its page open | yes | read | medium | J | no | corrected, not compiled |
| 20 | No way back to the team after a parent's yes | yes | read | medium | D | no | open |
| 21 | Directions to places that don't exist | yes, two more on the server | read | low | D, server pages J | no | open |
| 22 | Health page names an old section | yes | read | low | D | no | open |
| 23 | "Delete twin" is no button | yes | read | medium | D, policy page J | no | open |
| 24 | Practice history opens the paywall unannounced | yes | read | low | D | no | open |
| 25 | Faint example text in fields | yes | read | low | D | no | open |
| 26 | 15 sports share one icon | yes | read | low | D | no | open |
| 27 | "9h 0m" | yes | test | low | D | no | failing test |
| 28 | Home game = first tab's "Home" | yes | read | low | D | no | open |
| 29 | Half-English explanations | yes | test for 1 of 3 | medium | D | part 2 still there in `fix/checkin2` | failing test |
| 30 | Striker is a direction | yes, more languages | read | low | D | no | open |
| 31 | Equipment names mixed | yes, in all six languages | read | low | D | no | open |
| 32 | Questions keep the old language | yes, 22 places | read | low | D | no | open |
| 33 | Server notifications English only | yes | read | medium | J, texts D | no | corrected on `task/backend-reliability`, not deployed |
| BT07 | Campus wider than the smallest screen? | possible | read | unknown | D | no | needs a picture |
| N041 | Loose black piece under the pigeon's foot | yes | render | low | D | no | open |

## Corrected on this branch

### 3. Watch workout hand-over
- **Cause:** as reported: sender, inbox and filing existed, nothing called them. Also, the unused filing code would have silently dropped a guest's workout that arrived after signing in, because the athlete's id changes then.
- **Athlete:** without an account the workout never showed on the iPhone; with one it stayed "to do" until the Watch app was opened again and had uploaded.
- **Now:** the Watch sends after saving and again each time it opens; the phone keeps the message, files it when it opens or is in front, and plans again. Files: `WatchSessionMessage.swift` (new, testable), `WatchFinishedSession.swift`, `PhoneWatchBridge.swift`, `MainTabView.swift` (`fileWatchCheckIn`), `WatchSessionView.swift`, `AthleWatchApp.swift`.
- **Checked cases:** same workout twice or also from the server: one copy, by its client id. Account switch in between: only ids this athlete had on this phone are filed; another account's are dropped. Phone off: the system queues the message. Log out on the phone: the Watch doesn't send while it is clearing.
- **Limits:** an older iPhone version ignores the message, and the Watch won't send it again (with an account the server copy still arrives). If the Watch uploads after the workout was edited on the phone, the server keeps its version, as before. If the server copy comes first, its push-ups don't enter the phone's counter, as before.
- **Try on devices:** finish a workout on the Watch with the iPhone locked, signed in and as a guest.

### 4. Push-up totals
- **Cause:** as reported, plus one not reported: a Watch that starts over (reinstalled, logged out and in, a second Watch) began at zero, so the phone took its first total as a correction or ignored it.
- **Now:** the signed total counts (`PushUps.swift`, `applyWatch`), a fresh Watch goes on from the phone's count, and a tap on the iPhone tells the Watch (`PushUpViews.swift`). Two Watches used on one day can still disagree until each has heard from the phone.

### 9. What the Watch shows
- **Cause:** as reported. The suggested fix alone would have changed the Watch's lesson pick away from the phone's, because the pick read the same values; it now reads the raw numbers like the phone does.
- **Now:** `WatchBody.shown` sends only known muscles, the shown Recovery and the shown load. No text is new.

### 19. Removing a Watch workout
- **Cause:** as reported. The helper as written had its own gaps: until it deleted, the workout still counted beside the practice it had become, and an app closed in that moment kept it for good.
- **Now:** it stops counting at once, its page closes, then it goes; an interrupted removal is finished at the next start (`SessionRemoval.swift`).
- **Same pattern elsewhere:** `TellView.swift:1036` and `TellUndo.swift:69` still delete directly. Left alone: Tell ATHLE is Dominik's.

## 5. Games without a start time: proposal, nothing changed
- **Cause:** `CompetitionViews.swift:749-758` saves midnight at home as a moment; `GameClock` recognises "no time" by local midnight. In New York Saturday in Berlin becomes Friday 6 pm, in Tokyo Saturday 8 am. The plan's rest days around the game move with it.
- **Field:** `Competition.day: String?` ("2027-01-09"), set only when no time is known. `date` stays as it is, so nothing stored changes its meaning.
- **Reading:** at launch and when the time zone changes, set `date` to local midnight of `day`, then rebuild the plan. Everything else keeps reading `date`. This must not count as an athlete's edit.
- **Every writer** must set or clear it: the form, calendar import (all-day games), Tell and its undo, setup, `PlannedGame`, `RemovedGame`, `LivingCalendarLink`, `GuestMerge`, `CloudSync`.
- **Backup:** `day` as an optional key in `CloudSync.CompetitionDoc`. Older app versions ignore unknown keys but write the list back without it. So a missing key must keep this phone's `day` while the date is unchanged (`GameDay.merged`).
- **Two phones in two time zones** would each upload their own midnight. Upload the stored day and compare by it, not by `date`.
- **Migration:** an optional property needs no data rewrite. Fill `day` once for games at local midnight. Games that already moved can't be told from real times: leave them. A real midnight start is already treated as "no time" today.
- **Order:** field, backup and reading first (J), then the form (D). Test with a copy of a real store before any release.
- `regression-tests/05-game-day.swift` shows the shift and tests the proposed rules (4 tests, all pass).

## For Dominik's session

### 1. Watch start without safety questions
`AthleWatchApp.swift` sets `askCheckIn: !checkedInToday && !isEvening`, and `WatchHomePages.swift:110` offers Start whenever it is false. The questions (`StartQuestions`) exist only on the iPhone. An athlete who is hurt or ill can train from the Watch unasked. *Reproduce:* no check-in, after 6 pm, tap Start. *Fix:* the Watch page on `fix/checkin2` (`a6d57631`) is a start; it isn't connected to Start there, so the bug remains on that branch too.

### 2. Head injury tapped by mistake
`SafetyViews.swift:270` clears on one tap and tells the coach "cleared". The area is called "Head" in `DailyLoop.swift:17`; the clear label is only in the pain page, the workout and Tell. An athlete learns to claim a clearance that never happened, and the same tap clears a real injury. *Fix:* one question before clearing and a separate "tapped by mistake". Wording and rule need the safety OK, better with a clinician.

### 6. Exams next week
`ScheduleViews.swift:17, 38, 444` and `TellQuestionViews.swift:406` add seven days. **The suggested fix is not enough:** on a US Sunday "Exams this week" already marks the week that starts tomorrow, so after it both switches would mark the same week. Decide first what "this week" means on a Sunday. `MindsetViews.swift:234` already does "next week" right. Test: `06`.

### 7. Kick-off times
`TellParser.swift` ~1036 looks for a time in the new date, and ~2711 takes the first time in the sentence. The athlete gets the wrong start, reminder and plan. "Treffpunkt" fails as well. Practice-time reading was not touched or judged, because that work is unfinished on Dominik's machine. Test: `07`.

### 8. First evening
`ReflectionInsight.swift:19-25`: no earlier evening counts as "harder", and both sentences about tomorrow are fixed text. The function never receives the plan, so the lines for "hurt" and "very tired" promise a change unchecked too. `fix/checkin2` compares only after five evenings and drops the claim. Test: `08`.

### 10. Muscle words
`BodyScoresViews.swift:128` uses `.current`, the plan `TodayEngine.experience(of:)`. Example: answered "I train regularly" at 13, now 14, 9 leg sets: the plan rests the legs, the page doesn't. Look at the same use in `ExerciseProgressViews.swift:180`, `GymStore.swift:296`, `KnowledgeLink.swift:70`, `AdaptationBuilder.swift:12`. Test: `10`.

### 11. Counter push-ups
`MuscleTrainingViews.swift:47` passes no `pushUps:`; `GymHistoryBuilder.pushUpSets` (`GymStore.swift:366`) is used nowhere. `AcademyHomeView.swift:694` has the same gap. Add the total to `inputKey`, or the page won't refresh.

### 12. Sleep as told
"7–8 h" is stored as 7.5 (`DailyLoop.swift:196`). `DayFacts.swift:252` still knows the label; `TwinStageViews.swift:98`, `BodyReadingPages.swift:325`, `WatchPayload.swift` and `WatchHomePages.swift` don't. No test: the missing thing is a label that has no place yet. The Watch part can follow once `BodyToday` carries it.

### 13. Old sleep on the Twin
`AcademyHomeView.swift:153` hears only `inputsChanged`; a late night posts nothing it listens to (`HomeView.swift:1236`, `MainTabView.healthRefreshed`). The report's fix is right.

### 14. Nights counted
`BodyScoresViews.swift:110` counts every stored resting-heart night (up to 100 days). `TwinReadings.recovery` has the right rule; use that one function for both. Test: `14` (13 shown, 3 real).

### 15. Intervals
`LiveSessionView.swift` ~1906-1953: the end of a rest never calls `startHold`. Only for intervals; a plank should keep its button.

### 16, 17, 18. Links and shortcuts
- **16:** `MainTabView.go` switches the tab without `RouteGate.clear()`, so pages owned by a tab stay on top.
- **17:** `IntentRoute` has no "today"; the widget links and `ReminderScheduler.swift:354` ask for it. The tap opens the app where it was; nothing breaks.
- **18:** the handler for an open app (`MainTabView.swift:252`) has no practice case; `onAppear` and returning to the app do. The request waits and then opens at the wrong moment. Add the case and an expiry.

### 20. After a parent's yes
`HomeView.swift:554` only offers "Save your progress?". The kept invitation is read only in `TeamViews.swift`. An athlete under 16 may think joining failed. *Fix:* one Home notice that opens the kept invitation.

### 21, 22, 23. Names of places
- **21:** `ScheduleViews.swift:641`, `WebLogin.swift:82`, `WorkoutCustomizeViews.swift:646`. Also `backend/web/dashboard/app.js:727` and `backend/src/routes/legal.js:96`.
- **22:** `HealthConnectionView.swift:131`; today it is "What changed", then "Sleep & heart".
- **23:** `MeSettingsView.swift:161`, `legal.js:35`, `website/src/pages.mjs:400`; the button is "Delete my answers and added records". The button and the texts use different names: settle one, then change all three together.

### 24, 25, 26
- **24:** `ProgressTabView.swift:518, 552` lack the Pro label that `:302` has.
- **25:** `Text.placeholder` (`DesignSystem.swift:1623`) is used nowhere; about 32 of 49 fields have plain example text.
- **26:** exactly 15 of 60 sports: field hockey, ultimate, squash, pickleball, team handball, rugby, triathlon, esports, marching band, color guard, goalball, boccia, racquetball, spikeball, netball.

### 27. Sleep length
`SleepMath.label` and `TrendsViews.swift:79`; `TimeText.duration` is the shared way. Test: `27`.

### 28 to 32. Languages
- **28:** `ProgressTabView.swift:126` uses the key "Home", which is the tab. It needs a key of its own.
- **29:** `HeartSignals.swift:72-82` (ending), `MindsetViews.swift:581` (explanation after "Right."), `MuscleTrainingViews.swift:257`. The first is a health note. Test: `29`, for the first only.
- **30:** the key "Forward" is also a direction: wrong in German, Spanish, Italian, Japanese and Brazilian Portuguese; French "Avant" is fine. Used for soccer and basketball in `sports.js`.
- **31:** 29 of 39 equipment names have no translation in any language. Only "Schläger" twice is a German problem.
- **32:** 22 questions with fixed titles. `Localization.swift:288` already redirects `navigationTitle`; the same for `alert` and `confirmationDialog` would fix all in one place.

### 33. Team notifications
`teams.js:263, 438, 522, 657` send English texts (`:551` is the coach's own words). The server doesn't know a phone's language. *Fix:* the app sends it with its push token; English stays the answer for older versions. Done that way on `task/backend-reliability`.

### BT07 and N041
- **BT07:** `CampusView.swift:172-208` lacks the width limit that Home (`HomeView.swift:164`) and Workout (`WorkoutTabView.swift:100`) have. Whether it overflows needs a screenshot: smallest iPhone, largest text.
- **N041:** rendered again. In the second position the hand covers the front shoe and only its tip shows below the ankle, like a loose piece. The floor check finds nothing below the floor, so it is the overlap, not a broken part. Move the hands or turn the foot in `PIGEON_LEGS` (`strength.js:1597`). The iPhone's own 3D drawing was not rendered.

## Worth a second look
1. **Code written but never connected** caused 3, 11, 19 and 25, and 14 is one rule with two versions.
2. **Sentences that claim a plan change** without reading the plan (8).
3. **The Watch** had five of the 33 (1, 3, 4, 9, 12) and has no test that runs its screens.

## How it was run
Engine harness (Swift 6 in Docker): 1,330 tests passed before, 1,341 after, 0 failures. To show the new tests catch the bugs, the old lines were put back in a copy: 8 checks failed in the push-up, Watch-body and Watch-workout tests. The regression files on today's code: 05 passes (4 tests), the other seven fail in all 9 tests.
