# Safety corrections by version

Read directly in the code of each version. Tests were found by name, not run for this table. Nothing here was tried on a real phone or Watch.

**Most complete: combined 1a1c628.** It has 26 of 27 rows; the missing one is the test-only commit 930e734. Ours has 8, Jacob's branch before the join 15, fix/safetyrel 13, master 0.

"Different" means part of the protection is there. "Defect" means the error is still in the code.

| Correction | Master | Ours | Jacob | Combined | Safetyrel | Protected by |
|---|---|---|---|---|---|---|
| **N5** An ill athlete is not offered or started on a full workout anywhere | absent | present (TrainingGate.swift:54, LiveSessionView.swift:1049) | present (TrainingGate.swift:58, LiveSessionView.swift:1256) | present (TrainingGate.swift:58, LiveSessionView.swift:1258) | present (TrainingGate.swift:54, LiveSessionView.swift:1029) | SafetyGateTests.testAnIllAthleteIsNotOfferedAFullSessionAnywhere; SafetyGateTests.testOwnSharedCoachAndLibraryWorkoutsFollowTheSameAnswer; TrainingGateTests.testIllnessStopsEverySourceButLeavesEasyMobility; UI: SafetyHoldUITests.testAnIllAthleteGetsNoGymWorkoutAfterARestart (ours, combined). *The UI test does not match the combined screens any more, so that journey is unproven there. Stretching while ill stays allowed everywhere (DEC07, doctor question).* |
| **N5-Watch** The Watch plan, also an own version, passes the same check | absent | absent | absent | present (WatchPayload.swift:233) | present (WatchPayload.swift:231) | no test found by name. *commit 4e1820c* |
| **N6** No heavier weight while pain eases back in, and it must be earned again | absent | present (TrainingGate.swift:141) | present (TrainingGate.swift:146) | present (TrainingGate.swift:159) | present (TrainingGate.swift:160) | testNoStepUpOnAnyDayWhileTheAreaEasesBackIn; testAfterTheRampTheStepHasToBeEarnedAgain; testAReducedDoseIsNotOvergrownByTheLastTime; testCompoundOneSidedAndSupportingLiftsCountToo; simulation scenarios 112 and 113 (master has 111 scenarios, without these) |
| **T13** A step up needs two workouts at the same weight | absent | present (ProgressionEngine.swift:36) | absent | present (ProgressionEngine.swift:36) | absent | ProgressionQualifyingTests.testEachWeightIsEarnedByTwoWorkoutsAtThatWeight. *Ours only; supports N6.* |
| **N23** Only the Safety Center ends a head-injury pause | absent | present (DayStatus.swift:164, :186) | present (DayStatus.swift:169, :191) | present (DayStatus.swift:171, :228) | present (DayStatus.swift:164, :194) | testAHeadInjuryHoldsUntilItIsLiftedAndThenLetsGo; UI: SafetyHoldUITests.testOnlyTheSafetyCenterEndsAHeadInjuryPause (ours, combined). *UI test outdated on combined. F248 (honest way out of a wrong tap) is open everywhere.* |
| **N074** Bent-leg stretches count as load on a sore knee, also in mobility | absent | present (PainFilter.swift:83) | present (PainFilter.swift:83) | present (PainFilter.swift:83) | absent | PainFilterTests.testAStretchOnABentLegLoadsASoreKnee. *Missing on fix/safetyrel. Modes (stretching, after practice, travel) covered by d3737b3 (ours) and 024e431 (Jacob).* |
| **930e734** The sore-knee test also runs on the Mac | absent | present (commit 930e734) | absent | absent | absent | the test itself. *Correction to the work order: this commit is test-only. It contains no equipment rule. Merges into combined without conflict.* |
| **S1** Skip after pain drops only the exercise that loads the sore area | absent | different (LiveSessionView.swift:240 records pain, then skips unconditionally) | present (LiveSessionView.swift:1334 (queue.stop)) | present (LiveSessionView.swift:1336 (queue.stop)) | present (TrainingGate.swift:139, LiveSessionView.swift:235) | testSkippingThePainfulExerciseLeavesTheNextOneAlone (safetyrel, combined). *Two mechanisms, same result by reading the code; not run side by side.* |
| **S2** While ill only easy movement can be added or swapped in | absent | absent | absent | present (TrainingGate.swift:137, LiveSessionView.swift:1552) | present (TrainingGate.swift:132) | testWhileIllOnlyEasyMovementCanBeAddedOrSwappedIn |
| **S3** Pain said on the Watch belongs to the athlete who said it | absent | absent | absent | present (PhoneWatchBridge.swift:88, after log-out TrainingGate.swift:275) | present (WatchPayload.swift:355, PhoneWatchBridge.swift:69) | testPainFromTheWatchStaysWithTheAthleteWhoSaidIt; testPainOfTheAthleteBeforeIsNeverFiledForTheNextOne; testLogOutKeepsUnsentPainForTheSameAthleteOnly (combined) |
| **B218** Pain said on the Watch changes the workout there at once | absent | present (WatchPayload.swift:338) | present (WatchPayload.swift:351) | present | present | testPainSaidOnTheWatchCountsThereBeforeThePhoneAnswers. *Not tried on a real Watch.* |
| **S4** Head pain pauses training at once from every place | different (evening and workout check only (HealthWorkoutInbox.swift:543)) | different (evening and workout check only (HealthWorkoutInbox.swift:543)) | different (pain page, evening, live workout and workout check pause; the check-in only shows the text (CheckInCard.swift:315)) | present (DayStatus.swift:215, CheckInCard.swift:521) | present (DayStatus.swift:187, CheckInCard.swift:725) | testAHeadSaidInTheCheckInPausesUntilADoctorClears (safetyrel, combined). *On master and ours the check-in needs a second tap to pause.* |
| **S5** All-out performance tests ask the gate | absent | absent | absent | present (TrainingGate.swift:199, BenchmarkViews.swift:406) | present (TrainingGate.swift:200, BenchmarkViews.swift:406) | testNoAllOutTestDuringAHoldOrWithPainInWhatItLoads |
| **S7** A running Watch workout stops when illness or pain is said on the phone | absent | absent | absent | present (TrainingGate.swift:313, WatchSessionView.swift:402) | present (TrainingGate.swift:281, WatchSessionView.swift:397) | testARunningWatchWorkoutStopsWhenIllnessIsSaidOnThePhone |
| **S9** Undo never reopens an exercise that loads what hurts | absent | absent | not found | present (LiveSessionView.swift:1912, WatchSessionView.swift:216) | present (LiveSessionView.swift:1570, WatchSessionView.swift:214) | testUndoNeverReopensAnExerciseThatLoadsWhatHurts; Watch part: no test |
| **S10** "Train as planned" is not offered when illness is unsure | absent | absent | absent | present (TrainingGate.swift:80, SessionPreviewSheet.swift:474) | present (commit 66aaa36) | testTrainAsPlannedIsOnlyOfferedWhenItWouldChangeSomething (safetyrel); testTheFullVersionIsOnlyOfferedWhenItWouldChangeSomething (combined) |
| **ILL-HEAD** Illness survives a head-injury pause | absent | absent | absent | present (DayStatus.swift:175) | absent | testAHeadInjuryNeverEndsBeingSick; testAHeadKnockWhileSickKeepsTheRestOfTheSickDays; testFeelingBetterDuringThePauseEndsTheIllnessToo. *commit 615db55* |
| **WATCH-END** Head or chest said on the Watch ends the running workout | absent | absent | different (stops the next start only (WatchPayload stopReason)) | present (WatchSessionView.swift:365) | absent | testOnlyTheHeadAndTheChestEndAWorkoutOnTheWatch; testAHeadSaidOnTheWatchHoldsTheRunningWorkoutBeforeThePhoneAnswers |
| **CHEST-03** Chest pain at any level holds training | absent | absent | present (KnowledgeSystem.swift:224) | present (KnowledgeSystem.swift:224) | absent | TrainingGateTests.testEachHealthRuleHoldsTrainingWithItsOwnWords; PainDraftTests.testHeadAndChestNeverWait; simulation scenario 126. *New medical rule, not read by a doctor (NP02). Before it, a little chest pain only removed chest exercises.* |
| **DEC06** Two safety questions at Start when there was no check-in | absent | absent | present (PainDraft.swift:61 (phone only)) | present (PainDraft.swift:61 (phone only)) | absent | PainDraftTests.testTheTwoQuestions; testAskedOnceADayAndNeverWithACheckIn. *The README claims the Watch too. That part exists only on fix/checkin2 (a6d5763).* |
| **F063** The Watch check-in asks about illness | absent | absent | present (WatchCheckInView.swift:19) | present (WatchCheckInView.swift:19) | absent | no test found |
| **B072** "Beaten up" on the Watch is soreness, not pain | defect (WatchCheckInView.swift:173) | defect (WatchCheckInView.swift:173) | present (WatchCheckInView.swift:192) | present (WatchCheckInView.swift:192) | defect (WatchCheckInView.swift:173) | no dedicated test found |
| **B065** Closing the check-in keeps the pain already said | absent | absent | present (CheckInCard.swift:782) | present (CheckInCard.swift:793) | absent | no dedicated test found |
| **B084** After "head" in a workout there is no way back through the effort question | absent | different (workout is held, but the effort question still has Back) | present (LiveSessionView.swift:1365) | present (LiveSessionView.swift:1367) | absent | no dedicated test found |
| **F189** Tell ATHLE asks where it hurts instead of dropping the pain | absent | absent | present (TellQuestionViews.swift:172) | present (TellQuestionViews.swift:186) | absent | TellSentenceTests |
| **TELL-SOS** Tell ATHLE answers emergencies and always pauses for the head | absent | present (TellGuard.swift:63) | present (TellGuard.swift:109 (longer list)) | present (TellGuard.swift:119 (longer list)) | absent | CorrectnessTests.testAHeadInjuryAlwaysPausesAndEmergenciesAlwaysSpeak; testPainThatIsGoneOrAskedAboutIsNoNewPain |
| **XS01** A pain message to the team waits when offline | absent | absent | present (HealthOutboxSender.swift:11) | present (HealthOutboxSender.swift:11) | absent | FirstOpenTests (mentions the outbox; coverage of a failed send not verified) |

