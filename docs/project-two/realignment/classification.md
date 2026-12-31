# What Jacob's redesign changed, and what we do with it

Every meaningful difference between our branch (`930e734`) and the combined branch (`1a1c628`), grouped, read in the code by two readers. Verdicts are judgements, made without trying the app on a real phone and without athletes. Raw data: [classification.json](classification.json). Safety line by line: [safety.md](safety.md).

**96 groups.** 60 retain, 32 adapt, 4 reject.

*Retain*: take as it is. *Adapt*: the problem is real, the solution needs work or a decision. *Reject*: not in our product as built.

| Class | Retain | Adapt | Reject |
|---|---|---|---|
| A Safety corrections | 11 | 2 | – |
| B Confirmed functional bug fixes | 18 | – | – |
| C Performance and reliability | 4 | – | 1 |
| D Accessibility and localization | 4 | – | – |
| E Backend, privacy and security | 5 | 1 | – |
| F Visual design | 1 | 2 | 1 |
| G Navigation and interaction | 6 | 9 | 1 |
| H Product behaviour | 7 | 9 | – |
| I Training intelligence | 2 | 4 | 1 |
| J Features or functionality removed | 2 | 5 | – |

## A · Safety corrections

**Two safety questions before a workout without a check-in** · ADAPT · Workout start · `S06 = H2-07`

- What changed: "Does anything hurt?" and "Are you sick, or told to rest?" before the first start of a day with no check-in. Nothing preselected; an answer rebuilds the workout.
- Why: Athletes who skip the check-in had no safety question at all.
- Real problem: yes: skipping the check-in skipped safety.
- Against our roadmap: Adds two questions to a start; justified by safety, but it must never repeat what was already told.
- New problems it brings: none found in code; not verified on a device.
- Decision: It lets us make the check-in optional and shorter without losing safety. Keep the rule and the once-a-day limit; add the Watch part from fix/checkin2 (a6d5763) after review.

**Safety Center: actions first, one pain page, helper by country** · ADAPT · Safety · `H2-08`

- What changed: Pain opens one page from every door, head injury shows what to do now, emergency number and helper follow the country.
- Why: Long reading stood before the action.
- Real problem: yes: urgent actions came after text.
- Against our roadmap: none
- New problems it brings: F248 (honest way out of a wrong tap on head) and F334 (no reason shown at some buttons) stay open
- Decision: Right structure, but the new health texts wait for a doctor and native readers.

**One gate before every workout start (N5)** · RETAIN · Workout tab · `S01 = H2-01`

- What changed: Illness, a head injury or strong pain now closes every start door: Home, Workout tab, Gym, own workouts, tests and the Watch.
- Why: Before, a paused athlete could still start most other workouts on the Workout tab.
- Real problem: yes: a sick or head-injured athlete could start training.
- Against our roadmap: none
- New problems it brings: Not a regression: easy stretching stays open while ill (sickClosesStretching = false) until a physician decides.
- Decision: This is the strongest safety change in the app and it is wired through one shared rule. Never weaken it in a redesign.

**No heavier weights on an area easing back after pain (N6)** · RETAIN · Live workout · `S02`

- What changed: After pain, the weight for that area holds until the athlete has logged clean sets again.
- Why: Weights could go up on a body part still coming back.
- Real problem: yes: the number moved the wrong way for a recovering athlete.
- Against our roadmap: none
- New problems it brings: none found
- Decision: Approved by Dominik, built and present in the combined branch.

**A head-injury pause can only be ended in the Safety Center (N23)** · RETAIN · Home · `S03`

- What changed: The day chip and search can no longer lift a head-injury pause with one Save.
- Why: One tap on "Normal day" could end the pause.
- Real problem: yes: a serious safety hole.
- Against our roadmap: none
- New problems it brings: The UI test that proves the whole journey is outdated and fails, so the journey is unproven on the combined screens.
- Decision: Keep the rule; repair the test before anything is integrated.

**Pain and chest-pain words are never lost** · RETAIN · Tell, check-in, live · `S04 = H2-06`

- What changed: Pain without a body part, pain typed before closing the sheet, a corrected pain answer and chest pain are kept. Chest pain is saved at the strictest level.
- Why: Several doors dropped a pain report without saying so.
- Real problem: yes: a pain report disappeared.
- Against our roadmap: none
- New problems it brings: B208 is partly open: with Apple Intelligence, removed ticks can come back.
- Decision: A lost pain report is the worst thing this app can do. The new wording still needs a physician to read it.

**"Something hurts" always one tap away: Home, Workout, live** · RETAIN · Home, Workout tab, Live workout · `S05`

- What changed: A visible button on Home and the Workout tab opens the same pain page as every other door. In the live workout it stays until the end, "It's fine, keep going" is gone, and a head knock no longer leads back into the workout.
- Why: Reporting pain was hidden inside other flows and used different words.
- Real problem: yes: the fastest way to report pain was hard to find.
- Against our roadmap: none
- New problems it brings: While pain is open, Home also hides the unrelated "which lift" question.
- Decision: Direct help for a 13-year-old, always one tap away.

**The Watch asks about pain and illness and follows the phone** · RETAIN · Watch · `S08 = H2-46`

- What changed: The Watch check-in asks pain, then sick or told to rest; pain told on one device changes the other.
- Why: The Watch skipped illness, invented a stress answer and ignored pain in its own workout.
- Real problem: yes.
- Against our roadmap: none
- New problems it brings: The Watch build in the combined checks is unknown; no real Watch was used.
- Decision: Right rules. It needs a green Watch build and one real device check.

**Sore-knee protection in stretching, travel and after-practice workouts (N074)** · RETAIN · Training · `S09 = H2-04`

- What changed: Exercises that load an open pain area are left out of the smaller workouts too.
- Why: The app said it left the knee out, then stretched it hard.
- Real problem: yes.
- Against our roadmap: none
- New problems it brings: Our follow-up test commit 930e734 is not in the combined branch yet.
- Decision: Mandatory. Bring 930e734 along at integration.

