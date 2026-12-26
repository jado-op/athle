# Open: Setup (12)

Sorted by package (0 first). Line numbers are from master `a17ef04`; on this branch search for the name.
Also read [hooks/setup.md](../hooks/setup.md).

### XD16 · Google sign-in only under Welcome back until Google's review is done

- **Status:** open
- **Package:** 0e, dead buttons · **Kind:** redesign
- **Files:** `app/Shared/Sources/OnboardingView.swift`
- **Note:** NP11 lifts it

Details: search this id or title in [design/changes-de.md](../design/changes-de.md) and [design/canon.md](../design/canon.md).

### DEC05 · Entscheidung 5: Nach Krafterfahrung fragen, unter 14 immer leicht

- **Status:** open
- **Package:** 7, first workout that fits · **Kind:** redesign
- **Partly built:** a commit on this branch names it, but it was not confirmed as finished. Look first: `270e52e`, `47fa79f`
- **After:** CH07, CH03, F300
- **Note:** Simulation first. First two workouts at most 30 min; two gym days a week until the season is known; "Ready for a bit more?" after 26 weeks and 30 workouts

Details: search this id or title in [design/changes-de.md](../design/changes-de.md) and [design/canon.md](../design/canon.md).

### B045 · The filled-in season is the wrong year: a winter athlete in January is 'off-season', a spring athlete in December gets a season that is over

- **Status:** in Dominik's corrections, already in this branch, confirm only (`dominik:d34b8da`)
- **Package:** 8, setup in 7 pages · **Kind:** bugfix
- **Files:** `app/Shared/Sources/SetupComponents.swift`
- **Same finding:** B157 (closed with this one)

**From B045**
- **Where:** app/Shared/Sources/SetupComponents.swift:35
- **Severity:** annoying
- **Second check:** confirmed
- **Steps:** 1) In January, February or March choose basketball (Nov-Mar) and continue. 2) In December choose baseball (Mar-Jun) and continue.
- **What happens:** 1) Dates are November this year to March next year, so the plan is off-season in the middle of the season. 2) Dates are March to June of the year that is ending, so next March is still off-season.
- **Expected:** 1) The season running now, last November to this March. 2) The coming season, next March to June.
- **Cause:** SeasonDefaults.dates always starts in the current calendar year. Basketball is [11, 3] and baseball [3, 6] in content/src/sports.js. In January basketball therefore gets this November to next March, about 300 days out, which PhaseCalculator reads as off-season. In December baseball gets the past March to June, also off-season. The athlete can edit the dates in setup, but the default is wrong, and MeView.swift:795 and 803 apply it without showing it.
- **Fix:** As proposed: try start years year-1, year and year+1 and return the first season whose end day is on or after today.
- **First proposal (the fix above wins):** Build the candidates for year-1, year and year+1 and return the first whose end is on or after today. This also fixes MeView.swift:795 and 803 and SportsViews.swift:330, which call the same function.

**From B157**
- **Where:** app/Shared/Sources/SetupComponents.swift:35
- **Severity:** annoying
- **Second check:** confirmed
- **Steps:** In January set up basketball (season November to March). Or in December set up a sport with an August to November season.
- **What happens:** In January the season is suggested as November of the new year to March of the year after, so the plan says off-season in the middle of the real season. In December the suggested season is already over. When the sport is changed in Me, these dates are saved without being shown.
- **Expected:** The running season if there is one, otherwise the next one.
- **Cause:** SeasonDefaults.dates always starts in the current calendar year. January with a November to March season gives next November, and December with an August to November season gives one that is already over. MeView:795 and 803 save these dates without showing them. In setup the SeasonEditor shows them, so the athlete can correct them there.
- **Fix:** Build the candidate seasons starting in year-1, year and year+1, and return the first one whose end is >= now.

### B052 · 'Remind me' followed by 'Don't Allow' fails silently and is never offered again

- **Status:** open
- **Package:** 8, setup in 7 pages · **Kind:** bugfix
- **Files:** `app/Shared/Sources/SetupFlowView.swift`

