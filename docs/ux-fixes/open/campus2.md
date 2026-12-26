# Open: Campus (25)

Sorted by package (0 first). Line numbers are from master `a17ef04`; on this branch search for the name.

### CH21 · Änderung 21: Campus: eine Lektion zuerst, Antwort im ersten Satz

- **Status:** started: the code exists, continue it on the branch, don't write it again (`fix/campus2`)
- **Package:** 10, Campus and evening · **Kind:** redesign
- **Files:** `app/Shared/Sources/CampusPage.swift`, `app/Shared/Sources/CampusReader.swift`
- **After:** NP07, F220, F217, F218, F219, F221, B131, B132, B135, N011
- **Note:** Page first, 91 lessons after NP07; nothing deleted, safety text always open

Details: search this id or title in [design/changes-de.md](../design/changes-de.md) and [design/canon.md](../design/canon.md).

### DEC15 · Entscheidung 15: Campus zeigt zuerst eine Lektion, mit der Antwort vorn

- **Status:** open
- **Package:** 10, Campus and evening · **Kind:** redesign
- **After:** CH21, F202, NP07
- **Note:** Long reads start with three steps; Nutrition tile when a lesson opens

Details: search this id or title in [design/changes-de.md](../design/changes-de.md) and [design/canon.md](../design/canon.md).

### F200 · Research: one plain sentence first, statistics behind 'How do we know?'

- **Status:** started: the code exists, continue it on the branch, don't write it again (`fix/campus2`)
- **Package:** 10, Campus and evening · **Kind:** redesign
- **Files:** `app/Shared/Sources/CampusReader.swift`
- **After:** CH09

- **Screen:** Lesson reader, research block
- **Problem:** The hardest text in the lesson is always open, and the plain sentence sits below it in grey. The code comment promises the plain line first; the screen does the opposite. 18 interval charts need a statistics course.
- **Solution:** Show only the plain sentence in normal ink, then the button 'How do we know?'. It opens the current text, who was studied, the limits, any interval chart and the source. Write the 6 missing plain lines. Simple pictures (flow, columns, circles, pitch) stay visible.
- **Text before:** Across 103 studies, stopping resistance training lowered maximal force (standardised mean difference −0.46, 95 % confidence interval −0.54 to −0.37), and longer breaks cost more. [grey] Strength fades when training stops, and longer breaks cost more.
- **Text after:** Strength fades when you stop training. Longer breaks cost more. [How do we know?]
- **Who it hits:** Ages 13-17; anyone without a science background
- **Seen:** code:app/Shared/Sources/CampusReader.swift CREvidenceBlockView; code:content/src/campus (lesson 'adaptation'); count: 109 of 115 research blocks have a plain line, 19 of 91 lessons show terms like 'standardised mean difference' or 'Hedges' g'; research text about grade 11 against about 6.5 for explanations
- **Effort:** small
- **Effect:** high
- **Risk:** The plain line must keep limits that change its meaning, such as 'in adults' or 'in one small study'.
- **Moves to:** Statistics, study group, limits and interval charts: behind 'How do we know?' in the same place
- **Better if:** The research block fits in about 3 lines; people still open the details sometimes

### F201 · A clear ending: takeaway, one next step, Done, and a true close message

- **Status:** started: the code exists, continue it on the branch, don't write it again (`fix/campus2`)
- **Package:** 10, Campus and evening · **Kind:** redesign
- **Files:** `app/Shared/Sources/CampusReader.swift`
- **After:** CH09

- **Screen:** Lesson reader, end and close button
- **Problem:** X always asks, even on the last line, and says 'It counts as learned when you reach the end.' That is not true: scroll to the end and tap X, and it does not count. After Done comes a long list of citations, so the page never feels finished.
- **Solution:** Last card: 'Keep this' with the closing line large, one 'Next' row (a second suggestion under 'More'), and Done pinned at the bottom. Reaching this card marks the lesson learned. X on the last card closes without asking; on card 1 it also just closes; in between it saves the place. One row 'Sources (4)' opens a sheet with all citations and the review note.
- **Text before:** Close this lesson? / It counts as learned when you reach the end. / Close / Keep reading
- **Text after:** Keep this / Train, recover, come back. The coming back is where it adds up. / Next: When to add weight · 2 min / Done / Sources (4). Leaving midway: no dialog; the Campus card then says 'Continue · card 3 of 6'.
- **Who it hits:** Everyone who finishes a lesson
- **Seen:** code:app/Shared/Sources/CampusReader.swift:51-58 (dialog text), :99-150 (onFinish only from Done, a Read next row or the twin row), :29-32 (sources after Done)
- **Effort:** medium
- **Effect:** high
- **Risk:** Marking on arrival changes when the free daily allowance is used; count it once, on the same event.
- **Moves to:** Citations and 'Not yet reviewed by an outside expert': 'Sources' row on the last card
- **Better if:** No finished lesson stays unread in the list

### F202 · Briefings start with the short version and this week's steps

- **Status:** open
- **Package:** 10, Campus and evening · **Kind:** redesign
- **Files:** `app/Shared/Sources/BriefingReaderView.swift`, `content/src/academy/briefings/sleep-before-games.js`
- **After:** CH09

