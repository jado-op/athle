# Open: Games (9)

Sorted by package (0 first). Line numbers are from master `a17ef04`; on this branch search for the name.
Also read [hooks/games.md](../hooks/games.md).

### B161 · Disconnecting or adding a calendar during an update is reverted

- **Status:** open
- **Package:** 1, nothing gets lost · **Kind:** bugfix
- **Partly built:** a commit on this branch names it, but it was not confirmed as finished. Look first: `f8101f4`
- **Files:** `app/Shared/Sources/CalendarSync.swift`

- **Where:** app/Shared/Sources/CalendarSync.swift:18
- **Severity:** annoying
- **Second check:** confirmed
- **Steps:** On a slow connection open Schedule and tap "Update now" (or open it right after starting the app). While it is still loading, disconnect a calendar or connect a new one.
- **What happens:** The disconnected calendar's games come back into the plan. A newly connected calendar's games disappear. It only corrects itself at a later refresh.
- **Expected:** The change made in Schedule wins at once.
- **Cause:** refresh copies feeds and imported before the awaits, then writes that copy and calls applyGames with it (CalendarSync:18-45). ScheduleSheet's connect and disconnect stay enabled during that time. The next refresh repairs it, because removedAny or missing skips the 3-hour limit.
- **Fix:** As proposed. In ScheduleSheet's add and remove, also start from ScheduleStore.imported instead of the sheet's own copy, which can be stale after a background refresh.
- **First proposal (the fix above wins):** After the await loop, read ScheduleStore.imported and ScheduleStore.feeds again. Put only the freshly downloaded events into it, for feeds that are still connected, then save and call applyGames.

### B169 · Games hub mixes languages: "Spiel · Home"

- **Status:** open
- **Package:** 3, honest from day 1 · **Kind:** l10n
- **Partly built:** a commit on this branch names it, but it was not confirmed as finished. Look first: `70d06e9`, `2142f52`
- **Files:** `app/Shared/Sources/CompetitionViews.swift`

- **Where:** app/Shared/Sources/CompetitionViews.swift:201
- **Severity:** minor
- **Second check:** confirmed
- **Steps:** Set the language to German and open the games hub with a game planned. Also open "Add a game".
- **What happens:** The big card says "Spiel · Home" or "Spiel · Away", and the choice in the form reads "Home".
- **Expected:** "Spiel · Heim" and "Spiel · Auswärts".
- **Cause:** Text(String) looks up the whole finished sentence (Localization:207), so 'Spiel · Home' is not found and the inner 'Home' or 'Away' stays English. comingUpSection has the same problem with joined(). de.json translates 'Home' as 'Home' (the tab name) and 'Away' as 'Auswärts', so the form's chip reads 'Home' too.
- **Fix:** As proposed: separate keys for a home and an away game, the line built with tr(), translated in every language. The ScheduleViews event tag (Tag "Home") uses the same shared key and needs the new one too.
- **First proposal (the fix above wins):** Use separate keys ("Home game", "Away game") with their own translations and build the line with tr("\(kindWord(next.kind)) · \(place)"). Do the same in comingUpSection (line 310) and for the form's chips.

### F216 · Finish the translation of the games hub

- **Status:** open
- **Package:** 3, honest from day 1 · **Kind:** l10n
- **Partly built:** a commit on this branch names it, but it was not confirmed as finished. Look first: `70d06e9`, `2142f52`
- **Files:** `app/Shared/Sources/CompetitionViews.swift`, `app/Shared/Sources/CompetitionCoach.swift`, `app/Shared/Sources/AcademyModels.swift`, `app/Shared/Sources/DesignSystem.swift`, `l10n/de.json`

