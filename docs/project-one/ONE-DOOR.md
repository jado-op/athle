# One door for "today is different"

For Jacob. Your `ChangeTodaySheet` and our live page (`DayChangeView`) ask the same thing. Proposal: **your sheet stays the door, our page opens behind three of its rows.** Nothing of yours is removed. Checked against
`claude/ux-fixes` at `0d31f28`; nothing was written there.

| Row in your sheet | Then |
|---|---|
| Less time today | Opens our page. It offers 15 to 60 minutes, takes any number said to Tell ATHLE, and shows the workout before anything is saved |
| Practice or game is different | "Practice is off" or "Game moved" opens our page. "Today is a game / gym / light day" stays your page |
| *New:* No gym today | Opens our page |
| Can't train, sick, travel, back to normal, already trained, another day | Yours, unchanged. Sick, paused and head injury never pass through our page |
| Something else | Tell ATHLE. What it understands about the day opens our page already filled in |

**Under your Home card** goes one line: "Changed today: 20 minutes · was 46 min", with Undo (`DayChangedLine`). Your sheet closes and saves at once today, and what it saved can't be taken back.

## The change in your sheet

```swift
case today                       // in `Next`
case .today: DayChangeView(athlete: athlete, starting: starting, onKept: { changed(); dismiss() })
// rows "Less time today" and "No gym today":
PlainRow(title: row.title) { starting = []; next = .today }
```

## What fits already, and the three things that don't

- Both write the same facts to the same places (`AthleteContextStore`, `PracticeOverride`, `NoGymDays`), so a plan never has two sources.
- **"20 min" waits for its simulation** (`twentyMinutesReady`). It exists: [17,010 workouts from 5 to 90 minutes](time/README.md). With our package G the workout stays inside the time said, or says that nothing useful fits.
- **1. A practice that is off** needs your `PracticeSkip.set()` in `DayChanges.apply`, and `PracticeSkip.undo()` in its undo. Ours sets only `PracticeOverride`, so your evening page would still ask how practice went.
- **2. Every new place the planner reads a day's answer from** must read `UserDefaults.day` instead of `.standard`. Otherwise trying something out would show the wrong plan.
- **3. The sore-knee corrections (`1bc1c5a`, then `024e431` with `c310a7e`) come first.** Our page makes "No gym" easier to reach. All three are on our branch too, taken over unchanged; they still need to reach master before or together with this page.

## Order

The whole branches collide in 30 files; most are wording against your redesign. So never the whole branch, but in this order: your branch into master, then time limit (G), then day change (F: its four own files don't exist on your side,
the small changes in stores you haven't touched, then the rows above). Your `HomeView` and `WorkoutTabView` win everywhere; we add one line to each.