**No barbell over the body for a new lifter training alone** · RETAIN · Training · `S10`

- What changed: A rule is built that swaps bench press and bar squats for dumbbells, machines or push-ups. It is switched off.
- Why: A beginner alone under a bar has nobody to help.
- Real problem: yes, but the exact list needs a strength coach.
- Against our roadmap: none
- New problems it brings: None: it is off (noBarOverBodyAlone = false).
- Decision: Keep the prepared rule and get a coach's answer soon. Do not describe it as active.

**Safety release fixes S1-S5, S7, S9, S10 and the Watch start check** · RETAIN · Safety · `H2-02`

- What changed: Skip after pain drops only the painful exercise, illness limits what can be added, the check-in pauses at once for the head, all-out tests ask the gate, a running Watch workout stops, Undo cannot reopen a painful exercise.
- Why: A review of the live build found these ways around the gate.
- Real problem: yes: each has a named code path that is open on master and on our branch.
- Against our roadmap: none
- New problems it brings: S6 and S11 stay open
- Decision: fix/safetyrel (17 commits) is the smallest reviewed safety set and starts from master.

**Illness survives a head-injury pause; head or chest on the Watch ends the workout** · RETAIN · Safety · `H2-03`

- What changed: Clearing the head pause no longer ends an illness; saying head or chest pain on the wrist stops the running workout there.
- Why: One status slot overwrote the other.
- Real problem: yes: a sick athlete could become "normal" by being cleared for the head.
- Against our roadmap: none
- New problems it brings: none found
- Decision: Exists only on the combined branch and is tested.

**Chest pain at any level holds training** · RETAIN · Safety · `H2-05`

- What changed: New rule SAFE-CHEST-03 stops all training, stretching too, when chest pain is reported at any level.
- Why: "A little" chest pain should not be trained around.
- Real problem: yes: today a little chest pain only removes chest exercises.
- Against our roadmap: none
- New problems it brings: Chest pain said yesterday and not marked gone only leaves out chest work
- Decision: Only ever stricter. It is a new medical rule and no doctor has read it (NP02): keep, mark as unreviewed.

## B · Confirmed functional bug fixes

**Returning athletes, sign-in and season dates** · RETAIN · Setup · `U07`

- What changed: A failed restore says so and offers a retry, Google sign-in shows progress, and the season is asked later instead of guessed wrongly.
- Why: A returning athlete could be sent through setup as if new, and a winter athlete could be shown as off-season in January.
- Real problem: yes: people thought their data was gone.
- Against our roadmap: none
- New problems it brings: Google sign-in remains limited to test accounts until Google's review. Until the season is known the plan uses two short gym days: safe but generic.
- Decision: Trust in your own data comes first.

**Wrong facts, stale facts and dead ends on Home** · RETAIN · Home · `H06`

- What changed: Midnight times, the wrong game of two, old day status, "Tomorrow" opening today and stale recovery are corrected. Sick, travel and holiday days show a working next step.
- Why: Home sometimes said things that were not true, and the check-in button led nowhere on sick or travel days.
- Real problem: yes.
- Against our roadmap: none
- New problems it brings: "OK. Moved to Thursday" can stay visible after it is out of date. (Fixed on the task branch, 31 December.)
- Decision: A coach that gets the day wrong is not believed.

**Check-in and evening bugs** · RETAIN · Check-in · `C01`

- What changed: No more pre-answered pages from yesterday, no jumping progress bar, no dead end after Health, no "train as planned" after a bad answer, and no wrong day after midnight.
- Why: Answers were lost, invented or contradicted.
- Real problem: yes.
- Against our roadmap: none
- New problems it brings: none found
- Decision: These fixes stand whatever the final check-in looks like.

**Links, reminders and Siri do what they say** · RETAIN · Navigation · `V05`

- What changed: Taps on reminders, widgets and coach messages reach the right page; a reminder really switches on or off; a late Siri request is not opened days later.
- Why: A tap did nothing while a sheet was open, and "Yes, at 7:15" did nothing when notifications were blocked.
- Real problem: yes.
- Against our roadmap: none
- New problems it brings: Several cases remain open or partly built.
- Decision: Finish the open ones; launch-tap checks passed.

**Workout tab, plan and guided-exercise bugs** · RETAIN · Workout tab · `W06`

- What changed: The strip follows the day, team-calendar games removed by the athlete stay removed, "Edit exercises" opens the right workout, and "Lighter" no longer offers the same workout.
- Why: The plan showed yesterday or undid the athlete's choices.
- Real problem: yes.
- Against our roadmap: none
- New problems it brings: N076 is built and hides the switch when both versions are equal, although the list says open.
- Decision: Every one of these broke trust in the plan.

**Skip, swap, rest and undo act on the right exercise** · RETAIN · Live workout · `L01`

- What changed: The workout now tracks exercises by identity: a skipped one can be done later, a swap hits the right one, and double taps log one set.
- Why: Sets could be lost, doubled or put on the wrong exercise.
- Real problem: yes.
- Against our roadmap: none
- New problems it brings: LiveSessionView is still one file of about 2,476 lines; future changes there are risky.
- Decision: High value. Keep the logic even if we redesign the screen.

**Tell ATHLE understands more and invents less** · RETAIN · Tell ATHLE · `A01 = H2-38`

- What changed: Negation, dates, times, "next", other people's bodies and cancelled games are read correctly; unsure sentences save nothing.
- Why: "No game on Saturday" added a game.
- Real problem: yes.
- Against our roadmap: none
- New problems it brings: Still misread: German "Training" with "ich spiele Fußball", "Abfahrt 8:00, Anpfiff 10:30", a moved date, "Monday through Thursday".
- Who built it: both sessions, separately. Jacob's version alone already reads "practice was cancelled and I only have 25 minutes" as two changes; only ours shows the new workout before saving.
- Decision: Essential for "Tell ATHLE once". Next step is a fixed set of real sentences to test against.