## What each starting point would lose

**A. Our branch, then pick from Jacob.** Keeps N5, N6, N23, N074, T13 and Watch pain. Missing until picked: N5-Watch, S1, S2, S3, S4, S5, S7, S9, S10, ILL-HEAD, WATCH-END, CHEST-03, DEC06, F063, B072, B065, B084, F189, XS01.

**B. Combined branch, then restore our decisions.** Loses only the test in 930e734, which merges without conflict. The cost is elsewhere: unapproved product decisions, one rule that adds training after an easy run (StarterRules.swift:139), and tests that fail today (22 of 1,582 unit tests and 3 of 38 UI tests in the last check run).

**C. A clean branch from master.** Master has no safety gate at all, so N5, N6, N23 and N074 would all be missing on day one. fix/safetyrel sits directly on master and brings the first three plus the S fixes. N074, T13 and the rows that only the combined branch has must follow before any interface work.

## How tangled the work is

Each commit was applied alone to our branch in a scratch area. "Clean" does not mean it compiles.

- Of 203 commits by Jacob, 67 touch only logic files, 76 mix logic and screens, 40 only screens, 20 no app code (sorted by file name).
- 55 of 203 apply cleanly to ours: 21 of 67 logic, 13 of 76 mixed, 16 of 40 screens, 5 of 20 other.
- In a sample of 22 technical commits, 18 touch no screen file, yet only 5 apply cleanly. The obstacle is mostly shared logic files both sides changed, not the design.
- fix/safetyrel on ours: 6 of 17 commits apply cleanly; the whole branch conflicts in 9 app source files.

So picking commit by commit is slow under A. Under C, safety should come across as whole files or whole modules with their tests, not as single commits.

## Still open in every version

- A wrong tap on "head" has no honest way out (F248).
- Some start buttons stop correctly but do not say why (F334).
- With Apple Intelligence, removed ticks can come back and a pain report can vanish (B208).
- Stretching while ill is allowed until a doctor decides (DEC07). DEC08, DEC09, S6 and S11 are open too.
- The chest rule and the new health texts have not been read by a doctor (NP02).
- **Pain said beside something else, in Tell** (found 31 December, fixed on `claude/project-2c-native-living-week` only). The foundation lost
  some sentences `master` still reads; both miss a headache after a hit when the sentence also has a "no". Belongs in the first safety package:
  [what and how it was checked](../native-living-week/README.md).
