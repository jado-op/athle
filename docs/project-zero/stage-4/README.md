# Project Zero, stage 4 · The app as an athlete sees it

For Dominik and Jacob. 2026-12-25. An audit: **nothing was redesigned.** All athletes are invented.

## The answer in one page

**ATHLE looks calm and its workout screen is good. But it explains itself too much, says the same thing in several places, and breaks when conditions aren't ideal.**

1. **The first real value comes late.** A new athlete passes 27 pages with about 1,350 words before Home. The first check-in then takes 15 taps and is called "30-second".
2. **Home has two menus.** Three coloured doors lead to the same three places as the bar just below them, and that bar covers what's underneath.
3. **Home states a result before it asks.** "Your recovery is 11 %" stands above "Start with a check-in". An athlete reads a verdict before saying a word.
4. **The Workout tab is a warehouse.** Today's workout, then seven more blocks, a little over three screens long.
5. **Large text breaks the app.** On a small iPhone, "Season starts" runs down the screen one letter per line.
6. **The German app is partly English.** Even the pain warning reads "Dein knee tut wieder weh: 22 Nov and 13 Dec". Our translation check still reports 100 %.

**Our recommendation:** keep the four areas, give Home **one card** that says what to do now, and make one habit ATHLE's own: **"You said → we changed"**. Jacob's branch `claude/ux-fixes` already goes this way in large parts. We support it and list below what it doesn't settle yet.

## What we looked at

- **1,167 screenshots** of the running app, taken on 21 and 22 December by Jacob's walk-through: a new athlete, a new athlete with large text in dark mode on a small iPhone, a new German athlete aged 13, and an invented athlete with weeks of data, in English and German. We viewed a broad selection of them, not every one. Sizes, words and buttons were read by script from the recorded screen contents.
- They show **master** (`a17ef04`), the version testers have. Where our branch or Jacob's has already corrected something, the [findings](01-findings.md) say so.
- Jacob's branch was **read as code, not seen running**. It is unfinished: his count says 270 of 666 points done.

**Not checked:** a real iPhone, VoiceOver being spoken, vibration, animation smoothness, speed, colour contrast, landscape, offline and server errors, a real purchase, five of seven languages, and **no athlete was asked**. That last gap matters most.

## The pages of this report

| | |
|---|---|
| [Findings](01-findings.md) | 17 points with evidence, effect, fix and how to check it |
| [In the gym](02-gym.md) | Taps counted for a tired athlete with one hand free |
| [Direction](03-direction.md) | Three ways to arrange the app, and what could make it unmistakably ATHLE |

## Preserve, improve, replace, remove

| | |
|---|---|
| **Preserve** | Workout screen with one main button · "Something hurts?" in sight · Undo · drawn figures · one question per page · pain warning first on the Twin · evidence behind every statement · Edit week · the plain "Nothing for sure yet, I'd rather wait than guess" |
| **Improve** | Large text · translated sentences · interval workouts · equipment list · first check-in |
| **Replace** | Two swiped Home pages and three doors → one card and today's order · 27 first pages → few questions, explanations where they're needed |
| **Remove** | Repeated "why" texts · the second Apple Health request · the system message about a changed icon on first launch |

## Decided by Dominik, 25 December 2026

Recorded as P6 in the [decision register](../../DECISIONS.md). A direction to prototype and test, not a finished design.

| # | Decision |
|---|---|
| **U1** | Yes: one adaptive main card on Home and one coherent navigation |
| **U2** | Yes: "You said → we changed", to prototype and test. Every explanation matches a decision the engine really made. Nothing is invented |
| **U3** | Yes: Workout shows today and this week first, the rest one level down |
| **U4** | "Twin" stays the working name. First find out what athletes understand. It should come to stand for the whole development, not only the body |
| **U5** | Dominik tests with 5 to 8 athletes, using made-up profiles and consent |

U1 and U3 change decisions from November and December. Jacob's branch already contains most of the first.