- **Where:** app/Shared/Sources/SetupFlowView.swift:306
- **Severity:** annoying
- **Second check:** confirmed
- **Steps:** Tap 'Remind me'. The page moves on to 'Your data stays yours' and the iOS question appears on top of it. Tap Don't Allow.
- **What happens:** Nothing says that no reminder will come. The Home offer never appears either, because the question counts as answered.
- **Expected:** A short line on the reminder page that notifications are off and where to turn them on.
- **Cause:** answeredKey is set and go(.privacy) runs before requestAuthorization. If permission is denied the Task just returns, and Home's offer is suppressed by the same key. The impact is small because the athlete has just refused the iOS prompt; the real loss is for someone who refused notifications earlier and sees no prompt at all.
- **Fix:** Request permission first and go on only when granted. When denied, stay on the page and show 'Notifications are off for ATHLE. Turn them on in iPhone Settings.' with an Open Settings button and Continue.

### CH02 · Änderung 2: Einrichtung mit 7 Seiten, Ende im ersten Workout

- **Status:** open
- **Package:** 8, setup in 7 pages · **Kind:** redesign
- **Partly built:** a commit on this branch names it, but it was not confirmed as finished. Look first: `c0f553b`, `655e778`
- **Files:** `app/Shared/Sources/SetupFlowView.swift`, `app/Shared/Sources/OnboardingView.swift`, `app/Shared/Sources/SetupComponents.swift`
- **After:** CH03, CH05, CH07, CH09, F001, F002, F003, F004, F024, F028, F045, F047, F049, F050, F051, F052, F054, F332, B042, B041
- **Note:** Existing athletes must never land in setup again: own test. Canon section 2 is the exact text. F047 is the week page here, its schedule page is CH20

Details: search this id or title in [design/changes-de.md](../design/changes-de.md) and [design/canon.md](../design/canon.md).

### DEC02 · Entscheidung 2: Einrichtung mit 7 Seiten, die im ersten Workout endet

- **Status:** open
- **Package:** 8, setup in 7 pages · **Kind:** redesign
- **After:** CH02, F302, XD07
- **Note:** D7: only true steps in Building your plan; D9: gender gone, tired muscles gone (XD09), device later

Details: search this id or title in [design/changes-de.md](../design/changes-de.md) and [design/canon.md](../design/canon.md).

### F004 · Ask for the account later, when there is something to save

- **Status:** open
- **Package:** 8, setup in 7 pages · **Kind:** redesign
- **Files:** `app/Shared/Sources/OnboardingView.swift`
- **After:** CH03, CH05, CH09
- **Note:** part of CH02

- **Screen:** Onboarding: account page
- **Problem:** Before the athlete has seen the app, a page offers three ways in plus three explained reasons. 'Twin', 'encrypted' and 'private by design' mean nothing yet, and 'Keep your training safe' sounds like injury safety. The main button already is 'Continue without an account'.
- **Solution:** After the birthday go straight to setup as a local athlete; signing in later already keeps everything. Show one Home card once, after the first check-in or first finished workout. 'Not now' closes it for good. Sign-in stays in Me → Account and is offered when joining a team. 'I already have an account' stays on Welcome.
- **Text before:** Keep your training safe / An account backs up your plan, your workouts and your twin. ATHLE works without one too. / Backed up, encrypted … / Private by design … / Ready for your team … / Continue without an account
- **Text after:** Home card: Save your progress / New phone? You get everything back. [Sign in] [Not now]. Page: Save your progress / Get your plan and workouts back on a new phone. [Sign in with Apple] [Sign in with Google] [Not now] Small: We don't ask for your name or email. Apple Health data stays on this phone.
- **Who it hits:** All new users aged 16+, and under-16s outside the consent region
- **Seen:** code:OnboardingView.swift:96-187,297-305
- **Effort:** medium
- **Effect:** high
- **Risk:** Fewer accounts at first, so a lost phone in the first days loses data. The Terms must be accepted on Welcome instead.
- **Moves to:** Me → Account, one Home card, and team join
- **Better if:** More people reach the first plan; sign-ins come after the first workout

### F028 · Ask for the reminder after the first check-in, not during setup

- **Status:** open
- **Package:** 8, setup in 7 pages · **Kind:** redesign
- **Files:** `app/Shared/Sources/SetupFlowView.swift`, `app/Shared/Sources/HomeView.swift`, `app/Shared/Sources/PracticeCards.swift`
- **After:** CH03, CH05, CH09
- **Note:** part of CH02

