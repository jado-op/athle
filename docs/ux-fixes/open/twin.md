# Open: Twin knowledge (9)

Sorted by package (0 first). Line numbers are from master `a17ef04`; on this branch search for the name.
Also read [hooks/twin.md](../hooks/twin.md).

### F316 · First-week card on Home, never with zeros

- **Status:** open
- **Package:** 8, setup in 7 pages · **Kind:** redesign
- **Partly built:** a commit on this branch names it, but it was not confirmed as finished. Look first: `f49d368`, `33372f4`
- **Files:** `app/Shared/Sources/TwinKnowledgeStore.swift`, `app/Shared/Sources/TwinKnowledgeView.swift`, `app/Shared/Sources/AcademyHomeView.swift`, `app/Shared/Sources/HomeView.swift`
- **After:** CH03, CH05, CH09

- **Screen:** Home notice slot (today: Twin > Extra information)
- **Problem:** The one reward of the first week is a letter behind a row called "Extra information". It can read "Your first week: 0 check-ins and 0 workouts.", and it disappears after day 13 whether or not it was read.
- **Solution:** Show it once on Home at the first visit from day 7 to day 21. List only counts above zero, and add one fact: the first known line, or a true "nearly there". If everything is zero, show no card and make no comment. Afterwards it stays at the top of What I know about you until closed.
- **Text before:** "Your first week: what I learned about you" / "Your first week: 3 check-ins and 0 workouts." / "Nothing for sure yet — the closest ones are below." / "Still unsure: …"
- **Text after:** "Your first week" / "5 check-ins · 2 workouts · 2 practices" / "Two more nights and I know your usual sleep." / [See more]
- **Who it hits:** New athletes in their second week
- **Seen:** code:TwinKnowledgeStore.swift:234-254 (days 7-13 only; check-ins and workouts are always listed, even at 0); code:AcademyHomeView.swift:779-807 (a 6 pt dot on "Extra information" is the only sign); code:TwinKnowledgeView.swift:341-380.
- **Effort:** small
- **Effect:** medium
- **Risk:** It is one more notice on Home, so it needs the one-at-a-time rule. It must stay private and never appear on the Lock Screen.
- **Moves to:** After closing: Twin > What I know about you, at the top.
- **Better if:** Most athletes who are active on day 7 open it. No card ever contains a zero.

### N077 · A practice with an effort rating is counted as '0 of 6 rated practices'

- **Status:** open
- **Package:** 10, Campus and evening · **Kind:** bugfix
- **Partly built:** a commit on this branch names it, but it was not confirmed as finished. Look first: `fdbc00f`
- **Files:** `app/Shared/Sources/TwinKnowledge.swift`, `app/Shared/Sources/ProgressModels.swift`

- **Problem:** The app shows a rating and claims there is none. Presumably only the evening's 0-10 effort counts and not the practice log's 1-5 effort (cause not verified). The row also has no button saying how to fill it.
- **Fix:** Use one effort scale for practices and count both entries, or say 'rate the effort in the evening reflection' with a button.
- **Seen:** demo-workout/056-workout-open-Monday--Practice-Shooting--Tactics---120-min---.jpeg: Monday's practice says 'effort 3/5, went 4/5'. demo-twin/055-academy-open-Extra-information-scroll1.jpeg: 'How hard your practices usually are - 0 of 6 rated practices so far'.
- **Severity:** annoying

### B126 · Recovery says "Learning" and "14 of 14 nights" at the same time

- **Status:** open
- **Package:** 11, Body instead of Twin · **Kind:** bugfix
- **Partly built:** a commit on this branch names it, but it was not confirmed as finished. Look first: `fdbc00f`
- **Files:** `app/Shared/Sources/TwinReadings.swift`

