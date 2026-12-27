# Open: Watch, widgets, languages, shared design (27)

Sorted by package (0 first). Line numbers are from master `a17ef04`; on this branch search for the name.
Also read [hooks/outside.md](../hooks/outside.md).

### B218 · Pain reported on the Watch does not change the Watch workout or the widget

- **Status:** in Dominik's corrections, already in this branch, confirm only (`dominik:57a6b65`)
- **Package:** 0c, pain, head, illness · **Kind:** bugfix
- **Files:** `app/Shared/Sources/PhoneWatchBridge.swift`
- **Note:** device check pending

- **Where:** app/Shared/Sources/PhoneWatchBridge.swift:59
- **Severity:** annoying
- **Second check:** confirmed
- **Steps:** With the iPhone app alive in the background, do the Watch check-in, answer "Yes, something hurts" and pick the knee. Or use ... > Something hurts. Then look at today's workout on the Watch.
- **What happens:** The Watch and the widget keep the old workout, including exercises that load the knee, until the iPhone app is opened and rebuilds the plan.
- **Expected:** The plan is rebuilt with the pain straight away and sent back to the Watch.
- **Cause:** didReceiveUserInfo adds the check-in (posts arrived, regenerate) before Self.apply stores the pain, and PainStore.set, DayStatusStore and apply post nothing. For a pain-only message no rebuild is triggered at all, which is certain from code. The check-in plus pain order depends on the notification being delivered synchronously, which is the normal behaviour. Opening the phone app rebuilds the plan.
- **Fix:** Call Self.apply before WatchCheckInInbox.add, then post WeeklyPlan.inputsChanged when pain, hardness or body was applied.
- **First proposal (the fix above wins):** Call Self.apply(...) before WatchCheckInInbox.add(checkIn). At the end of the task post WeeklyPlan.inputsChanged whenever pain, hardness or body was applied.

### N042 · Pain picker: the body part 'Back' is translated as 'Zurück' (go back)

- **Status:** open
- **Package:** 0c, pain, head, illness · **Kind:** l10n
- **Partly built:** a commit on this branch names it, but it was not confirmed as finished. Look first: `a56b03b`, `c52304c`, `a378189`
- **Files:** `app/Shared/Sources/DailyLoop.swift`, `app/Shared/Sources/DesignV9.swift`, `app/Shared/Sources/TrainingBodyView.swift`
- **Same finding:** N052 (closed with this one)
- **Note:** part of CH11

**From N042**
- **Problem:** A German athlete with back pain finds no 'Rücken'; the row looks like a back button. This is on the safety path.
- **Fix:** Use separate keys for the body part and the navigation word (e.g. a body-area key 'Back (body)' -> 'Rücken', Italian 'Schiena') wherever body areas are shown.
- **Seen:** fresh-de-u16-small/092: list Nacken, Schulter, Brust, Arm / Handgelenk, Zurück, Bauch / Seiten. l10n/de.json line 1104 has Back -> Zurück; it.json has 'Indietro' (file only). Also noted in seen-by-lead.md, but not in the two lists.
- **Severity:** blocks

**From N052**
- **Problem:** An athlete with back pain finds no 'Rücken' in the list. The row looks like a navigation button. This is a safety path.
- **Fix:** Give the body area its own translation key ('Rücken', 'Schiena'), separate from the Back button. es, fr, ja and pt-BR have the opposite: the Back button is translated as the body part.
- **Seen:** fresh-de-u16-small/092-firstworkout-13.jpeg, row between 'Arm / Handgelenk' and 'Bauch / Seiten'. l10n/de.json has "Back": "Zurück"; l10n/it.json has "Indietro". Noted in seen-by-lead.md, but not in the F or B lists.
- **Severity:** blocks

### B040 · Tapping the selected tab does not go back to the top

- **Status:** open
- **Package:** 0e, dead buttons · **Kind:** bugfix
- **Partly built:** a commit on this branch names it, but it was not confirmed as finished. Look first: `1fd70e4`, `02cb9dc`
- **Files:** `app/Shared/Sources/DesignV8.swift`
- **Note:** part of CH08

- **Where:** app/Shared/Sources/DesignV8.swift:534
- **Severity:** minor
- **Second check:** confirmed
- **Steps:** On Twin open Extra information, then a line's evidence (or open a Campus area). Tap the lit Twin (or Campus) icon in the tab bar.
- **What happens:** Nothing happens. The athlete has to go back page by page.
- **Expected:** As in other iPhone apps, tapping the current tab returns to its first page and scrolls to the top.
- **Cause:** PillTabBar's action only assigns selection = item.tab, which changes nothing for the open tab, and no reselect handling exists anywhere. The system bar that would do this is hidden, while the pill is overlaid on the TabView and stays visible on pushed pages. It is a missing standard behaviour, not a broken one, so minor is right.
- **Fix:** In the PillTabBar action: if selection == item.tab, post a TabReselected notification with the tab, otherwise set the selection. AcademyHomeView: path = [] and scrollTarget = "top" (the id exists at line 164). CampusView's NavigationStack has no path binding, so give it a NavigationPath to clear. Home, Campus and Workout need a ScrollViewReader or scroll position with a top id.
- **First proposal (the fix above wins):** In the button action: if selection == item.tab, post a TabReselected notification with the tab, otherwise set the selection. AcademyHomeView answers with path = [] and scrollTarget = "top"; CampusView gets a NavigationPath to clear; Home and Workout scroll to the top.

