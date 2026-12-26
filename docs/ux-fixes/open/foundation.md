# Open: Shared foundation (13)

Sorted by package (0 first). Line numbers are from master `a17ef04`; on this branch search for the name.
Also read [hooks/foundation.md](../hooks/foundation.md).

### F026 · No sheets on top of the first Home

- **Status:** open
- **Package:** 0e, dead buttons · **Kind:** redesign
- **Partly built:** a commit on this branch names it, but it was not confirmed as finished. Look first: `adcfc7c`, `02cb9dc`
- **Files:** `app/Shared/Sources/HealthPermissionView.swift`, `app/Shared/Sources/MainTabView.swift`, `app/Shared/Sources/CheckInCard.swift`, `app/Shared/Sources/HealthDataRepository.swift`
- **Note:** part of CH06

- **Screen:** Home, first launch: Apple Health ask
- **Problem:** The first thing on Home is a sheet of about 120 words with 'Resting heart rate', 'Heart-rate variability' and 'VO2 max'. It opens even if the athlete just answered in setup that they have no device. One line is also wrong: it says a raised resting heart rate 'fills in your energy', but the code asks for energy in exactly that case.
- **Solution:** Remove the automatic sheet. Ask when it helps: (1) in setup if a device is chosen; (2) at the sleep question of the check-in, where 'Fill in from Apple Health' already exists; (3) once after the first finished workout: 'Save this workout to Apple Health?' [Connect] [Not now]. Each opens the short reason page before Apple's own sheet. The check-in button must also set healthPermissionAsked, otherwise background reading never starts.
- **Text before:** 'Connect Apple Health? / Optional. Everything in ATHLE works without it.' + five rows, e.g. 'A resting heart rate above your normal can mean you're tired or getting sick — it fills in your energy, so the check-in is two taps.'
- **Text after:** 'Connect Apple Health? / Your sleep and workouts fill in by themselves. / Stays on your phone. Never sold, never used for ads.' [Continue] [Not now]; tap 'What ATHLE reads' for the full list: sleep, resting heart rate, heart rate variability, breathing, temperature, activity, workouts; finished workouts are saved to Health.
- **Who it hits:** Every new athlete, especially without a watch
- **Seen:** code:MainTabView.swift:303,414-418; code:HealthPermissionView.swift:14-39; code:CheckInCard.swift:221-231; code:CheckInCard.swift:470-473; code:HealthDataRepository.swift:121
- **Effort:** medium
- **Effect:** high
- **Risk:** Fewer athletes connect on day 1. The three later moments make up for part of it. Keep the full list of data types one tap away.
- **Moves to:** Setup device step, check-in sleep question, first workout summary; always Me → Apple Health
- **Better if:** First Home shows one question and no sheet

### F272 · One short Health ask, at the right moment, never twice

- **Status:** started: the code exists, continue it on the branch, don't write it again (`fix/checkin2`)
- **Package:** 0e, dead buttons · **Kind:** redesign
- **Partly built:** a commit on this branch names it, but it was not confirmed as finished. Look first: `adcfc7c`
- **Files:** `app/Shared/Sources/HealthPermissionView.swift`, `app/Shared/Sources/MainTabView.swift`, `app/Shared/Sources/TrackingDeviceSetup.swift`, `app/Shared/Sources/CheckInCard.swift`
- **Note:** part of CH06

- **Screen:** Automatic Health sheet on Home + setup's Connect step
- **Problem:** About 135 words in five paragraphs with 'Heart-rate variability' and 'VO2 max', shown right after setup, even to someone who just said they wear nothing. The check-in's own Health button doesn't set the shared 'asked' flag.
- **Solution:** Use one shared screen for all asks and drop the automatic sheet. Ask at the first sleep question or right after the first check-in, and in setup only if a device was picked. All paths set the same flag, and 'No' is remembered. Today's five explanations go behind 'What exactly?', including that finished workouts are saved to Health.
- **Text before:** 'Connect Apple Health? Optional. Everything in ATHLE works without it.' + five paragraphs, e.g. 'A resting heart rate above your normal can mean you're tired or getting sick — it fills in your energy, so the check-in is two taps.'
- **Text after:** 'Let your phone fill this in' / icons Sleep · Heart · Workouts / 'Stays on this phone. Never shared, never sold.' / [Connect Apple Health] [Not now] / 'What exactly?'
- **Who it hits:** Every brand-new user
- **Seen:** code:HealthPermissionView.swift:14-36; code:MainTabView.swift:414-417 (asks whenever the flag is unset, even after 'No, not right now' in setup)
- **Effort:** medium
- **Effect:** high
- **Risk:** Fewer people may connect on day 1; the check-in offer and Me row catch them later.
- **Moves to:** Long explanations: behind 'What exactly?'. Always reachable in Me → Watch & Health.
- **Better if:** No permission screen between setup and the first plan