- **Screen:** Briefing reader
- **Problem:** Someone sees a 9-minute wall of serif text. The part that helps, five steps for the week, comes after three and a half chapters. Most new users will never reach it.
- **Solution:** Screen 1: title, three sentences, 'This week' with the first three steps, button 'Got it'. Below: 'Read the full story' with the four chapter titles as rows; a tap opens one chapter with 'Next chapter' at its end. 'Got it' marks it read. Athletes 18+ who have finished a briefing before get chapter 1 already open.
- **Text before:** Sleep before the big night / Why the night before a match is the one you lose most often — and what the best-prepared athletes do about it. / 9 min read · 4 chapters / Chapter 1 …
- **Text after:** Sleep before the big night / Bad sleep before a match is normal. One short night rarely ruins a game. What helps is good sleep all week. / This week: 1 Same bedtime every night. 2 Three nights before, go to bed 30 minutes earlier. 3 Phone away from the bed, bag packed, lights low. / Got it / Read the full story · 9 min
- **Who it hits:** New users, ages 13-15, and anyone opening it from Campus out of curiosity
- **Seen:** code:app/Shared/Sources/BriefingReaderView.swift:22-34, 175-205; content count: 6 briefings, 1,766-1,899 words, 4 chapters each; code:content/src/academy/briefings/sleep-before-games.js (steps in the last chapter)
- **Effort:** medium
- **Effect:** high
- **Risk:** Each short version must be drawn from the reviewed text; the advice 'talk to a parent, coach or doctor' must stay on screen 1 as one line.
- **Moves to:** Full chapters: 'Read the full story' on the same page; the other steps under 'All 5 steps'
- **Better if:** More briefings opened to the steps and marked read

### F203 · Briefings refer to a chart that newcomers don't have

- **Status:** open
- **Package:** 10, Campus and evening · **Kind:** redesign
- **Files:** `app/Shared/Sources/BriefingReaderView.swift`, `app/Shared/Sources/CampusPage.swift`, `content/src/academy/briefings/sleep-before-games.js`, `content/src/academy/briefings/recovery-after-games.js`
- **After:** CH09

- **Screen:** Briefing reader
- **Problem:** From 'Long reads' any briefing opens without the athlete's own data. The chart silently disappears, but the text still says 'Look at the pattern in your own nights above.' It looks broken or invented.
- **Solution:** Add a second text for 'no data yet' to the paragraph after each 'yourData' block, and show a small quiet tile in the chart's place saying what would fill it. The athlete's own version appears once the data exists.
- **Text before:** Look at the pattern in your own nights above. If the bars dip on the evenings before matches, you are in very common company.
- **Text after:** [Tile] Your nights will show here after a few check-ins. / Many athletes sleep less the night before a match. If you do too, that is normal.
- **Who it hits:** Every new user without data
- **Seen:** code:app/Shared/Sources/BriefingReaderView.swift (case .yourData draws only with insight evidence); code:app/Shared/Sources/CampusPage.swift:259 (insight can be nil); code:content/src/academy/briefings/sleep-before-games.js and recovery-after-games.js
- **Effort:** small
- **Effect:** medium
- **Risk:** Low. Say 'many athletes' only where the briefing's source supports it.
- **Better if:** No text mentions a chart that isn't on screen

### F204 · Lesson depth follows age, and the athlete can change it

- **Status:** started: the code exists, continue it on the branch, don't write it again (`fix/campus2`)
- **Package:** 10, Campus and evening · **Kind:** redesign
- **Files:** `app/Shared/Sources/CampusReader.swift`
- **After:** CH09
- **Note:** canon: depth follows Detail Short / Full, not age