**One text for widget, Lock Screen, Siri and Watch** · RETAIN · Outside the app · `O01 = H2-45`

- What changed: All of them read the same day card; sick, paused or away only ever says "Rest day".
- Why: On a practice day the widget said "Rest day".
- Real problem: yes.
- Against our roadmap: none
- New problems it brings: Push-up counts can still differ between phone and Watch (B227).
- Decision: One brain, one sentence, and private things stay private.

**Twenty minutes means twenty minutes** · RETAIN · Training engine · `H2-13`

- What changed: Short workouts keep to the time chosen, also with long rests.
- Why: A 20-minute choice ran longer.
- Real problem: yes: minutes are a promise.
- Against our roadmap: none
- New problems it brings: none found; the "ready in twenty" switch is off
- Decision: Matches our own rule that minutes are a limit.

**Exercise names say what the exercise is** · RETAIN · Training engine · `H2-14`

- What changed: A plain push-up is "Push-Up", one tool per name; a fast push-up is not called a throw; workout names in plain words.
- Why: Names mixed two tools or were wrong.
- Real problem: yes: athletes could not tell what to do.
- Against our roadmap: none
- New problems it brings: none found
- Decision: Pure clarity, tested in content.

**Push-ups count as chest work** · RETAIN · Training engine · `H2-15`

- What changed: The body map and the "not trained" sentence count tapped push-ups.
- Why: The app said chest was untrained after 770 push-ups.
- Real problem: yes: a visibly false statement.
- Against our roadmap: none
- New problems it brings: none found
- Decision: Built in 616a074 although findings.json still says open.

**Twin says only what the data supports** · RETAIN · Digital Twin · `H2-17`

- What changed: Correct units, one minimum of nights, honest dates, no loop between readings and text.
- Why: Several lines showed wrong units or claimed too much.
- Real problem: yes: this is the trust base of the Twin.
- Against our roadmap: none
- New problems it brings: none found
- Decision: Directly supports explainable, honest insight.

**Practice and history data are kept correctly** · RETAIN · Progress · `H2-21`

- What changed: The practice form starts from the saved log, effort starts empty, scheduled practice shows before the season.
- Why: Editing lost or invented answers.
- Real problem: yes: wrong history makes wrong insight.
- Against our roadmap: none
- New problems it brings: none found
- Decision: Functional and tested.

**Charts show the right day** · RETAIN · Progress · `H2-22`

- What changed: Selection per day, daily averages for heart data, bedtimes in the phone clock, real sign for sprint times.
- Why: Tapping a chart showed other values.
- Real problem: yes: measurable errors.
- Against our roadmap: none
- New problems it brings: none found
- Decision: Independent of any design.

**Push-up card refreshes and forgets deleted workouts** · RETAIN · Progress · `H2-23`

- What changed: The count re-reads on change; deleting a workout takes its push-ups back.
- Why: Totals stayed wrong.
- Real problem: yes: small but visible.
- Against our roadmap: none
- New problems it brings: none found
- Decision: Contained fix.

**Campus and lesson reader fixes** · RETAIN · Campus · `H2-25`

- What changed: Follow-up lessons open, answers appear at once, long results scroll, right score and time, own top bar.
- Why: Lessons got stuck or closed.
- Real problem: yes: broken reading flow.
- Against our roadmap: none
- New problems it brings: none found
- Decision: Clear defects.

**Calendar games stay, merge and count correctly** · RETAIN · Competitions · `H2-28`

- What changed: Deleted calendar games stay hidden, one game in two calendars is one, time zones and clock change are safe.
- Why: Games came back, doubled or moved a day.
- Real problem: yes: the plan depends on correct games.
- Against our roadmap: none
- New problems it brings: A few findings still say open although commits claim them
- Decision: Base for Project 4.

**Watch activities and reflections reach the phone** · RETAIN · Widgets and Watch · `H2-47`

- What changed: Activities are filed by the phone, a practice is recognised in every language, muscles reach the Watch.
- Why: Watch entries got lost.
- Real problem: yes: lost training data.
- Against our roadmap: none
- New problems it brings: none found; no device test
- Decision: Data correctness.

## C · Performance and reliability

**PR 42 carries our whole branch** · REJECT · CI and tools · `H2-53`

- What changed: Title and text describe a Campus cache change; the head is our full branch (169 commits, 537 files).
- Why: The branch grew after the request was opened.
- Real problem: yes: a merge would put unreviewed work on master.
- Against our roadmap: none
- New problems it brings: Would bypass the "no unapproved master integration" rule
- Decision: Our mistake. Do not merge; replace it with small, honest requests.

**Setup survives closing the app, offline and Back** · RETAIN · Setup · `U02`

- What changed: Answers are saved as a draft, the sport library loads in the background, and a built-in set of exercises works offline.
- Why: Closing the app lost every answer; Back could end in an endless spinner.
- Real problem: yes.
- Against our roadmap: none
- New problems it brings: none found
- Decision: Pure quality. Any new setup should sit on this base.

**More fictional athletes in the simulation** · RETAIN · CI and tools · `H2-16`

- What changed: 129 scenarios (113 on ours) and 45 self-check files (39 on ours): first days, under 14, runs before the workout, chest pain.
- Why: The engine changes needed proof.
- Real problem: yes: without them the new rules are untested.
- Against our roadmap: none
- New problems it brings: none found
- Decision: Useful whatever the interface becomes. Simulated, never tried with athletes.

**Exercises load off the main thread; Campus language cache** · RETAIN · Performance · `H2-39`

- What changed: Large files are decoded away from the main thread and open pages are told when they arrive.
- Why: Taps after launch were lost.
- Real problem: yes: measured, 120 taps after launch all opened after the fix.
- Against our roadmap: none
- New problems it brings: none found; not measured on a real phone
- Decision: Ours. PR 42 describes only the Campus part but carries our whole branch.

**Actions survive closing pages and offline moments** · RETAIN · Performance · `H2-40`

