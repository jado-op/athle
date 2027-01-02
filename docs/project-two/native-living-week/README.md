# The living week, in the app

Project 2C, asked for by Dominik on 30 December 2026. Branch `claude/project-2c-native-living-week`, from the approved [foundation](../../FOUNDATION.md).
The behaviour was worked out in a browser ([2B](../living-week/README.md)); here it is rebuilt for a real iPhone, not copied.

**State (31 December 2026):** the whole way from the first page to Home works in the iPhone simulator, behind a switch that is **off**.
Nothing is on master, released or deployed. Pictures and both films, old and new for the same invented ski racer:
[private page](https://claude.ai/artifact/V7kHuBod2zaE23KnvHshCU), its source is in [page/](page/).

| Level | Where it stands |
| --- | --- |
| Logic implemented | Yes |
| UI implemented | Yes, in seven languages (machine translated) |
| Interaction verified | In the simulator, by scripted taps |
| Automated tests passed | On `e31521c`, everything ([run 52981904170](https://github.com/jado-op/athle/actions/runs/52981904170)): Linux checks, 1,694 app tests on the simulator (4 skipped, 0 failures), the Watch build, and the screen tests (24 passed, 25 skipped, most of those only make pictures or films). After it came only the ten-minute correction (`33c5ce3`): [run 52988578560](https://github.com/jado-op/athle/actions/runs/52988578560). Before that, on `810c97b`, everything ([run 52949418813](https://github.com/jado-op/athle/actions/runs/52949418813)): Linux checks, 1,684 app tests on the simulator (4 skipped, 0 failures), the Watch build, and the screen tests (19 passed, 25 skipped, most of those only make pictures or films). **The screen tests needed a second try:** in the first, one tap on Undo after a restart of the app did nothing. Seen once; the app did no work after the tap, so it probably never received it. Not proven. The test now says what was on screen if it happens again |
| Visually inspected | Every picture and both films of `3a647a6`; later runs: the pictures that changed, last the calendar's of `810c97b` ([run 52949418607](https://github.com/jado-op/athle/actions/runs/52949418607)), not its two films |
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

## What the calendar's pictures showed (31 December 2026)

Pictures of `de0dd09` ([run 52940819353](https://github.com/jado-op/athle/actions/runs/52940819353)), every automatic test green ([run 52940819375](https://github.com/jado-op/athle/actions/runs/52940819375)):

| Found | Now |
| --- | --- |
| A ski racer's calendar read "4 games (0 away) · 24 practices", with a football pitch as the mark | "4 races · 24 training sessions", with the marks of the week. Every sport counts in its own words, on the Schedule page too |
| "Home" beside a race, and beside any game whose calendar says nothing about the place | Gone. "Away" is said only where a sport has it and the calendar says so |
| More than three dates ended in "+1" | "4 races" and the next date; a tap shows them all |
| Days from the calendar were labelled "You said it" | "Your week" |
| One exercise was English in the Japanese plan | The app had loaded the live server's older exercise list, whose name the translations had dropped. Translations of texts the content no longer has now stay in the app |

Every correction was looked at again on both phones, in German and in Japanese ([run 52949418607](https://github.com/jado-op/athle/actions/runs/52949418607)). Still so: on the large phone the row "From your calendar" starts half behind Continue and has to be scrolled to; at the largest text size the week page is long and shows little at once. The calendars in these pictures are invented (`SampleCalendars`); the iPhone's own permission question and a real team calendar have not been tried.

## Short on time in the middle of a workout (31 December 2026)

The question was: what helps somebody who is late, tired or holding the phone in one hand? Before, a workout had one length;
whoever ran out of time skipped exercises one by one, or left.

- **"I'm short on time"** (swap or skip, and when leaving): one tap on the minutes there are, and the page shows what stays, what gets fewer
  sets, what goes, and when it ends. "Do this" takes it, Undo brings it back.
- **What goes first** is the planner's own order (`SessionBuilder`): extras before the main lift. The main lift, the last two warm-up moves and one calm
  end always stay. Nothing is added: no weight, no shorter rest, no exercise. What hurts stays out. What is saved stays saved.
- **When even the shortest doesn't fit**, the page says so and offers to save what is done.
- **Practice or a game soon:** when the workout would end less than ten minutes before it, or later, one line says both times by itself and has the version that
  leaves those ten minutes ready (when none does, the one that leaves the most). Only with a known time; ATHLE doesn't know the way there. Put away or answered, it isn't said again.
- **Said out loud** with the microphone on: "I have ten minutes", "I'm running late" open the page with the minutes ready. Voice never shortens the workout
  itself, "noch zwei Minuten" isn't two more sets, and pain in the same sentence still wins. English and German, like everything said in the workout;
  the microphone itself has not been tried on a phone.
- Not for a coach's workout or the athlete's own list: ATHLE doesn't know what matters in them.

Files: `LiveQueue.swift` (rules, tested on Linux), `ShortOnTimeSheet` in `LiveParts.swift`, `LiveSessionView.swift`, `DayFactsBuilder.starts`,
`ShortOnTimeUITests.swift`.

What the pictures showed ([first run](https://github.com/jado-op/athle/actions/runs/52963628793), [second run](https://github.com/jado-op/athle/actions/runs/52969352968); two phones, light, dark, large text, German, Japanese):

| What | State |
| --- | --- |
| A ten-minute workout asked "How long do you have?" with one answer, "5 min", and then said the shortest takes 6 | One shorter version is shown, not asked for. Seen in the pictures |
| "-15 s" broke in two at large text | One line. Seen in the pictures |
| "Practice at 10:07. This takes until about 10:04." doesn't say what the problem is | "This won't end until about 10:04." [Seen in the pictures](https://github.com/jado-op/athle/actions/runs/52981903978), English and German |
| Practice at 10:14, and the version that was ready ended "around 10:14" | The ready version leaves the same ten minutes the warning is about. [Seen in the pictures](https://github.com/jado-op/athle/actions/runs/52988578600): practice at 10:02, done around 9:51 |
| Very large text, small phone, while the practice line shows: the reps were half hidden until the page was scrolled or the line was put away | At those sizes the line only says what comes ("Practice at 10:02") and "Make it shorter", and stands in for "Warm-up · 1 of 2", which the bars above say too. VoiceOver is given the whole sentence. Seen in the pictures of 1 January 2027 ([run 53096939637](https://github.com/jado-op/athle/actions/runs/53096939637)), both phones |
| Very large text, small phone: Undo and the rest clock started under the buttons | Undo stands above the buttons, the set comes before the picture. Seen in the pictures, the rest clock too |

The first full UI test run failed on all four tests here: the safety tests before them leave the sample athlete ill for the day, and ATHLE rightly starts no
workout for an ill athlete. The tests now ask for a healthy sample athlete (`-demoWell`, only together with `-demoData`); the safety rule is unchanged.

## What the athlete said stays said (31 December 2026)

Four places where the app forgot or undid something the athlete had told it. All were found by reading the code, not by an athlete.

| Before | Now |
|---|---|
| "25 min, no gym" kept, then another time picked on the workout's page: Undo left the equipment on "none" | Time and equipment are taken back each on its own; the time said last stays |
| Two days without equipment inside "only dumbbells this week": Undo could not bring the dumbbells back | The note comes back whole |
| "I can train after all" brought back a practice the athlete had called off separately | Only a practice that "Can't train today" itself had skipped comes back, as it was before |
| "OK. Moved to Thursday: Legs." stayed after Thursday had changed | Said only while Thursday still has a workout, with the name it has there now |

The line "Changed today" used to be corrected by hand from each page that could contradict it, and pages were missing (the week,
the list of remembered notes). It now reads the answers themselves, so whatever no longer counts leaves the line by itself. Two
special cases in the code went with it. Still open: a competition in that line is only checked at the Undo.

Two more on the page "What's different?":

- **A later answer joins the earlier one.** "25 minutes" kept in the morning, "No gym today" at noon: the page used to open empty, and
  the line over the workout then named and undid only the second answer. Now the earlier answer already stands there, and one Undo takes both back.
  A kept change with a competition in it is left alone: saving it again could write over what was done with the competition since.
- **"No gym today" is one tap less.** The row opened a page where "No gym" had to be tapped again. It is now picked, and nothing is
  saved before "Use this plan".
- **The answer always arrives.** The first run of the tap-through test failed here: the page stayed empty after the tap. The answer was
  kept apart from the page, which could open before it arrived. "Practice is off", "Match is off" and a moved match took the same way.
  Now it travels with the page. The sport settings (position or season) were built the same way and are changed too.

- **The card is right the moment a change is kept.** The pictures showed it: the preview promised "Stretching, 8 min", and after "Use this
  plan" the Workout page said "Rest day. Nothing to do." until the app was opened again. Read from the code: a page that closes runs the
  code it was opened with, so Workout and Home worked today out with the week from before the change. The pictures opened the page in a way only
  tests use; practice days, equipment and competitions opened from the Workout page close the same way, so they could show it too (not
  tried one by one). Workout, Home and the calendar now read the one current plan and keep no copy. A new tap-through test compares the
  card right after keeping with the card after a restart.

- **Tell's answer isn't covered.** Words that came from Siri or search were read at once, and then the keyboard opened over the answer
  (on the smallest phone with very large text it hid "Nothing was changed today, so there is nothing to take back."). It stays closed now.

- **Tell never waits longer than it says.** Where the phone has Apple's language model, Tell gives it 8 seconds and otherwise uses its own
  reading. The limit did not hold when the model didn't stop by itself: a test case with a limit of half a second took the full
  3 seconds of the work. Now it does (`TimeLimit`, `TimeLimitTests`). Not tried with the real model on an iPhone.

- **A switch in dark mode shows whether it is on.** The dark pictures showed "Remind me on those days" as a blank white pill: iOS draws the
  knob white, and the app's accent colour is white in dark mode as well. Nearly every switch in the app had this. Switches, and the
  picked day in calendars, now have their own colour (`AppTheme.controlOn`): unchanged charcoal in light mode, lilac in dark mode
  (white on it 3.7 : 1). `tools/switches.test.mjs` finds a switch that forgets it. The same colours are on `master`.

- **After the workout, nothing asks about it.** With today's workout done or under way, "Change today" still offered "Less time today" and "No
  gym today", and the page asked "How many minutes do you have?" for a workout that can't change any more. Those are gone for today; what
  was already said stays there to be taken back, practice and games can still be changed, and tomorrow offers everything.

- **A game today can be added.** Under "Other day" the calendar marked today by itself while the button still said "Pick a day", and iOS
  reports nothing when a marked day is tapped: a game today could not be added there. It now starts with nothing marked.
- **The day before a game, setup and Home say the same.** The last setup page offered "Easy movement · 10 min" while Home called the
  planner's "Quick warm-up for tomorrow, 17 min" the first workout. Now both show the planner's warm-up under its own name; with pain
  the setup page stays with easy movement. A first workout a whole week away shows its date, because "Friday" on a Friday read as today.
- **Not knowing is an answer.** "It depends on my coach" in the setup was answered with "No days found in that". It now reads as "Not sure
  yet" (seven languages), "maybe practice on Friday" as a maybe on that day. Both are confirmed first and never replace days already said.
- **Not knowing about one day.** "I don't know about Friday", "Friday depends", "Freitag weiß ich noch nicht" in the setup marked nothing.
  It is now a maybe on that day, also beside something known ("practice on Monday, not sure about Friday"); anything more in the
  sentence (a sore knee) is still read for what it says. Days that come every week are listed from Monday, not from today. The Portuguese
  Friday was missing from Tell's word list (version 5); every weekday in every language now has a test. On the day page the mark for the
  minutes said is gone when no workout is left.
- **A practice day that becomes a day off says so.** The day page had its own rule for naming a day and put practice
  before the day off: after "I don't feel like training" → "Day off" it still read "Team practice · It already fits what you said". It now uses
  the calendar's order (`PlannedDay.main`), and a day that changes without a workout before or after is told as a change. Found by the picture
  test, not by the unit tests.
- **Midnight doesn't lose a workout.** Started at 23:40 and interrupted (a dead battery, a call), it was kept for six hours but no longer
  offered after 0:00. Home's night card now has a quiet "Finish your workout", the Workout tab its usual card; four copies of the rule became
  one (`DayFactsBuilder.openSession`). Not offered again when it was stopped for a lot of pain, the chest or the head: those reports hold for
  their day only, and midnight is no reason to go on. Not yet seen on a screen.
- **A workout that didn't happen isn't asked about.** "I didn't go to the gym yesterday" used to get "What did you train?". Now: "There's
  nothing to catch up on. Your plan only counts what you did." About today it gets the calm question below. "I'm not going to practice or
  the gym today" only took practice out and left the gym in the plan without a word; now both are off, in either order. "I just want to
  chill today" and "can I skip today?" get the calm question; "I want to rest between sets" is no longer a day off.
- **More than one day of rest can be asked for.** "I need a week off", "can I take a break this week", "ich brauche ein paar Tage Pause" were
  not understood at all; now they are days off, every day shown before anything is saved. "Coach gave us the week off" takes out practice
  only. "I have this week off" may mean school, and "two rest days this week" doesn't say which, so both are asked about. Still open: "less
  this week" — the only lighter week ATHLE has is the exam week, and calling it that would be wrong.
- **No motivation is an answer too.** "I don't feel like training", "kein Bock heute", "do I have to train today?" used to get "ATHLE
  didn't get that". Now one calm question: *Only 15 min · Day off · Keep my plan* (the short version only where the plan is longer than
  20 minutes; on a day with only practice *Day off · Keep my plan*, because the coach decides how long practice is; on a free day
  nothing is asked). "I don't feel like going to practice" and "do I have to
  train today?" with its question mark ask the same. A day without training is called "Day off" afterwards: somebody who
  would rather rest never said they can't train. Nothing is chosen for the athlete, nothing is argued with, and the usual
  page shows the day before anything is saved. "Not feeling up to the gym today" was even read as a workout already done.
  "I'm not feeling it today" asks the same; "Bin heute nicht in Stimmung" was even read as a swim already done. "I'm not feeling my left
  foot" goes to the pain page (numb, like "I can't feel my hand"), "Ich fühle mich heute nicht gut" to sick, as in English.
  **Words about life itself never get a workout answer**: "I have no motivation to live", "nothing matters anymore", "auf nichts mehr
  Lust" open "Need to talk to someone?" (they got "didn't get that" before). This widens what the existing safety path recognises, in
  English and German, not what it says; it belongs to the safety package Jacob has to approve before master.
- **Late, without equipment, or another day.** "Running late", "practice ran long" and "I'm stuck at school until 6" now ask how many minutes there are. "Move today's workout to tomorrow"
  and "I'll train tomorrow instead" open the day without a workout, with the days ahead that change: the planner picks the next day that fits,
  which may not be the one named, and nothing is kept before the athlete says so. "I'm at my grandparents without any equipment" is a day
  without a gym. A maybe about the gym, about training at all or about the minutes was offered as a certain change; now it gets the
  "Not certain yet" answer below. "I'm not training enough" no longer clears the day. Engine tests only; not seen on a phone yet. The sentences are
  ours, not from athletes. Still not understood: "I'm late for practice", "practice runs until 8 today".
- **"No legs today" trains something else.** "No legs today", "can I do upper body?", "Kein Bock auf Beine" open the day with an
  upper-body workout, the one the gym page would build, before anything is saved; Legs, Core and Full body are one tap away. Before,
  "I can't train legs today" took the whole day off, and "please no leg day" or "I skipped leg day" was saved as a **finished** leg workout
  (`master` still does that). Said beside pain, the pain page comes first; ill or with a head injury nothing else is offered. On a
  day without a gym workout the page says so, where it would have claimed "It already fits what you said". Only for today: "no legs
  tomorrow" and two parts at once ("no legs and arms") stay "not used" instead of being guessed. A told focus never sends somebody who
  starts at home to the gym. Engine and app tests pass (seen, kept and taken back with Undo). Seen in the simulator (English, German, dark,
  small phone): a day that already had upper body ("It already fits what you said.") and one that really changes ("I want to train legs today":
  Upper body 55 min → Legs 48 min, 2 exercises stay, 7 are new).
- **"I barely slept" is said once.** "I slept 4 hours", "Hab kaum geschlafen" got "ATHLE didn't get that"; "got like 3 hours of sleep" was
  even read as three hours to train. Now Tell says that sleep counts through the morning check-in and opens it, with the hours already
  shown as picked; only the check-in's own Next makes them an answer. No new rule: the check-in decides what sleep changes, as before.
  The hours stay in memory for that day only. "I usually sleep 6 hours", "I haven't slept in days", "my brother barely slept" aren't last
  night and stay unread. Seen in the simulator (English, German, dark): the answer, the first pages of the check-in
  (pain and illness still asked first and empty) and the page with "Under 6 h" shown as picked.
- **"Coach said no lifting today"** and "no workout today" were asked "What did you train?". Now they are a day without a workout, confirmed
  before it is saved; "light workout today" gets the calm question (short, day off, keep it), and "upper body today" shows that workout.
  "Legs today" alone may be a report, so it stays unread. Engine tests pass. The question with its three answers was seen in the simulator
  (English, German, Japanese, dark, small phone, very large text). No sentence here was typed on a real phone.
- **"I have to study tonight"** and other full days (homework, a job, babysitting, school that runs late) got "ATHLE didn't get that". Now they get
  the question "I don't feel like training" gets: only 15 min, day off or keep my plan, one tap. Nothing changes by itself, more exact words
  ("but I can do 20 minutes", "can't train", "my knee hurts") win, and without a day nothing is asked. Engine tests pass; not seen on a phone yet.
- **One plain thing is not asked twice.** After "Only 15 min" ATHLE asked "Did we get this right?" about the button just pressed, and "No legs
  today" went through the same page, although the day's own page shows what was understood beside the workout and saves nothing by itself.
  Practice, minutes, a day off and what to train, said alone about one day, now open that page directly; closing it leads back to the question or
  the words. The confirm page stays for everything it is needed for: several things, a sentence that wasn't used, a competition, the kit, days
  without a gym (reminders), pain and illness, and whatever Apple's on-device model read differently from our own rules
  (`TellPage.needsNoConfirming`). Engine tests and the app test pass
  ([check](https://github.com/jado-op/athle/actions/runs/53088139339)): looking saves nothing, closing leads back to the words. Seen in the
  simulator (English, dark, small phone). On a day that already fits, the button still says "Remember it".
- **"No legs tomorrow"** and other later days got "ATHLE didn't get that". Nothing is saved for them on purpose (a later workout depends on what
  happens until then), and now the answer says so: "ATHLE picks what you train on the day itself. Say it again that day." Engine tests pass.
  Open question: remembering the wish until that day would be better than asking the athlete to say it twice. It needs a rule for two days in
  a row with the same focus, so it isn't built.
- **On a day without a workout** these sentences answered "No workout today.", which reads as if ATHLE had just cancelled one (seen in the
  pictures of 1 January). Now: "Your plan has no workout to do today, so nothing changes."
- **A maybe gets an answer.** "Practice might be cancelled today" was answered with "ATHLE didn't get that", while "could be", "may be",
  "wahrscheinlich" and "if it rains" were read as if practice were really off, and "I might not get to the gym" was asked "What did you
  train?". Now a maybe never becomes a change. Tell says "Not certain yet. No practice", leaves the plan alone and offers the day as it would
  be, through the same page as every other change. It offers whichever day differs from the plan, and nothing when two days are possible or
  something else was said with it. **Found on the way (`master` reads it; the rewrite of Tell in `1a401d1` lost it):** "I might have hurt my knee at practice" was set aside as a maybe
  about practice. Pain is now read first; the athlete still confirms it.

- **The body is read whatever else the sentence says.** Tell stopped reading as soon as a sentence was about a game, a "no" or a moved
  practice. Three kinds of gap, checked by running the same sentences through `master` (`382dd00`) and this branch:
  - **Lost by our own rewrite of Tell (`1a401d1`), fine on `master`:** "Practice moved to 7 my knee hurts", "My knee hurts when I practice on
    Mondays", "I might have hurt my knee at practice", "I never said this but my knee hurts". Read again here. So the foundation still has them.
  - **Missing in both, serious:** "No practice today, I have a headache after getting hit" said nothing about the head, because the "no" was
    taken for "no headache". Now the pause comes as without the "no". `master` doesn't know "a headache after getting hit" at all.
  - **Missing in both, everyday:** "I can't put weight on my foot after the game", "I can barely walk after practice", "My knee is sore", "My
    knee is bothering me", "My calf cramped up". On `master` "I can barely lift my arm" is even offered as a workout.
  "Barely" next to walk, lift or bend no longer means "a little" pain. A place said in the same sentence isn't asked for again.
  1,170 made-up sentences (43 ways to say pain, two sets of everyday contexts) went through both versions: every one is heard here, and none that `master`
  hears is lost. "My head hurts" asks whether there was a hit, where `master` pauses at once; that was decided earlier. The other way round,
  380 made-up sentences where the athlete isn't hurt: "Practice was a pain", "Foam rolled my back" and "My little brother hurt his knee" no longer
  open the pain page, and "Our goalie got hit in the head" no longer pauses the athlete's training (the safety line still shows). One is
  still read too carefully: "Practice moved to 7 and mom has a headache". The sentences are made
  up by us, not collected from athletes. No new rule about training: everything ends on the existing pain page, question or head pause, and the
  athlete confirms as before. **For Jacob and the review:** reading a sore joint as pain, and all of the above before it goes to `master`.

- **What was checked, 31 December (state `f4b8330`, both phone sizes, simulator).** All pictures of the change page, Workout, Home and Tell in
  English, German, very large text and dark, plus Japanese on the small phone: the Workout card right after keeping reads the same as after a
  restart in every look, and Tell's answer is readable. App tests of `e47db71`: 1,705, 4 skipped, 0 failures
  ([run](https://github.com/jado-op/athle/actions/runs/53028133494)); tap-through tests of the same state: 50, 25 skipped, 0 failures. Apple's check of Home on the usual phone finds no cut-off text, no unnamed
  or too small button. Its contrast warnings don't hold up (it warns about black on white), so contrast was measured in the pictures: of 948
  texts, those in full view reach about 4.5 : 1 or more; the lower ones are lines passing under the card while scrolling. Not
  checked: VoiceOver used by a person, a real iPhone or Watch, athletes, native readers.

## Home again, and a gym that closes early (1 January 2027)

111 everyday sentences about coming back and about the gym were read by the real parser. These were wrong:

| Said | Before | Now |
| --- | --- | --- |
| "I'm back from vacation", "Vacation is over", "I'm home again" | A new week of holiday, or nothing | The time away ends today. A later trip stays. Somebody who isn't away is told so, and nothing changes |
| "I'm on vacation, back on Sunday" | A holiday that starts on Sunday | Away from today until Sunday, the day of the journey included |
| "I'm back in the gym" | A finished back workout | Asks what was trained |
| "The gym closes at 9 tonight" | No gym all day | Asks how many minutes there are |
| "Film instead of practice on Thursday" | Practice on Thursday | No practice on Thursday |

The "I'm back" button on Home had the same gap: of a holiday told in advance it ended only today, so the holiday was back the next morning, and its
reminders kept coming. Button and sentence now end the time away in the same way, reminders included.

## School finals are not a game (1 January 2027)

| Said | Before | Now |
| --- | --- | --- |
| "Finals start Monday" | A game on Monday | Exams that week: fewer, shorter workouts |
| "Finals next week", "I have finals next week" | Not understood | Exams next week |
| "Exams are over", "I'm done with finals", "Prüfungen sind vorbei" | Not understood, the lighter weeks went on | The exam week ends, with the marked weeks right after it. If no week is marked, or the school calendar has exams, it says so and changes nothing |
| "Exams next week" on a phone whose week starts on Sunday (US) | The right week was saved, the page named the week before | Both name the same week. Said on a Sunday, "next week" starts tomorrow |

"The finals are on Saturday", "We're in the finals" and "swim finals tonight" stay sport. "I have finals on Friday" can mean either: it is still read as a
game and shown as a row before anything is saved. Checked by rules on Linux only; the saving itself has an app test that runs on the Mac.

Coming home never lifts a head-injury pause or a sick day. Somebody marked as sick is pointed to "I feel better" on Home, a button that works in every
language. "I'm back from the flu" counts as feeling better: this is health reading and needs Jacob's recorded OK before master, like the pain changes.

Checked: 1,285 engine tests on Linux, the pain sentences read exactly as before. The stored days away have an app test that runs on the Mac only. Not seen in
pictures yet. The sentences are our own, not athletes'. After Undo the away reminders that were cancelled don't come back.

### The week knows that something hurts (1 January 2027)

A gap from the first review (docs/project-two/living-week): with a sore knee, Thursday still said "Legs · 48 min" without a word. Nothing unsafe could start (the
question comes again each morning), but the week promised something it couldn't know. Now the "Next" row in the Workout tab and that
day's own page say: "Planned as if nothing hurts. If it still does, the workout changes that day." Only for a later workout
that really loads the sore place (the same rule that keeps it out of today's workout): a sore knee says nothing over an upper
body day. Not for a head hit, which pauses training, and not once the pain is gone. Nothing is replanned; no rule changed.
Tests: `NowCardTests` (when the line stands), `DayChangesTests.testLaterDaysThatLoadASoreSpotAreKnown` (which days; iPhone only).
The first version stood under the week whenever any later day was meant. The pictures showed the fault: under "Next: Saturday · Upper body"
it read as if it were about Saturday. It now stands only beside the day it means.
With very large text "Calendar" broke into "Calen-dar" beside "This week"; the two now stand under each other when they don't fit.

### Words ATHLE can't read: "What does it change?" (1 January 2027)

"The gym is packed", "the bus is late", "I overslept", "Ich habe verschlafen": 27 of 30 made-up everyday sentences changed nothing,
and the answer was three examples that had nothing to do with them ("Game on Saturday"). Teaching it one phrase after another
never ends, and not in seven languages. Now ATHLE asks the only thing it needs: **What does it change?** *Less time today · No gym · I can't
train · Something hurts · Nothing.* One tap leads to the question that already exists for it, and nothing is saved on the way.
Less time is offered only when there is a workout today; while training is paused or the athlete is ill, only pain and "Nothing".
The same answers aren't repeated among the tiles below. Works for any sentence in any language, because the athlete says what it means.
Tests: `TellPageTests.testWordsItCantReadAreAskedForWhatTheyChange`, `DayChangeUITests.testWordsItCantReadAskWhatTheyChange`.
Kept for later, not built: remembering on this phone what an athlete's own words meant last time.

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

### "No gym today" without an extra page (1 January 2027)

Seen in the pictures: "20 minutes, no gym" today showed "Remind me on those days", switched on, although both were about today. Saving then
asked for permission to send notifications, for a reminder whose time had mostly passed. A reminder now needs a day after today: the switch
only stands for those, today is never scheduled, and without such a day the phone isn't asked. "From tomorrow" is no longer sent the evening
before when it already holds today. With the switch gone, a plain "No gym today" has nothing left to confirm: it opens the day's page at once,
like "No practice today". Tests: `TellPageTests.testRemindersAreOnlyForDaysAhead`, `testOnePlainThingIsNotAskedTwice`. Not checked: real
notifications on a phone.

### A question says what it is about (1 January 2027)

"Practice finished early and tomorrow's game was moved" was answered with "How many minutes do you have?" and nothing else: two things said,
one question, no link between them. Every question in Tell now carries the athlete's own words above it, small and at most two lines. No
new sentence to read or translate. After a tapped answer without words nothing stands there. Seen in the pictures afterwards: "How many minutes
do you have?" still didn't say what for. It asks "How long can you train?" now, and the way past it says what it does: "Keep my plan", not "Skip". The words now also stand over "Did we get this right?", and a tap on them leads
back to the field (also from a question, where a misread sentence had no way back). That replaced the button "Change what I wrote", which stood half
behind the bottom button with very large text. Pain that was only tapped can't be lost that way: then the words are plain text. Test: `DayChangeUITests.testWordsItCantReadAskWhatTheyChange`.

### The calendar changed today (1 January 2027)

Read in the code: every calendar, also one on this phone, was read at most every three hours, and the plan was only made again after
everything else that waits for the network. Practice cancelled at two could still stand there at four, with the workout that belongs to a
practice day. Now a calendar on the phone is read each time the app comes up and whenever iOS says it changed; a linked one after half an hour;
and the plan, Home and the workout follow at once.

Right under the main card, on Home and on the Workout page, one line says what it was, where the athlete's own changes of the day stand too
(not in "Plan changed", which is off the first screen): "Practice at 4:00 PM is off today", "Practice is at 6:00 PM today, not 4:00 PM", "New today: Game
at 5:00 PM". Only for what hasn't started, only compared with a calendar the athlete had before, never for a game they had put in themselves, and
never against their own word about the day ("we do have practice"). Off and on again before they look is no change. Closing the line is
having read it. The days after today keep `PlanChanges`. The comparison is one day's practice and game times, on this phone only
(`week.calendarToday`).

Tests: `CalendarTodayTests` (Linux), `CalendarSyncTodayTests` (app, no network). Not checked: a real calendar on a real phone, and how often
team apps update their links (a link can be hours behind by itself; the app can't change that). While the app stays closed nothing is read, so
no message comes.

### Three things only the pictures showed (1 January 2027)

All tests were green, and the day page still had three faults. On a day off the yellow card kept the pale bar of the old workout with nothing in front of
it, which looks like something still loading: the bar is now only there with a workout. Under it stood "Because it is a day off." over "Upper body → Day off":
a reason that repeats the result is left out. And one button for the minutes read "…" where "45" belongs: the shared row of buttons gave every
button exactly the width of its text, and a rounding error was enough to cut it. It now rounds up to a whole point, on every page that uses the row.

On setup's last page "More time? 16 min" stood beside a 14-minute workout. The line is only there when the other workout is at least five minutes longer
(or shorter, for "Less time?"). Test: `SetupPlanTests.testAFreeDay`.

### Questions closed halfway go on where they stopped (1 January 2027)

The morning check-in and the evening questions kept nothing but pain until their last page. From the second page on the
only way out is a swipe down, so one swipe too far, or the phone ringing, meant starting over. Now they open again at the
same page with the answers in place, and Back still leads to every one of them.

- Kept **in memory only** (`UnfinishedAnswers`): nothing half answered is stored, backed up, sent or read by the plan. If
  iOS closes the app, the questions start over.
- For an hour in the morning and four in the evening, the same athlete and the same day. How a body feels doesn't stay true.
- They start over as soon as something was said elsewhere in between (pain in a workout, hours in Tell ATHLE, a check-in on
  the Watch, a practice or game rated): an older answer never stands over a newer one. Pain keeps being saved on its own page.
- Log out and delete forget them.

The workout editor threw every change away on ✕ or a swipe, without a word. With something changed it now asks "Save this
first?", like the pain page; with nothing changed it just closes.
The form for a game's result does the same. Adding a game stays as it was: two taps, nothing much to lose.
So do three more pages that lost everything the same way: changing a workout already done, the practice log with its note, and the
season review. With something still missing for a save (the practice log needs "How hard?") the question is "Close without
saving?". One shared piece, `AskToSave`, carries it. In the practice log, picking the other sport no longer empties the form when
neither sport has a log that day; only the sport's own words go. Test: `PracticeLogDraftTests.testAnotherSportKeepsWhatWasSaid`.
Setup and Tell ATHLE already kept what was written. All four checks are green on `12dc5f3`. Seen on both iPhone sizes (`403cfed`).

### "I'm so nervous": an answer, not a question back (1 January 2027)

Nerves before a race, a coach who shouted, a place on the bench: an athlete writes that into the one field that says "Tell ATHLE", and was asked
"What does it change?". Most of the time it changes nothing. Now one calm sentence answers, it says that the plan stays as it is, and three things
that are already in the app stand below it: the breathing exercise (nerves and stress), one short lesson where one fits (not after "I got benched"), and "Need to talk to someone?".

- Nothing is stored, nothing goes to the twin, the plan doesn't move. ATHLE doesn't guess what somebody should feel or do about it.
- Whatever else the message says is read as always: "I'm nervous about tomorrow's game" still offers the game, pain stays pain, "too stressed to
  train today" gets the question about less today, and "I want to be less nervous" is saved as a goal.
- Only the athlete's own feeling counts ("my brother is nervous" doesn't). Seven languages; the word list has version 6.
- Sadness that lasts ("sad all the time", "sad for weeks") and "I hate my life" open "Need to talk to someone?" at once. **Safety content: needs
  Jacob's recorded OK before master.**
- Tests: `TellPageTests.testAFeelingGetsACalmAnswerAndChangesNothing`, `testAFeelingNeverHidesWhatElseWasSaid`. Seen on both iPhone sizes (`403cfed`).

### "I have a game next week": which day? (1 January 2027)

ATHLE made the day up. "I have a game next week" offered a game on Sunday, "I have a game this week" a game on every day that was left, and "a game
this weekend" one on both days. Whoever saved it had days planned around games that don't exist. Now a week or a weekend without a day is asked:
"Which day is the game?" with the days it can be, more than one can be picked. "Two games this weekend" and a tournament still take both days. Apple's
on-device model may not guess the day either. Setup never placed such a game and says that something is left.
Tests: nine sentences in `TellSentenceTests`, `LivingWeekTests.testAGameWithoutADayIsNotPlaced`. Seen on both iPhone sizes (`403cfed`).

### "I joined a gym": the page where it is set (1 January 2027)

What changes for good has a page of its own in the app, and Tell ATHLE didn't know it. "I joined a gym", "I want to train 3 days a week", "I play
lacrosse now" and "I hate burpees" were asked "What does it change?", and "I don't have a gym anymore" counted for one day. Now one sentence says
that it has its own page, and one button opens it with what was said already picked: the full gym, the dumbbells, three days, Saturday and Sunday.
The athlete sees it there and saves it there; the words alone change nothing. An exercise is swapped in today's workout, so that opens instead.

- Only a clause that says nothing else counts. "I don't have a gym today" stays one day, "I can't do squats" may be pain and is asked about,
  "we practice 3 times a week" is the team's. English and German so far; the other languages still get the question back.
- Left out on purpose: food and weight.
- Found on the way: "Change my workout to 20 minutes" was saved as a finished workout. It is now today's time.
- Tests: 24 sentences in `TellSentenceTests`, `TellPageTests.testALastingChangeIsSentToItsPage`. Seen in pictures on 2 January (below).

### "I have finals on Friday": school or sport? (2 January 2027)

Tell ATHLE booked a game for that sentence. For a student it usually means exams, which make the week lighter; a game does something else. The words
don't say, so one question does: "School or sport?", answered with one tap. Skip changes nothing.

- Asked only when it is open. "My math final", "finals next week" are exams; "the finals", "swim finals", "we have finals", an opponent, a
  weekend or an evening are a competition.
- Found on the way: "I have finals tomorrow and a game on Saturday" put a game on tomorrow and lost Saturday. Both days now stay. "Prelims on
  Friday and finals on Saturday" are two competition days (Saturday was lost), and "we play the finals" no longer names "Finals" as the opponent.
- Known limit: exams that run over a weekend mark only the first week.
- Tests: 21 sentences in `TellSentenceTests`. Seen on the larger simulator (light, dark, very large text). English only.
- A student's week, read wrong until now: "I only played 10 minutes today" shortened today's workout to 10 minutes; "open gym tonight" and "lifting
  with the team on Monday" were asked what they trained before they happened, and "I have leg day today" was saved as done; "PE" was a foot
  (Portuguese), "skiing" became "skipping", "SATs" were unknown. What Tell can't place is now asked "What does it change?" in the athlete's own words.
- Practice off for a while: "for two weeks" took only today off, "until after Christmas" took off 7 January alone, and "over winter break" today's
  practice. Now as long as they said; "until Monday" gives Monday's practice back; a break without dates is asked about. "A day off school" was
  saved as a day without training. "I pulled an all-nighter" leads to the check-in like "I barely slept". Still open: tryouts are shown as a game.
- The pages lasting changes open, looked at on both phones (light, dark, very large text; state `237bda7`). Two faults found: after "I joined a gym"
  the equipment page added the whole gym without showing that "Full gym" is picked, and the week page's introduction pushed the choice below the
  screen with very large text. The picked answer now has its check, the introduction is one short sentence. Both seen on the larger simulator (`60a9f22`).
- "I already did my workout": the question "What did you train?" leads with "As planned" and what the plan had (for example "Legs · Core · 35 min").
  One tap answers what and how long; how hard it was is still asked, because only the athlete knows. Shown only while today's workout is still to come;
  nothing is chosen beforehand. Test: `TellPageTests`. Seen on the larger simulator (light without a workout that day, dark and very large text with one); tapping it was not photographed.

## Finish is the end, not the answer after it (1 January 2027)

After Finish comes "How hard was the workout?". Until now the workout was only saved with the answer (or Skip). Whoever put the phone into the
bag there had a screen that stayed on, a workout still on the Lock Screen and minutes that kept counting. If iOS closed the app, Home offered
to "Continue" a workout that was over, and after six hours it was filed with three minutes a set instead of its length. Found by reading the
code with the question "what if nobody answers?", not by a report.

Now Finish itself ends it: the minutes stop, the screen may lock, the Lock Screen card goes, and the phone remembers the moment. If the app is
closed on the question, the next start files the workout as done with its real length and without a rating; nobody's effort is made up, and
it can still be given later. "Go back" on the question opens the workout again as it was. "End it here" on Home uses the real
length too; the estimate is left only for a workout this phone kept no times for. The moment is kept on this phone only, no stored format changed.
Tests: `CorrectnessTests.testAWorkoutEndsAtFinishNotWhenTheQuestionIsAnswered`, `AthleteJourneyTests.testAFinishedWorkoutIsDoneWithoutAnAnswer`,
`WorkoutEndUITests`. It is written to Apple Health at the next start of
the app, with its real length, like one that was rated. Not tried with a real Apple Health.

### After midnight: one question about yesterday, not two (2 January 2027)

The pictures showed it: Home said "Sleep well. Everything else can wait.", offered "Answer about yesterday", and asked "How was practice yesterday?"
in a card right below. The link asks the same. The card now waits until five in the morning, like everything else. Test: `PracticeRoutineTests`.

### On a US iPhone the gym week was a day early (2 January 2027)

The rule is "experienced athletes lift Monday to Saturday, Sunday off" (owner, 27 November 2026) and Mon/Wed/Fri for three days. The planner
counted from the first day of the phone's week. In the US that is Sunday, so an athlete without practice got Sunday to Friday with Saturday off,
and Sunday/Tuesday/Thursday for three days. Now it counts from Monday everywhere; where the week begins on Monday nothing changes, and no training
rule changed. Weeks with practice place their gym days by the schedule, as before.
Found by `DayChangesTests.testAnotherFocusIsSeenKeptAndTakenBack`, which failed because the run passed midnight into a Saturday (check 53218672377).
Test: `WeeklyProgrammingTests.testGymDaysAreTheSameWeekdaysWhereverTheWeekBegins` (fails on the old code). **`master` has the same code.**

The same look found the Home Screen widget counting another week than the app: the app's "This week" follows the phone (B095), the widget always
began on Monday (B231). On a US Sunday the app showed the new week and the widget the old one. The widget now follows the phone too, and its
letters come with its dots. Widget data saved by an older version still reads as Monday first. Test:
`DayCardTests.testTheWidgetsWeekBeginsWhereThePhonesWeekBegins`. The widget itself was not seen on a screen yet. Left as it is: the weekly review
counts Monday to Sunday everywhere.

### Every set done, Finish forgotten

Last set, phone into the bag, and iOS closes the app: Home asked to "Finish your workout", 6 of 6 exercises done, with "Continue". There was
nothing to continue. A workout whose every planned set is logged now counts as done when the app opens again, with the length it really had and
without an effort rating (nothing is made up; the pencil in the history can add one). The same rule as for a workout whose effort question was
never answered (`OpenWorkout.isOver`). A workout with something skipped or left out stays open, because the athlete may want to go back for it, and
so does one started without a list. While the workout is on screen nothing changes: "Every set done", with Finish. Tests:
`CorrectnessTests.testAWorkoutWithEverySetDoneIsOverWithoutFinish`, `AthleteJourneyTests.testAWorkoutWithEverySetDoneIsDoneWithoutFinish` (Mac only).

### "I missed practice on Monday" took the next Monday off (2 January 2027)

Found by trying everyday sentences, not by a report. Tell read the weekday as the coming one, so an athlete who told ATHLE about last Monday lost
next Monday's practice from the plan. "I missed practice yesterday" wasn't read at all. Both now mean the day that is over: the same answer as
"Didn't go" on Home. It is shown before it is saved ("Your plan no longer counts it as training."), and Undo takes it back. A practice the athlete logged is never
deleted by this sentence; Tell says where it can be changed. "I missed practice this week" names no day, and a friend who missed practice is not the
athlete: both change nothing. "I'm going to miss practice on Monday" is still next Monday.

With it: "I stayed up until 3", "I went to bed really late", "Ich bin erst um 2 ins Bett" lead to the check-in like "I barely slept" (a late night
still ahead does not); "I'm watching the game tonight" is no game of the athlete's own (it was booked as one, or read as an aching body: the typing
correction turned "watching" into "aching"). Tests: `TellSentenceTests.testAMissedPracticeIsNeverTheNextOne`, `testALateNightIsANightAndNotAPlan`,
`testWatchingAGameIsNotPlayingOne`, `TellPageTests.testAMissedPracticeBelongsToTheDayThatIsOver`. The saving itself (`PracticeAnswers`) has no test
of its own here. Not read yet: "I missed the game yesterday", "I missed two practices".

The pictures of `60a9f22` (run 53235160391) were looked at on both phones: the finals question, "As planned", the equipment page and the short week page
are right, also in dark mode and with very large text. The short workouts in them (10 and 13 minutes) come from the demo athlete's open sore knee.
For the coach review: with a sore knee the engine gave this athlete 17 to 30 minutes on gym days against a target of 35 to 75; not changed here.

**The same mistake with games.** "I missed the game on Saturday" added a new game for the next Saturday; "I missed the game yesterday" and "The game
yesterday was cancelled" weren't read. They now take that day's game off, shown before it is saved and undone with Undo. If its result or rating is already
saved, nothing is removed: Tell says so and where to change it. "I missed the game and practice yesterday" means both. Sentences about a game they played
("I missed a lot of shots", "I missed half the game") or somebody else's never add or remove one. "The game on Saturday got cancelled" still means the coming
Saturday, and the row names the date. Not read: "I missed the game" without a day, "I missed two games". Tests: `testAMissedGameIsNeverTheNextOne`,
`testAMissedGameBelongsToTheDayThatIsOver`.

**What is over changes nothing ahead.** "I had a game on Saturday" booked a new game next Saturday; "I was on vacation last week" started a holiday today;
"I had a math test on Monday" made next week an exam week; "I had a day off on Monday" took the coming Monday off; "had a game on Saturday and won 3-1" saved the
result for today. Now a past game, holiday, trip, exam or day off leaves the coming days alone. For a game that is saved and has no result yet, Tell offers its result
page with one button; if none is saved, it says how to add the result. A result said with its day goes to that day. Surgery, school and appointments stay unread as before.
**"I won" counts too.** Tell only understood "we won", which a runner or wrestler never says. "I won", "I lost in the second round", "I won gold" and "I came
third" are read, and places in Spanish, French, Italian, Portuguese and Japanese (word list version 7). "I lost my phone" and "I won a bet" are not results.
Known: "We won the first game and lost the second on Saturday" saves the win for today. The demo athlete's game of yesterday: `-demoGameYesterday`.
Tests: `testWhatIsOverChangesNothingAhead`, `testAGameThatIsOverCanStillBeRated`, and on the simulator `YesterdaysGameUITests`.

### "We have team lifting on Tuesday and Thursday" (2 January 2027)

Most school and college teams lift together, and ATHLE had no place for it. The sentence was read as a request for a workout, and the plan put its own gym day on
top of the team's.

**What changed.** "Team lift" is now a kind of practice in every sport, next to On snow, Dry land and the others. Tell reads it for every week or for one day, and the
schedule page offers it on each practice day ("Team lift", or "Practice and lift" when the day has both). Each team lift of a week takes the place of one of ATHLE's gym
days, the day itself gets easy movement, and the evening asks about it like any practice. Athletes without a team lift are never asked about one. If the athlete chose
their own number of gym days, that number stays. A team calendar that cancels the day cancels the lift too.
**Also read now.** "I'm a goalie now" opens the page for sport and position. "I played pickup basketball" is a workout of that sport. "I did yoga" and "I went for a walk" need no
change, and Tell says so. "We got knocked out of the playoffs" gets a calm answer; "I got knocked out" alone stays a possible head injury. "Coach said no lifting this
week" gives days without a workout for as long as it was said.
**A saved result opens from Tell.** Asked about a game that already has a result, Tell only said where to find it. Now its button opens what was saved.

For the coach review: whether a team lift should count as one full gym day. ATHLE doesn't know which muscles the team trained, so the gym advisor can't rest them.
Not read: "No team lift tomorrow", "Team lift is cancelled tomorrow" (Tell asks "What does it change?"). The names "Team lift" and "Practice and lift" are saved with the practice
days; older builds ignore them.
Tests: `testTeamLifts`, `testPositionsPickupGamesAndEasyMovement`, `testTeamLiftsSayWhatTheyDoToThePlan`, `testATeamLiftIsAPracticeThatIsGymWork`,
`testTeamLiftsTakeThePlaceOfGymDays`, and on the simulator the end of `YesterdaysGameUITests`.

### "Hard practice tomorrow" (2 January 2027)

The planner has always known hard and light practices: after a hard one the athlete's own workout is shorter and easy on the legs, after a light one there is a little more
room. But it only learned that from a calendar title or in the evening, when it was too late to plan with. Tell read "hard practice tomorrow" as "practice tomorrow" and
dropped the word that mattered; "walkthrough tomorrow" and "practice will be light today" weren't read at all.

Now how hard a practice will be is saved for that day (`week.practiceExpected`, on the phone only, never backed up) and the week is planned with it. Scrimmages, two practices in a day and fitness tests count as hard,
walkthroughs, shootarounds and recovery practice as light: the same words that already counted in a calendar. No training rule changed. It stays an expectation: the evening still asks how it was,
that answer wins, and it never counts as reported effort. Not read: "practice is optional", "practice starts an hour later", "only an hour today", "We scrimmage Central on Saturday".
Tests: `testHowHardAPracticeWillBe`, `testAHardPracticeTakesRoomAndALightOneGivesIt` (the sentence Tell shows, checked against the planner), `testAPracticeSaidAheadIsExpectedNotReported`.

### "What's my workout today?" (2 January 2027)

Asked about the athlete's own plan, Tell said "That's a question. There is no lesson on it yet." and "I'm at the gym now" was met with "What did you train?". The plan knows the
answer, so it gives it: today, tomorrow or a weekday, the next game, practice or workout, the week, and why today's workout is as it is. One button leads to
the page it is on: today's workout, the competitions, the practice days.

- The answer is the saved plan (`PlanRecord`), word for word what Home and the calendar say. Nothing is decided here, nothing is saved, no model writes it.
- Only a message that is nothing but the question is answered (`TellGuard.planQuestion`). With pain, illness or anything else in it, it is read as before. "Should I rest today?" and
  "Should I train if I'm sick?" are not answered with a workout.
- A day off, a sick day or a pause offers no workout. A plan built on another day is not used.

Limits: English and German. Not answered: "When do we play Central?", "Is practice cancelled today?", "Can I train today?".
Also found: the typo correction turned the German "sieht" into "steht". Tests: `testQuestionsAboutTheOwnPlan`, `testAPlanQuestionIsAnsweredFromThePlan`, `testWhatComesNext`.

Found on the way: "I did legs today and no practice tomorrow" took *today's* practice off and lost the workout, and "I did legs today and we have a game on Saturday" was not read at all.
Something done and something coming now keep their own days (`testAWorkoutDoneAndWhatIsComingKeepTheirDays`).
