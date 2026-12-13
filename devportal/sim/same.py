#!/usr/bin/env python3
"""Fail when two suite runs differ: the engine must give the same plan whatever the process's hash seed.

    python3 devportal/sim/same.py RUN_A RUN_B

Swift randomises Set and Dictionary order per launch; a choice that follows that order (a float sum in
dictionary order, the first element of a Set) would give one athlete different sessions on different app
launches. CI runs the suite under two random seeds and compares every scenario's JSON (key order ignored,
list order not)."""
import json, os, sys

a, b = sys.argv[1], sys.argv[2]
names = sorted(f for f in os.listdir(a) if f.endswith('.json'))
bad = 0
for name in names:
    x = json.load(open(os.path.join(a, name)))
    y = json.load(open(os.path.join(b, name)))
    if x == y:
        continue
    bad += 1
    day = next((dx['day'] for dx, dy in zip(x.get('days', []), y.get('days', [])) if dx != dy), None)
    print(f"{name}: differs between hash seeds" + (f" (first on day {day})" if day is not None else " (summary only)"))
print(f"{len(names) - bad} of {len(names)} scenarios identical across hash seeds")
sys.exit(1 if bad else 0)