- **Screen:** Lesson reader
- **Problem:** A 13-year-old and a college senior get the same page. It is too much for one, and the short cards alone would be too little for the other.
- **Solution:** Two depths of the same lesson, never different facts. Short (default under 18, and for everyone's first 3 lessons): the cards. Full (default from 18 after 3 finished lessons): the same cards with 'How do we know?' already open. A switch 'Short / Full' sits in the lesson's ... menu and is remembered. After 3 'How do we know?' taps in Short, ask once: 'Always show the research? Yes / No'.
- **Text before:** One version for all ages
- **Text after:** ... menu: Lesson length / Short: the main points / Full: with the research
- **Who it hits:** 13-15 and college athletes
- **Seen:** code:content/src/campus (all 91 published lessons have minAge 13, and the reader has no age branch)
- **Effort:** medium
- **Effect:** medium
- **Risk:** Never tell someone they get the 'kid version'. Safety text must be the same in both.
- **Better if:** Few people switch away from their default

### F205 · Say the real time, and make the first lesson the easiest

- **Status:** started: the code exists, continue it on the branch, don't write it again (`fix/campus2`)
- **Package:** 10, Campus and evening · **Kind:** redesign
- **Files:** `app/Shared/Sources/CampusReader.swift`, `app/Shared/Sources/CampusView.swift`
- **After:** CH09

- **Screen:** Lesson header, Campus 'Start here' card
- **Problem:** '6 min' puts people off and is longer than the reading takes. Briefings calculate their minutes from words; lessons are typed by hand. The first lesson a new user sees contains two statistics blocks and a chart of a standardised mean difference.
- **Solution:** Calculate lesson minutes from the words actually shown, with the same 200 words a minute as briefings plus 20 seconds per question. Ship 'adaptation' as the first lesson in card form.
- **Text before:** Start here / You get fitter after training, not during it / Training science · 6 min
- **Text after:** Start here / You get fitter after training, not during it / 2 min · 6 cards
- **Who it hits:** Day-1 users
- **Seen:** code:app/Shared/Sources/CampusView.swift:375 (first unlearned lesson of the first topic, which is 'adaptation'); count: labels average 6 min, median 485 words, about 2.5 min at 200 words a minute plus a question
- **Effort:** small
- **Effect:** medium
- **Risk:** With today's scroll unchanged the label would read 3-4 min; 2 min is only right once the cards exist.
- **Better if:** More taps on 'Start here' on day 1

### F206 · Split the Recovery and Strain lesson: how to read it, then the formula

- **Status:** started: the code exists, continue it on the branch, don't write it again (`fix/campus2`)
- **Package:** 10, Campus and evening · **Kind:** copy
- **Files:** `app/Shared/Sources/CampusGrowth.swift`

- **Screen:** Lesson 'Recovery and Strain: what the numbers are, and aren't'
- **Problem:** The app recommends this lesson exactly when someone wonders about a low number. They get weights, percentages and a load curve. The two answers they want, 'is this bad?' and 'what do I do?', are buried in the middle.
- **Solution:** Lesson 1 in cards, 'What your Recovery number means'. The full recipe becomes the second lesson, 'How ATHLE calculates Recovery and Strain', linked on the last card and from 'How do we know?'.
- **Text before:** Four parts: heart rate variability (35 %), your morning check-in (25 %), resting heart rate (20 %) and last night's sleep (20 %). Each becomes a step up or down from your usual: HRV 10 % under your usual is one step down …
- **Text after:** 1 Recovery compares this morning with your own normal. / 2 A normal day is about 66 %. So 'Moderate' is fine. / 3 It uses your sleep, your heart and your check-in. / 4 Low? Your plan can get easier. You don't have to do anything else. / 5 Something hurts? Then the number doesn't count. Stop and get it checked. / Next: How ATHLE calculates it
- **Who it hits:** New watch users and anyone who sees 'Low' for the first time
- **Seen:** code:content/src/campus lesson bs-recovery-strain (1,085 visible words, the longest; labelled 8 min); code:app/Shared/Sources/CampusGrowth.swift CampusRecommend.pick (offered when Recovery is 33 % or less, or once a score exists)
- **Effort:** small
- **Effect:** medium
- **Risk:** Card 4 must match what the plan really does; the lesson says the number doesn't decide the workout on its own, hence 'can'.
- **Moves to:** All weights and formulas: second lesson 'How ATHLE calculates Recovery and Strain'
- **Better if:** Fewer closes in the middle of this lesson

### F207 · Plain labels and one 'Example' tag instead of repeated disclaimers

- **Status:** started: the code exists, continue it on the branch, don't write it again (`fix/campus2`)
- **Package:** 10, Campus and evening · **Kind:** copy
- **Files:** `app/Shared/Sources/CampusReader.swift`, `content/src/campus/visuals.js`

- **Screen:** Lesson reader, all blocks
- **Problem:** Every block has a label, and most pictures apologise for themselves: 'A teaching model: it shows an order, not a timeline or a curve for your body.' It reads like a contract and hides the lesson.
- **Solution:** Rename the labels and keep a caption only when it adds something. The honest note moves behind the picture's (i) button, next to 'Show as a table'. Drop 'A made-up example.' from the text because the tag already says Example.
- **Text before:** Your call / From memory / Think of your answer, then show it / See the reasoning for every option / Illustrative: made-up numbers / A made-up example / The details and the limits
- **Text after:** What would you do? / Quick check / Show answer / Compare all answers / Example numbers / Example / How do we know?
- **Who it hits:** Everyone, most of all non-native readers and ages 13-15
- **Seen:** code:app/Shared/Sources/CampusReader.swift (labels in CRScenarioView, CRRetrievalView, CampusVisualView); count: about 73 of 81 visual captions carry a disclaimer, 'made-up example' appears in the text of 54 lessons although the block is already labelled
- **Effort:** small
- **Effect:** medium
- **Risk:** Charts with invented numbers must keep a visible 'Example numbers' tag; never hide that one.
- **Moves to:** Picture disclaimers and the table view: (i) on the picture
- **Better if:** Around 40-60 fewer words per lesson with nothing lost

### F208 · Review questions should have three answers, not two

- **Status:** started: the code exists, continue it on the branch, don't write it again (`fix/campus2`)
- **Package:** 10, Campus and evening · **Kind:** redesign
- **Files:** `app/Shared/Sources/CampusPack.swift`, `content/src/campus/scenario-kinds.js`
- **After:** CH09

- **Screen:** Campus review
- **Problem:** The review drops 'reasonable' answers, so most questions are one sensible sentence against one silly one. You can answer without having read anything, so it feels like filler.
- **Solution:** Use the three-answer 'What would you do?' card from the short lesson. Where only one wrong option exists, author a second plausible one, starting with the lessons the app recommends. Never score a reasonable answer as wrong.
- **Text before:** Two options: 'Take the easy day as planned.' / 'Add an extra hard session to prove you're committed.'
- **Text after:** Three options: 'Take the easy day as planned.' / 'Add an extra hard session.' / 'Do the hard session, just shorter.'
- **Who it hits:** Anyone after their first few lessons
- **Seen:** code:app/Shared/Sources/CampusPack.swift:528-535; count over scenario-kinds.js: 89 of 141 review questions have only two options left
- **Effort:** medium
- **Effect:** low
- **Risk:** New wrong answers need the same content check as today's; 'just shorter' must be clearly wrong in that situation or marked reasonable and left out.
- **Better if:** First-try accuracy in reviews drops from near-perfect to a useful level

### F217 · One lesson, four tiles, one More list

- **Status:** open
- **Package:** 10, Campus and evening · **Kind:** redesign
- **Files:** `app/Shared/Sources/CampusView.swift`, `app/Shared/Sources/CampusPage.swift`
- **After:** CH09
- **Note:** part of CH21

- **Screen:** Campus page
- **Problem:** Up to nine kinds of content share one scroll: question, lesson, review, daily limit, four areas, sport guide, seven pathways, long reads, mental skills, own answers. Similar things have different names (lesson, long read, pathway, skill, guide), so a newcomer cannot tell them apart.
- **Solution:** Card: 'Today's lesson · 2 min', the title as a question, one line of max 12 words, one button 'Read'. Below it 'N quick questions from before' only when a review is due. Then a 2x2 grid of icon plus name: Training, Sleep & recovery, Mind, Your sport: Soccer. '3 of 20 read' appears on a tile only once started. No dot bars, no subtitles. Then 'More' with four rows: Step by step (7 series), Long reads (5 · 10 min each), Mind exercises (6 to try), About you (2 of 9 answered). Until three lessons are read, More is one closed row. After today's lesson the card says 'Done for today.' and 'Next: How much sleep do you need?' with 'Read one more'. A sport without a guide gets Mind exercises as the fourth tile.
- **Text before:** Keep growing. 5 of 109 lessons learned. / Read recommended / Your resting heart rate / Your HRV is under your usual and your resting heart is up. / Recovery · 3 min / Review · 2 min / 3 new lessons left today · replays are always free / four tiles with subtitle and dot bar / Your sport / Pathways / Long reads / Mental skills / What you've told Campus
- **Text after:** Today's lesson · 2 min / When do you actually get fitter? / Hint: not while you train. / [Read] / Training · Sleep & recovery · Mind · Your sport: Soccer / More
- **Who it hits:** Every new athlete, most of all ages 13 to 15
- **Seen:** screenshot:screenshot iPhone109ProMax-campus.png and screenshot iPadPro13-campus.png (demo data); code:CampusView.swift:152-188 for order and the pathways section (not in the older screenshots)
- **Effort:** medium
- **Effect:** high
- **Risk:** Regular readers need one more tap to reach long reads and pathways. Search must keep opening them directly.
- **Moves to:** Pathways: More > Step by step. Long reads: More. Mental skills: More > Mind exercises, and last row of the Mind area. Interview answers: More > About you. Lesson count: on each area tile.
- **Better if:** Asked 'what would you do here?', a first-time tester points at the Read button within 3 seconds. More first-week users finish a first lesson.

### F218 · Nutrition tile opens to nothing

- **Status:** open
- **Package:** 10, Campus and evening · **Kind:** redesign
- **Files:** `app/Shared/Sources/CampusView.swift`, `app/Shared/Sources/OnboardingInsights.swift`, `app/Shared/Sources/Guidance.swift`, `docs/CAMPUS-STATUS.md`
- **After:** CH09
- **Note:** part of CH21

- **Screen:** Campus page, Nutrition area, onboarding Campus picture
- **Problem:** The first and most visible tile is coloured and tappable, but leads to three rows that do not open. The tour text and the onboarding picture promise nutrition lessons. A first tap that finds nothing costs trust.
- **Solution:** Keep the hold. Until lessons are approved, show Nutrition as one quiet, non-tappable line under the tiles. The tile returns by itself when the first nutrition lesson is visible. Use one shared colour per area in onboarding and Campus, because Nutrition and Training have swapped colours today. Drop 'nutrition' from the tour and onboarding text until then. Ask the owner whether the sport guides' Fuel paragraphs should stay visible while nutrition is held.
- **Text before:** Nutrition / Being checked by an outside expert (coloured, tappable tile)
- **Text after:** Nutrition: coming soon. An expert is checking these lessons first.
- **Who it hits:** Every new athlete who taps the first tile
- **Seen:** code: GrowArea.nutrition holds only nutrition, supplements and substances, and all their lessons are held (docs/CAMPUS-STATUS.md; the computed app pack has 0 visible lessons there). The screenshots still show the tile as if it were filled.
- **Effort:** small
- **Effect:** high
- **Risk:** 'Coming soon' needs a review that is really planned. If none is booked, write 'Nutrition: not ready yet. These lessons need an expert check first.'
- **Moves to:** Quiet line under the four tiles until lessons are approved, then a full tile again.
- **Better if:** No tap on Campus ends on a page without anything to open.

### F219 · Interview question stands before the first lesson

- **Status:** open
- **Package:** 10, Campus and evening · **Kind:** redesign
- **Files:** `app/Shared/Sources/CampusPage.swift`, `app/Shared/Sources/CampusView.swift`
- **After:** CH09
- **Note:** part of CH21

- **Screen:** Campus page, day 1
- **Problem:** Someone who opens Campus to learn is first asked 'On a hard day, what keeps you going?' with five big buttons, probably pushing the lesson below the fold. The note 'They shape your twin and what Campus suggests' is not true for suggestions: the recommendation code never reads the answers.
- **Solution:** Remove the card from the top. The questions live in More > About you. In addition, after a finished lesson and only from the second lesson, ask at most one question a day: small title 'One question about you', the question, the answers, 'Not now'. Never ask on Campus and Home on the same day. Correct the privacy line.
- **Text before:** Campus asks · 1 of 9 · Skip / On a hard day, what keeps you going? / Only you see your answers. They shape your twin and what Campus suggests.
- **Text after:** More > About you · 0 of 9 answered. After a lesson: One question about you / On a hard day, what keeps you going? / Only you see this. / Not now
- **Who it hits:** New athletes, and anyone who has not finished the nine questions
- **Seen:** code:CampusPage.swift:23 shows the ask card while fewer than all questions are answered, and CampusView.swift:160 places it first. The interview flow itself is in screenshot:screenshot all/iPhone109ProMax-academy-interview.png. No screenshot of the Campus card exists.
- **Effort:** small
- **Effect:** high
- **Risk:** Answers come in more slowly. The twin area proposes asking the three useful questions first, which covers this.
- **Moves to:** Campus > More > About you, and once after a finished lesson.
- **Better if:** The first thing on Campus on day 1 is a lesson with one button.

### F220 · Lessons: two minutes first, the rest behind Read more

- **Status:** started: the code exists, continue it on the branch, don't write it again (`fix/campus2`)
- **Package:** 10, Campus and evening · **Kind:** redesign
- **Files:** `app/Shared/Sources/CampusReader.swift`
- **After:** NP07, CH09
- **Same finding:** F199 (closed with this one)
- **Note:** part of CH21

**From F220**
- **Screen:** Lesson reader
- **Problem:** A lesson is one long scroll with opening, several explanations, research, charts, example, question, memory check, reflection and sources. The default first lesson says 'standardised mean difference −0.46, 95 % confidence interval −0.54 to −0.37'. The plain sentence stands below it, smaller and greyer.
- **Solution:** Show first: opening line, first explanation, the one picture, the 'Your call' question with its answer, closing line, 'Done'. Counted over all 91 lessons this is 133 to 301 words, middle 173, so no new writing is needed. Under Done, one row 'Read more · 5 min' opens everything else as today. In research boxes show the plain sentence as the text and put the current text behind 'The numbers'. Safety boxes always stay in the short part. For experienced athletes 16+, or after 'Read more' was used in three lessons, open the full version by default. Closing never asks and keeps the place. The old quiz lessons keep their player; drop percent and time from their finish card.
- **Text before:** Across 103 studies, stopping resistance training lowered maximal force (standardised mean difference −0.46, 95 % confidence interval −0.54 to −0.37), and longer breaks cost more. … / Lesson complete. One more thing you know. 80 % Right first time · 2:31 Time
- **Text after:** Strength fades when training stops, and longer breaks cost more. [The numbers] / Done. You know one more thing.
- **Who it hits:** Ages 13 to 15, weak readers, readers of translated versions, anyone on a bus
- **Seen:** code and content: across 91 visible full lessons the text runs 280 to 1,310 words, middle about 590, counted from content/src/campus. 18 lessons have terms like 'confidence interval' in the open text. 109 of 115 research blocks already have a plain sentence.
- **Effort:** medium
- **Effect:** high
- **Risk:** If the short part counts as learned, later review questions may ask something the athlete did not read. Match review questions to the short part first. Ten lessons have no picture yet.
- **Moves to:** Other explanations, example, research details, memory check, reflection and sources: 'Read more' in the same lesson.
- **Better if:** Most started lessons are finished, and first-week users read a second one.

**From F199**
- **Screen:** Lesson reader
- **Problem:** 91 lessons are one long scroll without progress; 25 old lessons are tap cards with a progress bar, quiz and Listen. A newcomer can't tell how long a lesson is, what matters, or why the next one looks different. Pack lessons also have no Listen button.
- **Solution:** Show pack lessons in the CampusLessonPlayer frame: X, progress bar, Listen, one card per screen, one pinned Continue button. At most 6 cards, 40 words each: Idea, How it works, Picture, Example, What would you do?, Keep this. Safety blocks are always shown in full as their own card, on top of the 6. Each lesson needs a new short 'cards' field in the content; a lesson without it keeps today's scroll until written. Start with the first lesson and those the app recommends. The last card and the ... menu hold 'Read the full lesson', which opens today's scroll.
- **Text before:** A hard session doesn't make you fitter on the spot. It tires you. The change comes over the days and weeks after, as long as the training keeps coming back. [then 'Stress, recover, repeat', 'Tired isn't the same as better', a flow, two research blocks, a chart, an example, a question, a recall task, a text field, a closing line, sources]
- **Text after:** 1 Training makes you tired. Recovery makes you better. / 2 Your body answers hard work by rebuilding a little stronger. It does that while you sleep, eat and take easier days. / 3 Picture: Train > Get tired > Recover > A little stronger > Train again / 4 Maya, 16, trained hard every day and felt flat by Friday. Then she put easy days between her gym days. Same work, fresher legs. / 5 You feel wrecked after a hard session. A teammate says that proves it worked. Is he right? 'Not really. It shows the session was hard.' / 'Yes. Train hard again today.' / 6 Train, recover, come back. The coming back is where it adds up.
- **Who it hits:** Everyone, most of all ages 13-15 and anyone opening their first lesson
- **Seen:** code:app/Shared/Sources/CampusView.swift:220; code:app/Shared/Sources/CampusReader.swift:25-45; content count: 91 published pack lessons, median 485 visible words, 11 blocks, max 1085
- **Effort:** large
- **Effect:** high
- **Risk:** 91 lessons need short cards and 6 translations; shortening must not turn careful wording into promises. The content validator should check numbers in cards too.
- **Moves to:** Long text, recall question and private notes field: 'Read the full lesson' on the last card and in the ... menu
- **Better if:** More first lessons finished than closed; a second lesson opened in week 1