- **Where:** app/Shared/Sources/TwinReadings.swift:209
- **Severity:** minor
- **Second check:** confirmed
- **Steps:** Wear a watch for a month, take three to four weeks off, then wear it again for a few days. Open Twin, Recovery, "Resting heart over time".
- **What happens:** It says the watch is still learning and needs 14 nights, with "14 of 14 nights" collected. If the device only provides HRV, it stays at "0 of 14 nights".
- **Expected:** The count matches the nights that really count.
- **Cause:** Learning means neither usual exists, and each needs 14 values in the 28 days before. The progress is min(series.count, 14) over 91 days of resting heart only. After weeks without the watch it reads 14 of 14, and with an HRV-only device it stays at 0.
- **Fix:** Count only points in the 28-day window that HeartSignals.usual reads, and use the larger of the resting-heart and HRV counts. Apply it to learning and progress (lines 209-210).

### B128 · The letter tells you to tap a line that is not below

- **Status:** open
- **Package:** 11, Body instead of Twin · **Kind:** bugfix
- **Partly built:** a commit on this branch names it, but it was not confirmed as finished. Look first: `33372f4`
- **Files:** `app/Shared/Sources/TwinKnowledgeView.swift`

- **Where:** app/Shared/Sources/TwinKnowledgeView.swift:381
- **Severity:** minor
- **Second check:** confirmed
- **Steps:** Open the monthly or first-week letter in a week when a newly learned line leads the Twin page.
- **What happens:** "Anything wrong? Tap ⋯ on that line below." The leading line is not in the list below, others are hidden behind "See all", and the text also appears when the letter lists no lines.
- **Expected:** Every line the letter names can be corrected where the letter says.
- **Cause:** TwinLetterCard shows the hint unconditionally, also when learned is empty. portrait removes the hero's line (heroLine.lineID), and trimmed(limit: 3) hides the rest until "See all".
- **Fix:** Show the hint only when letter.learned is not empty, and put the LineMenu directly on each learned line in the letter.

### B142 · Tapping an earlier answer opens a different interview question

- **Status:** open
- **Package:** 11, Body instead of Twin · **Kind:** bugfix
- **Partly built:** a commit on this branch names it, but it was not confirmed as finished. Look first: `33372f4`
- **Files:** `app/Shared/Sources/IntakeInterviewView.swift`
- **Same finding:** F328 (closed with this one)

**From B142**
- **Where:** app/Shared/Sources/IntakeInterviewView.swift:77
- **Severity:** annoying
- **Second check:** confirmed
- **Steps:** Answer a few Campus questions without finishing all of them. Come back to Campus, scroll to "What you've told Campus" and tap the first answer to change it.
- **What happens:** The interview opens on the next unanswered question instead of the tapped one.
- **Expected:** It opens on the tapped question.
- **Cause:** In load(), startAt is read only when intakeDoneAt is set. The draft branch uses draft.questionID, which CampusAsksSection.answer sets to the next unanswered question. AcademyHomeView clears interviewStart for its normal entry, so preferring startAt is safe.
- **Fix:** Line 81: index = (startAt ?? draft.questionID).flatMap { id in questions.firstIndex { $0.id == id } } ?? 0.

**From F328**
- **Screen:** Campus > What you've told Campus
- **Problem:** Tapping 'Under pressure', 'After a mistake' or 'Confidence comes from' opens question 1 about what drives you. People think they are changing one answer and are shown another.
- **Solution:** Present the cover with the tapped question as its item (fullScreenCover(item:)), show only that question, no '1 of 9', and one button 'Save'. Check the same pattern in AcademyHomeView.swift:257.
- **Text before:** Tap 'Under pressure' -> '1 of 9 · Driven by. On a hard day, what keeps you going?'
- **Text after:** Tap 'Under pressure' -> that question alone, current answer ticked, [Save]
- **Who it hits:** Anyone who wants to correct an answer
- **Seen:** screenshot:shots/fresh/demo-campus-me/083 (085 and 087 are byte-identical to 081: '1 of 9 · Driven by'); code:CampusPage.swift:42,77-79,190-192 (cause inferred, not run)
- **Effort:** small
- **Effect:** medium
- **Risk:** Low.
- **Better if:** Each row opens its own question

### F109 · Interview: 3 questions that are used at once, not 9 that mostly are not

