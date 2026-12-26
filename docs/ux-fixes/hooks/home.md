# From group home (branch fix/home): lines other files need. Everything compiles without them.
1. **SettingsSheets.swift** 38 (F044): `"Tomorrow's plan and 45 seconds on today"` -> `"Tomorrow's plan and how today was"`. Why: no time promise.
2. **ATHLE/Sources/AppShortcuts.swift** 31 (F022, F044): `"Opens the 30-second morning check-in."` -> `"Opens your check-in."` (IntentDescription, `l10n/system.json` if listed).
3. **CampusPage.swift** 301 (campus2, F226): row title `"Mental skills"` -> `"Mind exercises"`.
4. **AppSearch.swift** 108 (F226): title `"Mental skills"` -> `"Mind exercises"`, detail `"Focus, pressure, mistakes, talking to your coach"`; add "mental skills" to the search words. Search opens the list itself (done in HomeView).
5. **CheckInCard.swift** (checkin2): once the 3-page check-in ships set `NowCard.shortCheckInShips = true`; Home's card then changes its line by itself.
6. **MeView.swift** `SeasonEditorSheet.save` (me): call `SeasonAnswer.markAnswered()` there too. Home does it in `onSaved`, but Me's own row doesn't, so Home's season message would stay.
7. **ParentConsent**: Home shows the parent's answer once on a guest phone (`HomeMessage.parentAnswer`); setup needs nothing for it.
8. Setup (setup): `SeasonAnswer.markUnknown()` at its end makes "Is your season on right now?" appear on day 2 after the check-in.
9. First Mac build: HomeView, HomeParts and MentalSkills were only parsed here, not type-checked.
10. **NowCard.swift** `.coachWorkout` (foundation): an assignment without a team name reads "From your coach, . 5 exercises"; add the sentence without a team when `coach.team.isEmpty`.
11. **BodyReadingPages.swift** 325, **TwinReadings.swift** (sleep slot) and the Watch payload (B223, still open): a night that only comes from the check-in's range must show the range ("7 to 8 h", `DayFacts.sleepBand`), not "7 h 30 min". `BodyScoresStore.sleepNights` mixes both; add an additive flag (is this morning in `MeasuredSleepStore.all()`?) and keep the number for the calculations only.
12. **CompetitionViews.swift** (games, F210, still open): the empty games hub (picture, "When's your next game?", "Your workouts get lighter just before it.", [Add a game], link to the team calendar). Home's "Next game · Add" row is done.