- **Screen:** Setup reminder page and Home reminder card
- **Problem:** Setup asks for a daily 'check-in' reminder before the athlete knows what a check-in is. 'Not now' there also counts as a final no, so the offer on Home never appears.
- **Solution:** Remove the page from setup. On the last page of the first saved check-in, show the offer with a time picker. If the first check-in is skipped, offer it at the end of the first evening. The iPhone's own question comes only after 'Remind me'. After 'No thanks' never again.
- **Text before:** 'One reminder in the morning? / Tap it and the check-in opens. Change the time any time in Me → Reminders.' [Remind me] [Not now]
- **Text after:** 'Remind you tomorrow? / One message at 7:15. Tap it and you're here.' [Remind me] [No thanks]
- **Who it hits:** New athletes
- **Seen:** code:SetupFlowView.swift:206-222,304-321; code:HomeView.swift:1348-1351; code:PracticeCards.swift:108-150; screenshot:screenshot all/iPhone109ProMax-me-reminders.png
- **Effort:** small
- **Effect:** medium
- **Risk:** Athletes who never finish a check-in or evening are not asked.
- **Moves to:** End of the first check-in; Me → Reminders stays
- **Better if:** A larger share says yes to the iPhone notification question

### F047 · Ask for practice days in setup, together with the season

- **Status:** open
- **Package:** 8, setup in 7 pages · **Kind:** redesign
- **Partly built:** a commit on this branch names it, but it was not confirmed as finished. Look first: `c0f553b`, `655e778`
- **Files:** `app/Shared/Sources/SetupFlowView.swift`, `app/Shared/Sources/MainTabView.swift`, `app/Shared/Sources/HomeView.swift`
- **After:** F209, CH03, CH05, CH09
- **Note:** part of CH02