### F221 · Lesson titles a 13-year-old understands

- **Status:** started: the code exists, continue it on the branch, don't write it again (`fix/campus2`)
- **Package:** 10, Campus and evening · **Kind:** copy
- **Files:** `app/Shared/Sources/CampusView.swift`, `app/Shared/Sources/CampusContent.swift`
- **After:** NP07
- **Note:** first sentences need NP07; part of CH21

- **Screen:** Campus card, area lists, Read next, search, Watch
- **Problem:** Many titles are conclusions or 'X, not Y' phrases that only make sense after reading. Words like arousal, conditioning, HRV and debrief are not explained. The title is what decides whether someone taps.
- **Solution:** Rule: at most 8 words, a question or a clear promise, no 'X, not Y'. Ids stay, so progress is kept. More renames: Stopping before failure is a choice > When should you stop a set?; The bedtime scroll: time, arousal and light > Why your phone keeps you awake; Practice already counts > Why practice counts as training; Less before the big one, on purpose > Why you train less before a big game; What your HRV means, and what it doesn't > What is HRV?; Scan before the action > Look before the ball comes; After a poor performance: a short debrief > What to do after a bad game; Worn out, not weak: burnout signals > Tired of your sport? Signs to notice.
- **Text before:** You get fitter after training, not during it / Give sleep room without chasing perfection / Mobility is useful range for a task / Attention under pressure: one useful thing / A breath as an option
- **Text after:** When do you actually get fitter? / How much sleep do you need? / Do you need to be flexible? / How to stay focused in a big moment / Can breathing calm you down?
- **Who it hits:** Everyone, most of all under 16 and readers of translations
- **Seen:** content: all 91 full lesson titles read. The older short lessons had clearer titles, for example 'Your body in 3 minutes' (app/Shared/Sources/CampusContent.swift:158).
- **Effort:** small
- **Effect:** high
- **Risk:** A question must be answered by its lesson, so check each one. Six other languages need new titles, and the Campus release number must go up.
- **Better if:** Testers can say what a lesson is about from its title alone.

