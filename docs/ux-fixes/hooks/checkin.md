# Hooks from checkin (B060)

- `app/Shared/Sources/TellView.swift` (tell), `saveResult(day:...)`: right after `modelContext.insert(created)` add
  `DayChoiceStore.gameAdded(on: day)`. Why: a told result creates that day's game; an answer already given for the day ("gym") would otherwise still say there was none.
- `app/Shared/Sources/SportsViews.swift` (team), `remove()`: replace `modelContext.delete(game)` with
  `CalendarSync.removeForAthlete(game, context: modelContext)`, looping over `Array(...)`. Why: removing a sport removes its games; the day's stored answer must stop saying "game".
