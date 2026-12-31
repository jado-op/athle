# Design V9: light, misty, dotted

The owner sent 14 reference shots on 2026-12-07: a half-marathon running app concept with a glowing athlete,
pastel cards and dotted footprints. Their brief: "Redesign the whole App after these pictures… the foot graphic: put
the twin overview into the exact same style… really think through how to do it the smartest way possible."

## How we design (standing direction)

Dominik, 2026-12-26 ([P10](DECISIONS.md)). It holds for every feature, alongside the look below. Intelligence, architecture and what the
athlete touches are built together: a feature without an intended experience isn't finished, however good its logic.

**ATHLE feels** intelligent, premium, athletic, calm, precise, personal, alive and effortless, and is recognizable without its logo.
Not: a generic fitness dashboard, cards inside cards, gradients without a job, numbers nobody uses, an interface that looks generated.

**Utility or discovery** ([vision](VISION.md#attention), P11): decide first which one it is. Utility ends as soon as the athlete has what they came for: count the
taps, words and decisions, and let it end by itself. Discovery is the athlete's choice: it never stands in the way of utility and never asks for a return visit.
Every experiment names the athlete outcome it should improve. Time in the app is not one.

**Before the code**, answer in one line each: the athlete's problem · what they want · what they already understand · what must be clear at once ·
which information is really needed · the most natural way to do it · what can go · whether something fundamentally better exists.
Picture the ideal interaction first; then find the simplest way to build it. For a major new experience, make two or three *different*
versions that can be tapped, fed by real decisions, and choose by ease, number of taps, hierarchy, feeling, use, accessibility, effort,
consistency and whether it holds for other athletes ([example](project-one/day-change/README.md)).

**Every button and gesture**

| Ask | |
|---|---|
| Purpose | Needed at all? Could it happen by itself, or in something that exists? |
| Place | Where it's expected; one clear main action; reachable with one thumb, walking or between sets |
| Look | The label says what will happen. Enough contrast, at every text size |
| Behaviour | Tapped twice, not possible now, loading, offline, failed, change of mind, undo, harm by accident |
| Answer | Movement, haptic, open in place, a new screen, or deliberately nothing |

**Every state that really occurs:** first use · returning · full, missing and partial data · no wearable · no account · offline · loading · done · failed ·
out of date · empty history · interrupted · after a restart · cancelled · edited · a safety hold · small and large phone · large text · VoiceOver ·
Reduce Motion · light · dark · the longest translation. A screen that is only beautiful with perfect demo data is unfinished.

**Motion** shows what caused what, what moved and where something went. It never delays, never covers safety, and has a still version.

**Adapts to the moment** (morning, school, before, during and after training, rest, competition, travel, coming back), while navigation and
controls stay where they are. Never pretend to know the athlete better than the data does.

**One foundation:** the tokens and pieces of `DesignSystem`, `DesignV8` and `DesignV9`. Reuse first; a new shared piece only when it is needed a second time.
Jacob's canon (`docs/ux-fixes/design/canon.md`) is a proposal to learn from, not a rule: each of its decisions is judged on its own ([P12](DECISIONS.md)).

**Look at the real render** before calling it done: alignment, spacing, clipping, wrapping, contrast, touch targets, scrolling, keyboard, timing,
languages, small screen. Go through it as an athlete with one hand between sets, as a first-time user, and as someone with five seconds. Then ask
again: simpler, more natural, more beautiful, less effort, clearer, more useful? Refine, then report.
Review pictures come from `review-pictures.yml`; it sends nothing to App Store Connect and starts no distribution.

**Done has eight levels. Name each one separately, open ones included:** logic implemented · interface implemented · interaction verified ·
automated tests passed · visually inspected · accessibility checked · verified on a device · validated with athletes.
Passing tests are never proof that something looks right.

### The thoughtfulness standard

Dominik, 2026-12-30 ([P15](DECISIONS.md)). Permanent, for every part of ATHLE. The reaction we work for: *"Wow. Someone actually thought about that."*
**Complexity is our responsibility. Clarity is the athlete's experience.**

**Four levels.** Functional: it works. Good: easy to use. Excellent: intuitive, beautiful, reliable, understandable. Exceptional: it sees a real need coming,
takes effort away or prevents an avoidable problem. Always look for the exceptional version; build it only when the athlete gains from it, never to show off.

**The athlete never works for the software.** Before asking, check whether ATHLE already knows. Keep what was entered, remember sensible preferences, make correcting easy.
A default is never recorded as something the athlete said. Use the sport's own words, the region's dates and units; explain a term where it matters.
An important decision is never made silently.

**Walk through it** in your head and in the running app: what are their hands doing, where are they, how tired, how much time? What do they expect, misread, hesitate at?
What is annoying the hundredth time? What can be remembered, simplified, removed? What should happen right afterwards? The first use and the thousandth both count.

**Real life interrupts.** Double tap, wrong answer, change of mind, leaving halfway, a call, music, no internet, a restart, late watch data, another time zone,
a missed workout, back after months, a calendar that disagrees, half a sync, new safety information in the middle. Valid progress stays, nothing happens twice,
nobody starts over without need, undo where it helps. Convenience never gets past safety.

**When the system gets smarter, the screen gets simpler.** The most useful answer first, depth one tap away, uncertainty said once and briefly.
Plan understood in 20 seconds and phone away: that can be the ideal visit.

**Refine before calling it done.** Look as a first-timer, somebody returning, somebody tired, somebody new to technology, an experienced competitor, without a wearable,
short of time, with accessibility features on. Name the most frustrating detail, the most unnecessary step, the most confusing sentence, the least polished element,
the likeliest interruption and the best chance to be thoughtful. Fix what matters; don't invent problems to fill the list.
Updates to the founders point out small details like these now and then, with the real render.

### Three questions

Dominik, 2026-12-31 ([P16](DECISIONS.md)). ATHLE is not meant to be a very polished version of an ordinary fitness app. So before improving anything:

1. Can this interaction be better?
2. Can it be left out entirely?
3. **Is there a fundamentally better way to solve the problem behind it?** This one matters most.

Think as an athlete who has never used a fitness app and expects nothing. Then as one who is tired, late for training, distracted, holding the phone in one hand,
unsure of their week or new to training science. Intelligence shows by being useful, never by being complicated. Clarity and beauty are not traded against each other
or against convenience. An exceptional idea outside the project goes to the [roadmap](ROADMAP.md), not into the build.

## What the reference does

| Element | In the shots | What it does for the reader |
|---|---|---|
| Canvas | Pale lilac-grey (≈ #ECEBF1), a white bloom high up, soft colour light low down | Calm and airy. The cards carry all the colour. |
| Hero figure | A white, glowing athlete, blurred into the canvas | Says "this is about you" without a photo. |
| Aura cards | Squircles (~34 pt radius) with a soft vertical pastel gradient: lemon, lilac to violet, coral to magenta, slate to green. A smoky haze on the top edge, fine film grain, a bright inner edge, a soft drop shadow | Each card has one colour and one job. The haze and grain make it read as a lit object, not a flat fill. |
| Numbers | Very large and thin ("21K", "171", "29.60"), with a small light unit beside them ("SPM", "KM") | The number is the message; the unit stays quiet. |
| Labels | Small, light, sentence case ("Cadence", "Contact time") | They name things and step back. |
| Dot language | Footprints drawn as halftone dots; dotted crosshair guides with small end nodes; dotted arcs (the HRV tile); dotted gauges | One drawing language for data, so it all reads as one instrument. |
| Glass pucks | A frosted lens with a bright rim and a white centre dot, on the points that matter (heel and toe pressure, route position) | Shows exactly where to look. One accent colour, lemon, marks a lit point. |
| Controls | Round glass icon buttons in a side rail; frosted day pills with a check puck; a charcoal "Next step →" pill | Glass for everything you can press; one dark pill for the action. |

## How it maps to AthleteOS (the smart way: tokens first, screens follow)

The app has about 70k lines of SwiftUI, and CI is the only compiler. Redrawing each screen by hand would take weeks and
drift apart. Instead, V9 changes what every screen already reads:

1. **Dynamic ink.** Every ink token (`AppTheme.ink`, `secondaryText`, `fill`, `hairline`, `accent`, `onAccent`…) has a
   light value and a dark value. The app runs in the light scheme. A dark aura card sets the dark scheme on its own
   content (`AuraCard`, `environment(\.colorScheme, …)`), so the same token reads near-black on the mist and white on a
   violet card. The dark V8 design used white as its ink, so about 300 hard-coded whites became `AppTheme.ink`.
   That one change carries the light redesign into every screen.
2. **Aura tones keep their jobs, with new colours.**
   - Training is lemon (the run card).
   - Body is lilac to violet (the footprint and HRV cards).
   - Mind is coral to magenta (the oscillation card).
   - Games are slate to green (the contact-time disc).
   - Calm is frosted glass.

   Lemon is a light card with dark ink; the others are dark cards with white ink. Each tone also has a small mark colour
   that works on both surfaces (mustard, violet, magenta, green on the mist).
3. **Glass for everything pressable.** Secondary and quiet buttons, chips, choice rows and round icon buttons are frosted
   glass with a bright edge. The primary button is the charcoal pill. The tab bar is a glass pill with a charcoal capsule
   on the open tab.
4. **One dot language** (`DesignV9.swift`):
   - `HalftoneAnatomy` and `HalftoneFigure` draw the body as a staggered dot grid. Each dot knows the muscle under it,
     so the training heat is shown by dot size and strength, with the hardest work in the lemon spark.
   - `GlassPuck` is the lens.
   - `DottedPath` / `DottedGuide` are the guides with end nodes.
5. **The twin is the footprint card.** The stage is a lilac aura card with the halftone body and a dotted crosshair
   (down the middle, across the hips). The four readings are pinned by dotted guides to glass pucks on the body. The
   values are thin 26 pt numbers. A lit reading turns its puck's centre and its value lemon, with a still ring.
   - Every body map in the app (the week view, muscle training, the reading zoom) uses the same halftone, because
     `TrainingBodyView` draws it.
   - The three boxes under the stage are small aura tiles in their area's tone (Performing lemon, Changing lilac,
     Mind coral), like the reference's HRV and body tiles.
6. **Type.** Headlines and questions drop to regular weight, section labels to medium. Big figures of 48 pt and up are
   thin, smaller ones light. Units are small and regular.

## Rules (V9)

- The canvas is the mist (`MistBackground`), never black. The Watch stays dark and keeps its V8 card colours (on hold).
- Colour lives in aura cards and only where it has a job. Several tiles in one place are fine when each is a different
  kind (the twin's three boxes). Never two cards of the same tone side by side for decoration.
- Use the ink tokens, never `Color.white`/`.black` for text, lines or fills. Exceptions:
  - glass highlights and edges (white by nature);
  - a camera overlay (the jump test);
  - the printable report;
  - QR codes.
- A drawing on a dark card sets the dark scheme on itself, so tokens resolve white.
- One accent, the lemon spark (`AppTheme.spark`), and only for a lit point: a lit reading or the hardest-worked dots.
  It never fills a button.
- Dots are for data (halftone, guides, sparkline points). Never decorative dot patterns.
- Nothing loops (the twin boxes' rotation stays the owner's one exception). The stage builds once per new reading:
  the heat fades onto the halftone, the guides draw, the pucks settle. Reduce Motion skips all of it.

## Component pass (design audit, 2026-12-07)

- Contrast on the mist:
  - `secondaryText` is ink at 0.68 and `quietText` ink at 0.62. Headline soft words are ink at 0.52.
  - On a dark card, `secondaryText` is white at 0.85 and `quietText` white at 0.75.
  - Every tone colour's light value is text-safe (4.5:1 or better): mustard #7A6200, green #177A42, cyan #0E6F88,
    magenta #A8336F, amber #8A5A00, danger #C02626.
  - `mutedText` is only for disabled controls and decoration.
- The app tint is charcoal (`AppTheme.accent`), so system controls (toggles, date pickers, links, the cursor) are
  charcoal, never mustard or green.
- Chosen answers:
  - Rows and answers (`OptionRow`, the check-in `ScaleList`, chips) are glass. The chosen one gets the brighter plate,
    an ink edge and a check puck (`CheckPuck`).
  - Compact value grids (effort 0–10, weekday circles, ratings) keep the charcoal fill: one tap, one glyph, no room for
    a puck.
- Buttons and controls:
  - Charcoal is for the action, the tab bar's open tab, the segment thumb and those compact grids.
  - One segmented switch, `SegmentSwitch`: a glass track and a charcoal thumb that slides.
  - Toolbar ✕ is a 36 pt glass circle; toolbar ✓ is a charcoal circle. Both sit in a 44 pt target.
  - Compact pills (`.primaryCompact`, `.secondaryCompact`) for actions inside cards. Quiet buttons are 44 pt high.
- Tiles:
  - The Workout week tiles and Home's glance tiles are glass. Today's week tile is the selected plate.
  - The past keeps full contrast; only its words step back.
  - Glance values are thin 28 pt numbers.
- `Tag`: ink text, with a dot and a wash in its colour.
- The rest ring's track is a ring of dots.

## Rhythm (owner, 2026-12-07: "uneven spacing and stuff like this is all over the app … everything really thought through")

Every distance, size and radius comes from one scale (`Space`, `Layout`, `Radius` in `DesignV9.swift`). A number
outside the scale needs a reason in a comment next to it (an optical correction, a drawing's own geometry).

- **Spacing scale**: 4 · 8 · 12 · 16 · 20 · 24 · 32 · 40 (`Space.xxs … Space.xxxl`). No 3, 5, 6, 7, 10, 14, 18, 22, 26, 28.
  Exceptions: 0 and 1–2 pt inside a tightly set number/unit pair or a hairline.
- **Page margin**: 20 on every screen, sheet and flow (`Layout.page`, `.pageMargins()`). Never 16, 18, 24 or 28.
- **Page rhythm**: title block → first section 24 (`Space.xl`); section → section 32 (`Layout.section`); a section's
  title → its content 12; cards/rows/tiles of one section 12 apart; a footer (help text, privacy, delete) 40 above.
- **Inside cards**: every card (glass or aura) has 20 inside (`Layout.card`) on all sides; compact tiles (glance tiles,
  week tiles, grid tiles, rows in a list card) 16 (`Layout.tile`). Groups inside a card 16 apart; a text pair (title →
  detail, number → label) 4; meta lines 8.
- **Radii**: card 28 (`Radius.card`, aura cards too), tile 20 (`Radius.tile`: a tile in a grid or nested in a card),
  control 14 (`Radius.control`: text fields, option rows, value cells), small 8 (marks, bars), capsules for pills and
  chips. A nested surface is always rounder-to-tighter: card 28 → tile inside it 20 → control 14.
- **Top bars**: a custom popup or flow starts with `SheetTopBar` (✕ or ‹ left, a progress bar or a centred title, at
  most one round button right), 44 pt round buttons (`CircleIconButton`, `ConfirmCircleButton`). A navigation-bar
  popup uses `CloseToolbarItem` / `ConfirmToolbarItem` (on iOS 26 the bar's own glass, our glyph inside). Never a
  second ✕, never a "Cancel"/"Done" text button next to a ✕.
- **Titles**: a page title is `ScreenTitle` (34 regular); a question in a flow is `QuestionTitle` (30 medium) — every
  one-question page, whatever flow it is in; a section is `SectionHeader` (22 medium); a card's title 20 medium
  (`.scaledFont(size: 20, weight: .medium, relativeTo: .title3)`); a row title 17 medium; body `.body`; details
  `.subheadline` in `secondaryText`; meta `.footnote`/`.caption` in `quietText`. Eyebrows above card titles are
  `.footnote` medium in `secondaryText`, sentence case.
- **Rows**: a list card's rows share one leading edge for the glyph (28 pt column) and one for the text; a hairline
  divider starts at the text's edge, never under the glyph; rows at least 56 pt tall; the chevron is `.footnote`
  medium in `secondaryText`.
- **Bottom action**: full width, `Layout.page` from the sides, `Layout.actionBottom` (16) above the safe area;
  secondary text actions under it centred, 44 pt tall.
- **Grids**: equal columns, equal gaps (12), cells the same height in a row; no orphan in the last row when the
  count allows (0–10 effort: 0–5 over 6–10 with 6 equal columns, or one row that fits).
- **Alignment**: text inside a card starts at the card's padding; nothing hangs 2–4 pt off the shared edge; numbers
  and their units share a baseline; icons are optically centred on the first text line.
