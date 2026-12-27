## B038 (widget side done: DayCard links use athle://today)
- app/Shared/Sources/IntentRoute.swift: `case workout, checkIn, reflection, logPractice, tell, today`; in `route(from:)` add `case "today": return .today`.
- app/Shared/Sources/MainTabView.swift lines ~135, ~242, ~260 (three `switch IntentRoute.pending`): add `case .today?: _ = IntentRoute.take([.today]); selectedTab = .today` (the three switches; the last has no default). Without it Lock Screen taps on game day / finished day open the last tab.

## F321 / K1 / CH08 / B040 (PillTabBar is done in DesignV8.swift: words under the icons, solid ground, 420 pt max, same 66 pt height)
- MainTabView.swift ~86 (PillTabBar items): use `AreaName.home / .twin / .campus / .workout` for the titles (`(AppTab.today, AreaName.home, "house.fill")`, `(AppTab.academy, AreaName.twin, "figure.stand")` per canon icon, ...); the `.tabItem { Label("Twin"...) }` lines likewise `AreaName.twin`. Rename Twin -> Body later = change one line in `AreaName`.
- B040: a second tap on the lit tab posts `Notification.Name.tabReselected` (object = the `AppTab`). Each page answers: `.onReceive(NotificationCenter.default.publisher(for: .tabReselected)) { n in guard (n.object as? AppTab) == .academy ... path = []; withAnimation { scroller.scrollTo("top", anchor: .top) } }` in AcademyHomeView (path + scrollTarget "top", id exists at ~164), CampusPage/CampusView (give its NavigationStack a NavigationPath and clear it), WorkoutTabView, HomeView (each needs a ScrollViewReader with an id "top").