- What changed: Siri requests reach an open app, share codes and practice changes hold, sheets close before a new one opens.
- Why: Actions were silently dropped.
- Real problem: yes: lost input.
- Against our roadmap: none
- New problems it brings: none found
- Decision: Reliability without a design opinion.

## D · Accessibility and localization

**Small phones and large text: setup, Home, live workout** · RETAIN · Setup, Home, Live workout · `U11`

- What changed: Cut words, hidden buttons and too-wide pages on setup and Home are repaired; weight steppers and set rows fit small screens.
- Why: With large text some answers were not reachable.
- Real problem: yes.
- Against our roadmap: none
- New problems it brings: Campus and Workout headers with large text stay open (see O05).
- Decision: Accessibility is not optional for a 13+ product.

**Seven languages without English leftovers** · RETAIN · Outside the app · `O03`

- What changed: Whole sentences, counts, dates and body words are translated properly; "Back" the body part no longer means "go back".
- Why: German athletes saw mixed English, even on the pain card.
- Real problem: yes.
- Against our roadmap: none
- New problems it brings: New sentences still wait for one translation pass, and language checks fail until it is done.
- Decision: Must be finished before any release; pain texts first.

**Every sentence in the athlete's language** · RETAIN · Localization · `H2-41`

- What changed: Joined sentences became whole keys; "Back" (body) and "Back" (button) are separate; dialogs and reminders are translated.
- Why: English and wrong words stood on translated screens.
- Real problem: yes: "Back" pain was shown as "Zurück".
- Against our roadmap: none
- New problems it brings: 7 tests in back-words.test.mjs fail until the language pass; no native reader (NP03, NP17)
- Decision: Both sides did this; ours adds a build check, Jacob's a word list.

**Large text, VoiceOver and bigger targets** · RETAIN · Accessibility · `H2-42`

- What changed: Buttons wrap, units move under numbers, symbols are hidden from VoiceOver, small targets grew.
- Why: Large text cut buttons and pages.
- Real problem: yes: seen in our pictures of large text.
- Against our roadmap: none
- New problems it brings: F327 and BT07 are marked open; no test on a real device
- Decision: Needed whatever the look.

## E · Backend, privacy and security

**Sealing more private notes before upload** · ADAPT · Account and data · `H2-33`

- What changed: This build can read more sealed groups; writing them sealed waits behind a switch.
- Why: Practice notes and game reflections go up unsealed.
- Real problem: yes: private text is readable on the server.
- Against our roadmap: none
- New problems it brings: The switch is off, so today nothing more is protected
- Decision: Keep, then plan the switch: older builds must be able to read first.

**Under 16: one clear page for asking a parent** · RETAIN · Setup · `U08`

- What changed: Name, email, one button and a real confirmation; a parent's yes stays valid on a new phone; mails and the consent page follow the family's language.
- Why: Nothing changed after sending the email, and a parent had to agree twice.
- Real problem: yes.
- Against our roadmap: none
- New problems it brings: The backend parts are not live: they need a server update.
- Decision: Privacy and minors come first. Legal wording still needs a human review.

**What ATHLE remembers, and forgetting it** · RETAIN · Tell ATHLE · `A03`

- What changed: A list of what is in use, "Forget" that really removes it, and a privacy line that promises only what is true.
- Why: "Forget" left the told workout behind.
- Real problem: yes.
- Against our roadmap: none
- New problems it brings: none found
- Decision: Athlete ownership made visible.

**Guest data survives sign-in, delete really deletes** · RETAIN · Account and data · `H2-31`

- What changed: Signing in keeps both sides' data, a server copy never deletes what is only on the phone, Delete twin holds during a sync.
- Why: A guest could lose their history at sign-in.
- Real problem: yes: data loss.
- Against our roadmap: none
- New problems it brings: findings.json still says B181 open; it is built
- Decision: Best technical work on Jacob's side.

**Log out, delete and export say the truth** · RETAIN · Account and data · `H2-32`

- What changed: Log out names what is only on this phone and clears the Watch and Google first; export is a readable file.
- Why: Warnings and export were unclear.
- Real problem: yes: athletes must know what they lose.
- Against our roadmap: none
- New problems it brings: none found
- Decision: Supports athlete ownership.

**Consent, parent and invite pages in the reader's language** · RETAIN · Backend · `H2-34`

- What changed: Emails and pages for parents follow the app language; a stored parent yes returns at sign-in.
- Why: A parent got English text about their child.
- Real problem: yes: consent must be understood.
- Against our roadmap: none
- New problems it brings: Needs a server redeploy with a database migration (NP14); wording not read by a lawyer or native readers
- Decision: Important for families, self-contained on the server.

## F · Visual design

**Jacob's visual canon as the fixed design baseline** · REJECT · Design · `O09`

- What changed: The canon fixes the look: colour on one card per screen, dark action pill, wording and layout rules for each screen.
- Why: It wanted calm and consistency after many separate styles.
- Real problem: partly: too many competing cards was real, but the chosen look is taste and was judged on designs, not with athletes.
- Against our roadmap: Yes: Dominik decided on 2026-12-29 that it is no longer our assumed baseline.
- New problems it brings: none in function.
- Decision: Rejected as a rulebook, not screen by screen. Single good ideas earn their place in our own prototype.

**The whole week on one line** · ADAPT · Workout tab · `W02`

- What changed: Seven days with symbols under today's card, as a list at large text; push-ups become one row.
- Why: The week was split over several blocks.
- Real problem: yes.
- Against our roadmap: Partly: it shows the week but not why it looks like this or what moved.
- New problems it brings: none found
- Decision: Good first step towards The Living Week. Add reasons, competitions and visible adaptation.

**Body page: words first, one page per reading** · ADAPT · Digital Twin · `H2-18`