### B031 · Tapping a reminder, widget or coach push does nothing visible while a sheet is open

- **Status:** open
- **Package:** 5, new Home and week · **Kind:** bugfix
- **Partly built:** a commit on this branch names it, but it was not confirmed as finished. Look first: `95d21d4`, `960975a`, `960975a`
- **Files:** `app/Shared/Sources/MainTabView.swift`
- **Same finding:** B024 (closed with this one)

**From B031**
- **Where:** app/Shared/Sources/MainTabView.swift:240
- **Severity:** annoying
- **Second check:** confirmed
- **Steps:** Open Me (or search, a lesson, the Competitions hub), leave the app with it open. Later tap the 'Morning check-in' reminder, the Lock Screen card or a coach's push.
- **What happens:** The app returns to the sheet that was open. The tab switches underneath and the check-in or Me sheet is requested behind it, so the tap looks dead. At best the check-in pops up once the old sheet is closed. PushRoute.tab is already cleared, so a coach push is not retried.
- **Expected:** The open sheet closes and the screen the notification is about opens. A running workout should stay open and the route should wait for its end.
- **Cause:** MainTabView:240-247, 260-264 and 369-373 only set selectedTab, and HomeView only sets activeSheet or showingTell. No code closes sheets owned by MainTabView, other tabs or a live workout, and the route or PushRoute.tab is consumed at once, so the target stays hidden behind the open sheet. Two exceptions: if the open sheet is Home's own activeSheet, its item is simply replaced; a team or coach push while Me is open works through MeView:273. Whether the check-in appears after the old sheet closes is runtime.
- **Fix:** Use one router step before taking a route. If a live workout is on screen, keep the route pending and take it when LiveSessionView disappears. SessionLogger.openOnScreen is a plain static and not observable, so post a notification there. Otherwise clear the sheet state of MainTabView, Home and the other tabs, wait about 500 ms, then set the tab and take the route. Skip the closing step when the target is already open (Me for .me, activeSheet for Home routes).
- **First proposal (the fix above wins):** Add one router step before a route is taken: if a live workout is on screen (SessionLogger.openOnScreen != nil), keep the route pending. Otherwise post a 'closeSheets' notification that MainTabView, HomeView, AcademyHomeView, CampusView and WorkoutTabView answer by clearing their sheet state, wait about 500 ms, then set the tab and take the route.

**From B024**
- **Where:** app/Shared/Sources/MainTabView.swift:262
- **Severity:** annoying
- **Second check:** plausible
- **Steps:** Open Me from the profile button and leave the app like that. Next morning tap the check-in reminder or the Lock Screen card.
- **What happens:** The app opens with Me still on screen. The tab behind it switches to Home and the check-in is requested underneath, so it does not appear. The route has already been used up, so tapping does not retry it.
- **Expected:** Me closes and the check-in opens.
- **Cause:** Proven: the handlers only change selectedTab, nothing closes showingMe, and HomeView consumes the route at once and sets activeSheet under the presented Me sheet. Whether the check-in is lost or appears after Me closes depends on SwiftUI presentation at runtime. Either way nothing in the code brings it above Me.
- **Fix:** When a route arrives, close MainTabView's own sheets first (`showingMe = false; linkSheet = nil; showingWhatsNew = false`) and only then let Home take it: have Home take the route after a flag from MainTabView says nothing is presented, or call IntentRoute.take from the Me sheet's onDismiss when it was open. Home should likewise close its own Tell, hub, gym and preview sheets before setting activeSheet.

### B156 · US phones: the week strip, Edit week and exam weeks mean different weeks