- **Status:** open
- **Package:** 11, Body instead of Twin · **Kind:** redesign
- **Partly built:** a commit on this branch names it, but it was not confirmed as finished. Look first: `33372f4`
- **Files:** `app/Shared/Sources/IntakeInterviewView.swift`, `app/Shared/Sources/TwinAnalysis.swift`, `app/Shared/Sources/TwinInputBuilder.swift`, `app/Shared/Sources/AcademyStore.swift`, `app/Shared/Sources/CampusPage.swift`
- **After:** CH12
- **Same finding:** F179 (closed with this one)

**From F109**
- **Screen:** Interview (Create my twin)
- **Problem:** The app asks for five minutes and says answers 'shape your twin and what Campus suggests', but six of nine answers only get listed back. Answers have no effect until the last question. Someone who skips everything can still read 'Start with the five-minute interview.' with no button. The injury question changes nothing in the plan, which a teenager may wrongly rely on.
- **Solution:** Remove the intro page and open on the first question, with one quiet line above it. Round 1 is pressure, mistake, confidence. The end screen shows what the answers did. The other questions come one at a time in Campus, or through 'Answer more' in What I know about you. The engine reads saved answers merged with the draft. 'Done' needs at least one answer; skipping everything counts as 'Not now' and keeps the button. Stop asking the sleep question once 14 nights are known. Show the injury question only with the line that sends current pain to the check-in.
- **Text before:** Interview / Let your twin get to know you. How you think — not what you lift. / Your data shows what you do. These questions are about how you think: what drives you, what pressure does to you, how you deal with mistakes. There are no right answers — the honest one is the useful one. / 9 questions · about five minutes / Only you can see your answers. Stop any time — they're kept.
- **Text after:** No right or wrong. Only you see this. / 1 of 3 / After you make a mistake in a game, you… [answers] / End: Got it. Your first read: After a mistake. [Read] [Done] / Injury hint: This is a note for you. If something hurts now, tell us in the check-in.
- **Who it hits:** Every new user, most of all 13-15 year olds and anyone who stops half-way
- **Seen:** code:TwinAnalysis.swift:523,551 (only mistake, pressure and confidence are read); code:TwinInputBuilder.swift:69 (passes state.intake, not the draft); code:AcademyStore.swift:33-42 (skipping everything still sets intakeDoneAt); code:CampusPage.swift:145; screenshot:screenshot all/iPhone109ProMax-academy-interview.png (older build, says '1 of 10'; the content now asks 9)
- **Effort:** medium
- **Effect:** high
- **Risk:** Fewer answers early, so Campus's 'What you've told Campus' fills more slowly. If no reading matches the answers, the end screen must say only 'Got it.'
- **Moves to:** The other six questions: one at a time in Campus ('Campus asks') and 'Answer more' in What I know about you
- **Better if:** Most people who start finish the 3 questions; the first insight from the interview appears the same day

**From F179**
- **Screen:** Interview (first time)
- **Problem:** An intro page with a paragraph, then nine questions, "about five minutes". Six answers change nothing in the analysis, and nothing is used until the last question. Skipping everything marks the interview as done; the hero then says "Start with the five-minute interview." with no button. The injury answer changes nothing in the plan, although an athlete will expect it to.
- **Solution:** No intro page. The first question opens at once with one quiet line. Round 1 is pressure, mistake, confidence, and ends with what it led to. The other questions come one at a time in Campus or via "Answer more". The analysis reads finished and unfinished answers together. Skipping everything counts as "Not now" and the button stays. On the injury question add: "This is a note for you. If something hurts now, say so in your check-in."
- **Text before:** Let your twin get to know you. How you think — not what you lift. / Your data shows what you do. These questions are about how you think: what drives you, what pressure does to you, how you deal with mistakes. There are no right answers — the honest one is the useful one. / 9 questions · about five minutes
- **Text after:** 1 of 3 / In a big moment of a game, you usually… / No right or wrong. Only you see this. End: "Got it." + "Picked for you: After a mistake" [Read] [Done]
- **Who it hits:** New users; younger athletes tire first
- **Seen:** code:TwinAnalysis.swift:523,551 (only mistake, pressure and confidence are read); code:TwinInputBuilder.swift:69 (the draft is not read); screenshot:screenshot all/iPhone109ProMax-academy-interview.png (older build, still 10 questions)
- **Effort:** medium
- **Effect:** high
- **Risk:** Existing finished interviews and drafts must keep working. The end card may only name a briefing the engine really assigned.
- **Moves to:** The other six questions: Campus ("Campus asks", already exists) and "Answer more" in What I know about you
- **Better if:** Most people who start finish round 1