### F222 · First lessons should cover different topics

- **Status:** started: the code exists, continue it on the branch, don't write it again (`fix/campus2`)
- **Package:** 10, Campus and evening · **Kind:** redesign
- **Files:** `app/Shared/Sources/CampusView.swift`, `app/Shared/Sources/CampusLibrary.swift`
- **After:** CH09

- **Screen:** Campus card, Home lesson step
- **Problem:** Without a body signal, a newcomer gets training theory again and again and never sees sleep, mind or their sport. Level headings mislead: 'Change exercises on purpose, not for novelty' is listed as something every athlete needs to know.
- **Solution:** A fixed start series of five: 1 When do you actually get fitter? 2 Your position or sport 3 How much sleep do you need? 4 How to shake off a mistake 5 Why practice counts as training. For trained athletes 16+: when to stop a set, sleep, pre-game routine, strength in season, your sport. Watch lessons only once there is watch data. After five, continue in the area read least. Real body and day signals still go first. Remove the level headings from view and sort easy first.
- **Text before:** Start here > Training science > Training science > … / Foundations · What every athlete needs to know.
- **Text after:** First steps · 1 of 5 / When do you actually get fitter? / Hint: not while you train.
- **Who it hits:** New athletes without a watch
- **Seen:** code: 'next' stays in the topic read last until it is empty, and Training science has 20 visible lessons. 52 of 91 full lessons have no level and fall back to 'Foundations: What every athlete needs to know.'
- **Effort:** small
- **Effect:** medium
- **Risk:** '1 of 5' must never read as a duty. No reminder, nothing overdue.
- **Moves to:** Levels stay as sorting data and are no longer shown as headings.
- **Better if:** After five lessons an athlete has seen at least three areas.

