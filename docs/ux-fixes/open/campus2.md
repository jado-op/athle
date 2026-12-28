# Open: Campus (7)

Sorted by package (0 first). Line numbers are from master `a17ef04`; on this branch search for the name.

### DEC15 · Entscheidung 15: Campus zeigt zuerst eine Lektion, mit der Antwort vorn

- **Status:** open
- **Package:** 10, Campus and evening · **Kind:** redesign
- **After:** CH21, F202, NP07
- **Note:** Long reads start with three steps; Nutrition tile when a lesson opens

Details: search this id or title in [design/changes-de.md](../design/changes-de.md) and [design/canon.md](../design/canon.md).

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
