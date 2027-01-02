# The 87 improvement ideas, sorted

Issue #44, second comment, compared with the product branch at `376c191c`. Nothing here was built by this task. The choice is Dominik's, and
Jacob's where the last column says so. Details of each idea: `docs/ux-fixes/open/`.

How to read it: **value** (for athletes) and **risk** (technical) are my estimate, not a measurement. **Overlap** comes from commit messages
and searches in the code, not from using the app:
- **done already**: a commit on this branch names the idea, or its texts are in the code. Look at it on a phone before closing it.
- **in progress**: part of it is there, or Dominik's current work covers the place.
- **none**: I found no sign of it. **contradicts**: it goes against a recorded decision.

Count: 44 done already, 26 in progress, 15 none, 2 contradicts. The list in the issue calls nearly all of them open, so that list is out of date.

## High value

| Idea | Risk | Overlap | Where, or what is missing |
| --- | --- | --- | --- |
| **F098** Say "each side" where the exercise needs both sides | low | none | content only: 69 exercises to check by hand, ships without an app build |
| **F056** Result says what to do and opens the workout | medium | none | the result page still opens with "Today's readiness" |
| **F032** Ask "What did you do today?" when the app knows nothing | medium | none | a first evening with nothing known still has no such question |
| **F306** Rewrite the 25 longest and hardest app texts | medium | none | 25 texts in seven languages; safety texts among them need Jacob's OK |
| **F195** One name, and a door where people look for it | low | in progress | one name is in; check whether Home keeps its row. Tell ATHLE is Dominik's current work |
| **F061** Questions and reasons in words a 13-year-old uses | low | in progress | the pain question still has the old words ("how is it now?") |
| **F028** Ask for the reminder after the first check-in, not during setup | low | in progress | the Home offer exists; the setup side belongs to the Living Week |
| **F210** Give new users a visible way to add their first game | low | in progress | no "Next game · Add" row found on Home; the now card covers a day with a game |
| **F243** Country helpline inside the Safety Center, honest export text | medium | in progress | 1a4c35fa: helpline row in; the full export is connected on this branch (B186) |
| **F289** One word per thing for training | medium | in progress | changes words in the whole app and seven languages; agree the words first |
| **F035** Save every answer at once and let the evening be reopened | medium | in progress | an unfinished evening is kept for 4 hours, in memory only: a restarted app loses it |
| **F039** One game form, split sensibly between evening and games hub | medium | in progress | 70d06e90 folds the details; the evening's result row was not found |
| **F055** First check-in: 3 pages instead of 8, safety first | high | in progress | built behind a switch that is off (NowCard.shortCheckInShips); safety questions, Jacob's OK |
| **F060** 'Something's different' becomes 2 pages | high | in progress | same switch as F055 |
| **F004** Ask for the account later, when there is something to save | high | in progress | LaterAskViews; belongs to the Living Week setup, and to sign-in on Jacob's side |
| **F049** Turn 45 equipment chips into one question | low | done already | 05d40053; the Living Week setup asks the same three rows |
| **F249** Show the real emergency number and helpline as buttons | low | done already | 1a4c35fa, f54ea8f7 |
| **F287** Words before numbers, and never a scale where high is bad | low | done already | 33b997d7 |
| **F026** No sheets on top of the first Home | low | done already | adcfc7ca |
| **F272** One short Health ask, at the right moment, never twice | low | done already | adcfc7ca |
| **F321** Put words under the tab icons and give the bar solid ground | low | done already | 1fd70e49 |
| **F245** Safety Center: actions first, reading below | medium | done already | 1a4c35fa; safety wording, needs Jacob's recorded OK |
| **F024** Replace the 6-page tour with seven hints at the right moment | medium | done already | 1a4c35fa; the tour stays in Help |
| **F317** Allowing Apple Health must show something at once | medium | done already | 97c83d0d, 785b94e7; needs a real phone with Health data |
| **F278** The morning and evening message is the plan itself | medium | done already | efd15c65 |
| **F330** One way to save on every page | medium | done already | 4f547bed; protects against lost input |
| **F047** Ask for practice days in setup, together with the season | medium | done already | c0f553be; the Living Week starts with exactly this |
| **F051** End setup on the first workout, not on a count and six tour pages | medium | done already | c0f553be (SetupFirstWorkoutPage) |
| **F034** Effort in words first, the 0-10 grid on request | medium | done already | b1ece1bf; the findings file still says "started" |
| **F037** Head injury and pain in the workout check: same words as the evening | medium | done already | b1ece1bf; safety wording, the findings file still says "started" |
| **F128** Plain names for workouts | medium | done already | f23c1ae8 |
| **F212** Add a game: ask, don't guess, and show what changed | medium | done already | 70d06e90, 2129b544 |
| **F214** Games from a calendar: deleting and editing doesn't last | medium | done already | 70d06e90, da7a8e7d; see B151 in REGRESSION.md for what is left |
| **F247** Head-injury page: what to do now first, no step preselected | high | done already | 1a4c35fa; head-injury page, needs Jacob's recorded OK |
| **F296** Ask lifting experience and stop guessing "Some experience" | high | done already | 47fa79f0; changes the starting load, so simulation first |
| **F311** Plan the first week from the day someone joins | high | done already | 676dbeb1; planner change, keep its tests |

## Medium value

