# Hooks from checkin2 (branch fix/checkin2)
Each: file (owner) · exact change · why. Everything compiles without them.

## Safety, please take first (DEC06: "every door, also the Watch")
1. `ATHLEWatch/Sources/AthleWatchApp.swift` (outside), `home(payload:athlete:)`: add `@State private var asksStart = false`; `onStart:` becomes
   `{ guard WatchPain.start(payload).blocked == nil else { return }; if WatchStartQuestionsView.isDue(checkedIn: checkedInToday || payload.checkedInOnPhone) { asksStart = true } else { showingSession = true } }`,
   and beside the other sheets
   `.sheet(isPresented: $asksStart) { WatchStartQuestionsView(onGo: { asksStart = false; Task { try? await Task.sleep(nanoseconds: 400_000_000); showingSession = true } }, onStop: { asksStart = false }) }`.
   Why: without it the Watch starts a workout without the two questions. Any other start on the Watch: the same.
2. `PhoneWatchBridge.swift` (outside), `session(_:didReceiveUserInfo:)`: read `let startIllness = (userInfo["startIllness"] as? String).flatMap(IllnessAnswer.init(rawValue:))` and in the
   `Task`, only when `day == DayKey.of(.now)`: `if let startIllness { IllnessStore.set(startIllness); StartQuestions.markAnswered(); PainIntake.changed() }`. Why: "sick" told before a Watch workout must reach the phone's plan.
3. `PhoneWatchBridge.apply`: the merged report takes the milder new level (`level ?? existing?.level`). Use `PainReport.joining(existing.map { … without .other }, day: day, areas: Set(said), level: level ?? .some)`
   so "a lot" said on the phone is never lowered by the Watch.

## Recovery's seven mornings (K14; the engine counts one-tap mornings now)
4. `BodyScoresViews.swift` 109 (body): `earlier` counts the days `ReadinessEngine.isEnough(full:oneTap:)` counts: full days, plus the whole one-tap days of the same 28 days when there are 3 or more full ones; keep `todayFull`.
   Then `BodyPage.RecoveryWait`: `tr("After a week of check-ins")`, `tr("\(done) of \(need) check-ins")`, `tr("Needs \(need) check-ins, or a watch you've worn for two weeks.")`, and drop "One tap doesn't count here."; tests in `BodyPageTests`.

## Home (home)
5. Nothing to do for F035: Home's row "How was today? · Change" opens the evening again, with its answers.
6. `PracticeCards.swift` is left as on integration: fix/home rewrote it (F043). Take fix/home's version in the merge.
7. `HomeView` may drop `completion:` and `restDay:` from `ReflectionSheet(…)`; both have defaults and are no longer read.

## Words
8. `DailyLoop.swift` `CheckInOptions` (data): make the lists point to `CheckInWords` (`sleepHours`, `sleepQuality`, `energy`, `soreness`, and `mood = CheckInWords.stress`), so past check-ins (`ProgressTabView` 716) use the
   check-in's words. The values are the same. `DailyLoopTests` 78 to 82 keep passing.

## UI test (outside)
9. `ATHLEUITests/WebsiteVideoUITests.swift` 58 to 70: the check-in is "Anything wrong today?" → No, No, Next → "What's different?" → Save → Done; "Nothing else" is gone.