## F319 (EmptyNote rebuilt in DesignV9: left-aligned 72 pt row; API unchanged)
Call-site copy and buttons (not mine): shorten to <= 8 words and add the action closure, e.g. SessionHistoryView:35 "No workouts yet." [Go to today's workout]; ProgressTabView:493 "No practice yet." [Log a practice]; MuscleTraining empty "Finish a workout to see your muscles." [Start] (moved to Training calendar > Muscles you trained); CampusView:308 no "0 of N lessons learned" until one lesson is read, then "3 lessons read"; MeView "0-day streak" and "0/0 this week" hidden until 1; CompetitionViews:286 "When's your next game? Your workouts get lighter just before it." [Add a game]. At most one EmptyNote per screen; leave a second empty section out.

## F323 (helpers `View.choicePlate(on, in: shape)` and `AppTheme.choiceInk(on)` are in DesignV9; SegmentSwitch and CheckPuck already use the plate)
Replace `.background(on ? AppTheme.accent : AppTheme.glass, in: shape)` + `onAccent` text with `.choicePlate(on, in: shape)` + `AppTheme.choiceInk(on)` at: CompetitionViews 686/774/911 (Game/Tournament, Home/Away, 0-10), GymSetupView 160, MindsetViews 394/840/967, PerformanceViews 276, ProgressTabView 347 (today = ink ring, picked day filled)/884/932, ScheduleViews 268 (weekday circles), WorkoutCheckSheet 471/868, WorkoutCustomizeViews 455/524, LiveSessionView 1930, BenchmarkViews 717 (non-primary). Charcoal stays only for the open tab and the one button.

## F322 / F326 / F327 / F330 / BT11 (components are in DesignSystem.swift / DesignV9.swift; call sites are not mine)
- PrimaryButtonStyle: off = white pill, ink edge 0.25, readable words (BT11); two lines at accessibility sizes. SecondaryButtonStyle: ink hairline 0.25. fieldSurface: flat fill + ink edge. Mind aura ~10 % darker.
- F326: `QuestionFlowButton(title:enabled:missing:action:)` takes `missing`; pass the step: SetupSport "Pick your sport", team create "Enter a team name", join "Enter your coach's code" (those buttons use `.buttonStyle(.primary)` + `.disabled`; their label should switch the same way). Placeholders: `TextField("", text: $t, prompt: Text.placeholder("..."))` at the field call sites (library search, team name, code, Tell).
- F327: use `AdaptiveRow(title:value:)` for list rows (value under the title from accessibility1). OnboardingWelcome: drop the picture at accessibility sizes (`dynamicTypeSize.isAccessibilitySize`) and scroll the text; account page buttons follow the text (no fixed bottom pin); shorter words "Sign in" / "Not now". LiveSessionView: replace the xLarge cap by `.dynamicTypeSize(...DynamicTypeSize.accessibility2)`, smaller figure and a scrolling page above the pinned button.
- F330: `View.saveYourChangesDialog(isPresented:onSave:onDiscard:)` exists ("Save your changes?" Save / Discard / Keep editing). Pages: X sets the flag when something changed, else closes; one full-width "Save" (or "Next") at the bottom (`QuestionFlowButton`); remove check-mark circles (`ConfirmCircleButton` call sites); single settings save at once. Reminder switches must not be dropped silently on X (Me B4).
- F322: `View.appSurface(.info|.field|.row)` for the four surfaces; "Weight units  lb · tap for kg >" becomes a `Picker` segment [kg | lb]; "Train as planned instead", "Something hurts?" use `.buttonStyle(.secondaryCompact)`.
- BT07: Campus and Workout pages wider than the screen at large text: header HStacks need `ViewThatFits`/`AdaptiveRow` and `.frame(maxWidth: .infinity)` + `.fixedSize(horizontal: false, vertical: true)` on text; header buttons: the same.

## B227 (Watch side + `PhoneWatchBridge.pushUpsChanged()` done)
- PushUps.swift `PushUpStore.applyWatch`: the Watch total may now be negative (a running difference): replace `max(0, total) - (taps[day] ?? 0)` by `total - (taps[day] ?? 0)` and `taps[day] = max(0, total)` by `taps[day] = total` (log.remove already clamps).
- The phone's push-up card (PushUpCard "+10" / "-10" action, Workout tab) and the workout-set path: after the tap call `PhoneWatchBridge.shared.pushUpsChanged()` (iOS only, inside `#if os(iOS)`).

## F304 / CH11 / DE04 / N042 (call sites outside my files)
- TwinKnowledge.swift:227 `short(_:_:)` (the pain card's dates): `return TimeText.shortDate(date, calendar: calendar)` instead of the en_US_POSIX "d MMM" formatter. Result: "22. Nov." in German. `painSubject` default `tr("Your \(area)")`: the area word ("knee") must be a key: add the area words (knee, shoulder, back, neck, ...) as plain literals in one switch so extract collects them (same trick as MuscleTraining), and use `PainArea.title` where an enum value exists.
- AcademyHomeView.swift:419: `tr("Read \(time)")` becomes `tr("Updated \(time)")` ("Stand 10:05").
- CompetitionViews.swift:201/310/594: "Home"/"Away" for a game become their own keys "Home game"/"Away game" (de Heimspiel/Auswaertsspiel); "Home" stays the tab name.
- "Back" navigation uses: CompetitionViews:146, LibraryView:465, MindsetViews:926 use key "Go back" (DesignV9 and TrainingBodyView already do; "From behind" for the figure's back view in TwinWeekView:282 too). Body part `PainArea.back` keeps the key "Back" (de Ruecken).
- 23 confirmation titles (B249): literal `.confirmationDialog("Delete your account?"...)` titles follow an in-app language switch only after relaunch; pass `Text(tr("..."))`/`tr(...)` String for each (extractor now collects them, `node tools/l10n.mjs check` lists them).

## B247 (TwinPage.swift:101)
Remove the mistaken `tr(...)` around the regular expression there (it became a bogus key `\d+(?:[.,:]\d+)*...` in en.json via the new extractor).

## F061 (words a 13-year-old uses; ReminderScheduler part is done; these files are not mine; labels only, stored values stay)
- DailyLoop.swift:204: `soreness = [CheckInOption("None", 1), CheckInOption("A little", 2), CheckInOption("Sore", 3), CheckInOption("Very", 5)]` and the question text in CheckInCard.swift:242 `"Sore muscles"` (hint stays).
- DailyLoop.swift:206: `mood = [CheckInOption("None", 1), CheckInOption("A little", 2), CheckInOption("A lot", 4), CheckInOption("Too much", 5)]`; CheckInCard.swift:297 `question("Stress", hint: "School, home, anything.", ...)`; the compact row title "Mood" at :581 becomes "Stress".
- CheckInCard.swift:247 question "Does it still hurt?" (clinician list), hint "Gone means no pain at all, not just better." (:248). :286 "Are you sick, or told to rest?" (:290 title the same; :573 "Sick, or told to rest?"). :556 "The pain you told us about" -> "Your pain".
- ReadinessRule.swift:83 "You said something hurts, so today is lighter." (clinician list); :129 "You feel lower than your usual, so today is lighter."; the sore reason (grep "more sore") "Your muscles are very sore, so today is lighter."; KnowledgeSystem.swift:224 "You said something hurts, so work that loads that area is left out today."
- HeartSignals.swift:74: "Your resting heart rate is up: \(latest), usually \(usual). How do you feel?" and a "Why?" row opening "Often after hard training, short sleep, stress or a cold starting."

## F281 (new file Shared/Sources/WidgetHelp.swift: `WidgetHelp.shouldOffer(checkIns:)`, `WidgetHelpNotice`, `WidgetHelpSteps`)
- HomeView notices (quiet list): when `WidgetHelp.shouldOffer(checkIns: athlete.checkIns.count)` show `WidgetHelpNotice(onShow: { present WidgetHelpSteps in a sheet }, onDismiss: { })` once (both buttons call markSeen).
- MeView > Settings: a row "Lock Screen, widgets & Siri" opening `WidgetHelpSteps` (MeView / settings owner).
- Moved: readiness word is off the widget already (DayCard). Strings in l10n-todo/outside.json cover the others; new ones: "See your day without opening ATHLE.", "Show me how", "No thanks", "Hold your Lock Screen", "Tap Customize", "Pick ATHLE", "Say to Siri" (todo file below).
- WidgetHelp now shows the phrases AppShortcuts.swift registers ("What's my plan today in ATHLE", "Check in with ATHLE", "Tell ATHLE").

# From the review of "outside" (2026-12-23)
## Merge
- Integration merged fix/outside only up to 983c3ba. Merge the branch again (Watch, bar, buttons, fields, EmptyNote, WidgetHelp and all review commits are later).
- `AreaName` + `PillTabBar` (DesignV8) are superseded by foundation's `AreaNames` (AppWords) and `WordTabBar` (TabBar): after the merge delete `AreaName`, `PillTabBar` and `tabReselected`, so the area names stay behind one constant. The AreaName/tabReselected hooks above are then void.
## B038 / F278 (needed: until then a tap on the game note or the finished-day card stays on the last tab)
- With `case today` in IntentRoute the AppDelegate routes "today" like every other route (set + didChange); no change needed there. MainTabView must handle `.today` in all three switches.
## B035 (rest of the fix)
- IntentRoute.swift: `set` also stores `Date.now.timeIntervalSince1970` under a new key "intent.pendingRouteAt"; `pending` returns nil when it is older than 120 s (no time stamp = older version: take it).
- ProgressTabView.swift ~226: take `.logPractice` also in `.onReceive(NotificationCenter.default.publisher(for: IntentRoute.didChange))` and when scenePhase becomes .active. MainTabView didChange switch: `case .logPractice?: go(.progress)`.
## B227 (required, not optional): PushUps.swift `applyWatch` still clamps with max(0, total); without the change above the Watch's -10 is lost on the phone.
## N060: nobody calls TimeText yet. Replace the hand-made durations and dates ("9h 0m", "d MMM") at their call sites (HealthMetric / BodyScores / TwinKnowledge / HomeView) with `TimeText.duration` / `.shortDate`.
## F278: OnboardingInsights.swift preview: title tr("Today: \(…)"), body tr("How are you today? A few taps, then your training fits."). Rest alert (LiveSessionView): "Next set: <exercise>" / dose.
## F293: tools/l10n-words.json has the forbidden words; the table with meaning and the fixed translation in 7 languages is still missing, and check.yml does not run `node tools/l10n.mjs check`.
