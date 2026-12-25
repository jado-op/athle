# ATHLE: what we found, and where it could go

For Dominik and Jacob. 2026-12-25. The end of the investigation and a **proposal to discuss**, not a decision. All athletes in our tests are invented. Nothing was released.

## The answer in one page

**ATHLE has a strong core and too much around it.** The engine plans a sensible day in most of the hard situations we tried. But athletes can't see that well, some screens disagree, and the app can't yet hold a real season.

**The one thing ATHLE should become exceptional at:**

> ### It listens. What you tell it changes today's training, it shows you exactly what changed, and that is always true.

We found no other app that documents all of this together. ATHLE already has most of the machinery. And it answers the main reason pupils in one study gave up on a health app: "it changed nothing".

**What we'd do next, in order:** make every screen agree → show the true change → let real athletes try it → give the year a shape. New features wait.

**Where this could lead (zero to one).** *Tell ATHLE once. See what changes. Try it before you decide.* Listening then includes the physio's rule and the coach's message, and answering includes "what if?". [19 ideas, five walked through, three to try](../zero-to-one/README.md)

---

## 1 · What we discovered

- **A reason isn't a change.** We planned 174 invented days with and without an answer, 2,436 pairs. In 174 pairs the app named a new reason while the workout stayed identical. In none did it change without a reason. [How we tested](../experiments/you-said/README.md)
- **Screens can disagree about the same day**, because each collects its own facts. 31 contradictions, some corrected.
- **Weights only ever went up.** Corrected on our branch, for a coach to check.
- **Campus questions gave themselves away.** Tapping the longest answer gets 128 of 141 right.
- **A season is stored as single days.** A swimmer's sets nearly double or halve with the word used for a meet.
- **It takes 27 pages before the first useful moment.**
- **The teenage niche isn't empty** any more.

## 2 · Already exceptional: protect it

One decision a day, with a reason · pain, illness and head injury go first · comparing athletes only with themselves · saying "still learning" · works offline and without an account · nothing private for coaches or parents · the live workout with one big button and Undo · Campus writing with checked sources · exam weeks, double weekends and a cancelled race (planned well in our test) · drawn figures and the dotted body.

"Exceptional" is our judgement from comparing. No athlete has confirmed it.

## 3 · Fundamentally broken

Not many things, but they reach far.

| | Why it's fundamental | Where |
|---|---|---|
| No shared list of today's facts | Every new screen can create a new contradiction | [Architecture](04-architecture.md) |
| Events have no end, no importance, no fixed day | Taper, tournaments, camps and travel can't be right | [Stage 6](../stage-6/README.md) |
| Today's Campus questions | They can't show whether anyone understood | [Stage 5](../stage-5/README.md), [pilot](../campus-pilot/README.md) |
| Backup and deletion | "Delete Twin" and the Campus reset don't reliably reach a second device; some settings get lost | [#24](../issue-24/PROPOSAL.md) |
| Large text | Pages become unreadable | [Stage 4](../stage-4/README.md) |

## 4 · Needs a professional

