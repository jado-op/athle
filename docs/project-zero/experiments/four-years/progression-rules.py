#!/usr/bin/env python3
"""Five ways to steer one lift, on the same invented athletes. python3 progression-rules.py
It shows how a rule BEHAVES (how often reps are missed, how long, does it ever come down). It can't show which one makes people stronger:
strength here grows the same whatever the rule does. Two workouts a week, one year, 3 sets, 2.5 kg steps, 300 athletes a cell."""
import random, statistics as S
STEP, N, W = 2.5, 300, 104
def most(one, reps): return one / (1 + reps / 30)
def can(one, kg): return max(0, int(30 * (one / kg - 1) + 1e-6))

class Hold:            # like the app after T13: two good ones at a weight, then up; never down
    target = 8
    def __init__(s, kg): s.kg, s.good, s.bad = kg, 0, 0
    def done(s, reps, left):
        if min(reps) >= s.target and (left is None or left >= 1):
            s.good += 1; s.bad = 0
            if s.good >= 2: s.kg += STEP; s.good = 0
        elif min(reps) < s.target: s.good = 0; s.bad += 1; s.miss()
    def miss(s): pass
class StepDown(Hold):  # the same, and 10 % less after two missed workouts in a row
    def miss(s):
        if s.bad >= 2: s.kg = max(STEP, round(s.kg * .9 / STEP) * STEP); s.bad = 0
class RepsFirst(StepDown):   # 8 → 10 reps at one weight, then up and back to 8
    def done(s, reps, left):
        if min(reps) >= s.target:
            s.bad = 0
            if left is None or left >= 1: s.target += 1
            if s.target > 10: s.target = 8; s.kg += STEP
        else: s.bad += 1; s.target = 8; s.miss()
class Effort(Hold):    # reps left in reserve decide: 4+ up, 0 down; nothing said = like StepDown
    def done(s, reps, left):
        if min(reps) < s.target: s.bad += 1
        else: s.bad = 0
        if left is None:
            if min(reps) >= s.target:
                s.good += 1
                if s.good >= 2: s.kg += STEP; s.good = 0
            elif s.bad >= 2: s.kg = max(STEP, s.kg - STEP); s.bad = 0
        elif left >= 4: s.kg += STEP
        elif min(reps) < s.target or left <= 0: s.kg = max(STEP, s.kg - STEP)
class Ask(RepsFirst):  # RepsFirst, but one miss after good ones waits, and a second asks why; a third of the time it was a bad day: keep
    def miss(s):
        if s.bad >= 2 and random.random() > .33: s.kg = max(STEP, round(s.kg * .9 / STEP) * STEP); s.bad = 0
CASES = {'about right, rates': (.75, 1, 0), 'about right, never rates': (.75, 0, 0), 'too heavy, rates': (1.15, 1, 0), 'judges effort badly (±2 reps)': (.75, 1, 2)}
RULES = {'today (after T13)': Hold, 'today + step down': StepDown, 'reps first, then weight': RepsFirst, 'effort decides': Effort, 'reps first + asks why': Ask}
print(f"{'start / athlete':32}{'rule':26}missed workouts  longest run  steps down  average share of what they could lift")
for c, (first, rates, blur) in CASES.items():
    for n, R in RULES.items():
        random.seed(7); m, l, d, u = [], [], [], []
        for _ in range(N):
            one, top = 60., 60. * random.uniform(1.2, 1.4); r = R(max(STEP, round(most(one, 8) * first / STEP) * STEP)); run = best = miss = down = 0; use = []
            for _ in range(W):
                today = one * random.gauss(1, .03); before = r.kg; k = can(today, r.kg); reps = [min(r.target, max(0, k - i // 2)) for i in range(3)]
                bad = min(reps) < r.target; miss += bad; run = run + 1 if bad else 0; best = max(best, run); use.append(r.kg / most(one, r.target))
                left = max(0, k - r.target + (random.randint(-blur, blur) if blur else 0)) if rates else None
                r.done(reps, left); down += r.kg < before; one += (top - one) / 50
            m.append(miss); l.append(best); d.append(down); u.append(S.mean(use))
        print(f"{c:32}{n:26}{S.median(m):10.0f} of {W}{S.median(l):10.0f}{S.median(d):12.0f}{100 * S.mean(u):18.0f} %")