- **Status:** open
- **Package:** 5, new Home and week · **Kind:** bugfix
- **Files:** `app/Shared/Sources/MainTabView.swift`
- **Same finding:** B095 (closed with this one)

**From B156**
- **Where:** app/Shared/Sources/MainTabView.swift:516
- **Severity:** annoying
- **Second check:** confirmed
- **Steps:** iPhone region United States (week starts Sunday). Monday to Friday look at the Sunday tile in "This week", then open Edit week. On a Sunday evening turn on "Exams next week" or tell ATHLE "exams next week".
- **What happens:** The strip runs Monday to Sunday, but its Sunday shows "Rest" until Saturday because that workout belongs to the next plan week. Edit week lists Sunday to Saturday, so other days than the strip. On Sunday "Exams next week" marks the week after the one starting Monday.
- **Expected:** One week, Monday to Sunday, on every screen.
- **Cause:** The strip forces firstWeekday = 2 (WorkoutTabView:609). WeeklyPlan.generate, PlanStore, WeekBendView, ScheduleStore.weekStart, practiceStatus and TellParser:1175 use Calendar.current. trainingDates puts the first gym day on weekStart, which is Sunday in the US, so the strip's last Sunday really has a workout that is only passed in from Saturday on (as 'tomorrow'). On a Sunday, now + 7 days marks the week starting the following Sunday, so exam week misses the Monday week.
- **Fix:** Add one shared calendar (Calendar.current with firstWeekday = 2) and use it for all week maths in WeeklyPlan.input/generate, PlanStore.rebuild, ScheduleStore.weekStart/isExamWeek, ImportedSchedule.practiceStatus, WeekBendView and TellParser. Move saved exam-week keys once to the Monday of their week.

**From B095**
- **Where:** app/Shared/Sources/WorkoutTabView.swift:608
- **Severity:** annoying
- **Second check:** confirmed
- **Steps:** iPhone with region United States. Open Workout on a Sunday and compare the strip with Edit week; or look at the strip's last tile (Sunday) on Monday to Friday.
- **What happens:** On Sunday the strip shows last Monday to today with nothing ahead, while Edit week shows today to next Saturday. During the week the strip's Sunday reads "Rest" even when a gym day is planned there, because it belongs to the next plan week.
- **Expected:** The strip, Edit week and the plan cover the same seven days.
- **Cause:** The strip forces firstWeekday = 2. WeeklyPlan.generate, PlanStore.rebuild and WeekBendView.current() use Calendar.current. The strip's last Sunday belongs to the next plan week, and CalendarSource adds only tomorrow from it. tileWorkout also searches only this week's sessions.
- **Fix:** Use one shared plan calendar with firstWeekday = 2 (and minimumDaysInFirstWeek = 4) in WeeklyPlan.input/generate, PlanStore.rebuild, WeekBendView, Deload and the exam-week helpers. Smaller fix for the strip: pass `ahead: PlanStore.shared.weeks.flatMap(\.sessions)` to CalendarSource and look the tile's workout up in both weeks.

### F311 · Plan the first week from the day someone joins

- **Status:** open
- **Package:** 7, first workout that fits · **Kind:** redesign
- **Partly built:** a commit on this branch names it, but it was not confirmed as finished. Look first: `676dbeb`
- **Files:** `app/Shared/Sources/PlanGenerator.swift`, `app/Shared/Sources/WeekPlacement.swift`, `app/Shared/Sources/MainTabView.swift`, `app/Shared/Sources/WorkoutEngine.swift`
- **After:** N018, CH07
- **Note:** part of CH03

