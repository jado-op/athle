# The living week, in the app

Project 2C, asked for by Dominik on 30 December 2026. Branch `claude/project-2c-native-living-week`, from the approved [foundation](../../FOUNDATION.md).
The behaviour was worked out in a browser ([2B](../living-week/README.md)); here it is rebuilt for a real iPhone, not copied.

**State (30 December 2026):** the whole way from the first page to Home works in the iPhone simulator, behind a switch that is **off**.
Nothing is on master, released or deployed. Pictures and both films, old and new for the same invented ski racer:
[private page](https://claude.ai/artifact/V7kHuBod2zaE23KnvHshCU), its source is in [page/](page/).

| Level | Where it stands |
| --- | --- |
| Logic implemented | Yes |
| UI implemented | Yes, in seven languages (machine translated) |
| Interaction verified | In the simulator, by scripted taps |
| Automated tests passed | On `ae69247`, everything ([run 52777406768](https://github.com/jado-op/athle/actions/runs/52777406768)): Linux checks, 1,658 app tests on the simulator (4 skipped, 0 failures), the Watch build, and the screen tests (18 ran, 25 skipped, 22 of those only make pictures or films). The iPhone build was dropped three times because GitHub had no Mac, then ran |
| Visually inspected | Every picture and both films of `3a647a6`; of `ae69247` ([run 52777406652](https://github.com/jado-op/athle/actions/runs/52777406652)) both films and the pictures that changed, the two small corrections among them |
| Accessibility checked | Large text, dark and the smallest iPhone in pictures. **VoiceOver: no** |
| Device verified | No |
| Athlete validated | No |

To see it: launch argument `-onboarding.livingWeek YES`, or `LIVING_WEEK_ENABLED: "YES"` in `app/project.yml` for one build. Off, the app shows the setup from
before (`SetupFlowView`), which shares its sport, place and saving pieces with the new one.

## The idea

The athlete's week is on the screen from the first question to Home. It fills in as ATHLE learns, and what the athlete told us always looks different from what ATHLE suggests.

## Rules for the build

- The setup we have stays in the app and can be switched back until athletes have tried both.
- Same planner, same storage, same safety questions as today. No second way to plan a week.
- No workout is shown before ATHLE knows enough for one. What isn't known is said.
- Trying a change never touches the confirmed week until the athlete keeps it.
- Rest and "nothing extra" are real answers.

## The way through it

| Page | What the athlete does | What was decided, and why |
| --- | --- | --- |
| Opening | Reads one sentence, sees their real next seven days, empty | The dots of the logo settle into the seven days once, in 0.7 seconds. It shows what the app is about, so it stays; the buttons work from the first moment, and with Reduce Motion or large text the dots are simply there |
| Birthday, sport | As before | Needed before anything can be recommended |
| Your week | Taps days, draws over several, or says it in one sentence | Practice counts for every week and a competition for its date, because that is how they usually come. One stroke is one step to undo. "No fixed days" and "Not sure yet" are full answers |
| One day differently | Every week, only this week, not this week, not sure yet | One menu per day. Later competitions with their dates |
| "I can't train Friday" | Says it in the same field | It is read back, shown in the week and kept as a day off. Only days this setup put in can be taken out here |
| "Already in your calendar?" | Picks the team's calendar on this iPhone, or a link | The better question was not how to type a week faster but why type it at all. The calendar with practice in it is offered first; its days fill the week, changes in it arrive by themselves, and one day can still be answered differently. Until the plan is built nothing is connected |
| Strength and place | Two questions on one page, with the week above them | The first folds away once it is answered |
| The plan | The same week, now with ATHLE's suggestions | Solid = the athlete said it. Dashed = ATHLE suggests it. "?" = can still change. A tap on a day says what and why |
| Try a change | The preview from Project 1 | Nothing is saved until the athlete keeps it |
| Built from your answers | Goes back to any answer | Nothing else is asked again |
| Home | The same week, smaller | It reads the saved plan, not the setup |

## What it never does

- Read a sentence and save it without asking "Is this right?".
- Lose pain, a knock to the head or an emergency that was mentioned along the way: it comes first, with the words and rules the app always uses.
- Show a workout as fixed on a day that depends on an unanswered question or on something that hurts.
- Add a second competition or leave an old one behind when the athlete goes back and changes the week.
- Send "not sure yet" days to the server: they stay on the phone (`week.unsureDays`).

## Files

`LivingWeek.swift` (rules, no screen), `TellWeekdays.swift` (weekday lists and spans in seven languages), `LivingOpening.swift`, `LivingSetupView.swift`,
`LivingWeekView.swift`, `LivingPlanPage.swift`, `LivingCalendarLink.swift` (the picked calendar until the plan is built), `SampleCalendars.swift` (tests only), `FirstWorkoutModel.swift` and `SetupAnswers.swift` (shared with the setup from before). Tests: `LivingWeekTests`,
`LivingWeekUITests`. Pictures: `.github/workflows/living-week-pictures.yml`.

## Independent review (30 December 2026)

A separate reviewer agent that had not written the code read the whole way (not an outside professional). Eleven findings, all confirmed in the code and corrected; the logic ones have tests in `LivingWeekTests`:

| Found | Now |
| --- | --- |
| A typed sentence was lost when the athlete went straight to Continue | It is read first |
| "It hurts" without a place, and a headache, were never asked about | The questions from Tell ATHLE come before the days |
| An emergency's day off never reached the plan | It does |
| "No practice Friday" made Friday a practice day | It takes Friday out |
| "Only this week" removed the weekly practice | It changes one week |
| A change kept under "Try a change" was undone by going back | It is this week's answer from then on |
| After midnight the week question could be skipped | It is asked again |
| Answers changed after the plan was made were lost overnight | Saved when the app is left |
| Yesterday's competition was deleted | It stays |
| Later workouts looked settled while practice days were unknown | They carry a "?" |
| VoiceOver said "Nothing yet" on rest days of a finished plan | "Rest day" |

Found while correcting them: words about not wanting to live were dropped without a word (now the app's offer of help), and so was "I'm sick" (now the day status).

## What the first pictures showed (30 December 2026)

All automatic tests were green when these were found; only looking at the pictures and the film showed them ([run 52750981561](https://github.com/jado-op/athle/actions/runs/52750981561)).

| Found | Now |
| --- | --- |
| Practice days had colour but no symbol, and in the Workout tab's week nothing at all: the symbol named in the code doesn't exist. It was so before this project too | The sport's own symbol; a test checks that every mark exists |
| After "Not right" and an emptied field the keyboard stayed, and Continue with it out of reach | Any touch of the week closes the keyboard |
| A notice had an "OK" and, below it, a dead button "Answer the question first" | One button. Beside a question there is none |
| "No workout today", with a dumbbell on today and 5 minutes in the week, 8 on the button | Easy movement has its own symbol, and both offer the same one |
| Another day open above the first workout made it look like that day's | The card says "Today" |

## Second review (30 December 2026)

Another separate reviewer agent read only the corrections and the new "I can't train Friday". Five findings, all corrected, compiled and covered by tests on a Mac; the day off is also seen in the pictures:

| Found | Now |
| --- | --- |
| The day off after fainting could be taken out by going back in the setup | It belongs to the emergency; the setup can't remove it |
| A day off kept under "Try a change" could be removed later without a word | It stays |
| "I can't train today" on a practice day still said "Practice is your training today" and offered easy movement; the same after fainting | "No workout today", nothing offered |
| "I fainted, I can't train this week" kept today and dropped the other days silently | The other days are asked about |
| A setup half finished in an older test build no longer opened | It opens with the answers it has |

## Third review: the calendar (31 December 2026)

A separate reviewer agent that had not written it (not an outside professional) read the calendar in the setup. Seven findings, all confirmed in the code and corrected. The week's own rules are tested in `LivingWeekTests`, the words in `CalendarImportTests`, connecting and disconnecting in `SetupCalendarsTests` (Mac only):

| Found | Now |
| --- | --- |
| A calendar taken out after the plan was built stayed connected when the practice days were left open | It is disconnected at once, its competitions go with it |
| A competition or practice the athlete had entered themselves was lost when the calendar had the same one and was taken out later | It is remembered and comes back, also "No fixed days" and "Not sure yet" |
| App left open over night: the new day at the end of the week wasn't read from the calendar | Read again when the app is opened |
| Undo brought back an old reading of the calendar, with a race cancelled since | Undo takes back the athlete's change only |
| "Examen médico" was an exam and "Carrera continua" a race | Neither. "Carrera" alone still is a race |
| Signing in half way left the picked calendar behind and locked its row | It moves along with the athlete |
| An account with a calendar, but without a sport yet, was asked for its days; of several calendars only the first was shown | All connected calendars are shown together |

The reviewer read the corrections once more and found seven smaller faults, the first in the correction itself: the athlete's own competition was back in the week, but not in the plan. All corrected:
the calendar is now saved before the athlete's own competitions, also when the app is left without a practice answer; a "no" that only answered the calendar goes with it; off and on again forgets nothing;
one taken out by hand stays out; stored practice days are never erased by a calendar; a game hidden in one of two calendars is out of the week too.

A practice or competition **cancelled in the calendar stays cancelled**, also when the athlete had entered the same day themselves before: keeping up with such changes is what the calendar is for.
Only when the calendar has no practice left in a whole week does the athlete's own word count again, because it then says nothing about that week.
Left as it is: after one competition was moved by hand, a different one taken out of the calendar can't be put back in the setup. No way through the setup leads there today.

## What the second pictures showed (30 December 2026)

Every correction above was looked at again ([run 52767706677](https://github.com/jado-op/athle/actions/runs/52767706677)): the symbols, the single button, "Today" on the card, the tried change, the day off.
The slow steps after the plan came from the test Mac: the longest pause in the new film is about ten seconds, most of it the script's own waiting, and the old setup's film has the same kind of pause.

| Found | Now |
| --- | --- |
| "There is training" was answered with "Because there is practice" | The reason says the athlete's word, in seven languages |
| On the smallest iPhone the keyboard cut the lower edge of the typing field | The whole field comes into view |
| `testTellTwoThingsKeepThemThenTakeOneBack` failed again, with the sentence twice in the field | The test's fault, not the app's: launch arguments can't be removed by an app, so a slow start took the words a second time. They now wait like Siri's words, which are removed. The earlier change for this treated a wrong cause and is taken back |
| The German walk on the small phone stopped halfway | A banner of iOS itself came up during a tap; the repeated walk went through to the plan |

## Known limits

- Athletes in several sports: all practice goes into the one week and counts as the main sport's. The app plans that way everywhere; the page with the days now says where the other sport's days go.
- Calendar: words for practice, competitions and exams are read in all seven languages (German and English as before; the others not checked by native readers). French "course" isn't read as a race, because English calendars are full of courses.
  In tests and pictures an invented phone's calendars are used (`-sampleCalendars`, only in the empty test store). The iPhone's own permission question and a real calendar have not been tried.
- A competition has no time. Whether the app stores "time not known" is Jacob's open decision; until then midnight means "not set", as everywhere.
- The season is assumed from the sport's usual months, and the last page says so.
- Not tried by any athlete, on any real iPhone or with VoiceOver.

## What the foundation's own pictures showed (30 December 2026)

80 screens and one film of `claude/project-2b-foundation` from the iPhone simulator ([run 52720748030](https://github.com/jado-op/athle/actions/runs/52720748030)), looked at one by one.
Setup, Home (light, dark, large text, German), the evening, the live workout, Tell ATHLE, safety and settings are drawn as intended. Found:

| What | State |
| --- | --- |
| The morning check-in waited for Apple Health without a limit: a spinner for more than ten seconds on the test phone | Fixed on this branch: 1.5 seconds at most, a late heart sign still asks about energy. Seen in the pictures |
| "Build my plan" went straight to Home, the page with the first workout was never shown | Fixed on this branch |
| The calendar's week starts on Monday, the week on the Workout page on Sunday, for the same US athlete | Fixed on this branch: both follow the athlete's region |
| "What you practised" is British spelling | Fixed on this branch |
| "How did your body feel?" gives "Something hurt" the fullest bar, as if it were the most of something | Fixed on this branch |
| On the Twin, "Very much" (trained today) runs into the figure's legs | Fixed on this branch |
| "Edit today's practice" is the strongest button on the calendar page although it is already logged | Fixed on this branch |