### CH08 · Änderung 8: Wörter unter den Symbolen der unteren Leiste

- **Status:** open
- **Package:** 0e, dead buttons · **Kind:** redesign
- **Partly built:** a commit on this branch names it, but it was not confirmed as finished. Look first: `1fd70e4`, `02cb9dc`
- **Files:** `app/Shared/Sources/DesignV8.swift`
- **After:** F321, B040

Details: search this id or title in [design/changes-de.md](../design/changes-de.md) and [design/canon.md](../design/canon.md).

### F321 · Put words under the tab icons and give the bar solid ground

- **Status:** open
- **Package:** 0e, dead buttons · **Kind:** redesign
- **Partly built:** a commit on this branch names it, but it was not confirmed as finished. Look first: `1fd70e4`, `02cb9dc`, `02cb9dc`
- **Files:** `app/Shared/Sources/DesignV8.swift`, `app/Shared/Sources/MainTabView.swift`
- **Same finding:** F015 (closed with this one)
- **Note:** part of CH08

**From F321**
- **Screen:** Home, Twin, Campus, Workout
- **Problem:** Four icons without words. Twin is two figures joined by dots, and Workout is a strongman that also stands for Training experience and Full body. The floating bar lies across live content (Tomorrow, Why this plan?, Edit week, + 10 push-ups), which looks broken instead of saying there is more below.
- **Solution:** Icon 20 pt plus word 11 pt medium in each cell, at least 72 wide and 56 high. The open tab keeps the charcoal pill behind icon and word. Add a 90 pt mist fade under the bar. Twin icon = one standing figure, Workout icon = dumbbell. At accessibility sizes use the system large-content popup.
- **Text before:** [house] [two figures] [book] [strongman]
- **Text after:** [house Home] [figure Twin] [book Campus] [dumbbell Workout]
- **Who it hits:** All newcomers, most of all 13-15 year olds
- **Seen:** screenshot:shots/iPhone109ProMax-{today,academy,campus,workout}.png, shots/fresh/demo-home/017, demo-twin/048; code:DesignV8.swift:525-566 and MainTabView.swift:86-91
- **Effort:** small
- **Effect:** high
- **Risk:** The bar gets wider; check 375 pt and all seven languages.
- **Better if:** New users open Twin and Campus on day 1 without going through the Home doors

**From F015**
- **Screen:** Tab bar, all main tabs
- **Problem:** Two small people joined by dots does not say 'Twin', and a lifter icon and a book are guesses. Only the doors explain the names today.
- **Solution:** Icon 19 pt with the word below at 11 pt medium, always visible, pill nearly full width, selected tab as the charcoal capsule around icon and word. Labels must fit in 7 languages (scale down to 0.85, never cut).
- **Text before:** Four icons without words
- **Text after:** Home · Twin · Campus · Workout under the icons
- **Who it hits:** Everyone in the first weeks
- **Seen:** screenshot:screenshot iPhone109ProMax-today.png; code:DesignV8.swift PillTabBar (title is only an accessibility label), MainTabView.swift:86-91
- **Effort:** small
- **Effect:** high
- **Risk:** The bar grows by about 10 pt; raise FloatingTabBarSpace to match.
- **Better if:** Testers find the workout without trying icons

### K1 · K1: Wörter unter den Zeichen in der Leiste, fester Grund

- **Status:** open
- **Package:** 0e, dead buttons · **Kind:** redesign
- **Partly built:** a commit on this branch names it, but it was not confirmed as finished. Look first: `1fd70e4`, `02cb9dc`
- **Files:** `app/Shared/Sources/DesignV8.swift`
- **After:** CH08

Details: search this id or title in [design/changes-de.md](../design/changes-de.md) and [design/canon.md](../design/canon.md).

### B249 · Titles of 19+ confirmation dialogs are English, including "Delete your account?" and "Log out?"

- **Status:** open
- **Package:** 3, honest from day 1 · **Kind:** l10n
- **Partly built:** a commit on this branch names it, but it was not confirmed as finished. Look first: `2447fe5`
- **Files:** `tools/l10n.mjs`
- **Note:** part of CH11

