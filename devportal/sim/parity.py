#!/usr/bin/env python3
"""Does the simulator feed the engine everything the app feeds it? python3 devportal/sim/parity.py (from the repo root)
Compares which TrainingDay / AthleteKit inputs `TodayEngine.swift` sets with those `Simulation.swift` sets, and one rule both copy
by hand. A new input on one side fails until the other side has it or it is listed below with a reason.
It proves the same doors exist, not that the same values come through them."""
import re, sys
R = lambda p: open(p, encoding='utf-8').read()
APP, SIM = R('app/Shared/Sources/TodayEngine.swift'), R('devportal/engine/Sources/aos-engine/Simulation.swift')
KNOWN = {  # input: why only the app sets it
    'practiceConfirmed': 'an athlete saying yesterday’s practice happened; every simulated practice counts as told',
    'practiceCovers': 'what a kind of practice trains (dry land, erg); simulated practices have no kind',
    'practiceKindNoun': 'words only',
    'pushUpsThisWeek': 'the push-up counter on the Workout tab',
}
def fields(path, name):
    s = R(path); s = s[s.index('struct ' + name):]; s = s[:re.search(r'\n}\n', s).start()]
    return set(re.findall(r'\n    public var (\w+)\s*:?[^{\n]*(?=\n)', s))
def sets(src, f): return {x for x in f if re.search(rf'\.{x}\b\s*(=(?!=)|\.append|\.insert|\.formUnion)|\b{x}:', src)}
bad = []
for name, path in (('TrainingDay', 'app/Shared/Sources/WorkoutEngine.swift'), ('AthleteKit', 'app/Shared/Sources/SessionBuilder.swift')):
    f = fields(path, name); a, s = sets(APP, f), sets(SIM, f)
    if len(f) < 8: bad.append(f'{name}: only {len(f)} inputs read, the check itself is broken')
    bad += [f'{name}.{x}: the app sets it, the simulator does not' for x in sorted(a - s - set(KNOWN))]
    bad += [f'{name}.{x}: the simulator sets it, the app does not' for x in sorted(s - a)]
    bad += [f'{name}.{x}: listed as app-only, but the simulator sets it now' for x in sorted(set(KNOWN) & s)]
    print(f'{name}: {len(f)} inputs, app sets {len(a)}, simulator {len(s)}')
# Yesterday's landings: the same groups and the same limit on both sides.
rule = lambda s: (re.search(r'group\.hasPrefix\("(\w+)"\) else \{ continue \}', s).group(1), re.search(r'jumpedYesterday = landedYesterday >= (\d+)', s).group(1))
if rule(APP) != rule(SIM): bad.append(f'landings: app {rule(APP)}, simulator {rule(SIM)}')
print('\n'.join(bad) if bad else 'Same inputs on both sides, apart from: ' + ', '.join(KNOWN)); sys.exit(bool(bad))
