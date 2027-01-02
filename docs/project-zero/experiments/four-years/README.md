# Four invented years: how to repeat it

From the repository root, with Docker and a built simulator (`aos-engine`, see `.github/workflows/simulation.yml`):

1. `python3 docs/project-zero/experiments/four-years/make.py OUT` writes 96 athletes into four folders.
2. `aos-engine suite OUT/0 RESULTS/0`, the same for 1 to 3, with `SWIFT_DETERMINISTIC_HASHING=1`. About 40 seconds an athlete, 15 minutes with four at a time.
3. `analyse.py RESULTS summary.json` prints the table in `results.txt`.
4. `calendars.py` writes the games-or-meets test into `cg/`; `calendars-read.py RESULTS calendars.json` reads it.
5. `levels.py make DIR`, then `levels.py read RESULTS`: one setting changed.
6. `progression-rules.py`: five progression rules, no engine needed.
7. `charts.py summary.json calendars.json OUT`.

The raw results (about 400 MB) are not kept; the seeds make them again. Everything is invented. No real athlete data.