- What changed: The Twin stage, its pinned readings and the rotating boxes are replaced by a line on top, readings in words and a page for each.
- Why: The stage was hard to read and moved by itself.
- Real problem: partly: words help, but the change is mainly a new look.
- Against our roadmap: Project 5 wants the Twin to grow; this turns it into a report.
- New problems it brings: Strength trend card is gone; the six TwinLookTests were deleted
- Decision: Keep the reading pages and words; decide the picture of the Twin ourselves.

**Shared visual parts: one kind of card, row and link** · RETAIN · Design · `O05`

- What changed: One set of building blocks replaces many card, row and button styles.
- Why: Pressable things looked like labels, and glowing cards competed.
- Real problem: partly: consistency is real, the look itself is taste.
- Against our roadmap: none
- New problems it brings: Several rules (surfaces, grey buttons, large text on Workout and Campus) are still open.
- Decision: Consistency and accessibility are worth keeping whatever the final look. They also make our own redesign cheaper.

## G · Navigation and interaction

**Renaming tabs to Home, Body, Learn, Workout** · REJECT · Navigation · `V02 = H2-19`

- What changed: A proposal to rename Twin to "Body" and Campus to "Learn". The rename is not built; only a tab bar with today's names is.
- Why: "Twin" and "Campus" need explaining.
- Real problem: partly: a real question, no evidence from athletes yet.
- Against our roadmap: Yes: Digital Twin and Campus are roadmap projects and product names.
- New problems it brings: none, not built.
- Decision: Not built: the app says "Twin", and the code only prepares "Body" for after a name test. Nothing to undo. The rename stays a question for athletes, not a decision.

**"Change today" with a look before you decide** · ADAPT · Home · `H05`

- What changed: One button for less time, no gym, sick, can't train or away; four of them open our live preview that shows the new day before saving.
- Why: The old "Normal day" chip was unclear and changed things unseen.
- Real problem: yes.
- Against our roadmap: none; this is our signature "Try it before you decide".
- New problems it brings: Undo can leave the equipment changed after a time change; "Back to normal" can bring back a practice that was cancelled separately.
- Decision: The best joint result of both sides. Extend the preview to every row and fix the two Undo cases.
- Since 31 December (task branch): both Undo cases are fixed. Time and equipment are taken back each on its own, and "Back to normal" brings a practice back only when "Can't train today" had skipped it. "Moved to Thursday" is said only while Thursday still has a workout.

**Tab bar with words** · ADAPT · Navigation · `V01 = H2-43`

- What changed: Icons have words underneath, the bar has a solid ground, and a second tap goes back to the top.
- Why: Four unexplained icons had to be learned.
- Real problem: yes.
- Against our roadmap: none
- New problems it brings: Listed as open in the findings although MainTabView uses it.
- Decision: Better than our icon-only bar. Take tab names; judge surfaces with our own design direction.

**Change the next seven days** · ADAPT · Workout tab · `W03`

- What changed: Practice, game, "can't train" and "no gym" per day on one page, changed days marked, Undo always visible.
- Why: The old edit page was split and undid the wrong things.
- Real problem: yes.
- Against our roadmap: Partly: changes apply at once, without the look-first step we promise.
- New problems it brings: none found
- Decision: Give it the same preview as "Change today". Ask clearly "just this week or every week?".

**Timed exercises and intervals** · ADAPT · Live workout · `L05`

- What changed: Three-second start before a timed set.
- Why: The clock ran before the athlete was in position.
- Real problem: yes.
- Against our roadmap: none
- New problems it brings: After each rest an interval waits for a tap, which breaks interval training on a bike or run.
- Decision: Keep the countdown. Intervals must run on by themselves.

**Progress pages are still scattered** · ADAPT · Progress · `H2-24`

- What changed: Month, past workouts, tests and strength lists were planned as simpler pages and are mostly not built.
- Why: Three lists answer one question.
- Real problem: yes: progress has no single place.
- Against our roadmap: Project 5 and 7 need one progress story.
- New problems it brings: The strength trend card was removed before its replacement (F340) exists
- Decision: Keep the plan, not the current half state.

**One-page lessons and the new Campus page** · ADAPT · Campus · `H2-26`

- What changed: A lesson is one page to scroll instead of cards; Campus leads with one lesson. The calm Campus page is only in the combined app: Jacob's own version still has the old one.
- Why: Cards were slow to get through.
- Real problem: partly: faster, but recall questions carry the learning.
- Against our roadmap: Project 6 wants learning tied to the athlete, not only shorter reading.
- New problems it brings: LearningAreaView and Campus asks sections were removed
- Decision: Try the page with athletes before replacing the cards. Not tested with anyone.

**Games hub shows only what is due** · ADAPT · Competitions · `H2-29`

- What changed: The hub asks for a due result, shows the next game, one tip, then coming up and results.
- Why: The hub was one long page.
- Real problem: yes: the due action was hidden.
- Against our roadmap: Project 4 needs a season view; this is a list.
- New problems it brings: none found
- Decision: Good order; add season meaning and tournaments with an end date (XD08 open).

**Team and coach pages** · ADAPT · Team · `H2-36`

- What changed: My team in three pages, the coach page begins with people, leave and report fail loudly.
- Why: Errors were silent and people came last.
- Real problem: yes: lost joins and silent failures.
- Against our roadmap: none
- New problems it brings: F260 (own start for coaches) stays open
- Decision: Keep the fixes; the page redesign is outside the seven projects for now.

**Unfinished check-in rebuild (fix/checkin2)** · ADAPT · Safety · `H2-54`

- What changed: Five commits, marked paused and not reviewed: three-page check-in, one evening page per practice or game, Watch safety questions.
- Why: The check-in is long.
- Real problem: partly: shorter is good, the page itself is untested.
- Against our roadmap: Overlaps Project 2.
- New problems it brings: Deletes PainAnswer.swift and CheckInFlowTests; conflicts with combined in CheckInCard, MindsetViews and the test script
- Decision: Take only the Watch questions (a6d5763) after review; keep the rest as reference.

**Easier entry: birthday, sports list, still welcome page, team code** · RETAIN · Setup · `U04`

