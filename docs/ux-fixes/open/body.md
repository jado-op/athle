# Open: Body (Twin) and health (21)

Sorted by package (0 first). Line numbers are from master `a17ef04`; on this branch search for the name.
Also read [hooks/body.md](../hooks/body.md).

### B120 · The German Twin page mixes languages, even in the pain warning

- **Status:** open
- **Package:** 0c, pain, head, illness · **Kind:** l10n
- **Partly built:** a commit on this branch names it, but it was not confirmed as finished. Look first: `f9356ec`
- **Files:** `app/Shared/Sources/AcademyHomeView.swift`
- **Same finding:** F171, F188 (closed with this one)
- **Note:** part of CH11

**From B120**
- **Where:** app/Shared/Sources/AcademyHomeView.swift:459
- **Severity:** annoying
- **Second check:** confirmed
- **Steps:** Set the app to German and open Twin.
- **What happens:** "Dein knee tut wieder weh: 22 Nov and 13 Dec.", "until 20. Februar · 3 weeks of your data", "Schlaf · usual", "Erholung · low", "Belastung · rest". The reading time says "10:05 lesen". Seen in shots/fresh/demo-de/005 text.
- **Expected:** Complete German sentences, above all in the safety card.
- **Cause:** The demo-de/005 text shows "Dein knee tut wieder weh: 22 Nov and 13 Dec.", "until 20. Februar · 3 weeks of your data", "Schlaf · usual" and "10:05 lesen". In l10n/de.json the keys usual, low, rest, knee, shoulder and "until %@" are missing, and "Read %@" is "%@ lesen". The state words are joined or lowercased before any lookup.
- **Fix:** Use whole tr sentences: tr("\(n) weeks of your data"), one full subject per pain area ("Your knee", "Your shoulder" and so on). Look up the state word before joining: " · " + AppLanguage.t(state). Use tr("Updated \(time)") for the reading time. Then run extract, translate the new keys and build, for all languages.

**From F171**
- **Screen:** Twin in German
- **Problem:** The pain card reads 'Dein knee tut wieder weh: 22 Nov and 13 Dec.' The page also says 'In-season · until 20. Februar · 3 weeks of your data', 'Schlaf · usual', 'Erholung · low' and '+16 reps'. '10:05 lesen' is wrong: the time stamp shares the key 'Read %@' with the button that opens a briefing.
- **Solution:** Use whole sentences in tr(). Translate body parts, state words and units as keys. Format dates and lists in the app language. Look words up before lowercasing. Give the time stamp its own key 'Updated %@'.
- **Text before:** Dein knee tut wieder weh: 22 Nov and 13 Dec. / 10:05 lesen
- **Text after:** English unchanged except 'Updated 9:48 AM'. German: 'Dein Knie tut wieder weh: 22. Nov. und 13. Dez.' / 'Stand 10:05'
- **Who it hits:** German athletes; other languages use the same mechanism and probably have the same gaps, not checked
- **Seen:** screenshot:screenshot fresh/demo-de/005-today-open-Twin.jpeg; screenshot:screenshot fresh/demo-de/007-today-open-Twin-scroll2.jpeg; code:TwinKnowledge.swift:762, code:AcademyHomeView.swift:417 and 456-474, code:l10n/de.json:4524
- **Effort:** medium
- **Effect:** high
- **Risk:** The pain meaning must stay the same; only the language gaps are fixed.
- **Better if:** A German walk-through of the Twin finds no English words apart from accepted loanwords.

**From F188**
- **Screen:** Twin page in German (all languages likely)
- **Problem:** It reads "Dein knee tut wieder weh: 22 Nov and 13 Dec.", "Schlaf · usual", "Erholung · low", "Belastung · rest" and "3 weeks of your data". The safety sentence is the one that must be understood.
- **Solution:** Translate body parts, state words and joining words as their own keys, and format dates in the app language. Start with the pain line, then the state words on the body. Check the other five languages for the same pattern.
- **Text before:** Dein knee tut wieder weh: 22 Nov and 13 Dec. / Schlaf · usual
- **Text after:** English source stays: "Your knee hurt again: 22 Nov and 13 Dec." German result: "Dein Knie tut wieder weh: 22. Nov. und 13. Dez." / "Schlaf · wie üblich"
- **Who it hits:** Every athlete not using English
- **Seen:** screenshot text dump, picture not opened: screenshot fresh/demo-de/005-today-open-Twin-text.txt
- **Effort:** small
- **Effect:** high
- **Risk:** Grammar of body parts differs by language, so check each area name in the full sentence.
- **Better if:** No English word left on the Twin page in a German run