- **Screen:** Games hub in German
- **Problem:** German users read 'Nächste: Spiel', 'Spiel · Home', '50% · Even', '3 things' and 'Bank sleep before the Spiel'. The sport's word is put in before the translation is looked up, and some joined texts are never looked up.
- **Solution:** Translate the template first, then fill in the sport's word; send joined texts and counts through the translation. Avoid 'Next + word' because of German gender: use a sentence that works with any sport word. Check all six languages with one screenshot each.
- **Text before:** 'Nächste: Spiel' · 'Bank sleep before the Spiel' · '3 things'
- **Text after:** English: 'Coming up: game' · 'Sleep more before the game' · '3 tips'. German: 'Als Nächstes: Spiel' · 'Mehr Schlaf vor dem Wettkampf' · '3 Tipps'
- **Who it hits:** Everyone not using English
- **Seen:** screenshot:shots/fresh/demo-de/034-today-open-Nächste--spiel--3-days---Fr--10-03.jpeg and 035 (scroll1); code:AcademyModels.swift:128; code:DesignSystem.swift:1450; l10n/de.json has entries for 'Away', 'Even' and 'Bank sleep before the {event}'
- **Effort:** small
- **Effect:** high
- **Risk:** The shared fill function also serves other screens, so check them too.
- **Better if:** No English words in the German hub screenshots

### B152 · A deleted calendar game comes back, and Undo in Edit week creates it twice

- **Status:** in Dominik's corrections, already in this branch, confirm only (`dominik:d34b8da`)
- **Package:** 5, new Home and week · **Kind:** bugfix
- **Files:** `app/Shared/Sources/CompetitionViews.swift`

- **Where:** app/Shared/Sources/CompetitionViews.swift:42
- **Severity:** annoying
- **Second check:** confirmed
- **Steps:** Connect a team calendar. Delete one of its games in the games hub (or with Edit week, or by telling ATHLE it is cancelled). Open the app again after 3 hours or tap "Update now". Second case: Edit week, remove the game, tap Undo, then update.
- **What happens:** The deleted game is back and the plan tapers for it again; its result and chance are gone. After Undo plus an update the same game is there twice.
- **Expected:** A removed game stays removed. Undo brings back exactly the one game.
- **Cause:** grep shows hiddenGameIDs is only read (CalendarSync:57) and never written. The hub delete, WeekBendView:152 and TellView .competitionOff only delete the model, so the next applyGames inserts it again. WeekBendView's undo creates a Competition without the old id, so the sync adds the 'cal-' one next to it.
- **Fix:** As proposed. The id contains the event's start time, so a hidden game that is later moved in the calendar will show up as a new game; that is acceptable.
- **First proposal (the fix above wins):** In CompetitionHubView.delete, WeekBendView (line 152) and TellView .competitionOff (line 841): if CalendarSync.isImported(game), insert game.id into ScheduleStore.hiddenGameIDs before deleting. In the WeekBendView undo, recreate the Competition with id: the old id and remove it from hiddenGameIDs.

### B159 · After travelling to another time zone, games move to the day before and exam weeks vanish

- **Status:** open
- **Package:** 5, new Home and week · **Kind:** bugfix
- **Partly built:** a commit on this branch names it, but it was not confirmed as finished. Look first: `70d06e9`, `2142f52`
- **Files:** `app/Shared/Sources/CompetitionViews.swift`

- **Where:** app/Shared/Sources/CompetitionViews.swift:646
- **Severity:** annoying
- **Second check:** confirmed
- **Steps:** In Germany add a game on Saturday without a time and turn on "Exams this week". Fly to New York, the phone switches time zone. Open the app.
- **What happens:** The game is now on Friday at 6:00 PM. The exam switch is off and the plan is back to normal gym days. Flying east, the game shows a made-up time such as 6:00 AM.
- **Expected:** The game stays on Saturday without a time, the exam week stays on.
- **Cause:** An untimed game is stored as the absolute moment of local midnight (CompetitionViews:643-649), and every screen reads it with Calendar.current. Saturday 00:00 in Berlin is Friday 6 PM in New York. manualExamWeeks stores the week start as seconds since 1970 and checks for an exact match (CalendarImport:551-562), so it no longer matches after a zone change.
- **Fix:** Save exam weeks as DayKey strings of the Monday. For untimed games store the day as a DayKey (new optional field on Competition and CompetitionDoc) and rebuild date from it when the time zone changes (NSSystemTimeZoneDidChange and app launch).

