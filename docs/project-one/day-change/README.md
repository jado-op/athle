# "Something different today?": three ways to do it

One made-up athlete (basketball, 17, off-season) on a day with practice and a gym workout. Practice is off, there are 25 minutes, there is no gym.
Every number on the page comes from the app's real planner: 24 plans for all combinations, none written by hand.

Open `index.html`. Rebuild (needs Docker): `sh run.sh <repo> <empty folder>`. Walk all three again: `node walk.js index.html <pictures folder>`.

| | A. Page by page | **B. One live page** | C. One sentence |
|---|---|---|---|
| Taps for the three answers and the yes | 7 | **5** | 8 |
| The workout is visible | After all answers | **All the time; it moves with every tap** | All the time |
| Correcting an answer | Go back | **Tap it again** | Open the word, choose again |
| Works in seven languages | Yes | **Yes** | Risky: word order breaks the sentence |
| Large text | Good | **Good; the workout scrolls with the page** | Lines get long |
| Hides choices | No | **No** | Yes, until a word is tapped |
| Feeling | A form | **A conversation with the plan** | Elegant, but a puzzle at first |

**Chosen: B.** Cause and effect sit on one screen, so the page needs no explanation, no summary and no "done" page. Tell ATHLE opens the same page with
what it understood already lit, so speaking and tapping are one experience. Of the ten steps in the brief, five are one page
(say, interpreted, correct, preview, what and why); confirming closes it; undo waits under the workout it changed.

**What this can't show:** that athletes understand it. The choice rests on counted taps, rendered pages and judgement. Nobody but its makers has tried it yet.
