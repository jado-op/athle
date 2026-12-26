## B101 (part 2) SessionEditView.swift save()
After `modelContext.insert(set)` (new set, ~line 297) add:
`PushUpStore.addWorkoutSet(id: set.clientId, slug: row.slug, reps: reps, setIndex: index, date: session.startedAt)`
Why: push-up sets added with the pencil are never counted (addWorkoutSet is idempotent per set id).

## B099 WorkoutTabView.swift save(_:for:) (~line 924)
ShareWorkoutSheet now hides a stale code itself (signature of title+items). Optional: when title/items changed also set mine.shareCode = nil and call a DELETE /shared/:code for the old one (server limits shares per athlete; needs a new APIClient method).

## F342 TodayView.swift SessionRow
Title line = focus or first two exercises ("Squat, row + 4") instead of the weekday; weekday/time/min/sets/effort move to a second line; drop the 64pt dumbbell icon for the first exercise's picture. Backup line in SessionHistoryView detail already shows only when not backed up. Pencil row→detail: remove `EditPencil` HStack member in SessionHistoryView list (it exists in the detail already) once the row title is done.