- What changed: Typed birthday, common sports first, one still page with a labelled example card, terms after the age, and "I have a team code".
- Why: Self-turning pictures and long wheels slowed people down.
- Real problem: yes.
- Against our roadmap: none
- New problems it brings: none found
- Decision: Small, clear, faster. The example card must stay labelled as an example.

**Home is one scrolling page** · RETAIN · Home · `H01`

- What changed: The two swiped screens and three doors became one page: a card, today's list, what comes next.
- Why: The main "Check in" button did nothing because the pager was on another page.
- Real problem: yes: the most important button was dead.
- Against our roadmap: none; one primary action fits the direction.
- New problems it brings: none found
- Decision: Better than our two-screen Home. The Living Week should build on one page, not on a pager.

**One preview you can start from, gym setup on one screen** · RETAIN · Workout tab · `W04`

- What changed: The workout first, one reason, what you need, exercises, and Start fixed at the bottom. Gym focus and length sit on one page, and opening it no longer changes the plan.
- Why: Start was below a long page, and the reasons were scattered.
- Real problem: yes.
- Against our roadmap: none
- New problems it brings: With a sport workout and no gym, sentences can still say "A good first gym session".
- Decision: Clear and complete. "Why this one?" gives short answers with details behind a tap.

**Tell, one question, confirm, take it back** · RETAIN · Tell ATHLE · `A02`

- What changed: One text box, at most one question back, one confirm page with "See what changes", then undo. Pain is never undone.
- Why: The old page said the same thing three times and dead-ended on "can't".
- Real problem: yes.
- Against our roadmap: none; this is the signature flow.
- New problems it brings: Undo does not cover every combination (see H05).
- Decision: Our preview and Jacob's flow fit well together. Make this the centre of the product.

**What ATHLE knows, with the proof one tap away** · RETAIN · Digital Twin · `H2-20`

- What changed: Short knowledge lines, one "What changed" page, three interview questions first.
- Why: Nine questions and long lines came before value.
- Real problem: yes: value came late.
- Against our roadmap: none
- New problems it brings: F112, F113 and F310 are only partly there
- Decision: Closest thing to "Understand me" on either side; evidence view stays.

**Me and one Settings page** · RETAIN · Settings · `H2-30`

- What changed: Me has a header, plan card, safety and rows; settings are on one page; season in few words.
- Why: Settings were spread over sheets.
- Real problem: yes: things were hard to find.
- Against our roadmap: none
- New problems it brings: "Sign in" and equipment parts partly open
- Decision: Calm, findable, little product opinion.

## H · Product behaviour

**Setup in seven pages that ends in the first workout** · ADAPT · Setup · `U01 = H2-35`

- What changed: Sport, experience, place, week, joining and first workout. Every page changes the plan. Season, account and reminder are asked later.
- Why: Our setup had 28 pages by Jacob's count; many changed nothing.
- Real problem: yes: too long, and it ended on a tour instead of training.
- Against our roadmap: Partly: it asks only "game today or tomorrow", never the next real competition, and the plan stays hidden until the last page.
- New problems it brings: BUILT.md lists it as open although the flow is in the code; no test with athletes.
- Decision: A much better base than ours. Add the next competition and let the week build visibly while the athlete answers (The Living Week).

**First workout page with a real workout** · ADAPT · Setup · `U06`

- What changed: The last page shows the plan's own first workout with exercises, minutes and Start, and a second option for the other place. Late evening, a game or practice changes it.
- Why: Setup used to end without anything to do.
- Real problem: yes.
- Against our roadmap: Partly: it names "built for your sport" but not which answers shaped it.
- New problems it brings: "More time? 15 min" can appear beside a 14-minute workout; the after-practice workout can be started before practice.
- Decision: Strong idea. Add one line on which answers shaped it, and fix the two rough edges.

**The Now card decides one thing to do** · ADAPT · Home · `H02`

- What changed: One rule picks the card for each moment: safety first, then check-in, game, practice, workout, evening, done.
- Why: Home told the athlete several things at once.
- Real problem: yes.
- Against our roadmap: Yes, in one point: a game tomorrow is only a small row under "Next", never on the card.
- New problems it brings: It uses fixed hours (17:30 and 21:00); the evening card replaces the note that a workout was finished; "Easy movement" can appear on the card and in the list.
- Decision: Keep the one-decision model. Put tomorrow's competition on the card and let the athlete's own day set the hours.

**Today as a tick list** · ADAPT · Home · `H03`

- What changed: "Today" lists check-in, workout, practice and evening with ticks.
- Why: "1 of 4 done" never said which four.
- Real problem: partly: clearer, but not a need by itself.
- Against our roadmap: Risk: ticks can make optional things look like duties.
- New problems it brings: The practice row "How was it?" asks the same as the evening question; optional rows sit in the same list.
- Decision: Keep only what is really planned today. Optional things belong outside the ticks, and nothing is asked twice.

**Check-in in three pages, evening as one page per training** · ADAPT · Check-in · `C02`

- What changed: A shorter check-in and an evening that starts with "What did you do today?". Not in the combined branch, only started on fix/checkin2.
- Why: Eight questions each morning is a lot, and the evening asked in the wrong order.
- Real problem: yes.
- Against our roadmap: none, if fewer questions still teach the app enough. Learning quality must be checked.
- New problems it brings: Home still promises "8 short questions" because the switch is off (shortCheckInShips = false).
- Decision: Right direction, unfinished. Finish it with our rule: ask only what can change something, never the same thing twice.

**Small hints instead of a tour** · ADAPT · Navigation · `V04`

- What changed: Seven hints appear when they are needed, at most three times each and one new one a day.
- Why: A six-page tour is forgotten before it is needed.
- Real problem: yes.
- Against our roadmap: none
- New problems it brings: Only four of seven hints were found in use; three (first weight, swap equipment, tell faster) are defined but not found on a screen.
- Decision: Keep the idea, connect or delete the three missing hints.