- **Screen:** Setup, new page 5
- **Problem:** Setup promises "Gym days placed around practice and games" but never asks when practice is. The first week is planned as if there were none. Season has its own page with two dates and an explanation, then a second page with a chart.
- **Solution:** One page. Top: seven round day buttons, several can be picked, plus "No team practice" (saved, so Home doesn't ask again). Below: "Is your season on?" with Yes, Not yet, Not sure. Yes shows one date "Until", Not yet shows one date "Starts", Not sure keeps the sport's usual months. Prefill from the sport only for US regions.
- **Text before:** When's your season? / We filled in the usual dates for Soccer. Adjust them to your team's. / 13 weeks of season: build before, stay fresh during, recover after. Then: Your plan follows your season (chart and a 20-word line)
- **Text after:** When do you practice? / M T W T F S S / No team practice / Is your season on? Yes · Not yet · Not sure
- **Who it hits:** Every athlete with a team
- **Seen:** code:MainTabView.swift:550-585 (gym days are placed around practice), HomeView.swift:1443 and 2251-2264 (only a Home card asks); screenshot:screenshot all/iPhone109ProMax-home-schedule.png
- **Effort:** medium
- **Effect:** high
- **Risk:** Two questions on one page, so the second must look clearly smaller.
- **Moves to:** Practice times, kinds and calendar: Me, Practice schedule. Chart: Me, Season dates.
- **Better if:** The first week already shows practice days, and the Home card "When is practice?" is rarely seen.

### F051 · End setup on the first workout, not on a count and six tour pages

- **Status:** open
- **Package:** 8, setup in 7 pages · **Kind:** redesign
- **Partly built:** a commit on this branch names it, but it was not confirmed as finished. Look first: `c0f553b`
- **Files:** `app/Shared/Sources/SetupFlowView.swift`, `app/Shared/Sources/Guidance.swift`
- **After:** CH03, CH05, CH09
- **Note:** part of CH02

- **Screen:** Setup, building your plan and tour
- **Problem:** After a count to 100 % the athlete sees no plan but six text pages about places they don't know yet. The actual result of their answers never appears in setup.
- **Solution:** Keep the page and the ticked lines, drop the 0 to 100 number, and wait only as long as the work takes. The same page then becomes the result: the first planned workout with day, minutes, three exercise figures and one reason. On a practice or rest day it shows the next workout with its real day. The tour is no longer forced.
- **Text before:** 100% / Building your plan / Your Soccer profile / Season phases and game days / This week's workouts / Your exercise library, then 6 pages ending in "Open my plan"
- **Text after:** Your first workout / Today · 30 min · Full body / (three exercises) / Starts light. No practice today. / [See my plan]
- **Who it hits:** Every new user
- **Seen:** code:SetupFlowView.swift:246-292, 351-378 (about 4.3 s of fixed waiting plus up to 5 s for the library), Guidance.swift:99-182 (6 pages, about 270 words)
- **Effort:** medium
- **Effect:** high
- **Risk:** The plan must be built before the app opens. If the library isn't loaded, show title and minutes without figures.
- **Moves to:** Tour: Me, Help, Replay. One hint at a time appears on the screens themselves.
- **Better if:** More athletes start a workout on day 1.

### F052 · Move device, reminder and look out of setup and stop asking for Health twice

- **Status:** open
- **Package:** 8, setup in 7 pages · **Kind:** redesign
- **Files:** `app/Shared/Sources/SetupFlowView.swift`, `app/Shared/Sources/TrackingDeviceSetup.swift`, `app/Shared/Sources/MainTabView.swift`, `app/Shared/Sources/HomeView.swift`
- **After:** CH03, CH05, CH09
- **Note:** part of CH02

- **Screen:** Setup, device, connect, appearance, reminder
- **Problem:** The device question is required but changes nothing in the plan. Someone who answers "No, not right now" is asked for Health again when the app opens. The reminder is requested before the athlete knows what a check-in is, and the iOS prompt appears on top of the next page. If iOS is denied, nothing says so and the Home card never comes back.
- **Solution:** After the first check-in, Home shows one card that opens today's device and connect pages. It replaces the automatic Health prompt. The reminder uses the existing Home card after two check-ins and is marked answered only once iOS has decided. The look stays in Me, Settings. Never more than one such card at a time.
- **Text before:** Do you track sleep or training with a device? / A watch, band or ring. It lets ATHLE read your sleep, heart and workouts instead of asking. / One reminder in the morning? / Choose your look
- **Text after:** Card on Home after the first check-in: Wear a watch, band or ring? / Then ATHLE can fill in your sleep. / [Connect] [Not now]
- **Who it hits:** Everyone, especially athletes without a watch
- **Seen:** code:SetupFlowView.swift:153-181, 183-230, 298-320; TrackingDeviceSetup.swift:51-55 (no code found that reads the saved devices); MainTabView.swift:414-418 (opens the Health permission on first launch if not asked yet); HomeView.swift:1348-1351 (reminder card exists)
- **Effort:** medium
- **Effect:** high
- **Risk:** Connected devices give the first check-in real sleep data. That now starts on day 2 for athletes with a watch.
- **Moves to:** Home card after the first check-in, Me, Apple Health, Me, Reminders, Me, Settings
- **Better if:** Health is asked for once, and more people allow it.

### F273 · Device help as three short steps, and no Google button that fails

- **Status:** open
- **Package:** 12, the rest · **Kind:** redesign
- **Partly built:** a commit on this branch names it, but it was not confirmed as finished. Look first: `c0f553b`
- **Files:** `app/Shared/Sources/TrackingDeviceSetup.swift`, `app/Shared/Sources/HealthConnectionView.swift`, `app/Shared/Sources/GoogleHealthSync.swift`, `CLAUDE.md`
- **After:** NP11, CH04

- **Screen:** Setup → Connect your device; Me → Apple Health
- **Problem:** Garmin help is one long sentence. Fitbit and Pixel Watch owners get a button that Google will refuse unless they are test users, possibly on their first day.
- **Solution:** Show numbered steps of at most 8 words for each device. Put a build or server switch on the Google button: until Google approves ATHLE, show an honest line instead; test users keep the button.
- **Text before:** 'Garmin: in Garmin Connect tap More (☰) → Settings → Connected Apps → Apple Health, turn on everything it offers, then sync your watch once.' / 'They don't write to Apple Health. Sign in with the Google account your Fitbit app uses, and ATHLE reads your workouts, sleep and heart data straight from Google.'
- **Text after:** '1 Open Garmin Connect  2 More → Settings → Connected Apps → Apple Health  3 Turn everything on, then sync' / 'Fitbit and Pixel Watch connect through Google.' [Connect with Google]; until approved: 'Fitbit and Pixel Watch aren't ready for everyone yet. You can type in your sleep until then.'
- **Who it hits:** Garmin, Fitbit, Pixel Watch, Oura, WHOOP and similar owners
- **Seen:** code:TrackingDeviceSetup.swift:150-157,180-203; code:GoogleHealthSync.swift:25 (shown whenever a client ID is set); CLAUDE.md: Google Health limited to test users while the project is in Testing mode
- **Effort:** small
- **Effect:** medium
- **Risk:** Menu paths in other apps change; keep them editable.
- **Moves to:** Google button returns to the same place once approved
- **Better if:** Nobody lands on a Google error page during setup
