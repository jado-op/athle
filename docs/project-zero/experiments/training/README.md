# Stage 3 experiments

| File | Question | How to run |
|---|---|---|
| `main.swift` → `progression.txt` | What does the progression rule do to one lift over a year? | `sh run.sh <checkout> <empty folder>` (Docker) |
| `two-years/*.json` → `two-years.txt` | What changes for an athlete from year one to year two? | Build the simulator as in `.github/workflows/simulation.yml`, run `aos-engine suite two-years OUT`, then `python3 years.py OUT/*.json` |

The athletes are invented. In the two-year runs they complete every set and never change a weight themselves, so the kilograms show **what the rule would ask for**, not what
anyone would lift. In `main.swift` strength follows a curve we made up (30 % in a year, slowing down) with small daily variation. Both show how the software behaves, not how a body responds.