- **Where:** tools/l10n.mjs:106
- **Severity:** annoying
- **Second check:** confirmed
- **Steps:** German app. Me → Delete account, or Log out, or end a workout, delete the twin, delete a workout, leave a team.
- **What happens:** English title ("Delete your account?", "End this session?", "Delete everything on this phone?") above German buttons and German text.
- **Expected:** German title.
- **Cause:** The unanchored "log" alternative in CODE_CONTEXT matches the end of "confirmationDialog(". My scan found 23 dialog titles, and 22 are missing from en.json. Only "Language" is present, collected elsewhere. build() writes only keys in en.json, so SwiftUI's own LocalizedStringKey lookup also finds nothing and shows English.
- **Fix:** Anchor the word alternatives with (?<![A-Za-z]), leaving the symbol ones (==, !=) as they are. Then extract, translate and build. A literal dialog title goes through SwiftUI's own lookup, which follows an in-app language switch only after relaunch, so pass Text(tr("…")) or a String via AppLanguage.t for all 23 titles, not just the three interpolated ones.
- **First proposal (the fix above wins):** Anchor the group: const CODE_CONTEXT = /(?<![A-Za-z])(forKey|…|log|…)\s*[:(]?\s*$/ and check that nothing real gets lost (named, kind, key as whole words). Run extract, translate the titles, build. For CompetitionViews.swift:612, TeamViews.swift:491 and PerformanceViews.swift:154 write the title as Text(tr("Delete this \(family.event)?")).

### BT11 · Large text, dark, small iPhone: Locked Continue button hardly readable, say what is missing

- **Status:** open
- **Package:** 3, honest from day 1 · **Kind:** bugfix
- **Partly built:** a commit on this branch names it, but it was not confirmed as finished. Look first: `4f547be`
- **Files:** `app/Shared/Sources/DesignSystem.swift`
- **Note:** Report section 11, table "Große Schrift und dunkle Ansicht" (seen)

Details: search this id or title in [design/changes-de.md](../design/changes-de.md) and [design/canon.md](../design/canon.md).

### CH11 · Änderung 11: "Rücken" statt "Zurück", keine halb englischen Texte

- **Status:** open
- **Package:** 3, honest from day 1 · **Kind:** l10n
- **Partly built:** a commit on this branch names it, but it was not confirmed as finished. Look first: `a56b03b`
- **Files:** `app/Shared/Sources/DailyLoop.swift`, `l10n/`, `tools/l10n.mjs`
- **After:** N042, B250, B085, B120, B243, B246, B247, B248, B249, B251, B252, B253, B254, F304
- **Note:** Three English keys: Back, Go back, From behind; test over seven languages; one l10n pass by one person

Details: search this id or title in [design/changes-de.md](../design/changes-de.md) and [design/canon.md](../design/canon.md).

### F061 · Questions and reasons in words a 13-year-old uses

- **Status:** open
- **Package:** 3, honest from day 1 · **Kind:** copy
- **Files:** `app/Shared/Sources/CheckInCard.swift`, `app/Shared/Sources/DailyLoop.swift`, `app/Shared/Sources/ReadinessRule.swift`, `app/Shared/Sources/HeartSignals.swift`, `app/Shared/Sources/ReminderScheduler.swift`
- **Note:** part of CH09

- **Screen:** All check-in pages, result reasons, reminder
- **Problem:** 'How do you feel today?' is answered with Calm / Okay / Stressed / Very stressed, so a sad but calm athlete has no fitting answer. 'Moderate', 'told to hold back' and 'new restriction' are adult words. Two reasons are untrue: 'for this time of the season' really means the last 28 days, and 'more sore than usual' fires on a fixed answer. The reminder puts sleep and body words on the Lock Screen.
- **Solution:** Replace: 'How do you feel today?' becomes 'Stress' [None / A little / A lot / Too much]. 'The pain you told us about — how is it now?' becomes 'Does it still hurt?' with 'Gone means no pain at all, not just better.' 'You're more sore than usual, so today is a bit lighter.' becomes 'Your muscles are very sore, so today is lighter.' 'Because you reported pain, your training is reduced today.' becomes 'You said something hurts, so today is lighter.' The heart note becomes 'Your resting heart rate is up: 58, usually 52. How do you feel?' with 'Why?' opening 'Often after hard training, short sleep, stress or a cold starting.' Reminder: 'How are you today? A few taps, then your training fits.'
- **Text before:** How sore are you? None / Mild / Moderate / High. Below your usual for this time of the season, so today is lighter.
- **Text after:** Sore muscles: None / A little / Sore / Very. You feel lower than your usual, so today is lighter.
- **Who it hits:** Younger athletes, non-native speakers, everyone reading the reason
- **Seen:** code:DailyLoop.swift:194-206, CheckInCard.swift openPain/illness/mood cases, ReadinessRule.swift:88-142, HeartSignals.swift:67-80, ReminderScheduler.swift:237-238
- **Effort:** small
- **Effect:** medium
- **Risk:** Stored values must stay the same (1-2-3-5 and 1-2-4-5) so history and the twin still match. All seven languages need the new keys.
- **Better if:** Test readers aged 13-14 can say in their own words what each answer means

### F276 · Notifications are never translated

- **Status:** open
- **Package:** 3, honest from day 1 · **Kind:** server
- **Partly built:** a commit on this branch names it, but it was not confirmed as finished. Look first: `efd15c6`
- **Files:** `app/Shared/Sources/ReminderScheduler.swift`, `app/Shared/Sources/LiveSessionView.swift`, `backend/src/routes/teams.js`, `l10n/en.json`
- **After:** B243, NP14
- **Note:** app reminders are B243; this row adds the team pushes sent by the server (needs NP14)

- **Screen:** All local notifications and team pushes
- **Problem:** Titles and bodies are plain strings without tr(), so the existing translations are never used. Even 'Match tomorrow' stays half English, because the extractor misses keys whose fixed part is one lowercase word. Team pushes from the server are English only.
- **Solution:** Wrap every title and body in tr(). Fix looksHuman() in tools/l10n.mjs, then extract, translate and build. For team pushes send a loc-key, or store the phone's language with the push token.
- **Text before:** Tomorrow (translated): Legs · 30 min / How did today feel? 45 seconds fine-tunes it. (English)
- **Text after:** The whole message in the athlete's language, for example: Morgen: Beine · 30 Min. / Wie war heute? Ein paar kurze Fragen.
- **Who it hits:** Everyone not using English, hardest for 13-15 year olds
- **Seen:** code:ReminderScheduler.swift:237-238, 274, 276-277, 314-315, 327, 363-364; LiveSessionView.swift:1861-1862; backend/src/routes/teams.js:267, 438, 522, 655. l10n/en.json lacks the keys '%@ day', '%@ tomorrow', '%@ today', '%@ push-ups'.
- **Effort:** small
- **Effect:** high
- **Risk:** Pending notifications keep the old text until the next reschedule. Changing the language must trigger one.
- **Better if:** With the app in German, no pending notification contains an English sentence.

### F293 · A word list that is checked, so the jargon doesn't come back

- **Status:** open
- **Package:** 3, honest from day 1 · **Kind:** l10n
- **Partly built:** a commit on this branch names it, but it was not confirmed as finished. Look first: `2447fe5`
- **Files:** `l10n/en.json`, `tools/l10n.mjs`, `CLAUDE.md`, `app/Shared/Sources/HomeView.swift`, `app/Shared/Sources/MainTabView.swift`, `app/Shared/Sources/HealthWidgetView.swift`, `app/Shared/Sources/GymFocus.swift`, `l10n/de.json`

- **Screen:** All screens, all languages
- **Problem:** There are 7,853 English texts and no word list. The same thing gets new names, and one word is reused for different things, which then can't be translated correctly.
- **Solution:** Add one table (word, meaning, forbidden synonyms, fixed translation in 7 languages). 'node tools/l10n.mjs check' fails on forbidden UI words: session, load, volume, trunk, anchor, primer, readiness, twin, campus, academy, strain. Lessons, sources and exercise names are excluded. Separate entries for core muscles and core sleep; show the sleep stage as 'Light sleep'.
- **Text before:** In season / In-season; Core (belly) / Core (sleep)
- **Text after:** In season; Core / Light sleep
- **Who it hits:** All, especially non-English users
- **Seen:** code:HomeView.swift:1248 'In season' vs MainTabView.swift:671 'In-season'; code:HealthWidgetView.swift:513 'Core' as a sleep stage vs GymFocus.swift:22 'Core' as muscles; code:l10n/de.json 'Strain' = 'Belastung', 'Training load' = 'Trainingsbelastung', es 'Carga' / 'Carga de entrenamiento'
- **Effort:** medium
- **Effect:** medium
- **Risk:** The exclusion list must be clean, or the check blocks correct lesson texts.
- **Better if:** The check is green and new UI text passes without manual proofreading for jargon.

### F304 · German screens mix in English, even on the pain card

- **Status:** open
- **Package:** 3, honest from day 1 · **Kind:** l10n
- **Files:** `tools/l10n.mjs`, `app/Shared/Sources/AcademyHomeView.swift`, `app/Shared/Sources/CompetitionViews.swift`
- **Note:** part of CH11

- **Screen:** Twin, Workout, Games, Home, Me, sport list (German)
- **Problem:** The pain card reads "Dein knee tut wieder weh: 22 Nov and 13 Dec." Elsewhere: "Schlaf · usual", "60 today", "6 exercises", "Bank sleep before the Spiel". The two German demo runs and the German setup run contain about 33 different app lines with English words. My script finds 84 keys with no German, 23 of them ending in a question mark (delete, end session, log out). One key, "Home", serves both the tab and a home game: "Spiel · Home". "Read 10:05" became "10:05 lesen".
- **Solution:** Fix the extractor's three wrong filters (bugs-l10n.md). Translate the 84 keys. Translate body parts and dates before they go into a sentence. Give "Home game" its own key. Change "Read %@" to "Updated %@". Do the pain card first.
- **Text before:** Dein knee tut wieder weh: 22 Nov and 13 Dec. / 10:05 lesen / Spiel · Home
- **Text after:** Dein Knie tut wieder weh: 22. Nov. und 13. Dez. / Stand 10:05 / Heimspiel
- **Who it hits:** Everyone not using English, hardest for under-16s
- **Seen:** screenshot:shots/fresh/demo-de/005-today-open-Twin.jpeg, 007, 012, 013, 016, 034; shots/fresh/fresh-de-u16-small/008. metrics/missing-de.tsv; bugs-l10n.md
- **Effort:** medium
- **Effect:** high
- **Risk:** Pain text must keep its exact meaning; only the inserted parts change.
- **Better if:** A German walk-through shows no English app line; the copy check fails on any untranslated tr key or dialog title.

### N060 · Times and dates are written in several styles

- **Status:** open
- **Package:** 3, honest from day 1 · **Kind:** bugfix
- **Partly built:** a commit on this branch names it, but it was not confirmed as finished. Look first: `983c3ba`
- **Files:** `app/Shared/Sources/DesignSystem.swift`

- **Problem:** The same kind of value looks different from page to page. '9h 0m' is also harder to read than '9 h'.
- **Fix:** Use one shared formatter for durations and one for short dates, following the region.
- **Seen:** demo-home/093 'Sleep 9h 0m' against 010 '8 h 30 min'; 010 '22 Nov and 13 Dec' against Home 002 'Dec 22'.
- **Severity:** minor

### B038 · Lock Screen card on a game day or a finished day does not open Home

- **Status:** open
- **Package:** 5, new Home and week · **Kind:** bugfix
- **Files:** `app/ATHLEWidget/Sources/AthleWidgetBundle.swift`

- **Where:** app/ATHLEWidget/Sources/AthleWidgetBundle.swift:352
- **Severity:** minor
- **Second check:** confirmed
- **Steps:** Leave the app on Campus or Workout. On a game day, or after the workout is done, tap the ATHLE card on the Lock Screen.
- **What happens:** The app opens on whatever tab was last used.
- **Expected:** The app opens on Home with today's message.
- **Cause:** AthleWidgetBundle 352, 359, 362 and 372 link to athle://today through widgetURL. IntentRoute.route(from:) returns nil for it, and DeepLink rejects the five-character 'today', so AthleApp:46 drops the URL. An app still in memory stays on its last tab.
- **Fix:** Add case today to IntentRoute and case "today": return .today in route(from:). In MainTabView handle it in all three switches (135, 242, 260; the last has no default, so the new case is required to compile) with _ = IntentRoute.take([.today]); selectedTab = .today.
- **First proposal (the fix above wins):** Add 'case today' to IntentRoute and 'case "today": return .today' in route(from:). Handle .today in the three MainTabView switches (lines 135, 242, 260) with IntentRoute.take([.today]) and selectedTab = .today.

### BT07 · Large text, dark, small iPhone: Campus and Workout wider than the screen, header buttons cut

- **Status:** open
- **Package:** 5, new Home and week · **Kind:** bugfix
- **Files:** `app/Shared/Sources/DesignV9.swift`, `app/Shared/Sources/CampusPage.swift`, `app/Shared/Sources/WorkoutTabView.swift`
- **Note:** Report section 11, table "Große Schrift und dunkle Ansicht" (seen)

Details: search this id or title in [design/changes-de.md](../design/changes-de.md) and [design/canon.md](../design/canon.md).

### F283 · Watch effort starts at a number nobody chose

- **Status:** in Dominik's corrections, already in this branch, confirm only (`dominik:d34b8da`)
- **Package:** 6, first set explains itself · **Kind:** redesign
- **Files:** `app/ATHLEWatch/Sources/WatchSessionView.swift`

- **Screen:** Watch: after the workout
- **Problem:** The page opens on '6 of 10' and Save is active, so one tap stores an effort the athlete never picked. That effort then feeds load. A newcomer also doesn't know what 6 of 10 means.
- **Solution:** Start empty, show the word big and the number small, and keep Save grey until the crown is turned. A quiet Skip saves the workout without an effort.
- **Text before:** How hard was that? / 6 of 10 / Hard / [Save]
- **Text after:** How hard was that? / Turn the crown / then: Hard · 6 / [Save] Skip
- **Who it hits:** New Watch users
- **Seen:** code:WatchSessionView.swift:36 (rpe = 6) and 683-703
- **Effort:** small
- **Effect:** medium
- **Risk:** More workouts without an effort. The engine already handles unrated ones.
- **Better if:** Watch efforts no longer cluster at 6.

### F327 · Large text: buttons are cut and pages lose their content

- **Status:** open
- **Package:** 8, setup in 7 pages · **Kind:** redesign
- **Partly built:** a commit on this branch names it, but it was not confirmed as finished. Look first: `4f547be`
- **Files:** `app/Shared/Sources/DesignSystem.swift`, `app/Shared/Sources/LiveSessionView.swift`
- **After:** CH03, CH05, CH09
- **Same finding:** F308 (closed with this one)

**From F327**
- **Screen:** Welcome, account page, live workout
- **Problem:** With very large text the buttons read 'I already have an acc...' and 'Continue without an accou...'. The welcome text lies under the page dots. On the account page the reasons are pushed off and the intro is cut in half. During the workout text cannot grow beyond xLarge, exactly where it is read from a distance.
- **Solution:** Button text may take two lines and the button grows. Shorter button words. Rows put the value under the title from accessibility1. The welcome picture leaves at accessibility sizes and the text scrolls. Account page buttons follow the text instead of being pinned. Live workout goes up to accessibility2 with a smaller picture and a scrolling page above the pinned button.
- **Text before:** I already have an acc... / Continue without an accou...
- **Text after:** Sign in / Not now
- **Who it hits:** People with large text set, on small phones
- **Seen:** screenshot:shots/fresh/fresh-big-dark-small/001,004,007,008; code:DesignSystem.swift:470-500 (one line, scale 0.7), LiveSessionView.swift:169 (capped at xLarge)
- **Effort:** medium
- **Effect:** medium
- **Risk:** The live screen needs testing on a real small phone.
- **Better if:** No text ends in '...' at accessibility2 on a 375 pt phone

**From F308**
- **Screen:** Account page in onboarding
- **Problem:** "Continue without an accou..." is cut, and the benefits are pushed out of view by the four fixed items below. At normal size the page has 125 words, the most in the captured onboarding.
- **Solution:** Shorten the button and allow two lines. Let the whole page scroll at accessibility sizes. Keep one line per benefit. Terms and parent text stay as they are.
- **Text before:** Continue without an account. Three benefits, each with a title and a full sentence.
- **Text after:** Use without account. Benefits: "Safe if you get a new phone", "No ads. Health data stays on your phone", "Join your team later".
- **Who it hits:** People with very large text, small phones
- **Seen:** screenshot:shots/fresh/fresh-big-dark-small/007-onb--T--Keep-your-training-safe--20-100-233x107.jpeg
- **Effort:** small
- **Effect:** medium
- **Risk:** The privacy promise must keep its meaning.
- **Better if:** Nothing is cut at the largest size on a 375 pt phone.

### B035 · Siri and Shortcuts requests can be missed and then open days later

- **Status:** open
- **Package:** 12, the rest · **Kind:** bugfix
- **Partly built:** a commit on this branch names it, but it was not confirmed as finished. Look first: `861cad2`
- **Files:** `app/ATHLE/Sources/AppShortcuts.swift`

- **Where:** app/ATHLE/Sources/AppShortcuts.swift:15
- **Severity:** annoying
- **Second check:** confirmed
- **Steps:** With ATHLE already open or in memory, say 'Check in with ATHLE' or run the 'Log practice' shortcut. For a certain case: have the Training calendar open and run 'Log practice'.
- **What happens:** If the intent runs after the app has become active, nothing opens, and the stored request fires at the next opening instead. With the calendar already open, 'Log practice' never opens the form; it appears the next time the calendar is opened by hand. The first part depends on iOS timing and was inferred from code; the calendar case follows directly from the code.
- **Expected:** The requested screen opens right away, and an old request is forgotten.
- **Cause:** The Log practice case is certain. With the calendar sheet open, MainTabView:264 sets .progress, which only sets showingCalendar = true again, and ProgressTabView takes the route only in onAppear (226). The route stays stored, has no time stamp, and opens the form at a later calendar opening. The intents never post didChange, and the didChange switch has no logPractice case. The claim that perform can run after the app became active is only plausible, as it depends on iOS timing.
- **Fix:** Post IntentRoute.didChange (object: route.rawValue) from the intents after set() or tell(). Add case .logPractice?: selectedTab = .progress to the didChange switch in MainTabView. In ProgressTabView also take the route in .onReceive(didChange) and when scenePhase becomes .active. Store a time stamp with the route and ignore it after about 2 minutes.
- **First proposal (the fix above wins):** Post IntentRoute.didChange (object: route.rawValue) from every intent after set()/tell(). Add 'case .logPractice?: selectedTab = .progress' in MainTabView:242. Let ProgressTabView also take the route in .onReceive(didChange). Store the time with the route and ignore it after about 2 minutes.

### B227 · Push-up counts differ between iPhone and Watch, and the Watch's -10 does nothing

- **Status:** open
- **Package:** 12, the rest · **Kind:** bugfix
- **Partly built:** a commit on this branch names it, but it was not confirmed as finished. Look first: `beb4929`, `888a6bf`
- **Files:** `app/ATHLEWatch/Sources/AthleWatchApp.swift`

- **Where:** app/ATHLEWatch/Sources/AthleWatchApp.swift:215
- **Severity:** annoying
- **Second check:** confirmed
- **Steps:** Tap +10 three times on the iPhone's push-up card and open the Watch's push-up page. Later, once the Watch shows 30 from the iPhone, tap -10 on the Watch.
- **What happens:** The Watch and its complication keep the old number until something else rebuilds the plan. Once the Watch shows 30, tapping -10 clicks but the number stays 30.
- **Expected:** Both show the same count, and -10 takes ten away.
- **Cause:** PushUpCard.change only saves locally, and sendToday runs only from WidgetSnapshotWriter.write in regenerate. On the Watch, taps = max(0, 0 - 10) stays 0, so the shown count stays at the phone's 30 while the button is visible for any count above 0. Small error in the claim: -10 plays no click.
- **Fix:** Send the payload after a phone tap (debounced). Allow negative totals by dropping max(0) in the Watch tap handler, WatchPushUps.set and PushUpStore.applyWatch, or show -10 only when the Watch has its own taps.
- **First proposal (the fix above wins):** After PushUpCard.change, send the payload to the Watch (debounced, for example 2 s). Show the Watch's -10 only when WatchPushUps.taps(on: today) > 0, or allow negative Watch totals in WatchPushUps.set and PushUpStore.applyWatch and drop their max(0, ...) limits.

### F278 · The morning and evening message is the plan itself

- **Status:** open
- **Package:** 12, the rest · **Kind:** redesign
- **Partly built:** a commit on this branch names it, but it was not confirmed as finished. Look first: `efd15c6`
- **Files:** `app/Shared/Sources/ReminderScheduler.swift`, `app/Shared/Sources/OnboardingInsights.swift`
- **After:** CH04

- **Screen:** Notifications
- **Problem:** The morning message only asks for something. The game note arrives at 20:00 and says 'Keep today light', when the day is over. The bedtime note promises 'enough sleep' from a fixed 9-hour target. Time claims differ (30 seconds, four taps, 45 seconds, one minute). The preview in onboarding shows a third wording.
- **Solution:** Take the next 7 mornings from PlanStore, as the evening already does, and use a plain text for later mornings. Still at most two a day and no body words. The onboarding preview shows exactly the first real message. The game note opens Home. The rest alert names the next exercise.
- **Text before:** Morning check-in / 30 seconds: how did you sleep? Your plan adjusts to how you feel. — Match tomorrow / Keep today light and get to bed early. — Wind down / Bed in 30 minutes gives you enough sleep for tomorrow. Screens away. — Rest's over / Next set.
- **Text after:** Today: Legs · 30 min / How are you? A few taps and it fits you. — Tomorrow: Practice · 4:00 PM / How was today? A few quick questions. — Match tomorrow · 3:00 PM / Pack your bag tonight and get to bed early. — Time to wind down / Bed at 10:15 PM. Put your phone away. — Next set: Split squat / 8 reps · 20 kg
- **Who it hits:** New users deciding whether to keep notifications on
- **Seen:** code:ReminderScheduler.swift:186-191, 237-238, 271-286, 314-315, 326-327, 370-385; OnboardingInsights.swift:387-425
- **Effort:** medium
- **Effect:** high
- **Risk:** A stored plan can go stale if the app isn't opened for days. Only use days the plan record covers, and reschedule on every rebuild.
- **Better if:** More check-ins opened from the morning message, and fewer athletes switching it off in week 1.

### F281 · One Today widget, and someone tells the athlete it exists

- **Status:** open
- **Package:** 12, the rest · **Kind:** redesign
- **Partly built:** a commit on this branch names it, but it was not confirmed as finished. Look first: `6ea5951`, `8f1fb42`, `2b13a70`
- **Files:** `app/ATHLEWidget/Sources/AthleWidgetBundle.swift`, `app/Shared/Sources/WidgetSnapshot.swift`, `app/Shared/Sources/LifeFeatures.swift`
- **After:** CH04

- **Screen:** Widget gallery, Home notice, Me > Settings
- **Problem:** The gallery offers two small widgets that look alike, 'Today' and 'Morning card'. The medium one shows an empty ring with 0/0 before a week exists, plus 'Reduced' or 'Recovery focus', which a 13-year-old can't interpret and friends can read. Nothing in the app says that widgets or Siri exist.
- **Solution:** Name both 'Today' and draw the same DayCard. The medium widget shows seven day marks instead of the ring. The readiness word leaves the widget. After the 5th check-in, Home shows one notice, once, with a picture and three steps. Afterwards it lives in Me > Settings > 'Lock Screen, widgets & Siri', with three sentences to say.
- **Text before:** Morning card: Today's training and why, already decided — on your Lock Screen. / Today: Today's readiness and training, and your next game. / Ring '0/3 this week'
- **Text after:** Today: What's on today, and why. / Legs · 30 min, Match in 2 days, M T W T F S S with marks / Notice: See your day without opening ATHLE. [Show me how] [No thanks] / Steps: Hold your Lock Screen · Tap Customize · Pick ATHLE
- **Who it hits:** New users who never find the feature
- **Seen:** code:AthleWidgetBundle.swift:157-165, 226-266, 269-279, 447-456; WidgetSnapshot.swift:55-59 (sample without a reason). A search of Shared/Sources found an in-app mention only for the Emergency widget (LifeFeatures.swift:85).
- **Effort:** medium
- **Effect:** medium
- **Risk:** Removing a widget kind would blank widgets already placed. Keep both kinds in code and test the update.
- **Moves to:** The readiness word lives on Home and Twin. The week count is in the Workout tab.
- **Better if:** A visible share of athletes with 5 or more check-ins has a widget placed.

### F319 · One small empty-state pattern: what brings it, and a button

- **Status:** open
- **Package:** 12, the rest · **Kind:** redesign
- **Partly built:** a commit on this branch names it, but it was not confirmed as finished. Look first: `51fb29d`
- **Files:** `app/Shared/Sources/DesignV9.swift`, `app/Shared/Sources/ProgressTabView.swift`, `app/Shared/Sources/SessionHistoryView.swift`, `app/Shared/Sources/MeView.swift`, `app/Shared/Sources/TrendsViews.swift`, `app/Shared/Sources/MuscleTraining.swift`, `app/Shared/Sources/CompetitionViews.swift`, `app/Shared/Sources/CampusView.swift`, `app/ATHLEWidget/Sources/AthleWidgetBundle.swift`
- **After:** CH04

- **Screen:** Workout body map, training calendar, history, check-ins, trends, tests, games hub, Campus header, Me streak, widget
- **Problem:** Every empty place has its own long sentence, a lot of air and often no button. Several pages show two or three of them. Some show a score of nothing: "0 of 116 lessons learned", "0-day streak", "0/0 this week".
- **Solution:** Rebuild EmptyNote as one left-aligned row about 72 pt high: icon, at most six to eight words, one button that brings the data. At most one per screen; a second empty section is left out. Zero counters disappear until there is a one.
- **Text before:** "No sessions yet. Start today's session and it lands here the moment you finish." / "Nothing logged yet. Log a practice and pick what you worked on." / "No workouts logged yet. Log one and your body map fills in here." / "Keep growing. 0 of 116 lessons learned."
- **Text after:** "No workouts yet." [Go to today's workout] / "No practice yet." [Log a practice] / "Finish a workout to see your muscles." [Start] / Campus: no count until one lesson is read, then "3 lessons read" / Games: "When's your next game? Your workouts get lighter just before it." [Add a game]
- **Who it hits:** New athletes exploring the app
- **Seen:** code:DesignV9.swift:282-320 (centred block with an icon circle and large padding); code:ProgressTabView.swift:493; code:SessionHistoryView.swift:35; code:MeView.swift:938; code:TrendsViews.swift:121; code:MuscleTraining.swift:282; code:CompetitionViews.swift:286 and 480; code:CampusView.swift header; code:MeView.swift:387; code:AthleWidgetBundle.swift medium view ("0/0 this week"). None of these empty states has been seen on a device.
- **Effort:** medium
- **Effect:** medium
- **Risk:** Buttons inside sheets must close the sheet and open the target. New texts need seven languages.
- **Moves to:** Workout body map while empty: Training calendar > Muscles you trained. Everything else stays in place.
- **Better if:** Every empty place names one action. No screen shows two empty notes or a zero counter.

### F322 · Four kinds of surface, so that pressable things look pressable

- **Status:** open
- **Package:** 12, the rest · **Kind:** redesign
- **Partly built:** a commit on this branch names it, but it was not confirmed as finished. Look first: `4f547be`
- **Files:** `app/Shared/Sources/DesignSystem.swift`
- **After:** CH04

- **Screen:** Whole app
- **Problem:** Info notes, fields, rows, tiles and secondary buttons share the same white glass and white edge. Examples: the export numbers 9/19/20 look like buttons. The Twin widgets are buttons but look like information. 'Targeted mobility 9 min' has no arrow, unlike the rows above it. 'Train as planned instead' and 'Something hurts?' are bare text.
- **Solution:** Main action: charcoal pill, one per screen. Other action: white pill with a visible ink hairline (0.25), always a verb. Goes somewhere: white row or tile that always has a chevron (top right on tiles). Information: no plate or a flat grey fill, no edge, no shadow. Fields: flat fill with an ink edge. A down arrow opens in place, a right arrow goes to a page, and a value that flips gets a real switch.
- **Text before:** Weight units   lb · tap for kg  >
- **Text after:** Weight   [ kg | lb ]
- **Who it hits:** Everyone; worst for first-time users
- **Seen:** screenshot:shots/all/iPhone109ProMax-me-{coach,team,dataExport,equipment,season}.png, shots/iPhone109ProMax-academy.png, shots/fresh/demo-home/018; code:DesignSystem.swift:488-507,826-833. Card edge against background measured at about 1.1-1.2:1
- **Effort:** medium
- **Effect:** high
- **Risk:** Touches shared components, so every screen changes a little; needs one full screenshot pass.
- **Better if:** In a 5-second test people point correctly at what can be tapped

### F323 · Charcoal only for the action, not for what is chosen

- **Status:** open
- **Package:** 12, the rest · **Kind:** redesign
- **Partly built:** a commit on this branch names it, but it was not confirmed as finished. Look first: `51fb29d`
- **Files:** `app/Shared/Sources/DesignV9.swift`
- **After:** CH04

- **Screen:** Training calendar, Games, Twin readings, Workout
- **Problem:** On one screen four or five things are black, so the real button does not stand out. Choices already have a better look elsewhere: white plate, ink edge, check.
- **Solution:** Segments, Game/Tournament, Home/Away, weekday circles and the 0-10 grid use the white plate with ink edge, plus a check where there is room. Calendar today = ink ring, picked day = filled. Only the open tab stays charcoal besides the button.
- **Text before:** Black: Month, 22, Quick Log, Log a practice, 30 days
- **Text after:** Black: Log a practice
- **Who it hits:** Everyone who logs a practice or adds a game
- **Seen:** screenshot:shots/iPhone109ProMax-progress.png (Month, 9, Quick Log and Log today's practice all black), shots/all/iPhone109ProMax-home-addGame.png (Game and Home black), shots/fresh/demo-home/067
- **Effort:** small
- **Effect:** medium
- **Risk:** Chosen segments become quieter; keep the 1.5 pt ink edge.
- **Better if:** Exactly one black pill in every screenshot, besides the open tab

### F326 · Readable placeholders and grey buttons that say what is missing

- **Status:** open
- **Package:** 12, the rest · **Kind:** redesign
- **Partly built:** a commit on this branch names it, but it was not confirmed as finished. Look first: `4f547be`
- **Files:** `app/Shared/Sources/DesignSystem.swift`
- **After:** CH04

- **Screen:** Sport question, My team, Coach mode, search, lesson questions
- **Problem:** The words in fields and on inactive buttons are almost invisible. The grey button is the biggest thing on the sport question, yet it does not say why it is off.
- **Solution:** Placeholders use quietText (ink 0.62). An inactive main button becomes a white pill with an ink edge and says the missing step. Make the coral gradient about 10 percent darker behind small text.
- **Text before:** Continue (grey on grey) · Create team · Join
- **Text after:** Pick your sport · Enter a team name · Enter your coach's code
- **Who it hits:** New users in setup, anyone outdoors in sunlight, people with weak eyesight
- **Seen:** screenshot:shots/fresh/fresh-en/016, shots/all/iPhone109ProMax-me-{coach,team}.png, shots/fresh/demo-campus-me/028; measured about 1.8:1 for placeholders, about 1.3:1 for disabled button text, 4.0-4.3:1 for small white text on the coral card; code:DesignSystem.swift:482 (opacity 0.3)
- **Effort:** small
- **Effect:** high
- **Risk:** New strings in seven languages.
- **Better if:** All text at least 4.5:1; fewer people stop on the sport question

### F330 · One way to save on every page

- **Status:** open
- **Package:** 12, the rest · **Kind:** redesign
- **Partly built:** a commit on this branch names it, but it was not confirmed as finished. Look first: `4f547be`
- **Files:** `app/Shared/Sources/DesignSystem.swift`
- **After:** CH04

- **Screen:** Equipment, experience, day status, season, reminders, interview, sport, evening
- **Problem:** Sometimes a black check mark top right saves, sometimes 'Next' below, sometimes both, sometimes nothing is visible. Closing with X drops reminder switches without a word (Me notes B4).
- **Solution:** Single settings save at once. Everything else has one full-width button at the bottom: 'Save', or 'Next' in a flow. X always closes; if something was changed it asks 'Save your changes?' with Save and Discard. No check-mark circles.
- **Text before:** X ... (check mark)
- **Text after:** X ... and at the bottom [Save]
- **Who it hits:** Anyone changing a setting
- **Seen:** screenshot:shots/all/iPhone109ProMax-me-{equipment,experience,reminders,season,sport}.png, -home-dayStatus.png, -academy-interview.png (check mark and Continue together)
- **Effort:** medium
- **Effect:** medium
- **Risk:** Many small sheets change; do it in the shared page component.
- **Moves to:** Saving moves from the top right to the bottom
- **Better if:** No settings lost on close