**One card for today on the Workout tab** · ADAPT · Workout tab · `W01`

- What changed: The same decision as Home, shown once, with "Continue" for a workout left open.
- Why: The tab said "Training done" above another workout's Start button.
- Real problem: yes.
- Against our roadmap: Risk of repetition: Home and Workout show nearly the same card.
- New problems it brings: none found
- Decision: One decision is right. Workout should go deeper on the session, not repeat Home.

**Shorter, plainer words** · ADAPT · Design · `O04 = H2-44`

- What changed: A checked word list, shorter texts and plain names for workouts and goals.
- Why: Coach jargon on nearly every screen.
- Real problem: yes.
- Against our roadmap: Watch out: plainer must not hide the science that experienced athletes want.
- New problems it brings: The 25 longest texts are still open.
- Decision: Good for 13-year-olds. Keep the depth one tap away. Keep the check as a warning; reasons must stay complete.

**91 rewritten lesson titles and answers** · ADAPT · Campus · `H2-27`

- What changed: Each full lesson gets a new title and a one-sentence answer on top; the lesson text and its history stay as they were.
- Why: Old titles were vague.
- Real problem: partly: some titles were unclear.
- Against our roadmap: none
- New problems it brings: Lessons about pain and recovery are among them; the only comparison with the lessons was made by an AI session, no person is recorded
- Decision: Safe mechanism (one switch per lesson, original kept). Show health answers only after a person has read them.

**One message at a time, one offer a day, late questions asked later** · RETAIN · Home · `H04`

- What changed: Notices queue instead of stacking. Season, account, goal and reminder are asked one at a time after real use; an offer ignored on two days counts as no.
- Why: New athletes saw several cards competing for attention.
- Real problem: yes.
- Against our roadmap: A competition date should not wait in this queue; it belongs in setup.
- New problems it brings: There are 20 message kinds; the order was judged, not tested.
- Decision: This is the attention principle in code. Prune the list of kinds over time.

**First evening and "I don't know this yet"** · RETAIN · Check-in · `C03`

- What changed: The first evening no longer asks about a day the app never saw, and nothing looks back before the athlete joined.
- Why: A new athlete was asked to reflect on nothing.
- Real problem: yes.
- Against our roadmap: none
- New problems it brings: none found
- Decision: Honest about what the app knows.

**Nothing opens by itself on first launch** · RETAIN · Navigation · `V03`

- What changed: No update sheet, Health sheet or question on top of the first Home; one short Health ask at a fitting moment. "What's new" waits its turn and new people don't see it.
- Why: New athletes met a stack of sheets.
- Real problem: yes.
- Against our roadmap: none
- New problems it brings: BUILT.md still lists parts as open; not verified on a device.
- Decision: Respectful first minute.

**The live screen says what to do next** · RETAIN · Live workout · `L02`