### F223 · Say in plain words why a lesson was picked

- **Status:** started: the code exists, continue it on the branch, don't write it again (`fix/campus2`)
- **Package:** 10, Campus and evening · **Kind:** copy
- **Files:** `app/Shared/Sources/CampusGrowth.swift`, `app/Shared/Sources/CampusView.swift`

- **Screen:** Campus card
- **Problem:** 'Read recommended' is odd English. The reason uses HRV, 'under your usual' and Strain before the athlete has learned them, and two raised signs can sound alarming.
- **Solution:** Label 'Picked for you' only when a real signal chose the lesson, otherwise 'Today's lesson'. New reasons: HRV low > 'One body sign (HRV) is lower than usual.'; resting heart > 'Your resting heart rate is higher than usual.'; short night > 'You slept 6 h 10 min. You usually sleep 7 h 30 min.'; recovery > 'Your recovery is low this morning.'; strain > 'Today was a very hard day.' The numbers stay on the Twin page.
- **Text before:** Read recommended / Your HRV is under your usual and your resting heart is up.
- **Text after:** Picked for you / Two body signs differ from your usual today.
- **Who it hits:** New athletes with a watch, under 16
- **Seen:** screenshot:screenshot iPhone109ProMax-campus.png shows 'Read recommended' and 'Your HRV is under your usual and your resting heart is up.'
- **Effort:** small
- **Effect:** medium
- **Risk:** The wording must stay neutral: no illness word, no alert.
- **Better if:** Testers can explain in their own words why this lesson is there.

