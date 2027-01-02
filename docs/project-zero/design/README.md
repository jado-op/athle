# Three looks for ATHLE, and a recommended mix

Concept pictures for a decision. Not app code, not a redesign in progress. Mia, 17, midfielder, is made up.

![The same moment in all three](overview.jpg)

The same morning three times: Mia said yesterday's practice was hard, and her session went from 37 to 31 minutes.
That change is real output of the app's workout engine for this made-up day ([engine-example.json](src/engine-example.json)).

| | A · Calm Light | B · Team Sheet | C · Long Exposure |
|---|---|---|---|
| Idea | One lit card on a quiet, misty page | The sheet a coach pins up, corrected in blue pencil | One line of time, with the athlete's movement printed along it |
| Best at | Warm, familiar, closest to today | Showing exactly what changed | Showing development over months |
| Weak at | Least new; the colours need discipline | Can feel strict; sport feeling comes only from type | Most drawing work; the picture disappears at the largest text |
| Work to build | Small to medium | Medium | Large |

## Recommendation: D, the mix

**Build A, and take one idea each from B and C.** This is what it looks like:

![D, light](d-recommended-mix-light.jpg)
![D, dark](d-recommended-mix-dark.jpg)

1. **A is the base.** It keeps V9, the dotted body and the colours, and it fits the pieces Jacob has already built.
   Home before the check-in and the workout are exactly A's.
2. **From B, the correction.** 37 is crossed out beside 31, and the two removed exercises are crossed out by name.
3. **From C, the four lines.** On the Twin, Performing, Body, Mind and Learning each run over the same twelve weeks.
   That shows the whole athlete, not only the anatomy.

Three things did not fit calmly, so I left them out: B's blue pencil (a second accent on the lemon card), C's row of
figures, and A's large body card on the Twin (the body is now small, beside the headline).

## The pictures

**A · Calm Light**
![A, light](a-calm-light-light.jpg)
![A, dark](a-calm-light-dark.jpg)

**B · Team Sheet**
![B, light](b-team-sheet-light.jpg)
![B, dark](b-team-sheet-dark.jpg)

**C · Long Exposure**
![C, light](c-long-exposure-light.jpg)
![C, dark](c-long-exposure-dark.jpg)

**Small iPhone, largest text, German.** The main button on Home and in the workout and "Something hurts?" stay on screen in every one.

![Largest text](largest-text-german.jpg)
![D, largest text](d-recommended-mix-largest-text.jpg)
Left to right: D's Home, D's Twin, and the whole Twin page.

## One finding that matters for "You said → we changed"

I ran the same day with a 30-minute session. The engine gave the reason "hard practice yesterday" and its sentence
"today has fewer leg sets", but **the exercises and minutes were identical**. So the card must compare the two plans and
appear only when something really differs. A reason on its own is not proof of a change.

In the same output, the summary still says "everything is fresh" beside the hard-practice reason. That contradicts it.

## What was checked, and what was not

- Contrast was measured on every picture, light and dark. All text a person can see reaches the WCAG AA level.
- Every button drawn is at least 44 × 44 points.
- I looked at every light and dark screen and at the largest-text screens.
- **Not checked:** a real iPhone, VoiceOver, motion, haptics, Japanese, and athletes' opinions. In B and C the fonts are
  stand-ins; A and D use Inter in place of Apple's own font.

More: [each direction in detail](directions.md) · [the principles](principles.md) · [source](src/)
