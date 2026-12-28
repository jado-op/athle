# The directions in detail

Shared by all:

- The four tabs Home · Twin · Campus · Workout, always with words.
- One main card or area on Home, the same example athlete, the same copy.
- Exercise figures come from the app's own rig, and the body from the app's own anatomy. Nothing was redrawn.
- Campus shows the finished lesson "One test is a snapshot", with its own made-up example, Noor.

## A · Calm Light

**Character:** quiet, warm, exact. **World:** morning light on a misty field. **Signature:** the dotted line from "You said" to "We changed".

| Topic | Decision |
|---|---|
| Type | Apple's system font, regular weight. One thin large number per card. |
| Colour, light | Mist `#ECEBF1`, ink `#1A1820`. Lemon for training, lilac for body, coral for learning. One coloured card per area of the screen. |
| Colour, dark | Near-black `#0B0B0F`. The cards keep their colours. |
| Spacing, composition | V9's scale: 20 at the edges, 20 inside cards, 28 corners. One lit card, then one plain list. |
| Navigation | Jacob's solid bar with icon and word. |
| Motion | The dots of the body fill in once after the check-in. The dotted line then draws from cause to change. |
| Haptics | One soft tap when the plan changes, a firm one on "Set done". |
| Charts | Dots on dotted stems, with a soft band for the usual range. |
| Body, exercise figure | Dotted body: empty before the check-in, today's muscles after it. Today's cartoon figure in the workout. |
| Science | One coloured card with one picture. The study sits behind one row. |
| One hand | Buttons sit low in the card; in the workout they are at the bottom edge. |

## B · Team Sheet

**Character:** direct, plain-spoken, athletic. **World:** the sheet in the changing room; in the dark, a tactics board. **Signature:** the blue pencil. It is used only for what ATHLE changed.

| Topic | Decision |
|---|---|
| Type | Large condensed headlines, a plain text face. Sofia Sans stands in; Apple's condensed system font could do it. |
| Colour, light | Cool white `#F3F5F4`, green-black ink `#12201B`, pencil blue `#1746C7`. |
| Colour, dark | Board green `#16241E`, chalk `#EDF3EF`, light pencil `#A9C1FF`. |
| Spacing, composition | Ruled lines instead of cards. Rows at least 44 high. |
| Navigation | Words only, with a thick line over the open tab. |
| Motion | The pencil crosses out the old value and the new one appears. Nothing else moves. |
| Haptics | One light tick for each line crossed out, three at most. |
| Charts | Small rulers and tables with the value written at the end. |
| Body, exercise figure | Anatomy as an inked plate, hatched where the work was. Start and bottom position side by side. |
| Science | Reads like a page, with the example as a four-line table. |
| One hand | The main button is always just above the tabs. |

## C · Long Exposure

**Character:** kinetic, observant, open. **World:** the early photographs that caught one movement many times on one plate. **Signature:** past filled in grey, now bright, ahead only an outline.

| Topic | Decision |
|---|---|
| Type | Wide headlines, a normal-width text face. Archivo stands in; Apple's expanded system font could do it. |
| Colour, light | Cloud `#E6EAED`, ink `#0E151B`. V9's lemon `#F2EC6B` marks only "now". |
| Colour, dark | Deep petrol `#1B2E38`; the same lemon marks "now". |
| Spacing, composition | The picture fills the top half, edge to edge. Words and buttons sit below it. |
| Navigation | Words on a line; the lemon dot sits on the open tab. |
| Motion | Dragging along the line moves through the days. After the check-in the outline becomes a filled figure. |
| Haptics | A tick at each day while dragging, a firmer one at today. |
| Charts | Lines over the same twelve weeks, value at the end. |
| Body, exercise figure | The athlete in motion. The anatomy opens from the Body line. |
| Science | The explanation is the picture: four jumps side by side. |
| One hand | Best of the three. Everything to press is in the lower half. |

## D · Recommended mix

A's page with one idea from B and one from C. Everything not listed here is as in A.