### F224 · Area page lists lessons directly

- **Status:** open
- **Package:** 10, Campus and evening · **Kind:** redesign
- **Files:** `app/Shared/Sources/CampusView.swift`
- **After:** CH09

- **Screen:** Area, topic and lesson list
- **Problem:** Three lists before the first lesson. Topic names are school words: Sports psychology, Digital performance, Sport IQ, Self-coaching, Your body's signals.
- **Solution:** The tile opens one page with a section per topic: four lessons plus 'All 20'. A row is the title, '2 min' and a tick when read. New names: Head, Phone & focus, Reading the game, Being your own coach, What your watch tells you, How your body moves. The note 'Not yet reviewed by an outside expert' stays once at the bottom.
- **Text before:** Recovery / Your body's signals / HRV, resting heart, Recovery and Strain — what they mean for you. / 0 of 6 learned
- **Text after:** Sleep & recovery / What your watch tells you / What is HRV? · 2 min / What your resting heart rate tells you · 2 min / All 6
- **Who it hits:** New athletes looking for something specific
- **Seen:** code: tile > topic list > lessons in up to five level groups > lesson. Every topic row has a title, a subtitle and a count.
- **Effort:** medium
- **Effect:** medium
- **Risk:** The Training area is long, so the 'All' links must work well.
- **Moves to:** The topic list becomes section headings on the area page.
- **Better if:** Two taps from the Campus page to any suggested lesson.

### F225 · One sport guide, with your position first

- **Status:** open
- **Package:** 10, Campus and evening · **Kind:** redesign
- **Files:** `app/Shared/Sources/SportGuideView.swift`, `app/Shared/Sources/CampusToday.swift`
- **After:** CH09

- **Screen:** Sport guide, Know your position
- **Problem:** Ten open sections on one scroll, each with a subtitle, and the athlete's own position is only the fourth. 'Know your position' is a separate lesson with the same sentence as the guide plus a filler card. Terms like 'Eccentric hamstring strength' and 'Aerobic base with repeated bursts' are not explained.
- **Solution:** Order: 'Right now' season card, 'Your position: Midfielder', '3 things that win', button 'Take the quiz · 4 questions'. Then closed rows: What the sport takes, Through the year, In the gym, Common injuries, Mind and fuel, Other positions, Sources. Remove section subtitles. Replace gym words in all 29 guides with plain ones. Keep the review note.
- **Text before:** Know your sport: Soccer / What wins, the season, staying healthy — and a quiz (4 questions) / Know your position / 2 min · your job in the game / Eccentric hamstring strength / Adductor (groin) strength
- **Text after:** Your sport: Soccer / Right now: In season / Your position: Midfielder / 3 things that win / [Take the quiz · 4 questions] / Strong back of the thigh / Strong inner thigh
- **Who it hits:** Every athlete with one of the 29 sports. This is the most personal Campus content.
- **Seen:** code and content/src/guides (soccer: about 520 words plus headings). No screenshot.
- **Effort:** medium
- **Effect:** medium
- **Risk:** Closed rows are opened less often. Injury prevention still reaches athletes through their workouts.
- **Moves to:** Know your position: second block of the sport guide. The other sections: closed rows on the same page.
- **Better if:** Athletes open the guide in week 1 and finish the quiz.

### F227 · Long reads start with what to do

- **Status:** open
- **Package:** 10, Campus and evening · **Kind:** redesign
- **Files:** `app/Shared/Sources/BriefingReaderView.swift`, `app/Shared/Sources/CampusPage.swift`
- **After:** CH09