### B118 · Every new athlete is told "1 week of your data"

- **Status:** in Dominik's corrections, already in this branch, confirm only (`dominik:d34b8da`)
- **Package:** 3, honest from day 1 · **Kind:** bugfix
- **Files:** `app/Shared/Sources/TwinAnalysis.swift`
- **Note:** part of CH12

- **Where:** app/Shared/Sources/TwinAnalysis.swift:341
- **Severity:** minor
- **Second check:** confirmed
- **Steps:** Finish setup and open Twin without having logged anything.
- **What happens:** The header line ends with "1 week of your data".
- **Expected:** No data statement until there is data.
- **Cause:** Counts.weeks is max(1, …), and with no data earliest falls back to today. headerFacts always appends the weeks when a report exists, which is after every reload.
- **Fix:** In headerFacts append the weeks only when report.counts.checkIns + sessions + games > 0.

### B251 · Explanations and data lines glued together with + show in English

- **Status:** open
- **Package:** 3, honest from day 1 · **Kind:** l10n
- **Partly built:** a commit on this branch names it, but it was not confirmed as finished. Look first: `f9356ec`
- **Files:** `app/Shared/Sources/BodyScoresViews.swift`
- **Note:** part of CH11

- **Where:** app/Shared/Sources/BodyScoresViews.swift:312
- **Severity:** annoying
- **Second check:** confirmed
- **Steps:** German app. Tap Recovery, Strain or Muscle readiness in the twin. Also read "Why this plan?", the paywall footer, the twin's header line and the Home workout line.
- **What happens:** The whole recovery explanation is English. The practice line in the twin mixes: "Your practices usually run" plus a German end. Other cases: "4 weeks of your data", "Normal load · …", " after practice, lighter than usual.", and the subscription terms in the paywall.
- **Expected:** German text throughout.
- **Cause:** All three BodyScoresViews explanations (312-321) are joined with + and passed to Text(explanation), so the joined string has no key. The same holds for TwinKnowledge 284-306, AcademyHomeView 459, HomeView 1278-1280 (when after practice) and 1732, TwinWeekView 374, BenchmarkViews 150 and 540, MindsetViews 470, WeekReview.doneLine/aheadLine, and PaywallView 378 when an intro offer applies. In PlanExplanation 46-97 only summaries that get a second part added are affected. Single-literal summaries still translate.
- **Fix:** Translate each piece before joining: AppLanguage.t("…") + AppLanguage.t("…"), or better make it one literal (Swift multi-line string) or one tr sentence. In WeekReview.doneLine/aheadLine use AppLanguage.t for the counted words.

### F170 · No logged training must not read as 'ready'

- **Status:** in Dominik's corrections, already in this branch, confirm only (`dominik:d34b8da`)
- **Package:** 3, honest from day 1 · **Kind:** bugfix
- **Files:** `app/Shared/Sources/BodyScores.swift`
- **Note:** part of CH12

- **Screen:** Twin body and Muscle readiness detail
- **Problem:** With nothing logged, every region shows 1 = ready with the reason 'Rested'. The app does not know that. It also breaks the rule against invented observations.
- **Solution:** Add an unknown state for an athlete with no logged, imported or told training at all. Do not draw boxes until something is known.
- **Text before:** Legs 1, Core 1, Upper body 1 / Rested
- **Text after:** Muscles / After your first workout
- **Who it hits:** New athletes, and people who train without logging
- **Seen:** code:BodyScores.swift muscles(): score starts at 1 with reason 'Rested'
- **Effort:** small
- **Effect:** medium
- **Risk:** The planner must keep treating unknown as today; change only the display.
- **Better if:** A fresh account shows no readiness claim.

### F291 · 'Usual' as a sentence, not a stray label

- **Status:** open
- **Package:** 3, honest from day 1 · **Kind:** copy
- **Partly built:** a commit on this branch names it, but it was not confirmed as finished. Look first: `f9356ec`
- **Files:** `app/Shared/Sources/TwinStageViews.swift`, `app/Shared/Sources/BodyScoresViews.swift`, `app/Shared/Sources/BodyScores.swift`, `app/Shared/Sources/HomeView.swift`, `app/Shared/Sources/CampusGrowth.swift`, `l10n/en.json`