| Screen | From A | Added | Left out, because it crowded the screen |
|---|---|---|---|
| Home, before | Everything | Nothing | |
| Home, after | Lemon card, dotted body, dotted line | B's crossed-out 37 and the two crossed-out exercises, in the card's own ink | B's blue pencil and exercise table; A's sentence "6 minutes shorter" (the numbers say it) |
| Workout | Everything | Nothing | |
| Twin | Headline, one lilac card, dotted drawing | C's four lines, drawn in A's dots; lemon marks only today | A's large body with pinned readings; C's jump figures and broad-jump line |

- **VoiceOver:** "31 minutes, was 37." "We took out: Eccentric Step-Down, Farmer's March."
- **Body:** still on the Twin, small; the full body view opens from the Body line. That screen is not drawn.
- **Risk:** the Twin loses its big figure, which the owner asked for earlier. Jacob should decide that knowingly.
- **Cost:** small to medium for Home; medium for the Twin, whose first view is new.

## States and access

| Topic | A | B | C |
|---|---|---|---|
| Loading | Card in place, dots at their faintest, no shimmer | Lines in place, values blank | Line drawn, figures as outlines |
| Empty | "Still learning: 4 of 10 rated games" on the card | The row says what is missing | The line stops at the last known day |
| Error, offline | The last plan stays; one line says when it was made | The same, as a note under the date | The same, under the headline |
| Largest text | Dotted body leaves; Start sticks to the bottom | Columns become rows | Picture leaves, words stay |
| VoiceOver | "You said… We changed…" is read as one item | "Removed: Eccentric Step-Down", never only a line through it | The strip is one adjustable item: swipe up or down by day |
| Reduce Motion | Final state at once | Correction already made | No dragging motion; days change in place |
| Languages | Text is always whole sentences | Condensed type gives long German words most room. Japanese needs a system-font version | Wide type switches to normal width when a title would break |
| Small iPhone | The list scrolls under the card | Exercise list shortens to the main lifts | Strip becomes lower, text keeps its size |

At the largest text, "Swap or skip" moves into the ⋯ menu so that "Something hurts?" can stay on screen. The table above
describes the intent. Only the largest-text row was rendered.

## Honest comparison

| | A · Calm Light | B · Team Sheet | C · Long Exposure |
|---|---|---|---|
| Strength | Calm at once; the body shows what today trains | The change needs no explaining; most information without crowding | Unmistakably about sport; best picture of development |
| Risk | Could drift back to many coloured cards | A list can feel like homework to a 13-year-old | Figures must suit all 60 sports and body types; easy to overdo |
| Cost in SwiftUI | Small to medium: mostly removing and rearranging | Medium: new type, lines, body plate; every screen changes | Large: new time strip, figure rendering and dragging, on every sport |
| Survives from V9 | Nearly all: mist, card colours, dotted body, glass, spacing | Spacing, words, the anatomy data | Lemon spark, the rig, spacing |
| Survives from Jacob's branch | Now card, tab bar, workout buttons | The Now card's logic and words, workout buttons | The Now card's logic and words, workout buttons |

## What is Jacob's

Read from his branch `claude/ux-fixes`. Nothing there was touched.

- **The Now card.** One card, one state at a time, one main button and one quiet link. "How are you today?", its line and
  "Skip for now" are his words. All three directions use this idea.
- **The tab bar with words** on solid ground. A uses it almost unchanged.
- **"Something hurts? Stop and tap here" and "Swap or skip"** above the big button in the live workout. All three use them.

His Now card gives a reason such as "Easier, practice was hard yesterday." The concepts add what exactly left the plan.

## What the mock-ups leave out or assume

- The real change also swapped the adductor and hamstring exercises for others and changed the last stretch. The card
  names only what was removed and what stayed.
- The example is a 60-minute gym choice, in season, three days before a game.
- Mia's Twin values are made up. Each is a kind of sentence the Twin already has data for, but "calm 3 to 4 of 5" and the
  lesson count would need new wording there.
- The study row quotes the lesson: 93 physically active students, results varying by 2.4 to 4.6 % between trials.

## Run it again

`OUT=<folder> node render.mjs abcd` in [src](src/) writes the pages to `src/html`, the pictures to the folder, and the
contrast, tap-size and overflow checks. Fonts: Inter, Archivo and Sofia Sans, all under the SIL Open Font License.
