# Open: Home (8)

Sorted by package (0 first). Line numbers are from master `a17ef04`; on this branch search for the name.
Also read [hooks/home.md](../hooks/home.md).

### B150 · Day chip lifts a head-injury training pause with one Save

- **Status:** in Dominik's corrections, already in this branch, confirm only (`dominik:86f3d56`)
- **Package:** 0c, pain, head, illness · **Kind:** bugfix
- **Files:** `app/Shared/Sources/HomeView.swift`
- **Note:** Dominik's N23. DayStatusStore.set refuses while paused, chip and search lead to Safety Center. Verify on a device; part of CH19

- **Where:** app/Shared/Sources/HomeView.swift:2353
- **Severity:** blocks
- **Second check:** confirmed
- **Steps:** Training is paused after a head knock. Tap the day chip at the top of Home (it says "Training paused"), then tap the confirm button.
- **What happens:** The sheet "What kind of day is it?" opens with "Normal day" already picked. Saving clears the pause and normal workouts return, with no doctor question.
- **Expected:** While paused, the chip opens the Safety Center. Only "a doctor cleared me" there lifts the pause.
- **Cause:** Code reading only. handleTopBar (HomeView:1100) sends every non-active status to .dayStatus. onAppear (HomeView:2353) maps .concussion to .active because it is not in DayStatus.menu. onSave calls DayStatusStore.set(.active), which sets stored = nil with no concussion guard (DayStatus:162-176). The chip stays visible and tappable while paused (ProfileButton:107-150). Search reaches the same sheet at HomeView:971.
- **Fix:** As proposed. Put the guard in the sheet's onSave closure and the two routes, not in DayStatusStore.set, because the Safety Center's 'A doctor has cleared me' has to be able to clear the status.
- **First proposal (the fix above wins):** In handleTopBar and runPendingSearch (.dayStatus, line 971), when status == .concussion set activeSheet = .safety. Also make the DayStatusSheet onSave closure return without saving while DayStatusStore.status() == .concussion.

### B074 · Resume loses the rest of the workout unless it is exactly Home's current pick

- **Status:** in Dominik's corrections, already in this branch, confirm only (`dominik:d34b8da`)
- **Package:** 1, nothing gets lost · **Kind:** bugfix
- **Files:** `app/Shared/Sources/HomeView.swift`
- **Note:** pain is checked again on resume since 57a6b65; force-quit on a real phone not tested

