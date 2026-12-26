# Hooks from group "setup" (branch fix/setup)
Each entry: file (owner) · exact change · why.

## REQUIRED, or the new setup ends on Home instead of "Your first workout"
- `app/ATHLE/Sources/AthleApp.swift`, `RootView`: beside `restorePending` add
  `@AppStorage(SetupGate.openKey) private var setupOpen = ""`
  and replace
  `} else if athlete.sports.isEmpty {` by
  `} else if SetupGate.shows(sports: athlete.sports.count, restorePending: restorePending, open: setupOpen, today: DayKey.of(.now)) {`
  Why: the plan needs the saved sport, so the sport is stored before page 7; the root view must stay on the setup until Start or "Look around first". Existing athletes have no such key and never see setup again (`SetupPlanTests.testAnExistingAthleteNeverSeesAnyPageOfIt`).

## Home (home)
- `HomeList.swift` `HomeMessage`: two offers, `season` and `saveProgress` (both `isOffer`; order: reminder, season, watch, saveProgress, widget). Waiting when `LaterAsks.due(athlete)` is `.season` / `.saveProgress`. `HomeView`: `case .season: LaterAskCard(ask: .season, athlete: athlete) { onPlanInputsChanged(); refresh() }`, the same with `.saveProgress`. Both note the offer (`HomeMessage.noteOffer`). Why: F004, F047, DEC05 (canon "Asked later", day 2 and day 5).
- `HomeView.swift`: a kept team code: "<Team> is waiting · Join" while `PendingTeamJoin.current != nil`, opens `MyTeamView()` (canon 2, "Not now" on the join page; the same notice as team's F255).

## Season answered (me, team)
- `MeView.swift` `SeasonEditorSheet.save()`, `SportsViews.swift` where season dates are saved: add `SeasonAnswer.markAnswered()`. Why: the plan stays at two short gym days until somebody says when the season is.

## Google until its review (XD16, F273) · switch `GoogleReview.isDone` in `TrackingDeviceSetup.swift`
- `MeSettingsView.swift` (me) `AccountLinkCard`: `if GoogleSignIn.isAvailable {` -> `if GoogleReview.offersNewAccount() {`. `TeamViews.swift` (team) `TeamSignInCard`: the same line, the same change.
- `HealthConnectionView.swift` (me) `deviceSteps`, `case .googleWatch`: `if GoogleReview.offersWatch(connected: google.connected) { googleCard } else { step(1, GoogleReview.waitingLine) }`; line 94's footnote: use the Google sentence only when `GoogleReview.offersWatch(connected: google.connected)`. Why: Google refuses everybody but its test users.

## Docs (integration)
- `CLAUDE.md`, sections "Onboarding asks" and "Onboarding": replaced by canon section 2 (seven pages, no gender, no account, no count, no tour; device, reminder, account, season later).
