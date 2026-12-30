# The living week, in the app

Project 2C, asked for by Dominik on 30 December 2026. Branch `claude/project-2c-native-living-week`, from the approved [foundation](../../FOUNDATION.md).
The behaviour was worked out in a browser ([2B](../living-week/README.md)); here it is rebuilt for a real iPhone, not copied.

**State:** started. Nothing is on master, released or deployed.

## The idea

The athlete's week is on the screen from the first question to Home. It fills in as ATHLE learns, and what the athlete told us always looks different from what ATHLE suggests.

## Rules for the build

- The setup we have stays in the app and can be switched back until athletes have tried both.
- Same planner, same storage, same safety questions as today. No second way to plan a week.
- No workout is shown before ATHLE knows enough for one. What isn't known is said.
- Trying a change never touches the confirmed week until the athlete keeps it.
- Rest and "nothing extra" are real answers.