- **Where:** app/Shared/Sources/HomeView.swift:1153
- **Severity:** blocks
- **Second check:** confirmed
- **Steps:** Start a gym-by-focus, own, coach or other workout (or swap/add one exercise in today's workout), log a few sets, then the app is closed by iOS or force-quit. Open Home and tap Resume on "Pick it up where you left off".
- **What happens:** The workout contains only the exercises that already have a set, in alphabetical order. The exercises still to do are gone. If the logged ones reach their default set count it opens on "Every set done."
- **Expected:** The same list, order, swaps, skips and doses as before the app closed.
- **Cause:** HomeView 1152-1154 is the only place that resumes. It passes a plan only if all logged slugs are in todaysWorkout, otherwise nil. start() then builds the queue from logged.keys.sorted() with default doses. The queue, skips and swaps are never stored.
- **Fix:** Persist queue, skipped and title per session clientId as proposed. The queue items need a Codable form, since GeneratedPlannedItem is only Sendable/Equatable. On restore, re-run LivePain.positionsToLeave with the current PainStore areas, so pain told meanwhile still counts. Also delete the stored queue in removeAbandoned().
- **First proposal (the fix above wins):** Persist queue, skipped positions and title per session clientId whenever they change (start, swap, add, skip, moreSets), restore them in start() when resuming, and delete them in finish()/discard()/close(). Use todaysWorkout only as fallback.

### B069 · Home always says "Checked in at 12:00 AM"

- **Status:** in Dominik's corrections, already in this branch, confirm only (`dominik:d34b8da`)
- **Package:** 3, honest from day 1 · **Kind:** bugfix
- **Files:** `app/Shared/Sources/HomeView.swift`
- **Same finding:** F062 (closed with this one)

**From B069**
- **Where:** app/Shared/Sources/HomeView.swift:781
- **Severity:** minor
- **Second check:** confirmed
- **Steps:** Do the morning check-in at any time and look at Home's second card.
- **What happens:** The card reads "Checked in at 12:00 AM" (00:00 on a 24-hour phone).
- **Expected:** The real time of the check-in, or no time.
- **Cause:** CheckInStore.submit creates the CheckIn with date = startOfDay(now), and an edit keeps that date. HomeView 781 formats checkIn.date as a time, so it always shows midnight.
- **Fix:** As proposed: use today's entry in ReminderTiming.moments(), else show just "Checked in".
- **First proposal (the fix above wins):** Take the time from ReminderTiming.moments() for today, which records the real moment. If there is none (a Watch check-in), show just "Checked in".

**From F062**
- **Screen:** Home, 'Your body today' card after the check-in
- **Problem:** After any check-in Home would say 'Checked in at 12:00 AM'. It looks broken on the very first use.
- **Solution:** Drop the time: 'Checked in' with 'Change' on the right. The time has no use for the athlete.
- **Text before:** Checked in at 12:00 AM · Change
- **Text after:** Checked in · Change
- **Who it hits:** Everyone who has checked in
- **Seen:** code:CheckInStore.swift:23,53-55 saves date = startOfDay; HomeView.swift:781 formats that date as a time (not seen on a screenshot)
- **Effort:** small
- **Effect:** medium
- **Risk:** None
- **Better if:** No midnight time after a check-in

### B223 · "7-8 h" in the check-in becomes "You slept 7 h 30 min"

- **Status:** open
- **Package:** 5, new Home and week · **Kind:** bugfix
- **Files:** `app/Shared/Sources/HomeView.swift`

- **Where:** app/Shared/Sources/HomeView.swift:664
- **Severity:** annoying
- **Second check:** confirmed
- **Steps:** Without a sleep-tracking watch, check in and pick "7-8 h" (or "9 h or more", or "Under 6 h"). Go to Home, the Twin or the Watch.
- **What happens:** Home says "You slept 7 h 30 min" (or 9 h 30 min, or 5 h 30 min). The Twin and Watch show the same exact time, which the athlete never gave.
- **Expected:** The answer as given: "You slept 7-8 h".
- **Cause:** CheckInOptions stores 5.5 to 9.5 as range middles. sleepNights uses them when no measured night exists, and Home prints them with BodyScores.hours. The Twin sleep slot (sleepByDay) and the Watch use the same value. Nothing marks it as a range.
- **Fix:** As proposed; the Twin slot is built from ReadingsInput.sleep, so it needs the same measured flag there. Keep the numeric value for the calculations.
- **First proposal (the fix above wins):** Add `sleepMeasured: Bool` to BodyToday, true when MeasuredSleepStore has today's key. When false, show the label from CheckInOptions.nearest(hours, in: CheckInOptions.sleepHours) on Home, the Twin sleep slot and the Watch. Send the finished text in WatchBody.

### B225 · Home's recovery hint still says "After your check-in" after the check-in

- **Status:** in Dominik's corrections, already in this branch, confirm only (`dominik:d34b8da`)
- **Package:** 5, new Home and week · **Kind:** bugfix
- **Files:** `app/Shared/Sources/HomeView.swift`

- **Where:** app/Shared/Sources/HomeView.swift:726
- **Severity:** annoying
- **Second check:** confirmed
- **Steps:** As a new athlete without a watch, do the first morning check-in, then swipe to Home's second card.
- **What happens:** The card says "Checked in" and next to it Recovery "-" with "After your check-in". This stays so for about the first week.
- **Expected:** "Learning your usual", ideally with the number of check-ins still needed.
- **Cause:** ReadinessEngine.score returns nil with fewer than 7 prior check-ins in 28 days, so readinessZ is nil. Without heart data BodyScores.recovery returns nil, and line 726 tests only that. The button below already says "Checked in at".
- **Fix:** As proposed; "Learning your usual" is already translated.
- **First proposal (the fix above wins):** Use `bodyToday.recovery == nil ? (todaysCheckIn == nil ? "After your check-in" : "Learning your usual") : bodyToday.recovery?.band.word`. "Learning your usual" is already used in the Sleep column.

### F210 · Give new users a visible way to add their first game

- **Status:** open
- **Package:** 5, new Home and week · **Kind:** redesign
- **Files:** `app/Shared/Sources/HomeView.swift`, `app/Shared/Sources/CompetitionViews.swift`, `app/Shared/Sources/ScheduleViews.swift`, `app/Shared/Sources/CompetitionCoach.swift`
- **After:** CH09, CH10
- **Note:** part of CH20

- **Screen:** Home and empty Games hub
- **Problem:** The next-game row only appears once a game exists. Before that, adding one is only possible through search, Edit week or Tell ATHLE, and the Hudl help points to a trophy that isn't there. The empty hub also shows tips such as 'Same sleep, same meal, same warm-up as your best games' to someone who has no games.
- **Solution:** Home always shows the row: 'Next game · Add'. The empty hub shows only a picture (seven dots, a trophy on Saturday, smaller dumbbells before it), one line and one button. Tips, prep and past results appear once there is a game. Off-season without games gets its own calm line.
- **Text before:** 'Nothing planned yet.' [Add your next game] 'Until the next one · 1 thing' 'Keep what works: Same sleep, same meal, same warm-up as your best games. Consistency is a skill.' 'Game prep…' 'Your results show up here after your first game.'
- **Text after:** 'When's your next game?' 'Your workouts get lighter just before it.' [Add a game] link 'Get them from my team calendar'. Off-season: 'No games? Fine. Your plan builds you up until the season.' Hudl help: 'Add games by hand in Games.'
- **Who it hits:** Everyone on day 1
- **Seen:** code:HomeView.swift:886 (row hidden when there is no game); code:ScheduleViews.swift:556 ('the trophy on Home → Add a game'); code:CompetitionViews.swift:286,480; code:CompetitionCoach.swift, out.isEmpty default
- **Effort:** small
- **Effect:** high
- **Risk:** One more row on Home; fits the 'Coming up' block proposed in w1-area-home.
- **Moves to:** Breathing and visualization stay reachable through search and appear in the hub once a game exists
- **Better if:** More new athletes with a game in their first week

### F044 · Replace "45 seconds" with a plain question

- **Status:** open
- **Package:** 10, Campus and evening · **Kind:** copy
- **Files:** `app/Shared/Sources/HomeView.swift`, `app/Shared/Sources/ReminderScheduler.swift`, `app/Shared/Sources/SettingsSheets.swift`
- **Same finding:** F142 (closed with this one)

**From F044**
- **Screen:** Home, reminders, settings (entry to the evening)
- **Problem:** The time promise is untrue on long evenings, and "reflect" is school language that does not say what to do.
- **Solution:** Ask the question itself. Where a size helps, show the real number of questions for that evening.
- **Text before:** One thing left: 45 seconds to reflect on today. / Reflect tonight. It takes 45 seconds.
- **Text after:** How was today? 3 quick questions. [Answer]
- **Who it hits:** New users, younger athletes
- **Seen:** code:HomeView.swift:1289,1719,1889; code:ReminderScheduler.swift:274-277; code:SettingsSheets.swift:33
- **Effort:** small
- **Effect:** medium
- **Risk:** The number must come from the evening's own step list; leave it out in scheduled notifications.
- **Better if:** More evenings opened from Home and reminders

**From F142**
- **Screen:** Home, reminder and settings entries to the evening; practice cards
- **Problem:** 'Reflect' and '45 seconds' are used everywhere, whether the evening has one question or eight. The practice cards say 'Went · normal' and 'Not quite', which do not explain themselves.
- **Solution:** Ask a question instead of naming a task, and show the real number of questions from the step list. Shorten the two practice cards.
- **Text before:** One thing left: 45 seconds to reflect on today.
  Yesterday's practice / It was on your schedule. How was it? / Went · normal / Went · hard / Didn't go
  Practice on Tuesday and Thursday? You've logged it there most weeks. Say yes and your gym days plan around it. Yes / Not quite / No
- **Text after:** How was today? 3 quick questions.
  [Answer]
  Practice yesterday?
  Normal · Hard · Didn't go
  Practice every Tuesday and Thursday?
  Your gym days will plan around it.
  Add to schedule · Change days · No
- **Who it hits:** Newcomers and younger athletes
- **Seen:** code:HomeView.swift:1289, 1691, 1719, 1889; code:ReminderScheduler.swift:274, 277; code:SettingsSheets.swift:33; code:PracticeCards.swift:41-108; code:PracticeRoutine.swift:78-79
- **Effort:** small
- **Effect:** medium
- **Risk:** The count can grow after an answer such as 'Something hurt'. Count only the known pages, and use no number in notifications.
- **Better if:** More evenings started from Home

### F226 · Mental skills: clear names, no codes

- **Status:** open
- **Package:** 10, Campus and evening · **Kind:** copy
- **Partly built:** a commit on this branch names it, but it was not confirmed as finished. Look first: `3baaa57`, `1ee3886`
- **Files:** `app/Shared/Sources/MentalSkills.swift`, `app/Shared/Sources/HomeView.swift`

- **Screen:** Mental skills list and skill page
- **Problem:** Six rows have the same brain icon and abstract names. Every skill page prints internal codes such as 'H · R25, R26 (Me → How ATHLE decides)'. 'Hide it for now' hides a skill for 14 days without saying so and without a way back. Searching 'Mental skills' only opens the Campus tab.
- **Solution:** Rename the list 'Mind exercises'. Names: One word to focus, What to say to yourself, Shake off a mistake, Practise under pressure, Proof you're ready, One small goal this week, Talk to your coach or a parent. Give each its own icon. The page shows the steps, then 'Did it help?' with It helped / Not really. The research label sits behind 'Where this comes from' in words, without codes. 'Hide for 2 weeks', plus 'Show hidden (1)' at the bottom of the list. Search opens the list itself.
- **Text before:** Preparation evidence / Before an event: what you practised, what you can do, your plan B. / A practice option, not a promise: results vary by person and task. H · R22, R23 (Me → How ATHLE decides).
- **Text after:** Proof you're ready / Three things to remember before you compete. / Results vary from person to person. [Where this comes from]
- **Who it hits:** Young athletes looking for help with nerves or mistakes
- **Seen:** code. No screenshot.
- **Effort:** small
- **Effect:** medium
- **Risk:** The evidence label must stay reachable. It is one tap away.
- **Moves to:** Campus > More > Mind exercises, and last row of the Mind area.
- **Better if:** Athletes try a skill before a competition and answer whether it helped.