### F112 · One line = one short sentence, the proof one tap away

- **Status:** open
- **Package:** 11, Body instead of Twin · **Kind:** redesign
- **Partly built:** a commit on this branch names it, but it was not confirmed as finished. Look first: `33372f4`, `fdbc00f`
- **Files:** `app/Shared/Sources/TwinKnowledge.swift`, `app/Shared/Sources/TwinKnowledgeView.swift`
- **After:** CH12
- **Same finding:** F180 (closed with this one)

**From F112**
- **Screen:** What I know about you
- **Problem:** Each line carries a long sentence, a statistics note, a menu and sometimes a fold and a reading card. Words like 'median', 'heart rate variability' and 'Emerging' lose a 13-year-old.
- **Solution:** Each row is an icon, one sentence of about 12 words and a chevron. The basis, exact counts and correction menu move to the detail page. Lines that change the plan carry the tag 'In your plan'. Labels become 'Seen often', 'Early sign' and 'Going well'. The HRV line leaves this list and stays in Recovery and health data. Pain lines keep their full text and stay first. Performance-stage athletes see the basis line by default; others turn it on with 'Show numbers' in How it works.
- **Text before:** After your hardest leg days your legs usually feel normal again on day 4, not day 3 (5 of 6 times). Your plan gives them that extra day. | Your 5 best-rated games so far all came after two nights of 8 h or more sleep. Your other games averaged 7 h 10 min. | You usually fall asleep around 22:40; a usual night is about 45 minutes either side of that.
- **Text after:** Your legs need 4 days after a hard leg day. (In your plan) | Your best games came after two nights of 8 h or more. | You usually fall asleep around 22:40.
- **Who it hits:** Under 16s, newcomers, anyone reading quickly
- **Seen:** code:TwinKnowledge.swift:374,540,556,586,628,831; code:TwinKnowledgeView.swift (basis line, menu, 'The numbers', labels 'Strong pattern' and 'Emerging')
- **Effort:** medium
- **Effect:** high
- **Risk:** Short sentences sound more certain. The detail page must keep the counts and the 'doesn't prove' line. All languages need new translations.
- **Moves to:** Basis, counts and the correction menu: the detail page 'How I know this'
- **Better if:** In a hallway test a 13-year-old can repeat what a line means after one read

**From F180**
- **Screen:** What I know about you, list
- **Problem:** Every line is a full paragraph with counts and qualifications, plus a basis and a menu. Several in a row read like a report. A 13-year-old will not know "heart rate variability".
- **Solution:** Each row: small icon, one sentence of at most about 12 words, chevron. Counts, basis and "Not right?" move to the detail page. Tag "In your plan" where it steers the plan. Pain lines keep their full text and come first. The usual HRV value leaves this list and stays in Recovery and health data. Experienced athletes (performance stage) see the basis under the line by default; one switch "Show numbers" in How it works.
- **Text before:** After your hardest leg days your legs usually feel normal again on day 4, not day 3 (5 of 6 times). Your plan gives them that extra day.
- **Text after:** Your legs need 4 days after a hard leg day. [In your plan] More: "Your best games came after two nights of 8 h or more." / "You usually fall asleep around 22:40." / "Practice feels worse after a short night."
- **Who it hits:** Under 16s, anyone new to training
- **Seen:** code:AcademyHomeView.swift:628-647 and TwinKnowledge.swift; no current screenshot of this list exists
- **Effort:** medium
- **Effect:** high
- **Risk:** The short version must not claim more than the rule. Each needs its own sentence in the engine, not cut text, and translation into six languages.
- **Moves to:** Counts, basis and the correction menu: the detail page "How I know this"
- **Better if:** A tester can repeat one fact about themselves after 5 seconds