- **Screen:** Long reads list and reader
- **Problem:** The practical week plan sits at the end of a ten-minute text. Titles like 'The next play' do not say what they are about. The same thing is called 'Long read' in the list and 'Briefing' in the reader. Read ones do not move down.
- **Solution:** Under the title show the existing week steps as a card 'Try this week', then the chapters. Use 'Long read' everywhere. Titles: The next play > Shake off a mistake; Wanting the moment > Be ready for the big moment; Sleep before the big night > Sleep before a big game. Read ones move to the end. The own-data chart, 'Why you got this' and sources stay.
- **Text before:** Briefing · Mind / The next play / 10 min read · 4 chapters
- **Text after:** Long read · 10 min / Shake off a mistake / Try this week: 1 … 2 … 3 … / Read the whole story
- **Who it hits:** Anyone who opens a long read and does not reach the end
- **Seen:** screenshot:screenshot iPadPro13-campus.png shows the list, with an already read item still 'picked for you' in second place. The reader itself: code only.
- **Effort:** small
- **Effect:** medium
- **Risk:** Some athletes will read only the steps. That is still useful.
- **Moves to:** Campus > More > Long reads. The Twin still links to the matching one.
- **Better if:** More openers do one of the week steps, and fewer leave without scrolling.

### F228 · Show the daily limit only when it matters

- **Status:** open
- **Package:** 10, Campus and evening · **Kind:** redesign
- **Files:** `app/Shared/Sources/CampusView.swift`
- **After:** CH09

- **Screen:** Campus page
- **Problem:** On day 1 a limit is announced before anything was read. It sounds like a restriction and adds a line nobody needs.
- **Solution:** Show nothing while two or three lessons are left. At one, show one short line. At zero, keep the existing card with the free choices first. Limits, prices and gating do not change.
- **Text before:** 3 new lessons left today · replays are always free
- **Text after:** (nothing) / 1 new lesson left today / That's today's 3 new lessons. Come back tomorrow, or read any lesson again.
- **Who it hits:** All free users
- **Seen:** screenshot:screenshot iPhone109ProMax-campus.png shows '3 new lessons left today · replays are always free'
- **Effort:** small
- **Effect:** low
- **Risk:** Someone may meet the limit with little notice. The line at one lesson left covers this.
- **Better if:** No limit text on Campus before the second lesson of a day.

### N063 · Briefing talks about bars, but the picture is a line without any numbers

- **Status:** open
- **Package:** 10, Campus and evening · **Kind:** bugfix
- **Files:** `app/Shared/Sources/BriefingReaderView.swift`

- **Problem:** The reader is told to look for bars that do not exist, and the sleep dip looks tiny although the page says 1 h 30 min less. The athlete cannot check the claim against the chart.
- **Fix:** Say 'If the line dips'. Write the usual and the low value on the chart, for example hours of sleep or none/mild/moderate soreness, with first and last date.
- **Seen:** demo-campus-me/071: a 'Your data' line with dots, no hours and no dates; next paragraph in its text file: 'If the bars dip on the evenings before games'. 075: the soreness line has no words or scale either.
- **Severity:** annoying

### N068 · Soccer guide speaks of 'a game or race' and 'each role' above one role

- **Status:** open
- **Package:** 10, Campus and evening · **Kind:** copy
- **Files:** `app/Shared/Sources/CampusView.swift`, `app/Shared/Sources/SportGuideView.swift`

- **Problem:** Generic template text in a sport-specific page; a soccer player never races, and only one role is shown.
- **Fix:** Use the sport's own event word and write 'What matters most as a midfielder'.
- **Seen:** demo-campus-me/046: 'What your body has to do in a game or race.' 048: 'Your position. What matters most in each role.' above only the Midfielder card.
- **Severity:** minor

### F324 · One coloured card per screen: the thing to do now

- **Status:** open
- **Package:** 12, the rest · **Kind:** redesign
- **Files:** `app/Shared/Sources/CampusPage.swift`
- **After:** CH04

- **Screen:** Campus, Home, Me > Sports, Apple Health
- **Problem:** Campus shows five saturated cards, and the recommended lesson has the same coral as 'Mental' below it, so nothing says 'start here'. Home shows three bright doors that beat the plan card. Nutrition is a bright tile although nothing inside can be opened.
- **Solution:** Colour stays on: Home now card, Campus recommended lesson, Workout today card, Twin body. The four Campus areas become white tiles with a tinted icon, name and chevron. Nutrition goes last with one honest line until its review is done.
- **Text before:** Read recommended (coral) + Nutrition (green) + Recovery (violet) + Mental (coral) + Training (lemon)
- **Text after:** "Start here: Your resting heart rate · 3 min" (coloured), then white tiles: Recovery > · Mental > · Training > · Nutrition "Opens after an expert check"
- **Who it hits:** Newcomers in Campus and on Home
- **Seen:** screenshot:shots/iPhone109ProMax-campus.png, shots/iPhone109ProMax-today.png, shots/fresh/demo-campus-me/002, shots/all/iPhone109ProMax-me-{sports,health}.png
- **Effort:** small
- **Effect:** high
- **Risk:** Campus looks less colourful.
- **Better if:** More first lessons opened from the recommended card
