# Hooks from group games (one-line changes in files games does not own)

1. **AthleteModels.swift, `Competition`** (B159, untimed games after a time-zone change): add `public var dayKey: String?` (optional, nil default,
   additive; init param `dayKey: String? = nil`) and the same optional field on `CompetitionDoc` (sync, `SyncModels`/wherever it is, optional decode).
   Set it in `CompetitionViews.AddGameForm.save()` as `DayKey.of(day)` when the start time is unknown (`!knowsTime`), and rebuild
   `date = startOfDay(dayKey)` on app launch and on `NSSystemTimeZoneDidChange`. Not done by games because the model file is not owned.
2. **HomeView.swift:891**: `tr("Next \(eventWord.lowercased())")` -> `tr("Coming up: \(eventWord.lowercased())")` (key already in l10n-todo/games.json; avoids German gender).
3. **ScheduleViews.swift:481**: `Tag(event.isAway ? "Away" : "Home", ...)` -> use `GameLine.title(word: "", ...)` is not suited; use a dedicated key pair: `Tag(event.isAway ? tr("Away") : tr("Home"), ...)` plus keys "Home" / "Away" (de Heim/Auswärts) so it no longer shares the mixed key.
4. **AcademyModels.swift `SportFamily.fill`**: callers should translate the template before filling tokens: `fill(AppLanguage.t(text))`. games does this in the hub already.
5. **WeekBendView.swift (F212, group workouttab/home)**: a game added in Edit week must be stored with unknown time (midnight, `AddGameForm.date` rule 00:01), not 5:00 PM.
6. (done in the group: `GameLineTests` is in the harness list; on a merge conflict in that line keep both sides.)
7. **ScheduleViews.swift (F214)**: in the calendar row of My week add "Hidden games · Show again" shown when `CalendarSync.hiddenGameCount > 0`; tap calls `CalendarSync.showHiddenGames()` then `CalendarSync.refresh(athlete:context:force: true)`. Also B161: ScheduleSheet's add/remove of a feed must start from `ScheduleStore.feeds`/`ScheduleStore.imported`, not the sheet's own copy (the refresh in CalendarSync already re-reads both after its downloads).

8. **XD08 (tournaments with an end date)**: needs an optional `endDate: Date?` on `Competition` (AthleteModels.swift) and `CompetitionDoc` plus the server field; stored data and server migration are Jacob's separate decision, not built.
9. **ProgressModels / Home (F211)**: Home's game-day "Get your head ready" opens `CompetitionHubView(opening: .gamePrep)`, which now opens the new `GetReadyView` sheet; no change needed.

10. **MindsetViews.swift (F039, group checkin2)**: the evening's game page ends with an optional Result row in the sport's own form: chips
   `ResultEntry.shape(SportLanguage.of(game.sportSlug).result, tournament: game.kind == .tournament).outcomes` (nothing preset; empty = a place or
   time, asked in the hub). On save, only when one was tapped and no result exists: `CompetitionStore.save(CompetitionResult(id: gameToRate.id,
   outcome: picked, rating: gameRating ?? 0))` before the `GameEvening` is saved (that save fills the rest in). The hub already shows
   "You said: Well · Edit" when the evening answered first.
11. **WeekBendView.swift**: a game added there without home/away said: `ScheduleStore.venueUnsaid.insert(game.id)` so the hub doesn't claim "Home".
