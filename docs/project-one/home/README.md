# Home in twelve situations, and the first use (prototypes)

Two pages, neither is the app. They run Jacob's own code from `claude/ux-fixes` (`NowCard`, `HomeList`, `FirstWorkoutPage`) on ATHLE's
planner, so every sentence of a card and every workout is what the app would decide. The athlete, their sleep and their week are invented.
Rebuild: `sh run.sh <checkout of claude/ux-fixes with built content> <empty dir>`.

**`home.html`** shows twelve days. It is Jacob's Home; there is no second design. Added: our "Changed today · Undo" line under his card.

| Question | Where Home answers it |
|---|---|
| What matters now? | The card's title, or the pain line above it |
| What should I do? | The one black button. On a rest day and after training there is none |
| Why? | The card's line. On an ordinary day only behind "See exercises" |
| What changed? | "Changed today: 20 minutes · was 46 min", with Undo |
| What can I change? | "Change today", always in the same place |

Still open and visible on the page: N24 (a short night nobody confirmed) and N25 (pain that adds a workout). Neither rule was changed.

**`first.html`** plays the first use up to the first finished set, in two versions.

| | App today | Jacob's setup | Shorter version |
|---|---|---|---|
| Pages until the first workout | 28 | 7 | 6 |
| Taps until then, digits not counted | about 35 | 12 | 8 |

"App today" is the recorded first start (soccer, with a position and a watch), one tap per page plus the choices. The others were counted
by the page itself (new to strength training, free day; two practice days in Jacob's). Seconds are not in the table: a script taps in 3
seconds, a person doesn't. The page times whoever tries it. Nobody has yet, so "under 90 seconds" is **not shown**.

**A finding for Jacob.** For athletes who are new or know the basics, the planner makes the same first workout on a free day
whether they pick gym, home or no equipment (6 of 6 cases). The place changes only the second offer and later workouts.
So the place question could come after the first workout, together with the practice days, and only athletes who train regularly see it before.
The price: the second offer ("At the gym right now? 18 min") disappears from the first page. The two safety questions stay in both.