- What changed: Plain first sentence, "Done" everywhere, sets as dots, real steps under "How to do it", swap or skip in two taps.
- Why: Learners saw words like "Anaerobic" and "Hold" on a bike.
- Real problem: yes.
- Against our roadmap: none
- New problems it brings: More words on the first exercise on purpose (22 to 45 by Jacob's count).
- Decision: Stronger than ours for a 13-year-old. Show fewer words once an exercise is known.

**Effort in five words, then a calm result page** · RETAIN · Live workout · `L03`

- What changed: "Very easy" to "As hard as I can", nothing preselected, the 0 to 10 number on request, and a result page without points.
- Why: A preselected number became a false answer.
- Real problem: yes.
- Against our roadmap: none; a word still maps to a number for the plan.
- New problems it brings: Five words are coarser than 0 to 10. The effect on load tracking is not measured.
- Decision: Honest input beats precise-looking input. Keep the number option for experienced athletes.

**Reminders that carry the plan** · RETAIN · Outside the app · `O02`

- What changed: Morning: "Today: Legs, 30 min". Evening: tomorrow's plan.
- Why: "Time to check in" gave no value.
- Real problem: yes.
- Against our roadmap: none; useful value for little attention.
- New problems it brings: Team messages from the server are not translated yet.
- Decision: A notification that helps even if it is never opened.

**Paywall with a short table and honest trial button** · RETAIN · Settings · `H2-37`

- What changed: Five lines Free and Pro, one terms line, clear trial.
- Why: The page was crowded.
- Real problem: partly: clearer, no evidence of confusion.
- Against our roadmap: none
- New problems it brings: none found; prices unchanged as far as read
- Decision: Honest and small. Price stays Jacob's decision.

## I · Training intelligence

**An easy run or ride keeps the planned strength workout** · REJECT · Training · `T01 = H2-11`

- What changed: Easy cardio under 75 minutes no longer ends the training day.
- Why: A relaxed bike ride cancelled strength work.
- Real problem: partly: sensible for many, but it adds training.
- Against our roadmap: Yes: it was meant to wait for a decision, and more load is a training decision, not a screen change.
- New problems it brings: Two switches share one name: the Home one is off and never read, the engine one is on. The findings list says "open"; the coach list files it under rules that only make training shorter or lighter, but this one keeps a workout in.
- Decision: Rejected as a default. It raises training load and the coach question (Jacob's decision 11) is open. Two switches with the same name said opposite things; the one that counted was on. On the foundation branch there is one switch now, and it is off.

**Experience question, and a careful start for new and under-14 athletes** · ADAPT · Training · `U05 = H2-10`

- What changed: Setup asks how long someone has done strength training. The first two workouts last at most 30 minutes, a new lifter gets three small ones, and under 14 always starts light.
- Why: The app used age to guess gym experience.
- Real problem: yes: age is not training experience.
- Against our roadmap: Partly: a 13-year-old who trains regularly still gets very small workouts, which is not "understand me".
- New problems it brings: In the simulation the first workouts shrank to about 8 to 9 minutes for a 13-year-old, and one example jumps from 15 to 72 minutes at the third workout.
- Decision: Keep the question and the caution. Smooth the jump and let a coach set the numbers.

**Help with the first weight** · ADAPT · Live workout · `L04`

- What changed: "Take the lightest one", then "Too light, Just right, Too heavy", which can raise the weight once. It is built but switched off.
- Why: Nobody told a beginner where to start.
- Real problem: yes.
- Against our roadmap: none
- New problems it brings: The findings list says "built", yet athletes don't see it (isApprovedByCoach = false).
- Decision: A real gap in our product. Get a strength coach to approve the steps, then switch it on.

**No run or rower on a low-impact day** · ADAPT · Training · `T02`

- What changed: On days that should spare the legs, only a bike counts as easy endurance; without one the day becomes easy movement.
- Why: The app called a run "easy on the legs".
- Real problem: yes, the old claim was wrong.
- Against our roadmap: Yes: an endurance athlete without a bike gets stretching instead of training.
- New problems it brings: In an earlier simulation comparison, days without a safe endurance option rose from 2 to 101.
- Decision: Keep the honest wording. Find a real alternative (walk, pool, step-ups) with a coach instead of stretching.

**Conditioning only promises what fits the athlete** · ADAPT · Training engine · `H2-12`

- What changed: No run on a low-impact day, no rower sold as easy work, no finisher that is not there.
- Why: The plan named work that was not in it.
- Real problem: yes: the text and the workout disagreed.
- Against our roadmap: none
- New problems it brings: Endurance athletes without a bike get stretching: days without safe conditioning rose from 2 to 101 in the simulation
- Decision: Keep the honesty, find a real low-impact option first.

**Own and shared workouts respect age and "needs a coach"** · RETAIN · Training · `T03`

- What changed: Self-made and shared workouts follow the same age rules as the plan; the load line uses plain hours instead of a percentage.
- Why: A shared workout could skip the age rules.
- Real problem: yes.
- Against our roadmap: none
- New problems it brings: none found
- Decision: Consistent rules, no scary percentages.

**A heavier weight has to be earned twice (T13)** · RETAIN · Training engine · `H2-09`

- What changed: The step up needs two workouts at the same weight.
- Why: One good day raised the weight.
- Real problem: yes: one lucky set was enough.
- Against our roadmap: none
- New problems it brings: none found
- Decision: Ours. Missing on master, on Jacob's branch before the join and on fix/safetyrel.

## J · Features or functionality removed

**Sleep and Recovery left Home** · ADAPT · Home · `H07`

- What changed: The second Home screen with sleep, recovery and the three doors is gone; one body line links to the Body page.
- Why: The numbers appeared empty for new athletes and competed with today's plan.
- Real problem: partly: they were noise on day one, but valued later by athletes with a watch.
- Against our roadmap: Partly: "Understand me" becomes less visible on Home.
- New problems it brings: none found
- Decision: Do not restore the screen. Show the one body fact that changed today's plan, in words, when there is one.

**Removed: strength trend card** · ADAPT · Digital Twin · `H2-48`

- What changed: LiftTrend and its widget are gone; a Strength tile and "What changed" remain.
- Why: Part of the words-first Body page.
- Real problem: no: nobody reported the trend as a problem in the findings read.
- Against our roadmap: Project 3 and 5 need strength over time.
- New problems it brings: The athlete can no longer see one strength line; the design file says no function is lost
- Decision: Smaller than it first looked. Every lift that changed still opens its own chart under "What changed", Strength. What is missing is the line of a lift that held steady, which shows only its best. Add that line to the same page; the old card does not need to return.

**Removed: "why" panels in Home and the preview** · ADAPT · Safety and explanations · `H2-49`

- What changed: WhyThisPlanPanel, TwinShapedNote and PlanEffectNote are gone; a short "Why this one" page replaces them.
- Why: Several explanations said the same thing.
- Real problem: yes: they repeated each other.
- Against our roadmap: Explainable decisions are a principle; the replacement must name the athlete's own facts.
- New problems it brings: Whether each old reason is still reachable is not verified
- Decision: Keep one page, with our reason per exercise (eabd0f1).

**Removed: skill setup, Campus questions, setup pictures, day-one demo** · ADAPT · Campus · `H2-51`

- What changed: SkillSetupView, CampusAsksSection, six setup graphics and FirstDayDemo are deleted; skills open as a dated plan.
- Why: They delayed the first useful step.
- Real problem: partly: true for setup, unclear for skills and Campus questions.
- Against our roadmap: Campus questions feed Project 1 and 6.
- New problems it brings: Where every old interview question now opens is not verified
- Decision: Fine for setup. Give the questions a clear home.

**Removed: ten tests of old screens** · ADAPT · CI and tools · `H2-52`

- What changed: TwinLookTests (6) and WeekPlanProgressTests (4) were deleted with their screens.
- Why: The screens no longer exist.
- Real problem: no: a clean-up, not a problem solved.
- Against our roadmap: none
- New problems it brings: If we keep the Twin stage or the week progress, those tests must come back
- Decision: Depends on the Twin decision (H2-18).

**Setup pages that explained instead of asking are gone** · RETAIN · Setup · `U03`

- What changed: Removed: the gender question, three picture pages, goal and motivation pages, the 0 to 100 % count and the six-page tour.
- Why: They cost attention and changed nothing in the plan. The count pretended to work.
- Real problem: yes: this was our own weak design.
- Against our roadmap: none; it supports the attention principle.
- New problems it brings: The code still promises little about how ATHLE differs. That now has to show in the product itself.
- Decision: Removing them is right. Do not bring them back as decoration.

**Removed: rotating Twin boxes and "up 40 %"** · RETAIN · Digital Twin · `H2-50`

- What changed: TwinDoors with its rotation and the percent load line are gone.
- Why: Movement distracted and the percent hinted at a risk ratio.
- Real problem: yes: the ratio breaks our own evidence rule A28.
- Against our roadmap: none
- New problems it brings: none found
- Decision: Both removals are right.
