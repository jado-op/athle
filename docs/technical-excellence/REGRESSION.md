# The 40 corrected serious bugs: are they really gone?

Checked on the product branch at `376c191c` (issue #44, first comment). The check changed no app code; B186 was corrected afterwards.

## In short

- **25** are held by a test that runs on Linux, of the rule the app really calls. The button or page itself is read, not tested.
- **2** have a test that only runs on a Mac (B091, B172). Not run here.
- **11** are only read in the code: the fix is there and connected, but no test would notice if it went away.
- **B186** was half fixed and is corrected on this branch (read, not tried on a phone).
- **B170 is not really fixed.** For it, and for B171, a tested version exists that the app never calls.

Nothing here was tried on a phone or a Watch.

## Not fixed, or not proven although a test is green

**B186, export my data: was half fixed.** The export was a file, but the complete version, `DataExport.file`, was never called. The page
(`DataExportView` in `MeView.swift`) built its own smaller file, without reflections, results, push-ups and twin answers (the page says
so), and also without sleep hours, tests and goals (the page doesn't say that). `ExportFormatTests` check parts of the unused version.
**Corrected afterwards on this branch:** the page uses `DataExport.file`, its
sentence is right in all languages, and files of earlier builds are removed with the next export, log out or delete account. Not compiled with Xcode
here; the whole page still needs a look on a phone.

**B170, log out deletes Health and told workouts: announced, not solved.** They are still deleted for good. The dialog counts them, but starts with
"We back everything up first" and doesn't name the emergency card or the first name. The Backup row says "All saved" while such workouts exist only on the phone.
The more exact text, `LogOutNotice`, is never called, so `LogOutNoticeTests` prove nothing about the app. *Open decision for Jacob:*
should told workouts be backed up? Until then, use `LogOutNotice` in `MeSettingsView`.

**B171, change sport: fixed, but the test checks something else.** `AddSportSheet.save` removes only the active sport (read). The Mac test checks
`SportChange.replaceActive`, which the app never calls. *Recommended:* call it from `save()`, then the test counts.

**B151, games deleted while a calendar can't be read: fixed, no test** (possible data loss, so the first one to add). What is left: a calendar
picked from one phone can never be read on a second phone. There `removeMissing` stays false for good, so games cancelled in *other* linked calendars stay too, and
links are downloaded on every check. Proposed Mac test for `AthleteJourneyTests`, **not compiled**:

```swift
func testACalendarThatCantBeReadKeepsItsGames() throws {
    let context = try makeContext(), athlete = athlete(context, sport: "soccer")
    let before = ScheduleStore.feeds
    defer { ScheduleStore.feeds = before }
    // Two connected calendars; build them as CalendarFeed is built elsewhere in the tests, with the ids "a" and "b".
    ScheduleStore.feeds = [feed("a"), feed("b")]
    let game = ScheduleEvent(id: "b-1", title: "Game vs. Tigers", start: .now.addingTimeInterval(3 * 86_400), kind: .game)
    CalendarSync.applyGames(ImportedSchedule(byFeed: ["a": [], "b": [game]]), athlete: athlete, context: context)
    CalendarSync.applyGames(ImportedSchedule(byFeed: ["a": []]), athlete: athlete, context: context)
    XCTAssertEqual(athlete.competitions.count, 1, "calendar b was not read, its game is gone")
    CalendarSync.applyGames(ImportedSchedule(byFeed: ["a": [], "b": []]), athlete: athlete, context: context)
    XCTAssertEqual(athlete.competitions.count, 0, "read and empty: the game really is off")
}
```

## Run it

```sh
(cd content && npm ci && npm run build)   # once, needed by the engine tests
(cd backend && npm ci)                    # once
tools/regression-suite.sh [dir]           # about ten minutes, needs Docker
tools/regression-suite.sh --read <dir>    # print the result of an earlier run again
```

It runs the whole engine harness and the server test side by side and prints bug, result, test. Exit 1 when something fails, is
skipped or didn't run. `Mac only`, `no test` and `NOT FIXED` are shown, never counted as passed, and don't fail the run.

Last run, 2027-01-02: exit 0. 1,350 engine tests passed, 38 checks in the list passed, 0 failed, 5 Mac only, 12 without a test, 1 not fixed. With one named test set to failed, one to skipped and one removed from a copy of the log, it exits 1 and names all three.

## Every bug

**Linux**: a running test. **Mac**: a test that was not run here. **Read**: fix and caller read in the code.
"Breaks" = with the fix taken out of a copy of the code, the named test failed (see below).

| Bug | Proof | Test, or where the fix is | Breaks |
| --- | --- | --- | --- |
| B001 Home pager: message card (page 1) is on screen but dot 2 is selected and the "Check in" button does nothing | Linux | `CorrectedBugsTests.testB001B002…` (new); the tap itself is read (`HomeView.open`) | yes |
| B002 Sick, travelling or on holiday: "Check in" leads to a page that has no check-in button | Linux | same test | same rule |
| B016 Home keeps the old day status after training is paused or cleared in Me > Safety Center | Read | `DayStatusStore.changed` → `HomeView` | |
| B041 Endless spinner after Back from the first setup page | Read | `AthleApp`, count of athletes before setup | |
| B042 Closing the app during setup or the tour loses every answer | Linux | `SetupDraftTests` (the store; restarting in the middle is not tested) | yes |
| B056 Check-in stuck after "Fill in from Apple Health": Next and Back do nothing | Read | `CheckInCard`, step list | |
| B058 Correcting pain in the evening reflection never removes the first answer | Linux | `CheckInFlowTests.testUntickedPainGoesAndEarlierPainStays`, `…ShownAreasAreTheWholeAnswer` | yes |
| B061 "Skip today" wipes a reflection already saved, and tonight's reminder still comes | Read | `MindsetViews.saveNothing` | |
| B065 Closing the check-in loses pain the athlete already reported | Linux | `CheckInFlowTests.testAMistapLeavesNothing`, `testPainFromElsewhereStays` | yes |
| B067 Result says "You're feeling good — train as planned" right after the athlete said they are ill | Linux | `CorrectedBugsTests.testB067…` (new); which sentence the page picks is read | yes |
| B073 A skipped exercise can never be done later: going back to it shows "Every set done." | Linux | `CorrectedBugsTests.testB073…` (new), `LiveQueueTests.testSkippedCanBeDoneAfterAll` | yes |
| B074 Resume loses the rest of the workout unless it is exactly Home's current pick | Linux | `CorrectedBugsTests.testB074…` (new), `CorrectnessTests.testAWorkoutCarriedOn…` | yes |
| B084 After a head knock the effort question still lets the athlete return to the workout | Read | `LiveSessionView.stop(for:)` | |
| B090 With a head injury or sick day set, every other workout on the tab can still be started | Linux + Mac | `CorrectedBugsTests.testB090…` (new), `TrainingGateTests`; Mac `SafetyGateTests` | yes |
| B091 Logging practice for a second sport overwrites the first sport's log of that day | Mac | `ProgressModelsTests.testASecondSportOnTheSameDayNeverReplacesTheFirst` | not run |
| B098 Editing a practice log silently drops data and adds invented numbers | Linux | `PracticeLogDraftTests.testChangingTheMoodKeepsEverythingElse` | yes |
| B132 Dark mode: lesson text and the "Not quite" panel are dark on dark | Read | `CampusView`, uses the scheme | |
| B150 Day chip lifts a head-injury training pause with one Save | Linux + Mac | `CorrectedBugsTests.testB150…` (new: nothing offers it); that the store refuses: Mac `SafetyGateTests` | yes |
| B151 New phone: all upcoming games from a phone calendar are deleted, then also on the old phone | Read | `CalendarSync.applyGames`, see above | |
| B170 Logging out permanently deletes every workout from Apple Health and every workout told to ATHLE, although the dialog promises to bring everything back | **Not fixed** | see above | |
| B171 'Change sport' deletes all of a Pro athlete's other sports without warning | Read | `AddSportSheet.save`, see above | |
| B172 Delete account and Log out leave the emergency card, the old plan and the Fitbit sign-in on the phone | Mac, in part | `AccountAndBackupTests.testTheWipeLeavesNothingBehind` (rows, settings, token). Emergency card, plan, Google: read | not run |
| B184 Closing the emergency card while editing throws away everything typed | Read | `LifeFeatures`, X asks, swipe saves | |
| B186 'Export my data' shares plain text instead of a file and leaves out most of what was logged | Read in the code, corrected on this branch | `ExportFormatTests` hold the file's format | |
| B191 "We won't..." is read as a win | Linux | `TellSentenceTests.test02`, `test08` | yes |
| B192 Tired legs or a hard practice get last week's date when the sentence also names a coming day | Linux | `TellSentenceTests.test13` | symptom put back: yes |
| B193 "No game on Saturday" adds a game on Saturday | Linux | `TellSentenceTests.test02` | yes |
| B194 Only one day is read per sentence, so items land on the wrong day | Linux | `TellSentenceTests.test13`, `test16b` | yes, by `test16b` |
| B195 Times written with a dot are read as dates (4.30pm becomes 30 April) | Linux | `TellSentenceTests.test13` | yes |
| B196 "24. November" and "vs. Central" are cut in half | Linux | `TellSentenceTests.test13` | yes ("vs.") |
| B197 "Next" pushes the day one week too far | Linux | `TellSentenceTests.test13` | yes |
| B198 "Pre-season" and "off-season" are read as the season starting | Linux | `TellSentenceTests.test13` | yes |
| B203 "Hurts every time I run" is reported as severe pain | Linux | `TellSentenceTests.test13` | yes |
| B216 Practice, runs and gym tracked with the Watch's "Track an activity" never reach the iPhone | Read | own mark in Apple Health; needs a real Watch. A walk or mobility under 45 min still doesn't count by itself | |
| B218 Pain reported on the Watch does not change the Watch workout or the widget | Linux + Mac | two `TrainingGateTests`; the widget is not tested | yes |
| B233 Watch: "Saved · Undo" covers Skip rest and Finish for 6 seconds after every set | Read | `WatchSessionView`, top bar | |
| N074 Mobility session loads the sore knee the app says it leaves out | Linux | `CorrectedBugsTests.testN074…` (new: whole sessions), `PainFilterTests.testAStretchOnABentLeg…` | yes |
| F189 Safety bug: pain without a named body part is dropped | Linux | `CorrectedBugsTests.testF189…` (new) | yes |
| N6 Dominik N6: weights can go up on an area that eases back in after pain | Linux + Mac | two `TrainingGateTests` | yes |
| XS01 Pain message to the team is dropped silently without internet: queue it with its day | Linux + server | `HealthOutboxTests`, `backend/test/social.test.js`; the sender between them is read | yes (outbox) |

## How "breaks" was checked

Three copies of the engine were made outside the repository, and there the fixes were taken out (or the old mistake put back), several per copy
because each has its own test. The app's own files were never touched.
First version of the N074 test: it stayed green without the fix, because it asked the same rule it was testing. It now has its own list
of positions and fails (`deep-squat-hold`, `pigeon-stretch`, `worlds-greatest-stretch` for a sore knee).
Not tried this way: the Mac tests and the server test.

## Still to do

1. B170 (Jacob's side), then B171's one-line call.
2. The B151 test on a Mac.
3. When a new test is added to the list in `tools/regression-suite.sh`, check first that the app calls what it tests.
