# Hooks from data (branch fix/data)

Each line: file (owner), exact change, why. Everything called here exists on fix/data.

## B181 guest signs in to an account with data
- `app/Shared/Sources/MeView.swift` (me), `link(_:)`: directly before `try? KeychainTokenStore().save(response.sessionToken)` add
  `GuestMerge.begin()`. Why: the first sync then puts phone and account together instead of replacing the phone's data. Without this line nothing changes.
  Text in the sign-in area, if it says what happens: "What's on this phone and what's in your account are put together."

**All hooks below are one ready patch: `hooks/data.patch`** (made again on the reviewed fix/data; every file parses).
Apply after the merge with `git apply -3 hooks/data.patch`. Per file, if a page was rewritten meanwhile:

## MeView.swift (me)
- `link(_:)`: `GuestMerge.begin()` before the token is saved (above); after `athlete.appleUserId = …`: `athlete.createdAt = min(athlete.createdAt, response.athlete.createdAt)` (F295).
- Log out dialog: text `LogOutNotice(athlete: athlete).message`, button `LogOutNotice(athlete: athlete).confirmTitle` (B170, B173). Never a promise that everything comes back.
- Delete dialog: `LogOutNotice.deleteAccountMessage(.init(accountKey: athlete.appleUserId))`; not signed in: `LogOutNotice.signInAgain(...)` (B173).
- "Backed up online" row: `LogOutNotice.backupLine(waiting: pending, onlyHere: LogOutNotice(athlete: athlete).onlyHere)` (B170).
- Export page: `ShareLink(item: file)` with `DataExport.file(athlete:)`; the old `exportText` goes (B186).
- `SportEditorSheet` (B178, yours): `SportChange.plays(_:athlete:besides:)` says whether the sport is already there.

## OnboardingView.swift (entry), `persistAthlete`: NOT in the patch
- `Athlete(…, birthDate: response.athlete.birthDate, createdAt: response.athlete.createdAt)`; for an existing row `existing.createdAt = min(existing.createdAt, response.athlete.createdAt)` (F295).
- When a guest's row on this phone is reused for a sign-in to an existing account, also `GuestMerge.begin()` before the first sync (B181).

## SportsViews.swift (team), `AddSportSheet.save()`
- `SportChange.replaceActive(with: added, athlete: athlete, context: modelContext)` instead of deleting every other sport; `switchSport` only when adding (B171).

## WeekBendView.swift (workouttab), remove a game
- `let removed = RemovedGame(existing)` before removing, `removed.restore(athlete:context:)` as undo (B094). Keep checkin's `DayChoiceStore.gameAdded(on:)` line in the undo.

## WorkoutTabView.swift (workouttab)
- `editSlot(_:shown:)`: the editor opens on the session the preview showed (B092).

## SetupFlowView.swift (setup)
- Load `SetupDraftStore.load(athleteID:)` in init, save on every page change and when the app goes to the background, `SetupDraftStore.clear()` once saved (B006, B042). The patch fits today's pages; for the new setup keep the store and write your own page names. `practiceWeekdays` is there for the new practice question.

## MindsetViews.swift (checkin), HealthWorkoutInbox.swift and HealthKitManager.swift (twin)
- Ask `log.isFromWatch` instead of comparing the note with English text; `saveAsPractice` writes `PracticeLog.watchNote(device)` and `fromWatch = true` (B252).
- `HealthKitManager.externalWorkouts`: filter with `WatchTracked.isImported($0, ownBundle: own)` (B216). Without it only two of three reads see Watch activities.
- Anywhere a practice note is shown: `log.shownNote`.

## MainTabView.swift (foundation), PhoneWatchBridge.swift, WatchSessionView.swift, AthleWatchApp.swift (outside)
- The Watch sends a finished workout (`WatchSessionSender.send`), the bridge takes it (`WatchFinishedSession.read` → `WatchSessionInbox.add`), the main screen files it (`WatchSessionInbox.file` in `fileWatchCheckIn`) (B217).
- **Done on fix/safety-in-ux** (unsent pain of the same athlete survives the log out): `sendToday` carries `WatchClear.context`, the Watch's `receive` starts with `WatchClear.receive(context)`, `reload()` settles it first, and a plan without a token removes the Watch's token (B172, PD4).

## LiveSessionView.swift (live): NOT in the patch
- Minutes on screen and in the recap: use `WorkoutClockStore.away(sessionID: session.clientId, closed: awaySeconds)` instead of `awaySeconds` in `activeMinutes`, `elapsedText` and the recap (B080, F107, F154). `finishSession` already does it by itself, so without the hook only the shown number differs from the saved one.

## ProgressTabView.swift (progress)
- In the patch: the form shows `log.shownNote` and keeps `fromWatch` when it saves (B252). The rest is by hand:
- Practice form: on the sport chip `existing = PracticeLogStore.log(on: DayKey.of(date), sportSlug: sport.sportSlug)` and reload every field; in `save()` start from `existing` and change only visible fields (B091, B098). The store already keeps the first sport's log whatever the form does.

## N010: a workout that was only opened counts nowhere (all in the patch; if a page was rewritten, use the same two names)
Rule: `Session.countsAsWorkout` / `athlete.countedSessions` (`SessionCounting.swift`): finished, or at least one saved set.
- MeView `streak` (me), WorkoutTabView `calendarRow` month count (workouttab), WidgetSnapshot `trained` (outside), GymStore `lastTwo` (engine),
  TwinInputBuilder `loads` and `sessions`, TwinKnowledgeStore `weekOneLetter`, AcademyHomeView week training (twin/body), SafetyViews `LowEnergyCheck.current` (me),
  AthleWatchApp `sessionsThisWeek` (outside), HomeView `reflectionDayFacts` (home), SeasonReview `report` (me). Any new count of workouts: `countedSessions`, never `sessions`.

## ParentConsentViews.swift (F006 done here in `AskParentSheet`)
- setup (F005) and me (F007): only `ParentConsentCard` / the onboarding page are left to you. The sheet confirms by itself ("Email sent to …", Done); the status is `pending` at once.
- "Parent's email" text: keep the sheet's facts, `CONSENT_FACTS` (backend/src/routes/consent.js) and any new sentence alike. Never "what you write stays on this phone" or "everything is encrypted": practice and game notes are readable until `CloudSeal.sealsMoreGroups` is on.