- **Screen:** Body page tiles, Home sleep, check-in, lesson reasons
- **Problem:** Comparing with yourself is ATHLE's best idea, but 'Sleep · usual' and 'ms · usual 62' look like missing words. 'Learning' as a status sounds like a task. 'Read 11:29 AM' sounds like something to read. In other languages 'usual' and 'low' stay English.
- **Solution:** Two fixed forms: status 'normal for you' and value 'Usually 8 h 30 min'. While data is missing show the count instead of 'Learning'. 'Read' becomes 'Updated'. 'Body signs' becomes 'heart and sleep readings', 'flatter' becomes 'more tired', 'resting heart' becomes 'resting pulse'. Add every label as a whole translatable sentence.
- **Text before:** Sleep · usual / Learning your usual / Read 11:29 AM · Watch · 3 check-ins / Your HRV is under your usual and your resting heart is up.
- **Text after:** Sleep · normal for you / 3 of 14 nights / Updated 11:29 AM / Two heart readings differ from your normal today.
- **Who it hits:** All; everyone using a language other than English
- **Seen:** screenshot:screenshot iPhone109ProMax-academy.png ('Sleep · usual', 'Read 11:29 AM Watch · 3 check-ins'); code:l10n/en.json (223 UI texts contain 'usual'); the bare labels 'usual' and 'low' have no key in any language file
- **Effort:** small
- **Effect:** medium
- **Risk:** The meaning of the calm heart note in the check-in must stay the same: no alarm, no illness word.
- **Moves to:** 'Watch · 3 check-ins' moves behind 'How this works' on the Body page.
- **Better if:** No English fragments on the Body page in the other six languages.

### F249 · Show the real emergency number and helpline as buttons

- **Status:** open
- **Package:** 4, one pain page · **Kind:** redesign
- **Partly built:** a commit on this branch names it, but it was not confirmed as finished. Look first: `1a4c35f`, `f54ea8f`
- **Files:** `app/Shared/Sources/AcademyHomeView.swift`, `app/Shared/Sources/Safety.swift`, `app/Shared/Sources/MeView.swift`, `app/Shared/Sources/SupportResources.swift`
- **After:** N042, NP02
- **Note:** part of CH10

- **Screen:** Need to talk?, Safety topics, Me
- **Problem:** The app knows emergency numbers for 12 countries but says 'your local emergency number' in the safety texts, and 'Talk to an adult' shows the US 988 to everyone. The helpline is reachable only from the Twin footer, search and some Campus lessons. In the sheet the emergency line comes last and cannot be tapped.
- **Solution:** Use the region's number as a button and name the country; keep today's sentence where the region is unknown. Add a 'Need to talk?' row to Me and Safety. Put the emergency button directly under the helpline card.
- **Text before:** In an emergency, call your local emergency number. / In the US, call or text 988 (Suicide & Crisis Lifeline), any time.
- **Text after:** [Call 112] Emergency number in Germany / Need to talk? Free, confidential help / You don't have to sort it out alone. [Call 116 111] / In danger or thinking about hurting yourself? [Call 112]
- **Who it hits:** A young person in distress, or a helper
- **Seen:** code:SupportResources.swift; code:AcademyHomeView.swift:1049-1100; code:Safety.swift:208; code:MeView.swift:133-146
- **Effort:** small
- **Effect:** high
- **Risk:** The region is the phone's setting, not the location, so the country name must be shown. Numbers need re-checking before release.
- **Moves to:** Twin footer, search and Campus links stay; Me and Safety are added
- **Better if:** The helpline is two taps away from Me

### F195 · One name, and a door where people look for it

- **Status:** open
- **Package:** 5, new Home and week · **Kind:** redesign
- **Files:** `app/Shared/Sources/AcademyHomeView.swift`, `app/Shared/Sources/TellView.swift`, `app/Shared/Sources/LiveSessionView.swift`, `app/Shared/Sources/AppSearch.swift`
- **After:** CH09, CH10

- **Screen:** Home, Twin, live workout, search
- **Problem:** The one place to add things is hidden below the widgets of a page about the body. It has two names, and one of them also means voice control in the workout. "Your body, your schedule, your workouts" doesn't say that you write something there.
- **Solution:** Call it "Tell ATHLE" everywhere. Add one quiet row at the end of Home's Today list, always in the same place, from the first check-in on. Keep the Twin row, with an example as its second line. In the live workout the menu item becomes "Use your voice". Give search its own entry "Tell ATHLE" with the words tell, talk, write, change, say.
- **Text before:** Talk to ATHLE / Your body, your schedule, your workouts (Twin only)
- **Text after:** Home: Something changed? / Tell ATHLE >   Twin: Tell ATHLE / "Practice was hard, my legs are heavy"
- **Who it hits:** New users, and anyone with a change of plan
- **Seen:** screenshot:screenshot fresh/demo-home/022-today-open-Twin-scroll1.jpeg (button only after scrolling, below the widgets); code:AcademyHomeView.swift:756-775; code:TellView.swift:55 ("Tell ATHLE"); code:LiveSessionView.swift:442 ("Talk to ATHLE" is the voice control there); code:AppSearch.swift:84,128 (no entry of its own).
- **Effort:** small
- **Effect:** high
- **Risk:** One more row on Home; it must fit the row limit proposed for Home.
- **Moves to:** Nothing removed. The Twin row stays, Home gets a second door to the same sheet, and voice control stays in the workout's three-dot menu.
- **Better if:** Testers asked to "add your game on Saturday" find the door in under 5 seconds.

