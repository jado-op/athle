# Stage 4 · Findings

*Rendered* = seen in a screenshot of the running app (master `a17ef04`). *Measured* = counted from the recorded screen. *Read* = follows from the code.
Severity: **high** = misleads, blocks or concerns safety · **medium** = costs understanding or time · **low** = polish.
"Jacob's branch" = `claude/ux-fixes`, read on 2026-12-25, not seen running.

## Truth and safety

| ID | What happens today | Why it matters | Severity | Fix, and alternative | How to check | State |
|---|---|---|---|---|---|---|
| X1 | **Half-English sentences.** German pain warning: "Dein knee tut wieder weh: 22 Nov and 13 Dec". 76 of 501 different German texts contained English words (*measured* with a word list, so approximate) | Safety text must be understood. It also looks unfinished | **high** | Translate whole sentences, never glued pieces. Alternative: translate the missing single words, faster but wrong grammar | Walk through the app in German and fail on English words | Cause below. Jacob's branch repairs some |
| X2 | **A verdict before the question.** Home: "Your recovery is 11 %" above "Start with a check-in". The Twin adds "Strain 0.0" | A teenager may skip training or feel ill because of a number built without asking them | **high** | Before the check-in, show only what was measured: "You slept 7 h 40". Alternative: name it "from your watch only" | New day, watch data, no check-in | Open. In Jacob's branch the old Home sentence is still there |
| X3 | **"You're feeling good, train as planned"** after answering *Stressed* and *Moderate soreness* | The app contradicts the athlete in their first minute | **high** | Say only what was answered | The same answers | **Corrected** on both branches, not on master |
| X4 | **Bike intervals for someone with no equipment**, 10 × 1 minute, as the very first workout | The first workout can't be done | **high** | Exercises name the machine they need | A new athlete with nothing ticked | **Corrected** on both branches (A2), not on master |
| X5 | **"Something hurts?" disappears** once the last set is done, only "Finish workout" remains | Pain is often noticed right at the end | medium | Keep it there | Finish a workout | Open here. Jacob's branch keeps it in every state (*read*) |

**Cause of X1.** Sentences are put together from pieces, and pieces such as "knee", "glutes", "today" or "2 sets of 6 reps" never reach the translation list. The check counts only what is on the list, so it says 100 %.

## Finding one's way

| ID | What happens today | Why it matters | Severity | Fix, and alternative | How to check | State |
|---|---|---|---|---|---|---|
| X6 | **27 pages and about 1,350 words before Home** (*measured*, incl. 6 tour pages). Twin and Campus are explained twice, Apple Health is asked for again at the end. One goal question says it "won't change your training plan" | Effort before any value | **high** | Ask only what changes the first plan, explain things where they appear. Alternative: keep the pages, make them skippable | Count pages; watch a newcomer | Jacob's branch: seven pages ending in the first workout |
| X7 | **Two menus on Home.** Doors and tab bar lead to the same places. The bar has pictures without words and covers text | Half the screen repeats navigation | **high** | One card, no doors, words in the bar. Alternative: keep the doors, drop the bar on Home (the rule of 8 December) | "Where do you tap to train?" | Jacob's branch: bar with words. Doors still there |
| X8 | **The page dots show the wrong page** on Home | Small, but on the first screen | low | Disappears with X7 | Open Home before the check-in | Open |
| X9 | **Workout tab: 28 buttons in 8 blocks, 2,742 points long**, 3.1 screens. The reason for today's workout appears on the card, in "Why this?" and again in the preview | Today's workout competes with seven other blocks | medium | Today and this week in front, the rest behind "More". Alternative: fold the lower blocks | Buttons and length again | Largely rebuilt on Jacob's branch, not seen |
| X10 | **"Extra information"** hides the most personal page, *What I know about you* | The name says "skip me" | medium | Call it what it is | "Where does ATHLE show what it knows about you?" | Open |
| X11 | **Someone who joined today is offered "Your season review"** | Nothing to review | low | Only after a season tracked in ATHLE | New athlete after the season | Not checked on the branches |

## Reading and using

| ID | What happens today | Why it matters | Severity | Fix, and alternative | How to check | State |
|---|---|---|---|---|---|---|
| X12 | **Large text breaks pages** on a small iPhone: "S-e-a-s-o-n" one letter per line, titles cut off at the left edge, "Cam-pus", "Stren…" | People who need large text can't finish setup comfortably | **high** | Stack things vertically at large sizes. Alternative for small tiles: a limit on growth, never for sentences | The same walk-through at the largest sizes | Partly on Jacob's branch (setup, season dates) |
| X13 | **The "30-second check-in" has 8 questions and 15 taps** the first time (*measured*; time not measured) | A broken promise on the first day | medium | Say "8 short questions", or ask less on day one. Pain and illness always stay | Count taps, time five people | Jacob's branch plans both, neither visible yet |
| X14 | **Bars that mean two things.** More bars are good for sleep and energy, bad for soreness and stress. "Not sure" has the fullest bar | Tired people tap by picture | medium | No bars, the words are enough. Alternative: bars only for sleep | Five people, quick answers | Open |
| X15 | **Kilograms next to pounds**: "Strength +8 kg" beside "Improvements +13.23 lb" for the same lift, with pounds chosen | Looks like two different results | medium | One unit everywhere, rounded | Twin page with pounds | Not traced in code |
| X16 | **The equipment list offers every sport's gear**: a soccer player sees bat, puck, racket and skates | Long list, wrong feeling | low | Own sport first, "more" for the rest | Setup with soccer | Jacob's branch: three answers, sport gear first |
| X17 | **First launch: Apple's message "You have changed the icon"** over the welcome page, in winter | The first thing a newcomer sees looks like an error | medium | Winter icon only on request | Fresh install in winter | Jacob's branch: only on request |

**Small targets** (*measured*, 44 points is Apple's minimum): the main buttons are fine. Too low are "Why this plan?" (18), "Train as planned instead" (18), the sport switch on Home (34), "Leave team" (18) and "Restore purchases" (14). The visible size was measured. The area that reacts may be larger.

**VoiceOver:** every button had a name in the recordings except one hidden element marked "UNLABELED" on Home and in the workout. It lies under a menu that does have a name, so it may be a recording effect. Needs a real phone.

## Pictures

Home before the check-in. First and second: page one is open, the dots say page two. Bar over text, clock over text. Third: the Twin.
![Home before the check-in](pictures/home-before-check-in.jpg)

Large text, dark mode, small iPhone.
![Large text on a small iPhone](pictures/large-text.jpg)

The German app.
![The German app](pictures/german.jpg)