Strength coach · physician or athletic trainer · teacher or sport psychologist · data protection lawyer · native speakers. What each should read is [listed here](05-evidence-index.md#needs-a-professional). **Two short packages are ready to send:** for a [coach](../stage-3b/coach-review-short.md) and for a [teacher or sport psychologist](../campus-pilot/reviewer-package.md).

## 5 · Biggest missed opportunities

1. **The moment after an answer.** The best thing ATHLE does happens silently.
2. **Undo for a wrong assumption.** "Legs feel fresh? Tell us, and the full session comes back."
3. **The end of a season.** The moment to look back and begin again. Today the app stays in "off-season".
4. **The reason as a lesson.** "Why less today?" is when an athlete wants to learn. Campus knows little of it.
5. **Parents.** They pay and worry, and no page explains to them what they buy.
6. **The people around the athlete.** What the physio or coach said never reaches the plan. Problem well documented, and nobody we found solves it with a source and a date. [Zero to one](../zero-to-one/README.md)

## 6 · The athlete experience we propose

**Morning.** Home asks one thing: "How are you today?" No number judges the athlete first.
**Ten seconds later.** "You said: practice was hard. We changed: 6 minutes shorter, step-downs and farmer's march are out. Legs feel fresh? Tell us."
**In the gym.** One exercise, one button. "Something hurts?" always in reach.
**Evening.** One question about what really happened, asked once.
**After months.** The Twin shows what changed in performing, body, mind and learning. Always with its count, or "not known yet".
**At the season's end.** What you planned, what you did, what's next.

Home has [one card with 17 possible states](01-home.md). It never moves its controls.

## 7 · Three design directions

![The same morning, three ways](../design/overview.jpg)

**A · Calm Light** is closest to today. **B · Team Sheet** crosses out what changed, like a coach with a blue pencil. **C · Long Exposure** draws the athlete along a line of time.

**We recommend a mix, D:** A, with B's crossed-out change and C's four lines on the Twin.

![The recommended mix](../design/d-recommended-mix-light.jpg)

[All pictures, light, dark and large text](../design/README.md)

It keeps nearly everything Jacob has built on his branch. One thing it changes: the body on the Twin becomes small, and Jacob wanted it large. These are drawings, not app screens.

## 8 · How to stand among others

*"ATHLE listens to you, changes today's training, and tells you why."*

"For teenagers", "by sport", "fits your schedule" and "body score" no longer set us apart: APXR, AthWay, GymPact and Volt say much the same. **The strongest objection:** "They adjust too." So first give the same invented day to all of them and compare. [Research](../competition-research/README.md)

## 9 · The Campus pilot

Ten ideas, 40 activities. **The first version failed our own test:** readers who saw only the answers still found 23 and 27 of 30. We rewrote it. Now they find 10 of 30, pure chance, while readers who see the question get 29. The two shared one mistake, on a question that was unclear, since rewritten.

That shows the questions no longer leak. **It doesn't show that anyone learns.** Next: the outside reader, then five to eight athletes. Nothing is in the app, nothing is stored. [Pilot](../campus-pilot/README.md)

## 10 · The first 100 days

| When | What must happen |
|---|---|
| 90 seconds | A real workout for today, from seven short questions. Pain and illness are asked before training, never skipped |
| Day two | "How are you today?", and the first visible change |
| Week one | The week fits practice and games |
| Month one | First honest look back. Most things are "not known yet", and that is fine |
| First competition | Fresh legs, a short plan for the day, two questions afterwards |
| Day 100 | One page: what you did, what changed, what we still don't know |
| Next season | "Same dates again?" and a start from where the athlete is |

No streak pressure, no compulsory check-in, no reminders that make someone feel guilty. Jacob's branch already has a seven-question start. [Every question, challenged](02-first-100-days.md)

## 11 · Competitions and seasons

13 invented calendars, among them a ski racer flying from the USA to Europe. **Cancelled and moved races are handled well. Three things aren't:** dates shift after a flight, a training camp becomes "pre-season", and a tournament is one day.

**We recommend four optional additions to an event:** last day, importance (the athlete says so, never guessed), confirmed or not, and time zone. A big new event system isn't needed now. How much lighter to train before a main event is the coach's question. [Stage 6](../stage-6/README.md)

## 12 · Simplify or remove

- **Stop asking:** gender, goal and "why it matters" in setup, light or dark, past injuries (until it does something).
- **Stop showing:** the review percentage, recovery before the check-in, scores that don't know yet, a finished-looking plan animation.
- **Merge:** two Home pages and three doors into one card. Three evening and practice questions into one. Letters into a look back.
- **Hide until useful:** push-up counter, health charts, recruiting page.
- **Don't grow for now:** Campus topics, exercises, coach tools.

All sports and every safety path stay. [Feature by feature](03-simplicity.md)

## 13 · Decisions we need

Only the ones that hold something up. The [stage 2 list](../stage-2/00-stage-2-report.md#decisions) and J0 to J6 in [stage 3B](../stage-3b/README.md) stay valid.

| # | Question | We recommend | Who |
|---|---|---|---|
| **Z1** | Is "it listens" the one thing? | Yes, until the comparison or the athletes say otherwise | Both |
| **Z2** | One shared list of facts before new screens? | Yes, grown from Jacob's | Both |
| **Z3** | Which look? | D, the mix. If the large body stays, A's Twin instead | Both |
| **Z4** | Recovery % and Strain | Hide until known, words before numbers | Jacob, it's his decision of 8 December |
| **Z5** | Four additions to an event | Yes | Jacob |
| **Z6** | May an unconfirmed event ease training? | No. Ask a week before | Both, coach |
| **Z7** | Who are the coach, the teacher and the clinician? | Send the two short packages first | Dominik |
| **Z8** | Test *Quiet by default* against the daily check-in before polishing the card? | Yes. In one study athletes on their own kept up with a daily tool only 28 % and 8 % of the time | Both |
| **Z9** | Deletion and sync ([#24](../issue-24/PROPOSAL.md)) | As proposed | Jacob |

## 14 · The order we recommend

[Master roadmap with what must be true at each step](../MASTER-ROADMAP.md)

1. **Bring home what's done.** Review, then master: Jacob's safety fixes, our corrections, his redesign.
2. **Make it true.** One list of facts, dates that stay put, one length for today's workout.
3. **Make it visible.** The one card with "You said → we changed".
4. **Ask athletes.** Five to eight, before building more.
5. **Give the year a shape.** Events, then seasons, then blocks with a coach's amounts.
6. **Let learning grow** from the training, once the questions are proven and privacy is solved.

## 15 · The single most important thing

**When an athlete says something, ATHLE answers with a change they can see, understand and take back.** If a feature doesn't make that better or safer, it waits. The next stage of the same idea: what *others* told the athlete counts too, and the athlete can try a change before deciding.

---

## How sure are we?

**Sure** (we ran it): the contradictions, the empty reasons, the seasons, the questions.
**Fairly sure** (we read or saw it in pictures): large text, first pages, competitors' promises.
**Not sure at all:** whether athletes understand it, like it or get better. **No athlete has been asked yet.** That is the biggest gap in this whole report, and no further analysis closes it. The [test kit](../usability-test/README.md) is ready.

Also missing: a real iPhone and Watch, VoiceOver, every professional review, and an independent review of our own corrections.

## All parts

[Home](01-home.md) · [First 100 days](02-first-100-days.md) · [Simplicity](03-simplicity.md) · [Architecture](04-architecture.md) · [Evidence index and contradictions](05-evidence-index.md) · [Master roadmap](../MASTER-ROADMAP.md) · [Design](../design/README.md) · [Competitors](../competition-research/README.md) · [Seasons](../stage-6/README.md) · [Campus pilot](../campus-pilot/README.md) · [Test with athletes](../usability-test/README.md) · [Zero to one](../zero-to-one/README.md)
