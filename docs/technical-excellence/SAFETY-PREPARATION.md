# Bugs 1 and 2 of issue #44: technical preparation

Read at `1e25c4db` on 2 January 2027. **Nothing in the app was changed.** Both bugs are confirmed in the code, not on a device. The gate and every sentence below need Jacob's recorded OK first; the marked ones also a clinician. Tests: `regression-tests/01-watch-start-questions.swift`, `02-head-pause-end.swift` (4 fail today, 11 pass).

## 1. Starting a workout on the Watch

### Every door that starts something

| Door | Gate (hold, pain) | The two questions |
|---|---|---|
| iPhone: Home, Workout tab, plan page, guidance, first workout after setup, links and Siri (six places, all `GuardedLiveSession`) | yes | yes, once a day without a check-in |
| iPhone: carrying on an open workout | yes | no, asked at its start |
| iPhone: performance tests (`BenchmarkViews`) | yes (`TestGate`) | **no**: only what was already told counts |
| Watch: Start before 18:00 | yes (`WatchPain.start`) | yes: Start is hidden until the check-in, which asks both |
| **Watch: Start from 18:00 without a check-in** | yes | **no (bug 1)** |
| Watch: "Track an activity" | no | no: it only records, ATHLE guides nothing. Product question |
| Watch: push-ups +10, Breathe | no | no: a counter and a breathing exercise |

A plan from an earlier day never offers Start on the Watch.

### Smallest safe design
1. **One rule:** `WatchStartStep.of(…)` beside `WatchGate` in `TrainingGate.swift` (written and tested in `01`): blocked, ask, wait for the plan, or open.
2. **One place:** `onStart` in `AthleWatchApp.swift` asks it. Drawing the button decides nothing any more.
3. **The page:** `WatchStartQuestionsView` from `fix/checkin2` (`a6d57631`), unreviewed. Three things are missing there:
   - Nothing opens it.
   - It sends `startIllness`; no iPhone code reads that key. `PhoneWatchBridge` has to hand it to `IllnessStore` for that day, only when the iPhone has no answer yet, and then plan again.
   - After "Not sure" nothing opens, but the next tap would open the old workout, because the questions count as answered. `waitForPlan` closes this: a plan newer than the answer is needed.
4. Without the iPhone: "no" twice opens the workout, "sick", head and chest stop it on the wrist, other pain leaves out what loads it, "not sure" waits.

An older iPhone app ignores `startIllness`. The Watch still holds on its own, so nothing is less safe than today.

### Must stay
Head and chest end everything on the wrist at once. "Sick" counts there without the iPhone. Pain is sent and kept at once, even if the page is closed. Nothing is preselected and nothing can be skipped. Another athlete's answers are forgotten (`WatchPain.settle`). The Watch never takes pain back. A new plan stops a running workout (`stopsRunning`).

## 2. Ending a pause after a hit head

### Every door that begins one
The Safety Center, the pain page, the check-in, the evening, the check after a Health workout, the live workout (tap or voice), Tell ATHLE, setup's text field, and pain said on the Watch.

### Every door that ends one

| Door | Ends it? |
|---|---|
| "A doctor has cleared me" (`TrainingPauseControl`, used by the head-injury page) | **yes, on one tap**; the record gets `cleared` |
| A newer settings copy from a second phone (`CloudSync.applySettings`) | **yes, without an answer**: `dayStatus.v1` travels in the general `app` group, and a copy without it removes it. Corrected on `task/signin-and-backup` for two updated phones; one that is not updated stays as described |
| Logging out, deleting the account | goes from this phone; logging in again brings back the backed-up copy |
| Kind of day, days told ahead, coming home, "I feel better", "no pain", Tell ATHLE, the Watch, time | no (guarded, tested in `SafetyGateTests`) |
| A guest signing in (`GuestMerge`) | no: the pause wins |
| A step recorded by the athletic trainer | no |

Two details:
- **Ending settles only half.** A head in today's pain report holds the day by itself (`headPainToday`). After a tap on the button the athlete stays paused until midnight, while the team's record already says it is over.
- **What the coach sees:** no message goes out. "Training paused" disappears from the team page; the word `cleared` is only stored.

The check-in keeps the pause on purpose when the head is taken back ("only a doctor's word ends it", S4). A way out for a mistaken tap changes that rule, so it is a decision, not a repair.

### Smallest safe design
1. **Two steps:** the button opens a question with three answers: a doctor cleared me, I tapped it by mistake, cancel. Each of the first two is confirmed. Nothing is preselected.
2. **One function:** `DayStatusStore.endHeadPause(_:)` takes a `HeadPauseEnd` (written and tested in `02`) instead of today's `clearHeadInjury()`. It ends the pause, settles a head in today's report, keeps an illness from before, and sends the note.
3. **Mistake** is offered only under limits a clinician sets. Technically possible: the same day only, only when nothing else about the head was said, never once an athletic trainer recorded a step.
4. **The exact time:** the pause keeps only its day today. It needs `pausedAt`, or a second knock on the same day could be ended by the first one's answer.
5. **Two phones:** the end is stored beside the status and travels with it. A pause goes only when an end for this very pause is known. Older apps don't know the field; then the pause stays. This part needs no new wording and can go first.
6. **Server first:** a new note kind `pausedByMistake` ends the pause on the team page like `cleared`, without calling it a clearance. Today's server refuses unknown kinds, and the app then drops the note: the team would go on seeing a pause.

### Must stay
A pause begins at once from every door. It holds everything, gentle movement and coach workouts too. It never ends by time, a good feeling, "no pain" or a kind of day. Illness from before counts again afterwards. The emergency signs and the steps stay on the page. ATHLE clears nobody.

## Sentences that need approval

F = founder, C = clinician as well. New English proposals, in no code yet:

| Where | Sentence | Who |
|---|---|---|
| Watch, before a start | "Does anything hurt?" · "Not normal sore muscles." · "Are you sick, or told to rest?" · "By a doctor, athletic trainer or coach." (the iPhone's own, now on the Watch) | F |
| Watch, after "Yes" | "Rest up" · "No training until you feel better. Told to rest? Wait until you're cleared." | F + C |
| Watch, after "Not sure" | "Light today" · "Tell a coach, athletic trainer or parent how you feel." | F + C |
| Watch, waiting | new: "Your new workout comes from your iPhone." | F |
| iPhone, ending a pause | new: "Why does the pause end?" | F + C |
| | "A doctor has cleared me" (today's button) | F + C |
| | new: "I tapped it by mistake. I didn't hit my head." | F + C |
| | new, confirming a doctor: "Did a doctor check you and say you can train again?" | F + C |
| | new, confirming a mistake: "No hit to the head, and no headache or dizziness after one?" | F + C |
| Team page | nothing new: the pause just ends | F |

## Questions to decide
1. **Clinician:** may an athlete end a pause as a mistake at all, until when, and after which questions?
2. **Clinician:** after a doctor's clearance, straight back to normal training or through the return steps first? Today it is straight back.
3. **Jacob, Dominik:** does the team see that a pause was a mistake, or only that it ended?
4. **Dominik:** should tests on the iPhone ask the two questions as well, and should "Track an activity" say something while training is paused?