### F119 · Letters: three lines, and never a pointer to something that isn't there

- **Status:** open
- **Package:** 11, Body instead of Twin · **Kind:** redesign
- **Partly built:** a commit on this branch names it, but it was not confirmed as finished. Look first: `f49d368`, `33372f4`
- **Files:** `app/Shared/Sources/TwinKnowledgeView.swift`, `app/Shared/Sources/TwinKnowledgeStore.swift`, `app/Shared/Sources/AcademyHomeView.swift`
- **After:** CH12
- **Same finding:** F187 (closed with this one)

**From F119**
- **Screen:** First-week and monthly letter
- **Problem:** The letter says to tap the menu 'on that line below', but that line may be hidden behind 'See all' or missing from the list. The first-week letter repeats its own title and vanishes on day 14. With nothing learned it still talks at length.
- **Solution:** Counts, up to two short lines that each open 'How I know this' (where 'Not right?' lives), and one next item. Button 'Done'. No monthly letter when nothing was learned. Show the first-week letter on the first Twin visit between day 7 and day 21.
- **Text before:** Your first week: what I learned about you / Your first week: 3 check-ins, 2 workouts and 1 practice. / Nothing for sure yet — the closest ones are below. / Still unsure: how much you usually sleep; … / Anything wrong? Tap ⋯ on that line below.
- **Text after:** Your first week / 3 check-ins · 2 workouts · 1 practice / You usually sleep about 8 h. > / Next: how your legs recover, 1 of 4 leg days / [Done]
- **Who it hits:** Users in week 2 and at the start of a month
- **Seen:** code:TwinKnowledgeView.swift:381; code:AcademyHomeView.swift portrait (the leading line is removed from the list; only 3 entries show); code:TwinKnowledgeStore.swift:236-253 (shown only on days 7-13). No screenshot.
- **Effort:** small
- **Effect:** medium
- **Risk:** Low. The counts must stay neutral, with no comment on low numbers.
- **Moves to:** Corrections: 'Not right?' on How I know this
- **Better if:** The letter is closed with Done after opening a line, not ignored

**From F187**
- **Screen:** First-week and monthly letter
- **Problem:** The first letter exists only on days 7-13, so whoever opens the Twin on day 14 never gets it. It says "Your first week" twice, may announce that nothing was learned, and ends with "Tap ⋯ on that line below" although that line may be hidden behind "See all" or shown only in the hero.
- **Solution:** Show it on the first Twin visit from day 7, up to day 21. Counts, at most two short lines (tap opens How I know this, where the correction is), what comes next, Done. No monthly letter when nothing was learned.
- **Text before:** Your first week: 3 check-ins, 2 workouts and 1 practice. / Nothing for sure yet — the closest ones are below. / Still unsure: … / Anything wrong? Tap ⋯ on that line below.
- **Text after:** Your first week / 3 check-ins · 2 workouts · 1 practice / Next: how much you sleep, 7 of 14 nights / [Done]
- **Who it hits:** New users at the end of week 1
- **Seen:** code:TwinKnowledgeView.swift:362-381 and TwinKnowledgeStore.swift:242,250; no screenshot
- **Effort:** small
- **Effect:** medium
- **Risk:** If the counts are all zero, show no letter rather than a row of zeros, which would feel like guilt.

### K8 · K8: Erst drei Fragen zur Person, Karte zur ersten Woche auf Home

- **Status:** open
- **Package:** 11, Body instead of Twin · **Kind:** redesign
- **Partly built:** a commit on this branch names it, but it was not confirmed as finished. Look first: `33372f4`
- **Files:** `app/Shared/Sources/IntakeInterviewView.swift`, `app/Shared/Sources/CampusPage.swift`, `app/Shared/Sources/HomeView.swift`
- **After:** F109, F219, F316

Details: search this id or title in [design/changes-de.md](../design/changes-de.md) and [design/canon.md](../design/canon.md).