### F212 · Add a game: ask, don't guess, and show what changed

- **Status:** started: the code exists, continue it on the branch, don't write it again (`fix/progress`)
- **Package:** 5, new Home and week · **Kind:** redesign
- **Partly built:** a commit on this branch names it, but it was not confirmed as finished. Look first: `70d06e9`, `68d3213`
- **Files:** `app/Shared/Sources/CompetitionViews.swift`, `app/Shared/Sources/WeekBendView.swift`
- **After:** CH09, CH10
- **Note:** part of CH20

- **Screen:** Add a game / Edit week
- **Problem:** The day is silently set to three days ahead and the place to Home, so one tap on Save stores a wrong game that moves the week. Save sits below the visible part. A game added in Edit week gets 5:00 PM as if the athlete had said it. A game without a time shows '12:00 AM' on the hub's big card (from code). The heading says 'Next game', not that you are adding one, and nothing confirms what moved.
- **Solution:** Day chips with nothing chosen, 'Other day' opens the month grid. Time defaults to 'Not sure yet' and is stored as unknown in Edit week too; the hub then shows only the day. 'More' holds Home/Away (nothing chosen) and Tournament (only when it differs from the sport's own word). Fixed bottom button names the day. After saving, at most two real plan changes.
- **Text before:** 'Next game. Your week rearranges around it — heavy work early, sharp and fresh on the day.' Day (month grid, +3 days) · I know the start time · Type: Game/Tournament/Meet · Where: Home/Away · Note · [Save]
- **Text after:** 'Add a game' / 'Which day?' [Sat 12] [Sun 13] [Sat 19] [Other day] / 'What time?' 'Not sure yet' / 'Who against? (optional)' / 'More' / button 'Pick a day' → 'Add game · Sat, Dec 12'. Then: 'Added. Thu: Legs → Upper body' [Done] 'Add another'. Nothing moved: 'Your plan already fits.'
- **Who it hits:** Everyone adding a game
- **Seen:** screenshot:shots/all/iPhone109ProMax-home-addGame.png; code:WeekBendView.swift:161-164; code:CompetitionViews.swift:219
- **Effort:** medium
- **Effect:** high
- **Risk:** Home/Away needs an 'unknown' state; today it is a plain yes/no field that is also synced.
- **Moves to:** Type and Home/Away: under 'More' in the same form
- **Better if:** Fewer games edited or deleted right after adding

### F039 · One game form, split sensibly between evening and games hub

- **Status:** started: the code exists, continue it on the branch, don't write it again (`fix/checkin2`)
- **Package:** 12, the rest · **Kind:** redesign
- **Partly built:** a commit on this branch names it, but it was not confirmed as finished. Look first: `70d06e9`, `6391912`
- **Files:** `app/Shared/Sources/CompetitionViews.swift`, `app/Shared/Sources/MindsetViews.swift`
- **After:** CH04
- **Same finding:** F138 (closed with this one)

**From F039**
- **Screen:** Game rating (evening) and result form (Competitions hub)
- **Problem:** The evening asks played, rating and effort but never the result. The hub asks the result, uses a 1-5 scale without words, and asks for the same areas again. Its Save button is grey without saying why.
- **Solution:** End the evening's game page with an optional Result row in the sport's own form, written to the same store. The hub opens with the result and the same five rating words, with the rest under "Add details". If the evening already answered, show one line with Edit. Explain the disabled Save.
- **Text before:** 1 poorly · 5 your best / Went well / To improve / Note / Save (grey)
- **Text after:** Result: Won · Draw · Lost, score optional
  How did it go? (five words)
  Add details
  Already answered: "You said: Well · Edit"
  Save disabled: "Pick Won, Draw or Lost"
- **Who it hits:** Everyone who plays games
- **Seen:** code:CompetitionViews.swift:726,780-792; code:MindsetViews.swift:186-211,655-661
- **Effort:** medium
- **Effect:** high
- **Risk:** Two entry points write one record, so test that neither overwrites the other's fields.
- **Moves to:** Went well, to improve and note: under Add details in the same hub form
- **Better if:** More games with both result and rating

**From F138**
- **Screen:** Evening game pages and the result form in the games hub
- **Problem:** The evening asks for the rating in words, the effort and what went well, but never the result. The hub asks for the result and shows the rating again as 1-5 with '1 poorly · 5 your best', plus both chip lists and a note. In sports with result chips, Save is grey with no reason given.
- **Solution:** The evening's game page ends with an optional 'Result' row in the sport's own form, saved to the same store. The hub form shows Result and 'How did it go?' with the evening's five words. Went well, to improve and the note sit under 'Add details'. If the evening already answered, show one line with Edit instead of the questions. Say why Save is inactive.
- **Text before:** Result / How it went 1 2 3 4 5 / 1 poorly · 5 your best / Went well / To improve / Note / Save (grey)
- **Text after:** Result: Won · Draw · Lost, You – Them
  How did it go? (the evening's five words)
  or: You said: Well · Focus went well · Edit
  Add details
  Pick Won, Draw or Lost to save
- **Who it hits:** In-season athletes, team sports first
- **Seen:** code:CompetitionViews.swift:724-792; code:MindsetViews.swift:290-315 and saveGame
- **Effort:** medium
- **Effect:** high
- **Risk:** Both places must read and write the same record so nothing is overwritten.
- **Moves to:** Went well, to improve and note: 'Add details' in the same form
- **Better if:** More games have both a result and a rating

### F214 · Games from a calendar: deleting and editing doesn't last

- **Status:** open
- **Package:** 12, the rest · **Kind:** redesign
- **Partly built:** a commit on this branch names it, but it was not confirmed as finished. Look first: `70d06e9`, `da7a8e7`
- **Files:** `app/Shared/Sources/CalendarSync.swift`, `app/Shared/Sources/CalendarImport.swift`, `app/Shared/Sources/CompetitionViews.swift`
- **After:** CH04
- **Note:** partly at 0f4eecb: deleting and editing last (B152, B160); the Hidden games row is open

- **Screen:** Edit game
- **Problem:** Someone deletes a game that came from the team calendar and it returns at the next sync. A changed time, note or place is overwritten the same way. The form doesn't say so.
- **Solution:** Remember hidden games when they are removed in the hub or in Edit week. For calendar games show day, time and place as read-only, with one line and a Hide button. Results stay editable. Add 'Hidden games · Show again' to the calendar row in My week.
- **Text before:** 'Change anything — your week rearranges around the new day.' [Save changes] [Delete this game]
- **Text after:** 'This comes from your team calendar. Changes there show up here by themselves.' [Hide this game]
- **Who it hits:** Everyone with a connected calendar
- **Seen:** code:CalendarSync.swift:57-77 (hidden list is read, fields overwritten); code:CalendarImport.swift:544-548 (hidden list exists); no code in the app writes it (searched)
- **Effort:** small
- **Effect:** medium
- **Risk:** Edit week's Undo must also take the game off the hidden list.
- **Better if:** Hidden games stay hidden after an update

### XD08 · D8: tournaments with an end date (end date first)

- **Status:** open
- **Package:** 12, the rest · **Kind:** server
- **Files:** `app/Shared/Sources/CompetitionViews.swift`
- **After:** NP14, CH04
- **Note:** Report: yes, after decision 1. Changes stored data and server: migration is Jacob's separate decision

Details: search this id or title in [design/changes-de.md](../design/changes-de.md) and [design/canon.md](../design/canon.md).
