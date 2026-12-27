# Hooks from group "team" (written by the team worktree, fix/team)

## MeView.swift (me group)
- line ~307: `case .emergency: EmergencyCardView()` -> `case .emergency: EmergencyCardView(prefillName: athlete.displayName)`. Why: F250, an empty card starts with the athlete's own name (the parameter exists, default nil).
- Row "Coach mode" -> "I'm a coach" (F261; detail "For coaches" may stay); row "Join with a code" detail = the team's name once a team is joined (F256); Parent summary row: title "Weekly update for a parent", drop the detail (F261/F259); use an icon that exists on every supported iOS for the coach row (F261, German screenshot had none).
- `CoachView` keeps its name; its page now starts with "Name your team" for a coach without a team (F260); the welcome-page link "I'm a coach" (age gate -> sign-in -> CoachView) is setup/entry group.

## AppSearch.swift (search)
- Add search entries: "Emergency card" (keywords: allergies, medical, call, contact, help) opening `.emergency` in Me (F250); entry "My week" for the schedule page, old words "schedule practice days calendar" keep finding it (F209); "Sport & position" opens the one Sport page `SportsManagerSheet` (F233).

## MainTabView.swift / HomeView.swift
- F255: clear a pending team link only after its `MyTeamView` sheet has appeared (set `pendingTeamCode = nil` in the sheet's `.onAppear`, and wait until other sheets, e.g. the Health ask, are closed before presenting it).
- F255: Home notice "Your parent said yes. Join <team>?" [Join]: shown when `PendingTeamJoin.current != nil` (TeamViews.swift, key `teamsCache.pendingJoin`) and `ParentConsentGate().isNeeded == false`; the button opens `MyTeamView()` (it resumes on page 2 by itself).
- XS01: `HealthOutboxSender.flush(apiClient:)` (foundation) must run at app open and on return to foreground (it is called after every `HealthShare.send`, but a note told offline waits until then).

## Guidance.swift / ProStore / ProGate.swift / SeasonReview.swift (pro gates; not owned by team)
- F265/K16: `PaywallView` posts `Notification.Name.athleProUnlocked` (defined in PaywallView.swift) when Pro turns on. In `Guidance.swift` (`.proFeature(...)`, `ProLockCard`): observe it, close the sheet / hide the card, run the tapped action, show one line `tr("You're Pro. This is open now.")` (e.g. via the same toast/notice as other one-liners). In `ProStore.refreshEntitlements` (and Ask-to-Buy approval): post the same notification when `isPro` turns true while no paywall is open; if the app was closed, show the line on the next open.
- K16: the sheet that explains a gate names "Pro" before the tip ("Pro: <benefit>"); `proTitle` for default is "ATHLE Pro".
- F269: ProGate.swift add `case recruitingProfile` to `ProFeature` with `proTitle` "Recruiting profile", `proBenefit` "One page with your tests and training for college coaches.", `proDescription` "A recruiting profile with your tests and training"; SeasonReview.swift: the "Recruiting profile" gate uses `.recruitingProfile` instead of `.fullHistory`. (The paywall table already lists "Recruiting profile" under More in Pro.) The sport-change limit has its own alert in SportsViews (done).
- F267: every other place that builds a "Start for <price>" button from the intro offer must use the free-trial wording from `PaywallView.buttonTitle` (none found in owned files).

## Schedule "My week" (F209 / CH20), files of other groups
- `ScheduleSheet` (ScheduleViews.swift, team) is rebuilt: seven days on top with times (`PracticeTimes.all`, existing key), one closed list. Other files named in F209 only need the label: Me row "Your schedule" -> "My week" (MeView, line ~308 `case .schedule`); HomeView's door to `ScheduleSheet` the same word; AppSearch: keep old words (schedule, practice, calendar, exams, school hours) finding "My week".
- Readers of practice times already exist (`PracticeSchedule.time(on:)` in WorkoutModes.swift, `PracticeTimes`): HomeView/CheckInCard/ReminderScheduler/WearableLoad should keep reading it, nothing to change; they now get values because the page can enter them. Showing "4:00 PM" on Home: CH20, home group.
- CH20 "first game with its time": CompetitionViews.swift / HomeView.swift (not in team): when the athlete adds the first game, ask its time (default from `GameTime.usualStartKey`); the schedule page shows "Usual game time" only once a game without a time exists (done).

## Parent email (F259, backend)
- backend/src/lib/parentMail.js line ~27: replace "workouts, sleep, morning check-ins and upcoming games. Only numbers — never anything they wrote." with the same list the app shows: "workouts, sleep, ready and tired days, games, lessons and test results (and a note if their energy is low on most days). Never anything they wrote." Translating the parent pages (backend/src/routes/parent.js, `renderSummary`) is not done here.

## Coach start (F260)
- Welcome page (setup/entry group): small link "I'm a coach" -> age gate -> sign-in -> `CoachView` (opens on "Name your team"; the new team opens its invite by itself).


---
# After the review (2026-12-23): what still stands above
- DONE in fix/team, do not apply again: MeView `EmergencyCardView(prefillName:)` (the card reads the name itself, no argument any more); every `athleProUnlocked` line (the notification is gone); F269 ProGate/SeasonReview; F264/K16 (`proFeature` opens the one Pro page, `ProFeatureSheet` is gone); the parentMail sentence and the parent pages in seven languages; me.md 5 (sign-in card) and me.md 12 for `AccountLinkCard` (`GuestMerge.begin()`, `createdAt`).
- `proFeature(isPresented:athlete:feature:onUnlocked:)`: pass `onUnlocked:` = the tapped action where a page still doesn't (F265): AcademyHomeView 157, CampusView 265, CompetitionViews 389 (`.visualization` page), HomeView `proFeature(item:)`, ProgressTabView 249 and 911, WorkoutCustomizeViews 154/591/678, WorkoutTabView 120. Without it the page closes and only the line shows.
- **MainTabView.swift**, on the outermost view: `.proApprovedLine()` (Guidance.swift). Why: F265, a parent's yes that came while the app was closed is said once on the next open.
- **MeView.swift** `teamRowValue`: the joined team's name is in `TeamSharing.teams?.first?.name` (F256), if it doesn't read it already.
- GuestMerge: any other sign-in of a guest (not `AccountLinkCard`) must call `GuestMerge.begin()` before `CloudSync.sync` too.