- **Screen:** Home, Workout, widget, Watch
- **Problem:** The plan doesn't know when the athlete arrived. In season without a schedule, only 2 of 7 join days have a planned gym day (US phones Sunday and Wednesday, German phones Monday and Thursday). Someone who joins on Friday has no planned gym day for two or three days. After the check-in, Home often offers a questionnaire and then "Rest day".
- **Solution:** Give the planner an earliest day: the later of the week start and the joined day. In the join week, past days are never chosen, and there is at most one session per two days left. Today is the first workout day if it is before 18:00, there is no known practice or game, nothing hurts and the status is active. Otherwise it is the next free day. If practice is today, the card says so and names the first workout day. "Not today" moves the workout to the next free day with one tap. The existing safety rules and the lighter first sessions stay. The planner places it, so Home, Workout, widget and Watch agree.
- **Text before:** "Next: meet your twin — 5 minutes." and then "Rest day. Recovery is part of the plan."
- **Text after:** "Your first workout" / "Full body · 30 min. It starts light." / [Start] / "Not today". With practice today: "Practice today" / "Your first workout is tomorrow: Legs · 30 min."
- **Who it hits:** Every new athlete, most of all in season or without a schedule
- **Seen:** code:PlanGenerator.swift:172-181 (fixed offsets 0,2,4 or 0,3 from the calendar week's start); code:WeekPlacement.swift:22-66 (past days can be chosen; the week is returned unchanged when no practice days are known); code:WorkoutEngine.swift:766-783 (an unplanned free day becomes conditioning if the sport still needs 20 minutes, otherwise rest). Not run.
- **Effort:** medium
- **Effect:** high
- **Risk:** The join-week logic must be mirrored in the simulator (devportal), and safety gates must run before the first-day rule. Test with every join weekday and both week starts.
- **Moves to:** Nothing moves. The interview stays in Campus and on Twin, and is offered from day 3.
- **Better if:** In a test over 7 join days and 2 week starts, day 1 always shows a workout or names the day of the first one.

### F024 · Replace the 6-page tour with seven hints at the right moment

- **Status:** open
- **Package:** 8, setup in 7 pages · **Kind:** redesign
- **Partly built:** a commit on this branch names it, but it was not confirmed as finished. Look first: `1a4c35f`
- **Files:** `app/Shared/Sources/Guidance.swift`, `app/Shared/Sources/SetupFlowView.swift`
- **After:** CH03, CH05, CH09
- **Note:** canon: tour lives under Help > Show me around; part of CH02

- **Screen:** First-run tour (AppTourView)
- **Problem:** Six pages explain places the athlete has never seen. The twin, Campus and the plan were already explained in setup. Nobody remembers 18 numbered steps, and a Skip button is the likely choice.
- **Solution:** Remove the tour from first launch; go straight from 'Building your plan' to Home. Hint rules: one at a time, one line of at most 12 words inside the element it belongs to, small lemon dot, never blocks. Outside a workout at most one new hint a day. It ends when the athlete does the thing, after 3 showings, or on x. Pain, consent and Tell notices come first. Athletes who already have a check-in or workout start with all hints done.
  
  H1 first set of the first workout, under the reps: 'Do it 5 times, then tap Done.' (timed: 'Hold until the clock shows 0.'); gone after the first saved set of that type.
  H2 first rest, under the ring: 'Catch your breath. Your next set comes up by itself.'; gone after that rest.
  H3 first exercise that needs equipment, first 3 workouts, under the figure caption: 'Don't have this? Swap it' (tappable); gone after one swap or 3 workouts.
  H4 every set of the first 3 workouts, longer label on the existing pain button: 'Something hurts? Stop and tap here.'; then back to 'Something hurts?'. The button never goes away and has no x.
  H5 first visit to Workout after the first finished workout, or once a practice or game was added, above Edit week: 'Can't train one day? Change your week here.'; gone after Edit week was opened or 3 visits.
  H6 first Twin visit with a real reading, under the body: 'Tap a number to see more.'; gone after the first tap on a reading.
  H7 from day 3, after a game or day change was entered by hand, Home notice line: 'Faster next time: just write "game on Saturday".' [Try it]; gone after the first Tell ATHLE use or x.
  
  Campus, evening and the one-tap morning need no hint: their own card says it. H1 and H2 are off for experienced athletes.
- **Text before:** 6 pages, e.g. 'Your day in one message / Home opens with one message: how you slept, your recovery and today's plan with its reason. Swipe it for sleep and recovery. The three doors below lead to Twin, Campus and Workout.'
- **Text after:** No tour. Home opens with 'How are you today? / A few quick questions. Then your training fits you.' [Start], and seven one-line hints follow when needed.
- **Who it hits:** Every new athlete, most of all 13-15 year olds and people new to training
- **Seen:** code:Guidance.swift:99-240 (about 380 words counted); code:SetupFlowView.swift:139-177,233-235; screenshot:screenshot all/iPhone109ProMax-workout-live.png
- **Effort:** medium
- **Effect:** high
- **Risk:** Hints cannot rescue an unclear screen: Home card and empty Twin must be fixed first or at the same time. H1 overlaps with the dots-and-sentence idea in w1-area-live; use only one.
- **Moves to:** Me → Help → 'Show me around' (one screen, five rows that open each place); 'Show hints again' in Help
- **Better if:** More new athletes start their first check-in and finish their first workout on day 1

### F298 · Help follows what the athlete has done, not days since install

- **Status:** open
- **Package:** 8, setup in 7 pages · **Kind:** redesign
- **Files:** `app/Shared/Sources/Guidance.swift`, `app/Shared/Sources/LibraryView.swift`, `app/Shared/Sources/CheckInCard.swift`, `app/Shared/Sources/CloudSync.swift`, `app/Shared/Sources/HealthWorkoutInbox.swift`
- **After:** CH03, CH05, CH09

- **Screen:** All first uses
- **Problem:** Days say little, because someone may open the app twice in ten days. Today only one screen has a tip, and the long setup explains everything before it is needed.
- **Solution:** Each page asks only its own counter: fewer than 3 finished workouts (not Health imports) for workout help, fewer than 3 answered check-ins for check-in help, first use for set, rest, swap and Body readings. Experienced lifters skip "what is a set". Existing athletes start with these tips already done. Save states under "tip.", because "hint." keys are not backed up. After 21+ days away nothing repeats.
- **Text before:** One tip in the exercise library; everything else in setup and the tour
- **Text after:** First 3 workouts: "3 sets of 8: do it 8 times, rest, and do that 3 times in total." After a break: "Welcome back. Your first workouts are lighter." (only when the plan really is lighter)
- **Who it hits:** Newcomers, and people returning after a break
- **Seen:** code:Guidance.swift:244-263, LibraryView.swift:95, CheckInCard.swift:816-836, CloudSync.swift:34, HealthWorkoutInbox.swift:201
- **Effort:** medium
- **Effect:** high
- **Risk:** If counters include Health imports, help vanishes before the first real workout. Test a restored account on a new phone.
- **Better if:** More first workouts are finished; help texts are gone by the fourth workout

### F317 · Allowing Apple Health must show something at once

- **Status:** open
- **Package:** 8, setup in 7 pages · **Kind:** redesign
- **Partly built:** a commit on this branch names it, but it was not confirmed as finished. Look first: `97c83d0`, `785b94e`
- **Files:** `app/Shared/Sources/HealthPermissionView.swift`, `app/Shared/Sources/HealthInsightsViewModel.swift`, `app/Shared/Sources/MainTabView.swift`, `app/Shared/Sources/GymStore.swift`, `app/Shared/Sources/CheckInCard.swift`
- **After:** CH03, CH05, CH09

- **Screen:** Health permission, Twin, Home
- **Problem:** The biggest possible day-one gain is four weeks of own nights and heart data from an existing watch. Nothing asks for that data right after Allow. The Twin can still say "Needs a watch" and Home "No night yet" to someone wearing one.
- **Solution:** After Allow, read heart, sleep and workouts straight away, then redraw the Twin and Home. Show a short progress line, then the result. If nothing came back, keep the three steps of the existing empty state and don't call it an error. Don't open the workout check for workouts that ended before the athlete joined; log them quietly.
- **Text before:** "HRV – Needs a watch" and "Sleep – No night yet" after allowing
- **Text after:** "Reading your last 4 weeks…" then "Got 24 nights. Your sleep fills in by itself now." With no data: "Nothing there yet. Turn on Apple Health in your watch's app." [Show me how]
- **Who it hits:** Athletes who already own a watch or band
- **Seen:** code:HealthPermissionView.swift:62-77 and HealthInsightsViewModel.swift:104-110 (only observers and the Health page are refreshed); code:MainTabView.swift:268-290 (heart and sleep history are read at launch and on return to the app); code:CheckInCard.swift:459 (heart also when the check-in opens); code:GymStore.swift:30-41 (this morning's night is left out). Not run; if Apple's sheet sends the app to the background, the read may happen anyway.
- **Effort:** small
- **Effect:** high
- **Risk:** Reading can take several seconds, so it must not block the screen. Apple doesn't say whether access was refused, so never claim that it was.
- **Moves to:** Workouts from before joining: Me > Apple Health, last 3 days, with "Count it".
- **Better if:** With an existing watch, sleep and heart readings appear within seconds of Allow, without restarting the app.

### F285 · Name the four areas so nobody has to learn them: Home, Body, Learn, Workout

- **Status:** open
- **Package:** 11, Body instead of Twin · **Kind:** copy
- **Files:** `app/Shared/Sources/MainTabView.swift`, `app/Shared/Sources/AcademyTabView.swift`, `app/Shared/Sources/HomeView.swift`, `app/Shared/Sources/AppSearch.swift`, `app/Shared/Sources/Guidance.swift`
- **After:** NP01
- **Note:** canon: Campus stays Campus; Body only after NP01; part of CH23

- **Screen:** Tab bar, page titles, Home doors
- **Problem:** The tab bar shows four icons and no words. The Twin icon is two linked people, which reads as friends. 'Twin' and 'Campus' don't say what is inside: a young athlete is likely to think of a second person and of college.
- **Solution:** Show words under all four icons at all times: Home · Body · Learn · Workout. Icons: house, one figure, book, lifter. Page titles use the same words. On the empty Body page add the subtitle 'Sleep, recovery and muscles. Not weight, not looks.' Old names keep working in search, links and Siri. One What's new line: 'Twin is now Body, Campus is now Learn. Everything is still there.' Proposed labels: de Home/Körper/Lernen/Workout, es Inicio/Cuerpo/Aprender/Entrenar, fr Accueil/Corps/Apprendre/Séances. Test old against new names with 8-10 athletes first. Fallback if the names stay: 'Twin · your body today' and 'Campus · short lessons' as page titles, plus words in the tab bar.
- **Text before:** (icons only) Home, Twin, Campus, Workout
- **Text after:** Home · Body · Learn · Workout
- **Who it hits:** Every new user, most of all ages 13-17 and college athletes who have a real campus
- **Seen:** screenshot:screenshot iPhone109ProMax-today.png; screenshot:screenshot iPhone109ProMax-academy.png; screenshot:screenshot iPhone109ProMax-campus.png; code:AcademyTabView.swift:12-13, HomeView.swift:826-836
- **Effort:** medium
- **Effect:** high
- **Risk:** Existing beta users must relearn two names. 'Body' must never sit next to weight or looks. The website, store texts and screenshots have to follow.
- **Moves to:** Nothing moves. Only visible names change; code names, links and saved data stay.
- **Better if:** At least 8 of 10 new athletes tap the right tab first for 'Where do you see how you slept?' and 'Where do you learn about sleep?', and it beats the old names.

### B034 · A workout saved from a link is missing in My workouts when you are already on the Workout tab

- **Status:** open
- **Package:** 12, the rest · **Kind:** bugfix
- **Partly built:** a commit on this branch names it, but it was not confirmed as finished. Look first: `d5f0e25`
- **Files:** `app/Shared/Sources/MainTabView.swift`

- **Where:** app/Shared/Sources/MainTabView.swift:196
- **Severity:** annoying
- **Second check:** confirmed
- **Steps:** Stay on the Workout tab. Open a shared workout link or QR code (athle://workout/ABC234) and tap 'Save to My workouts'.
- **What happens:** The sheet closes and My workouts looks unchanged. The workout only shows after switching to another tab and back.
- **Expected:** The saved workout is in the list at once.
- **Cause:** MainTabView:195-197 writes to MyWorkoutsStore and sets selectedTab = .workout, which is no change on that tab. WorkoutTabView keeps a @State copy (line 40), reloaded only in .onAppear (193-196) and after its own edits. Closing a sheet presented by MainTabView does not trigger onAppear, and no notification exists.
- **Fix:** Post a notification from MyWorkoutsStore.upsert/save (e.g. MyWorkoutsStore.changed) and add .onReceive in WorkoutTabView that sets myWorkouts = MyWorkoutsStore.load().

### F264 · One Pro sheet, led by the thing you tapped

- **Status:** open
- **Package:** 12, the rest · **Kind:** redesign
- **Partly built:** a commit on this branch names it, but it was not confirmed as finished. Look first: `c5fa388`
- **Files:** `app/Shared/Sources/Guidance.swift`, `app/Shared/Sources/PaywallView.swift`
- **After:** CH04

- **Screen:** Every Pro gate + paywall
- **Problem:** A gate tap opens a half sheet with a large empty gap, then 'Upgrade' opens a second sheet whose headline no longer mentions the feature. The feature comes back only as a semibold tick below the prices.
- **Solution:** Merge both into one full-height sheet: X, small sample picture of the feature, feature title and one line, two plan cards, 'Also in Pro: More workouts · More lessons · More sports  See all >', buy button, one line of terms, links. Each gate has its own title and line (all 16 are in the notes). Opened from Me or search, the title is 'Get more out of ATHLE' with 'Your plan, check-ins and all workouts stay free.'
- **Text before:** Sheet 1: 'Season trends. See your whole season and year as colored dots, to spot your patterns. Available with ATHLE Pro. Upgrade / Not now'. Sheet 2: 'Train smarter with Pro. Everything free, plus a plan that's fully yours and unlimited learning.'
- **Text after:** One sheet: 'See your whole season' / 'Every game, practice and workout on one page.' / [Monthly] [Yearly] / 'Start for $0.99'
- **Who it hits:** Anyone hitting a free limit, mostly athletes in their first weeks
- **Seen:** screenshot:screenshot fresh/demo-home/075-progress-open-Season.jpeg; screenshot:screenshot iPhone109ProMax-paywall.png; code:Guidance.swift:492
- **Effort:** medium
- **Effect:** high
- **Risk:** App Review needs price, length, renewal, restore, terms and privacy visible on the sheet; all stay.
- **Moves to:** The half sheet's text becomes the paywall header; 'Not now' becomes the X.
- **Better if:** Fewer taps from gate to decision; testers can say what they would get

### F274 · Be honest that free only tapers for the next game

- **Status:** open
- **Package:** 12, the rest · **Kind:** copy
- **Files:** `app/Shared/Sources/ProGate.swift`, `app/Shared/Sources/MainTabView.swift`, `app/Shared/Sources/PaywallView.swift`

- **Screen:** Paywall 'Always free' line / week plan
- **Problem:** The paywall says 'your plan' is always free, but in a week with two games only the next one eases the free plan. The app doesn't say so at the point where it matters.
- **Solution:** Preferred: ease training before every game for free and drop it from the Pro list. Otherwise show a line on the week when a second game is added and list it under 'More in Pro'.
- **Text before:** 'Always free: check-in, your plan, every workout, logging, Watch, short lessons daily, the Academy, teams.' / 'Full season calendar, tournaments and multi-game weeks'
- **Text after:** Free for all: no text needed. Otherwise: 'Your plan eases off before Friday's game. Pro also eases off before Sunday's.'
- **Who it hits:** Free athletes with two games in a week
- **Seen:** code:ProGate.swift:176-185; code:MainTabView.swift:542-547. Not checked: whether TodayEngine's daily rules still protect the second game.
- **Effort:** small
- **Effect:** medium
- **Risk:** Making it free removes one Pro benefit.
- **Better if:** The 'always free' sentence is fully true

### N022 · 'How ATHLE decides' lists Today twice, with another name than the Workout tab

- **Status:** open
- **Package:** 12, the rest · **Kind:** bugfix
- **Partly built:** a commit on this branch names it, but it was not confirmed as finished. Look first: `785b94e`
- **Files:** `app/Shared/Sources/Guidance.swift`

- **Problem:** The same decision appears twice without a visible reason, and an endurance workout is called a gym day.
- **Fix:** Show one card per day (the newest), use the workout's own title and drop the release label.
- **Seen:** 287-me-open-How-ATHLE-decides--Rules-and-sources text and 288 jpeg: two cards 'Today · Plan as usual · Gym day · 22 min', identical except 'release k0' / 'release local-1'. Workout tab the same day: 'Aerobic intervals' (227).
- **Severity:** minor