### B106 · Twin stays on old sleep, heart and recovery values after you return to the app

- **Status:** open
- **Package:** 11, Body instead of Twin · **Kind:** bugfix
- **Partly built:** a commit on this branch names it, but it was not confirmed as finished. Look first: `fd2797f`
- **Files:** `app/Shared/Sources/AcademyHomeView.swift`

- **Where:** app/Shared/Sources/AcademyHomeView.swift:240
- **Severity:** annoying
- **Second check:** confirmed
- **Steps:** Leave the app open on the Twin tab in the evening. Sleep with a watch. Open the app in the morning; it returns on the Twin tab.
- **What happens:** Sleep, Recovery %, HRV and Muscle readiness keep the old values (or show dashes) until you switch tabs, background the app again or close a sheet that reloads the page.
- **Expected:** The page updates by itself as soon as the new night and heart data have been read.
- **Cause:** AcademyHomeView:239-241 calls reload() at once on .active. MainTabView:267-272 only then awaits HeartStore.refresh and backfill. AcademyHomeView has no inputsChanged listener, and backfill (GymStore.swift:30-60) posts nothing and skips this morning's night. The claim is too wide on one point: muscle readiness is recomputed from the current time in that same reload, so it is not stale for this reason. Sleep, HRV and Recovery are.
- **Fix:** In AcademyHomeView add .onReceive(NotificationCenter.default.publisher(for: WeeklyPlan.inputsChanged)) { _ in reload() }; reload() itself does not post, so there is no loop. In MeasuredSleepStore.backfill (GymStore.swift) post inputsChanged when a night was saved. After backfill in MainTabView's .active task, read HealthKitManager.shared.sleepHours(), save it for today and post if it changed. The check-in and the next day's backfill overwrite a partial night.
- **First proposal (the fix above wins):** In AcademyHomeView add .onReceive(NotificationCenter.default.publisher(for: WeeklyPlan.inputsChanged)) { _ in reload() }. In MeasuredSleepStore.backfill post inputsChanged after saving when a value changed. On .active also read last night with HealthKitManager.sleepHours() and save it, as the check-in does.

### B108 · "This week" and "Training per week" leave games out

- **Status:** open
- **Package:** 11, Body instead of Twin · **Kind:** bugfix
- **Partly built:** a commit on this branch names it, but it was not confirmed as finished. Look first: `fd2797f`
- **Files:** `app/Shared/Sources/AcademyHomeView.swift`

- **Where:** app/Shared/Sources/AcademyHomeView.swift:373
- **Severity:** annoying
- **Second check:** confirmed
- **Steps:** Play and rate a match and do no other training this week. Open Twin, Strain, "Your training week by week".
- **What happens:** The page says "0 min so far this week". Weeks with games look lighter than they were, also in the "Training per week" change.
- **Expected:** Game minutes count like practice and workouts.
- **Cause:** AcademyHomeView:373 and TwinKnowledgeStore.changes:90 pass only loads and practices to weeklyLoad. gameLoads is a separate field, read only by TwinAnalysis:593. A game the watch recorded is not a session, so it is missing as well.
- **Fix:** Add input.gameLoads to the array passed to TwinTrends.weeklyLoad in AcademyHomeView.reload, and base.gameLoads in TwinKnowledgeStore.changes.

### B117 · "Improvements" also lists things that got worse

- **Status:** in Dominik's corrections, already in this branch, confirm only (`dominik:d34b8da`)
- **Package:** 11, Body instead of Twin · **Kind:** bugfix
- **Files:** `app/Shared/Sources/BodyScoresViews.swift`
- **Note:** tile becomes the row "What changed" with F115/F114

