# The twenty journeys, and what really covers them

All with invented athletes. "App test" = production stores and planner on an iPhone simulator with the real exercise library (`DayChangesTests`). "Tapped" = `DayChangeUITests` taps through the running app. **Whether they pass is in the
CI run named in the [README](README.md), not here.**

| Journey | Covered by | Not covered |
|---|---|---|
| 1 Cancelled practice | App test, alone and with time and no gym | – |
| 2 Competition moved | App tests: moved while looking, the old comparison can't be kept; a try moves the game for the safety rules too (`1b05de6`: before, a Sunday plan was shown without a workout and kept with one) | Moving it *through* this page; that is the games hub |
| 3 Limited time | App test, tapped | – |
| 4 Missing equipment | App test, tapped | – |
| 5 Same practice imported twice | App test; watch copies in `HealthDuplicateTests` | – |
| 6 No wearable | App test | – |
| 7 Late wearable data | App test: a short night arrives while looking | A real watch |
| 8 Corrected answer | App test: replaces the earlier one, undo brings it back | – |
| 9 Another time zone | App test: a note stays on its day | Competitions and workouts across a change |
| 10 Interrupted workout | App test: today isn't planned again | – |
| 11 Safety restriction | App tests: illness before, illness while looking, and the day off after six days in a row. Head injury and illness in the running app: package C | Pain said on the Watch while the phone compares |
| 12 Several changes at once | App test and `PlanComparisonTests` (which change caused what) | – |
| 13 Offline | App tests: with every connection failing, looking, keeping and taking back work; said before the exercises ever loaded, it counts once they do | A real phone without a signal |
| 14 Restart | App test reads only stored values; tapped | – |
| 15 Undo | App test, tapped; leaves alone what changed since | – |
| 16 Preview cancelled | App test: nothing stored at all; tapped | – |
| 17 Calendar changes while looking | App test | A real calendar account |
| 18 Long break | App test | – |
| 19 Workout already done | App test | – |
| 20 Every surface reads the same day | App test, see below | See below |

## The same day on every surface

| Surface | Compared with the kept plan? |
|---|---|
| Home, Workout | Yes: the one question both ask, title and every exercise |
| Calendar, Home's days ahead | Yes: the plan of record |
| Watch | Yes: what the phone sends. **Not** a paired Watch receiving it |
| Widget | Yes: what is written for it. **Not** the drawn widget |
| Explanation | Yes in the engine: the focus it names is in the workout and its minutes are the workout's (`testThePlanOnlyNamesWhatTheWorkoutContains`). Until 2026-12-27 a ten-minute plan could say "power" without one fast exercise: 600 of 5,922 named focuses had nothing behind them |
| Tell ATHLE | Yes for practice, time, gym, equipment and "can't train": the words open the same comparison and give the same plan (English and German). Everything else it understands still shows its own short "before / now" line |
| Twin | Yes for what it says about today's session: on a day without one it no longer calls it "shorter" or "easier". **Not** compared: its own readings, which describe the athlete, not the plan |

So: complete consistency is **not** claimed. Every surface is compared in code where it speaks about the plan (the explanation only partly), none on real devices.

Last full run: `10a4f7f`, 2026-12-26, [all four jobs green, after reruns](https://github.com/jado-op/athle/actions/runs/51985985181) (1,138 unit tests and 29 UI tests; 3 and 17 of them skipped, the skipped UI tests are the tour, picture and video walks).
On the first attempt `LessonOpeningUITests.testALessonFromALearningAreaOpensTheLessonPlayer` failed: Campus was tapped on "Training" and its page never opened. The same code passed on the second attempt. The cause is not known.
The walk through this page failed once on `5376da6` (the page didn't open after the tap) and passed before and after. The cause was never proven: treat a second failure as a fault in the app.
Both failures look alike (a tap soon after the start, the page doesn't open), so they may share a cause: the work the app does right after launch is the first place to look. Not shown yet.

**Measured since** (run 52076821365): the same two taps made as early as possible after a start, 60 times on a quiet simulator and 60 times
with every processor kept busy, fresh installs and returns from the background included. All 120 opened their page (slowest 3.9 s), and in the samples of
the first seconds the app's own longest piece of work on the main thread is about a quarter of a second.

**Then it happened again, with the screen written down** (run 52087242263, `testTryItKeep…`): after the tap the app stood on **Campus**. The test before it
had left a kept change over the workout, which pushes the row "Something different today?" down behind the floating tab bar. XCTest calls such a row tappable and taps
its middle, and there the bar is. A person sees the bar and scrolls first, so this is a fault of the test, not of the app. "Training"
on Campus also stands right at the bar's edge, so the two older failures fit the same cause; they kept no record of the screen, so for them it stays likely, not proven.
The tests now scroll a button clear of the bar before they tap it.

**Repeated on purpose** (run 52094763468): a Workout row was put behind the bar three times. Each time XCTest called it tappable and each time the tap opened Campus instead,
exactly like the failure. "Training" on Campus stands with its middle 24 points below the bar's upper edge at every start. The same run made the early taps 60 more times on a busy
simulator **without the exercise library**, the state the failing tests ran in: all 60 opened their page (half within 2.0 s, slowest 2.4 s). No sign of a fault in the app was left.

**A third failure had a proven cause in the app** (run 52082259461, "told two things"). A page that is open when the exercise library
arrives never noticed it, and Tell ATHLE then offered "Apply 2 changes" without showing the plan first. An athlete meets this on a new
phone whose first download comes late. Now open pages hear that the library arrived, Tell always opens the comparison, and without a
library the page says so instead of comparing two empty plans. The same failure showed that the tapped tests had always run **without**
the exercise library (the made-up athlete never downloads it), so earlier green runs of them say less than was written here. The check now
installs the library first.

**The same missing library showed a fourth fault** (pictures of run 52094763468). With no exercises on the phone, Workout offered "Last heavy session before game day · 0 min" with a
Start button, while the week below called the same day a rest day. Minutes are now known only once there are exercises to count, and Home, Workout, the calendar, Edit week, search,
the widgets, the Watch and Siri all read that one answer. A hold (sick, head injury) is still said first. Before, a phone set up without a connection asked for its exercises again only at its next start; now it asks each time the app comes back.