| Idea | Risk | Overlap | Where, or what is missing |
| --- | --- | --- | --- |
| **F041** One small reflection question instead of 18 chips | low | none | chips still come first |
| **F007** Shorten the consent card in all four states | medium | none | consent card for under-16s; wording needs Jacob's OK (legal) |
| **F290** Explain only seven words, at the word, in the reader's level | medium | none | no word help found in the code |
| **F094** Swap in two taps, without an instruction paragraph | medium | none | no sign of it in the commits; the preview still opens a separate editor |
| **F274** Be honest that free only tapers for the next game | medium | none | changes what is free: Jacob's decision |
| **F033** One page per practice or game instead of two or three | medium | none | practice and effort are separate steps |
| **F310** Give explanations a short and an exact version | high | none | two versions of every explanation in seven languages |
| **F262** Sharing a workout: one code, one button; opening one: straight to the workout | low | in progress | link and code both there; the page was not compared with the proposal |
| **F342** Past workouts say what they were | low | in progress | 0d402b96 says "part" |
| **F040** Done pages that say what happens next | low | in progress | the evening shows tomorrow; the workout side was not checked |
| **F219** Interview question stands before the first lesson | low | in progress | questions moved to "About you"; one after a lesson was not found |
| **F227** Long reads start with what to do | low | in progress | the week's steps come first; titles were not compared |
| **F253** Plain words for who to ask, and a shorter low-energy card | medium | in progress | the word "physio" by country exists (SafetyHelper); the shorter low-energy card not found |
| **F113** Evidence page becomes 'How I know this' and drops the statistics tiles | medium | in progress | fd2797f2 rebuilt the page; the title "How I know this" is not in the code |
| **F292** Plain names for lists, logs and pages | medium | in progress | some pages renamed one by one; a full pass needs all seven languages again |
| **F340** One 'Strength and tests' page instead of three lists | medium | in progress | fd2797f2; no page called "Strength and tests" |
| **F298** Help follows what the athlete has done, not days since install | medium | in progress | Hints.swift and AdaptationBuilder count workouts and mornings |
| **F052** Move device, reminder and look out of setup and stop asking for Health twice | medium | in progress | LaterAskViews; rest belongs to the Living Week |
| **F324** One coloured card per screen: the thing to do now | medium | in progress | the coloured cards on Campus were not compared |
| **F282** Live Activity says what to do next | medium | in progress | sets are on the Live Activity; the rest needs a real phone |
| **F297** One switch: Detail, Short or Full | high | in progress | DetailLevel exists and is read by several pages; it touches every page |
| **F299** Age changes safety and who to turn to, nothing else | high | in progress | 47fa79f0 covers the starting level; "athletic trainer" still appears in many texts |
| **F285** Name the four areas so nobody has to learn them: Home, Body, Learn, Workout | medium | contradicts | P6 keeps "Twin"; Home, Twin, Campus, Workout are one constant each (AreaNames) |
| **F054** Make the sport and position pages quicker and use the sport's own words | low | done already | 05d40053; the Living Week setup replaces these pages |
| **F263** Show team and parent rows by age and role | low | done already | 3d55b8cf |
| **F270** Health page shows only your current state | low | done already | 7f0d7d67 |
| **F291** 'Usual' as a sentence, not a stray label | low | done already | f9356ec2 |
| **F268** Say 'Pro' before the tap, not after | low | done already | c310a7e9, 23d060f6 |
| **F319** One small empty-state pattern: what brings it, and a button | low | done already | 51fb29d9 |
| **F273** Device help as three short steps, and no Google button that fails | low | done already | c0f553be; Google stays limited until its review |
| **F079** Three plain rows instead of five sections | low | done already | f23c1ae8 |
| **F316** First-week card on Home, never with zeros | low | done already | f49d3680 |
| **F202** Briefings start with the short version and this week's steps | low | done already | BriefingReaderView, "Got it" |
| **F044** Replace "45 seconds" with a plain question | low | done already | "quick questions" replaced the 45 seconds |
| **F226** Mental skills: clear names, no codes | low | done already | 3baaa575 |
| **F337** Exercises open as shelves, not a 350-row alphabet | medium | done already | c68a175b |
| **F264** One Pro sheet, led by the thing you tapped | medium | done already | c5fa3882; prices stay Jacob's |
| **F281** One Today widget, and someone tells the athlete it exists | medium | done already | 6ea59517, 8f1fb427; seen only on a device |
| **F323** Charcoal only for the action, not for what is chosen | medium | done already | 51fb29d9 |
| **F088** Ask whether a change is for today or for good | medium | done already | 1287b61d, af32fc49 |
| **F109** Interview: 3 questions that are used at once, not 9 that mostly are not | medium | done already | 33372f4b |
| **F112** One line = one short sentence, the proof one tap away | medium | done already | 33372f4b, fdbc00fa |
| **F260** Coaches get their own start and a team page that begins with people | medium | done already | c5fa3882, 1dd3ddee |
| **F322** Four kinds of surface, so that pressable things look pressable | high | done already | 4f547bed; touches every button |

## Low value

| Idea | Risk | Overlap | Where, or what is missing |
| --- | --- | --- | --- |
| **F081** Month: the calendar first, everything else as rows | low | none | no sign of it in the commits |
| **F339** Tests start with three, without 'overdue' | low | none | "overdue" is still a state in Benchmarks.swift |
| **F043** Shorter practice cards with honest buttons | low | none | PracticeCards still asks "How was practice?" |
| **F343** Season review in three short steps | low | none | no sign of it in the commits |
| **F286** ATHLE does the learning, not 'your twin' | medium | contradicts | P6 keeps "Twin" as the working name; f9356ec2 did part of the texts |
| **F080** Push-ups as one slim row under the week | low | done already | f23c1ae8 |
| **F119** Letters: three lines, and never a pointer to something that isn't there | low | done already | f49d3680 |