- **Where:** app/Shared/Sources/BodyScoresViews.swift:352
- **Severity:** annoying
- **Second check:** confirmed
- **Steps:** Sleep less or feel less calm over a few weeks, then open Twin and watch the Improvements widget.
- **What happens:** It can show less sleep, a higher resting heart rate or less calm under the title "Improvements".
- **Expected:** Only real improvements, or a neutral title.
- **Cause:** The widget takes the top 5 of all changes by absolute size. TwinChanges.add keeps changes in both directions and TwinChange has no direction flag, so less sleep or less calm can appear under "Improvements".
- **Fix:** Rename the title and the accessibility label to "Biggest changes" and translate the new key.

### CH13 · Änderung 13: Wörter vor Zahlen, eine Seite für Recovery

- **Status:** open
- **Package:** 11, Body instead of Twin · **Kind:** redesign
- **Files:** `app/Shared/Sources/BodyScores.swift`, `app/Shared/Sources/BodyScoresViews.swift`, `app/Shared/Sources/TwinReadings.swift`
- **After:** F067, F074, F287, F297, B222
- **Note:** Detail Short / Full; never Good when clearly worse; "up 40 %" goes (XD02)

Details: search this id or title in [design/changes-de.md](../design/changes-de.md) and [design/canon.md](../design/canon.md).

### CH23 · Änderung 23: Twin wird Body, ATHLE spricht

- **Status:** open
- **Package:** 11, Body instead of Twin · **Kind:** redesign
- **Files:** `app/Shared/Sources/AcademyHomeView.swift`
- **After:** NP01, F069, F073, F285, F286
- **Note:** Only after NP01; "Tell ATHLE" and the one-figure icon can go before

Details: search this id or title in [design/changes-de.md](../design/changes-de.md) and [design/canon.md](../design/canon.md).

### F113 · Evidence page becomes 'How I know this' and drops the statistics tiles

- **Status:** open
- **Package:** 11, Body instead of Twin · **Kind:** redesign
- **Partly built:** a commit on this branch names it, but it was not confirmed as finished. Look first: `fd2797f`
- **Files:** `app/Shared/Sources/TwinStageViews.swift`
- **After:** CH12
- **Same finding:** F181 (closed with this one)
- **Note:** canon name: How ATHLE knows this

**From F113**
- **Screen:** Evidence
- **Problem:** '2 of 2 halves agree' means nothing to athletes. 'This goes with it, it doesn't cause it.' also appears under plain facts such as 'You usually sleep about 8 h', where nothing goes with anything.
- **Solution:** Order: sentence, chart, one plain basis line, a closed fold 'All values', then the row 'Not right?' (Fix a workout / Hide this). Show the cause sentence only on lines that compare two things, including the legs line. The halves check moves into the fold as 'Seen in older and newer weeks'. 'Delete it' becomes 'Hide this', because the line is only hidden and can be shown again.
- **Text before:** Evidence / 14 readings / 2 wk of your data / 2 of 2 halves agree / This goes with it, it doesn't cause it. Read only against your own usual, on this phone. / It's not true for me — delete it
- **Text after:** How I know this / Based on 12 games you rated. / They happen together. That doesn't prove one causes the other. / All values / Not right?
- **Who it hits:** Anyone who taps a line to check it
- **Seen:** code:TwinStageViews.swift (TwinEvidenceView body and basis: 'readings', 'of your data', '2 of 2 halves agree', and the cause sentence on every line). No current screenshot.
- **Effort:** small
- **Effect:** medium
- **Risk:** Low. The full numbers stay in the fold.
- **Moves to:** All values and the halves check: closed fold on the same page
- **Better if:** Fewer people leave the page within two seconds

**From F181**
- **Screen:** Evidence
- **Problem:** It shows the tiles "readings", "of your data" and "2 of 2 halves agree". The sentence "This goes with it, it doesn't cause it." stands under every line, also under a plain usual such as normal sleep, where nothing goes with anything.
- **Solution:** Order: sentence, chart, one line with the count, folded "All values", then "Not right?" with "Fix the workout" (or game) and "Hide this". Show the cause sentence only when two groups are compared. "It's not true for me — delete it" only hides the line, so call it that.
- **Text before:** Evidence / 12 readings / 8 wk of your data / 2 of 2 halves agree / This goes with it, it doesn't cause it. Read only against your own usual, on this phone.
- **Text after:** How I know this / Based on 12 games you rated. / They happen together. That doesn't prove one causes the other. / All values / Not right?
- **Who it hits:** Everyone who taps a line
- **Seen:** code:TwinStageViews.swift:1225,1239,1248-1250; no current screenshot
- **Effort:** small
- **Effect:** medium
- **Risk:** Keep the cause sentence on every comparison, including the leg-recovery line.
- **Moves to:** All raw values stay on the same page, folded. The halves check moves there as "Seen in older and newer weeks".

