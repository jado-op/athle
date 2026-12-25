# How the parts should fit together

Part 10. A proposal to discuss. It reuses what exists and adds as little as possible. Details and line numbers: [stage 2](../stage-2/02-decision-architecture.md).

## In one sentence

**One list of today's facts goes in, one decision comes out, and every screen shows that same decision.**

```mermaid
flowchart TD
  A["Athlete says<br/>(check-in, Tell, taps)"] --> F
  C["Calendar and events"] --> F
  W["Watch and Health"] --> F
  M["Athlete model<br/>age, sport, place, season, history"] --> F
  F["<b>Today's facts</b><br/>each with source, time, known or assumed"] --> S{"Safety gate"}
  S -->|held| H["Rest, get help"]
  S -->|open| E["Training engine"]
  E --> D["<b>Today's decision</b><br/>workout + what changed + why"]
  D --> Home & Workout & Cal["Calendar"] & Watch["Watch, Lock Screen<br/>(no private words)"]
  D --> R["What happened"] --> M
  R --> T["Twin: development over time"]
  D -. "may suggest one lesson" .-> Campus
```

## Who owns what

| Part | Owns | Reads | Must never |
|---|---|---|---|
| **Athlete model** | Lasting facts: age, sports, place, experience, seasons, events, logged training | – | Guess and store the guess like an answer |
| **Today's facts** | One resolved list for a date | Model, calendar, answers, watch | Decide training |
| **Safety gate** | May this athlete train today? | Facts | Be skipped by any start button |
| **Training engine** | The workout and the reason | Facts, history | Talk to screens, or run twice with different inputs |
| **Competition and season** | Which phase, how close, how important | Events in the model | Change a day by itself: it only adds facts |
| **Athlete intelligence** (the Twin's thinking) | Patterns in the athlete's own record | History, answers | Say more than the count supports, or raise the load |
| **Twin** (the page) | Shows development | All of the above | Decide |
| **Campus** | Ideas, lessons, questions | At most: "this situation fits this idea" | Change training. Send answers to the plan or the Twin |
| **Home, Calendar, Workout, Watch** | Show and collect | The decision | Work something out for themselves |
| **Tell, notifications** | Words in, words out | Facts, decision | Claim a change that didn't happen |

## Three new pieces, no more

1. **Today's facts with their source.** Jacob's branch already has a `DayFacts` for the Home card. It holds what the card needs. The idea from stage 2 has the same name but also keeps *where a fact came from* and *whether it was assumed*, and feeds the engine. **Grow his into this one instead of building a second.** That needs both founders' sessions, because it touches both areas.
2. **The comparison.** The engine plans the day twice, with and without the last answer, and hands over the difference. On a test computer 2,784 workouts were planned in under 90 seconds, compiling included, so a second run per answer should not be felt; measure it on an old iPhone. This is what makes "You said → we changed" true.
3. **Events with a beginning, an end and an importance**, and seasons as a list. See [stage 6](../stage-6/README.md).

## What stays apart, on purpose

| Apart | Why |
|---|---|
| Campus answers from training and Twin | Learning must be free of consequences. Decided: no automatic change from learning |
| Pain, illness, mood, reflections from coaches and parents | Privacy promise. Also from Lock Screen and notifications |
| Safety gate from everything clever | It must be small, readable by a clinician and testable alone |
| Health readings from our server | They stay on the phone |
| Coach view from the Twin | A coach sees only what the joining screen names |
| Patterns from decisions | A pattern may ease a day, never push it |

## What we would not build

An event history that can replay everything (months without visible gain) · a second engine for seasons · a server that decides training · any outside AI for athlete data · a general "score of the athlete".

## Order, and how we notice mistakes

1. Tests first: 12 typical days, every screen asked the same question. Today's disagreements are listed as known.
2. The facts run **silently** beside today's code. Differences are listed, not shipped.
3. The gate and the engine switch over. Then Home, Calendar, Watch, Lock Screen, one by one.
4. The old second paths are deleted.

Each step can be undone on its own. The simulator must use the same code instead of its own copy, or it tests something else.

**The strongest objection.** Several weeks in which athletes see little. Our answer: step 2 alone makes "what changed" and "based on" possible, and both are visible. If the founders want one visible thing first, take the comparison: it works on the engine as it is.