### F286 · ATHLE does the learning, not 'your twin'

- **Status:** open
- **Package:** 11, Body instead of Twin · **Kind:** copy
- **Partly built:** a commit on this branch names it, but it was not confirmed as finished. Look first: `f9356ec`
- **Files:** `l10n/en.json`, `app/Shared/Sources/AcademyHomeView.swift`, `app/Shared/Sources/HomeView.swift`, `app/Shared/Sources/IntakeInterviewView.swift`, `app/Shared/Sources/SetupFlowView.swift`, `app/Shared/Sources/Guidance.swift`
- **After:** NP01, NP05
- **Note:** names wait for NP01; legal texts for NP05; part of CH23

- **Screen:** Home notices, Body page, evening, onboarding, workout preview, privacy texts
- **Problem:** The app talks about a second character that learns, reads, shapes and writes letters, next to 'ATHLE' and an 'ATHLE Coach'. Three invisible helpers do one job. 'Create my twin' appears on a page that already shows it.
- **Solution:** One voice: ATHLE. Replace the character in all UI texts. The three names for the personal questions (Interview, Campus asks, What you've told Campus) become 'About you'. 'ATHLE Coach' as the sender of reads becomes 'ATHLE', so it can't be confused with the real coach.
- **Text before:** Your twin learned something new: / What does your twin change? / Your twin needs to get to know you. Start with the five-minute interview. [Create my twin] / Delete twin / Picked for you by ATHLE Coach, from your twin
- **Text after:** ATHLE learned something about you: / What changed because of you? / A few questions about you. ATHLE uses your answers. [Start] / Delete what ATHLE knows about me / Picked for you
- **Who it hits:** New users of every age
- **Seen:** code:l10n/en.json (58 different UI texts contain 'twin'); code:SetupFlowView.swift:141, AcademyHomeView.swift:529, HomeView.swift:1647, IntakeInterviewView.swift:273
- **Effort:** medium
- **Effect:** high
- **Risk:** The delete text must still name exactly what is deleted, including the server backup. Needs a pass in all 7 languages.
- **Moves to:** All functions stay on the Body page.
- **Better if:** New users can say in their own words who changes their plan and why.

### F287 · Words before numbers, and never a scale where high is bad

- **Status:** open
- **Package:** 11, Body instead of Twin · **Kind:** redesign
- **Partly built:** a commit on this branch names it, but it was not confirmed as finished. Look first: `33b997d`
- **Files:** `app/Shared/Sources/TwinStageViews.swift`, `app/Shared/Sources/BodyScoresViews.swift`, `app/Shared/Sources/BodyScores.swift`, `app/Shared/Sources/HomeView.swift`
- **After:** CH12
- **Note:** includes: never Good when clearly worse than usual; part of CH13

- **Screen:** Body page (Twin), Home door, score details
- **Problem:** One picture uses four scales: hours, %, 0-10 and 1-4. On the last one, 1 is best and 4 is most tired, so 'Legs 3, Core 1' reads as if the legs were best. 'Strain' is also the word for a muscle injury in ATHLE's own lessons ('After a hamstring strain'). 'Moderate' is used for both Recovery and Strain.
- **Solution:** Put the word large and the number small. Recovery: Good / OK / Low, with '11 %' small beside it. Muscles: Ready / Almost / Recovering / Tired; the words already exist in code, and the 1-4 moves to the detail page for people who want it. Strain becomes 'Training today': Rest / Light / Medium / Hard / Very hard, shown only once something is logged. Under 16 or new to training: words only, numbers on the detail page. Experienced and 16+: word plus number.
- **Text before:** Recovery · low 11 % / Strain · rest 0.0 / Muscle readiness: Legs 3, Core 1, Upper body 1 / '1 is ready for hard work, 4 is just trained hard.'
- **Text after:** Recovery Low · 11 % / Training today: Rest / Muscles: Legs Recovering, Core Ready, Upper body Ready / 'Which muscles are ready, and which need rest.'
- **Who it hits:** Everyone; under 16 and beginners most
- **Seen:** screenshot:screenshot fresh/demo-home/021-today-open-Twin.jpeg; code:BodyScoresViews.swift:211-250; code:BodyScores.swift:43-47,124-130,157-175; code:TwinStageViews.swift:370-371,438
- **Effort:** medium
- **Effect:** high
- **Risk:** Home, Watch, widgets and the score lesson must change at the same time. The calculation stays the same.
- **Moves to:** The 1-4 values and the 0-10 number live on the detail page behind a tap.
- **Better if:** Shown the card, 9 of 10 athletes correctly say whether the legs are fresh or tired.

### F290 · Explain only seven words, at the word, in the reader's level

- **Status:** open
- **Package:** 11, Body instead of Twin · **Kind:** redesign
- **Files:** `app/Shared/Sources/TwinStageViews.swift`, `app/Shared/Sources/BodyScoresViews.swift`, `app/Shared/Sources/LiveSessionView.swift`, `app/Shared/Sources/Guidance.swift`
- **After:** CH12

- **Screen:** Body page, workout, lessons, Help
- **Problem:** Hard words are explained in a tour before anyone has seen them, or not at all. HRV is on a first-page tile with 'ms' and no explanation. Everyone gets the same level.
- **Solution:** Words with help: Recovery, Training today, Muscles, HRV, Resting pulse, normal for you, Main lift. A thin dotted underline shows the first 3 times. A tap opens a one-line bubble at the word with [More] to the lesson. Level: 13-15 or new to training = simple, 16-17 = normal, 18+ = expert; Me → Settings → 'Words: Simple / Normal / Expert' overrides it. Titles are the same at every level. Help gets a searchable 'Words' list. All one-liners are in the notes file.
- **Text before:** HRV 60 ms · usual 62
- **Text after:** HRV · normal for you. Tap, 13-15: 'The tiny time gaps between heartbeats. Your watch measures it.' 16-18: 'How much the gaps between heartbeats change. Only compare it with yourself.' College: 'Beat-to-beat variation in ms. Compare the trend with your own, never with others.'
- **Who it hits:** All; the level depends on age and training experience
- **Seen:** code:Guidance.swift:113-140 (the tour explains Recovery, Strain and 'your own usual' in advance); screenshot:screenshot iPhone109ProMax-campus.png ('Your HRV is under your usual and your resting heart is up.')
- **Effort:** medium
- **Effect:** medium
- **Risk:** About 20 one-liners × 3 levels × 7 languages to keep up. Hence the limit of seven words with help in the UI.
- **Moves to:** The tour's explanations move to the word itself and to Me → Help → Words.
- **Better if:** Bubbles are opened in week 1 and rarely later.

### F292 · Plain names for lists, logs and pages

- **Status:** open
- **Package:** 11, Body instead of Twin · **Kind:** copy
- **Files:** `app/Shared/Sources/AcademyHomeView.swift`, `app/Shared/Sources/CampusView.swift`, `app/Shared/Sources/CampusPage.swift`, `app/Shared/Sources/BriefingReaderView.swift`, `app/Shared/Sources/ProgressModels.swift`, `app/Shared/Sources/StrugglesView.swift`, `app/Shared/Sources/WorkoutTabView.swift`

- **Screen:** Body page, Learn, Me, practice log, Workout
- **Problem:** The most personal page is called 'Extra information', which people skip. 'Read recommended' is not good English. 'Mental' is also an insult among teens. 'Performances', 'Development Goals' and 'Detailed Log' are office words.
- **Solution:** Rename in one pass and keep the old names as search words.
- **Text before:** Extra information · Read recommended · Mental · Mental skills · Pathways · Briefing · Performances · How is your mind evolving? · My Development Goals · Quick Log / Detailed Log · Edit week · Training calendar · Reflection · Train as planned instead
- **Text after:** What ATHLE knows about you · Picked for you · Mind · Mind exercises · Step by step · Long read · Records & tests · Head · My goals · Quick / In detail · Change this week · Calendar · How was today? · Do the full workout
- **Who it hits:** All, mostly under 18
- **Seen:** screenshot:screenshot fresh/demo-home/022-today-open-Twin-scroll1.jpeg ('Extra information'); screenshot:screenshot iPhone109ProMax-campus.png ('Read recommended', 'Mental'); code: the lines listed under file
- **Effort:** small
- **Effect:** medium
- **Risk:** Help, the tour, What's new and Siri phrases must use the same words on the same day.
- **Moves to:** No page moves.
- **Better if:** More new users open 'What ATHLE knows about you' in week 1 than open 'Extra information' today.

### F310 · Give explanations a short and an exact version

- **Status:** open
- **Package:** 11, Body instead of Twin · **Kind:** redesign
- **Files:** `app/Shared/Sources/BodyScoresViews.swift`, `app/Shared/Sources/PlanExplanation.swift`
- **After:** CH12

- **Screen:** Recovery detail, plan reasons, Twin details, Health pages
- **Problem:** A 13-year-old beginner and a college athlete get the same paragraph with percentages and limits. The Recovery page explains itself in about 50 words of grey text.
- **Solution:** Short version by default. The exact version shows directly only for 18+ with trained experience; everyone else opens it with "More". Helper lines under familiar controls vanish after the third showing and stay under (i). Under 16: no percentages or units in explanations.
- **Text before:** Your recovery compares this morning with your own usual: heart rate variability, resting heart, last night's sleep and your check-in. 67 % and up is recovered, 34–66 % moderate, 33 % and under low. It describes your body; your plan still decides from everything ATHLE knows, and pain always goes its own way.
- **Text after:** Low this morning. Your heart readings are not at your normal. [More]
- **Who it hits:** Under 16 and beginners; experienced athletes who want the numbers
- **Seen:** screenshot:shots/fresh/demo-twin/037-academy-open-Recovery---low--11----1-of-10.jpeg
- **Effort:** medium
- **Effect:** medium
- **Risk:** Two versions mean more to translate. Start with the 10 most seen explanations.
- **Moves to:** The full paragraph lives behind "More" on the same page.
- **Better if:** Second-level Twin pages show under 60 words at first sight (Recovery now 98).

### K11 · K11: Eine Seite "What changed", nichts wechselt; "What ATHLE knows about you"; "How ATHLE knows this"

- **Status:** open
- **Package:** 11, Body instead of Twin · **Kind:** redesign
- **Partly built:** a commit on this branch names it, but it was not confirmed as finished. Look first: `fd2797f`
- **Files:** `app/Shared/Sources/TwinStageViews.swift`, `app/Shared/Sources/AcademyHomeView.swift`
- **After:** F114, F115, F069, F113

Details: search this id or title in [design/changes-de.md](../design/changes-de.md) and [design/canon.md](../design/canon.md).

### N058 · HRV is called under the usual while the Twin tile shows it almost at the usual

- **Status:** open
- **Package:** 11, Body instead of Twin · **Kind:** bugfix
- **Files:** `app/Shared/Sources/TwinStageViews.swift`, `app/Shared/Sources/BodyScoresViews.swift`

- **Problem:** An athlete comparing the two sees 60 against 62 and cannot tell why this counts as low or why Recovery is 11 %.
- **Fix:** Show the value behind the sentence, or use the same time window in both places.
- **Seen:** demo-home/014: 'Your HRV is under your usual and your resting heart is up.' demo-home/022: 'HRV 60 ms · usual 62'. The two may use different time windows; I did not check that.
- **Severity:** minor

### F340 · One 'Strength and tests' page instead of three lists

- **Status:** open
- **Package:** 12, the rest · **Kind:** redesign
- **Partly built:** a commit on this branch names it, but it was not confirmed as finished. Look first: `fd2797f`
- **Files:** `app/Shared/Sources/AcademyHomeView.swift`, `app/Shared/Sources/ExerciseProgressViews.swift`, `app/Shared/Sources/PerformanceViews.swift`, `app/Shared/Sources/TwinAnalysis.swift`
- **After:** CH04

- **Screen:** Performances, Tests, Exercise progress
- **Problem:** A squat best can sit in Performances and again in Exercise progress; a jump sits in Performances and Tests. Two texts send people to places that no longer exist. 'Performances' sounds like concerts.
- **Solution:** One list, one row per lift, test or own entry: name, best, change in 6 weeks, small line. Below it: Test yourself, Add a result, Every exercise (Pro, as today). It becomes the Strength part of 'Your changes' in the Twin proposal. Correct the two dead directions.
- **Text before:** Performances / Add your first performance / Your best lifts and tests appear here by themselves as you log them. Add anything else - a bench press from your school gym, a 5 km run, a beep test. / Tests / Exercise progress
- **Text after:** Records / Squat 60 kg · +5 kg in 6 weeks / Jump 42 cm · +4 cm / Test yourself > / Add a result > / Every exercise >. Empty: Your best lifts show up here by themselves. [Test yourself] [Add a result]
- **Who it hits:** Anyone asking 'am I getting better?'
- **Seen:** code:AcademyHomeView.swift:906-970, ExerciseProgressViews.swift:41-100, PerformanceViews.swift:15-20 ('From your tests in Progress.'), TwinAnalysis.swift:483 ('Academy → Performances → Tests')
- **Effort:** medium
- **Effect:** medium
- **Risk:** Must ship together with the Twin page change. The Pro gate on Every exercise stays unchanged.
- **Moves to:** Twin > Your changes > Strength; tests also in search and Workout > Train something else
- **Better if:** Records reached in 3 taps or fewer instead of 5
