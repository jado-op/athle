#!/usr/bin/env python3
"""Project Zero stage 3B: invented athletes for four years. python3 make.py <out dir>
Everything here is made up: the people, their calendars and how they answer a workout. The training is the app's own engine."""
import datetime as D, json, os, random, sys

DAY0, DAYS = D.date(2031, 1, 6), 1456          # a Monday; four years of whole weeks
def day(y, m, d): return (D.date(2031 + y, m, d) - DAY0).days
def ev(kind, a, b=None, **k): return {'day': a, 'kind': kind, **({'until': b} if b is not None else {}), **k}
def on(a, b, weekday): return [d for d in range(max(0, a), min(b, DAYS - 1) + 1) if d % 7 == weekday - 1]

# id, sport, position, age, girl/boy (only a label: the app doesn't use it), level, equipment, sessions' minutes, season (month, day) from-to,
# competition (weekday, kind, every n weeks), practice weekdays in season / out of season, goals, extra
P = [
 dict(id='skier', sport='skiing', age=15, who='girl', level='intermediate', eq='fullGym', season=((11, 15), (3, 31)), comp=(6, 'keyEvent', 2), inP=[2, 3, 5, 7], outP=[2, 4], camp=(10, 6, 12), goals=['strength', 'power']),
 dict(id='football-lineman', sport='football', pos='lineman', age=16, who='boy', level='intermediate', eq='fullGym', season=((8, 25), (11, 30)), comp=(5, 'gameAdded', 1), inP=[1, 2, 3, 4], outP=[2, 4], camp=(8, 4, 12), goals=['strength']),
 dict(id='basketball-guard', sport='basketball', pos='guard', age=15, who='boy', level='intermediate', eq='fullGym', season=((11, 15), (3, 10)), comp=(5, 'gameAdded', 1), inP=[1, 2, 3, 4], outP=[2], camp=(11, 3, 6), goals=['power', 'speed']),
 dict(id='swimmer', sport='swimming-diving', age=14, who='girl', level='beginner', eq='home', season=((10, 1), (3, 20)), comp=(6, 'keyEvent', 3), inP=[1, 2, 3, 4, 5], outP=[1, 2, 4], camp=(12, 27, 7), goals=['endurance']),
 dict(id='distance-runner', sport='cross-country', age=16, who='girl', level='intermediate', eq='home', season=((8, 28), (11, 20)), comp=(6, 'keyEvent', 1), inP=[1, 2, 3, 4], outP=[2, 4], camp=(8, 10, 7), goals=['endurance']),
 dict(id='tennis-player', sport='tennis', age=13, who='boy', level='beginner', eq='home', season=((4, 1), (9, 15)), comp=(6, 'keyEvent', 3), inP=[1, 2, 4], outP=[2, 5], camp=(7, 7, 6), goals=['speed']),
 dict(id='hockey-goalie', sport='ice-hockey', pos='goaltender', age=16, who='boy', level='intermediate', eq='fullGym', season=((9, 20), (3, 25)), comp=(6, 'gameAdded', 1), inP=[1, 3, 4], outP=[2], camp=(9, 1, 10), goals=['power']),
 dict(id='volleyball-hitter', sport='volleyball', pos='outside-hitter', age=14, who='girl', level='beginner', eq='fullGym', season=((8, 25), (11, 10)), comp=(4, 'gameAdded', 1), inP=[1, 2, 3], outP=[2], camp=(8, 11, 8), goals=['power']),
 dict(id='two-sports', sport='soccer', pos='midfielder', age=14, who='girl', level='beginner', eq='home', season=((8, 20), (11, 15)), comp=(6, 'gameAdded', 1), inP=[1, 2, 4], outP=[2, 4], camp=(8, 6, 6), goals=['speed'], second=('track-and-field', 'sprints', (3, 10), (5, 31), (6, 'keyEvent', 2))),
 dict(id='no-equipment', sport='soccer', pos='defender', age=13, who='boy', level='beginner', eq='bodyweight', season=((8, 20), (11, 15)), comp=(6, 'gameAdded', 1), inP=[2, 4], outP=[2], goals=['strength'], minutes=30),
 dict(id='experienced-lifter', sport='powerlifting', age=17, who='boy', level='experienced', eq='fullGym', season=((1, 10), (4, 30)), comp=(6, 'keyEvent', 8), inP=[], outP=[], goals=['strength']),
 dict(id='no-wearable', sport='field-hockey', pos='midfielder', age=15, who='girl', level='intermediate', eq='fullGym', season=((8, 20), (11, 10)), comp=(3, 'gameAdded', 1), inP=[1, 2, 4], outP=[4], camp=(8, 8, 7), goals=['speed'], noWearable=True),
]
GAIN = {'beginner': 0.8, 'intermediate': 0.5, 'experienced': 0.25}
TYPICAL = dict(firstWeight=.75, spread=.03, attends=.88, rates=.7, logsWeight=.95)
MODELS = {
 'A-succeeds': dict(firstWeight=.65, spread=.02, attends=1, rates=1, logsWeight=1),
 'B-sometimes-misses': dict(firstWeight=.8, spread=.05, attends=.92, rates=.8, logsWeight=1),
 'C-too-heavy': dict(firstWeight=1.15, spread=.04, attends=.92, rates=.8, logsWeight=1),
 'C2-lowers-it-alone': dict(firstWeight=1.15, spread=.04, attends=.92, rates=.8, logsWeight=1, lowersAfter=3),
 'D-irregular': dict(firstWeight=.75, spread=.03, attends=.5, rates=.6, logsWeight=.95),
 'E-long-breaks': dict(TYPICAL),
 'F-heavy-team-training': dict(TYPICAL),
 'G-little-data': dict(firstWeight=.75, spread=.03, attends=.85, rates=.15, logsWeight=.5),
}

def life(p, seed, keeps, model=None):
    """One athlete's four years. keeps: a new season and experience are entered in the app each year; else only at the start."""
    rnd = random.Random(f"{p['id']}|{seed}")   # the same life for every variant of an athlete
    e, seasons, changes = [], [], [{'from': 0, 'practiceDays': p['outP']}]
    (sm, sd), (em, ed) = p['season']
    wraps = em < sm
    for y in range(-1, 5):
        a, b = day(y, sm, sd), day(y + (1 if wraps else 0), em, ed)
        if b < 0 or a >= DAYS: continue
        # The dates go into the app six to ten weeks before the season.
        seasons.append({'from': max(0, a - rnd.randint(42, 70)), 'start': a, 'end': b})
        wd, kind, every = p['comp']
        days = on(a, b, wd)[::every]
        for i, d in enumerate(days):
            if rnd.random() < .06: continue                                   # cancelled
            if kind == 'keyEvent' and i == len(days) - 1: e.append(ev(kind, d, d + 1))   # the last one takes the weekend
            else: e.append(ev(kind, d + (1 if rnd.random() < .08 else 0)))       # moved by a day now and then
        # Practice: the season's days, from three weeks before; now and then a coach changes one day.
        inP = list(p['inP'])
        if inP and y >= 1 and rnd.random() < .6: inP = sorted(set(inP[1:] + [rnd.choice([1, 3, 5])]))
        intensity = {str(inP[0]): 'hard'} if inP else None
        changes += [{'from': max(0, a - 21), 'practiceDays': inP, 'practiceIntensity': intensity}, {'from': max(0, b + 1), 'practiceDays': p['outP']}]
        if 'camp' in p:
            m, dd, n = p['camp']; c = day(y, m, dd)
            if c >= 0: e += [ev('extraPractice', c, c + n - 1, intensity='hard')]
    if 'second' in p:
        slug, pos, a_, b_, (wd, kind, every) = p['second']
        for y in range(4):
            a, b = day(y, *a_), day(y, *b_)
            # Kept up to date: the active sport and its season are switched twice a year. Else the second sport's meets are only events.
            for d in on(a, b, wd)[::every]: e.append(ev(kind, d))
            if keeps:
                back = day(y, 6, 5)
                e += [ev('sportChange', a - 14, value=slug), ev('positionChange', a - 14, value=pos), ev('sportChange', back, value=p['sport']), ev('positionChange', back, value=p['pos'])]
                seasons += [{'from': a - 14, 'start': a, 'end': b}, {'from': back, 'start': day(y, sm, sd), 'end': day(y, em, ed)}]
    for y in range(4):
        e += [ev('examWeek', day(y, 5, 26), day(y, 6, 6)), ev('examWeek', day(y, 12, 8), day(y, 12, 14)), ev('break', day(y, 12, 22), day(y, 12, 28))]
        s = day(y, 7, rnd.randint(8, 20)); e.append(ev(rnd.choice(['break', 'travelNoGym']), s, s + rnd.randint(9, 16)))
        for _ in range(rnd.choice([1, 2, 2])):
            s = day(y, rnd.randint(1, 11), rnd.randint(1, 28)); e.append(ev('illness', s, s + rnd.randint(2, 6)))
        s = day(y, rnd.randint(2, 11), rnd.randint(1, 28)); e.append(ev('travelEquipment', s, s + rnd.randint(2, 5), value='bodyweight'))
        for _ in range(6):
            s = day(y, rnd.randint(1, 12), rnd.randint(1, 28)); e.append(ev('shortSleep', s, s + 1, value='6.2'))
        if rnd.random() < .6:
            s = day(y, rnd.randint(2, 11), rnd.randint(1, 28)); n = rnd.randint(4, 12)
            e.append(ev('pain', s, s + n - 1, area=rnd.choice(['knee', 'ankle', 'shoulder', 'back']), level='some', resolved=s + n))
        if rnd.random() < .5 and not p.get('noWearable'):
            s = day(y, rnd.randint(1, 10), 1); e.append(ev('noWearable', s, s + rnd.randint(20, 60)))   # broken or not worn
    if p.get('noWearable'): e.append(ev('noWearable', 0, DAYS))
    # Life changes, the same for everyone who has them.
    e.append(ev('minutesChange', day(2, 9, 1), minutes=30 if p.get('minutes') is None else 45))      # an upper school year: less time
    e.append(ev('goalChange', day(2, 1, 10), value='strength,power'))
    if p['eq'] == 'home': e.append(ev('equipmentChange', day(2, 2, 1), value='fullGym'))               # joins a gym
    if p['id'] == 'no-equipment': e.append(ev('equipmentChange', day(1, 9, 1), value='home'))         # gets dumbbells
    if p['id'] == 'basketball-guard': e.append(ev('equipmentChange', day(3, 6, 15), value='home'))    # loses the school gym
    if keeps:
        up = {'beginner': [('intermediate', day(1, 6, 1)), ('experienced', day(3, 6, 1))], 'intermediate': [('experienced', day(2, 1, 5))], 'experienced': []}[p['level']]
        e += [ev('experienceChange', d, value=v) for v, d in up]
    r = dict(TYPICAL if model is None else MODELS[model], gain=GAIN[p['level']], seed=seed)
    if model == 'E-long-breaks': e += [ev('break', day(0, 9, 1), day(0, 10, 6)), ev('break', day(1, 5, 1), day(1, 6, 28)), ev('break', day(2, 10, 1), day(2, 12, 24))]
    if model == 'F-heavy-team-training':
        changes = [{'from': c['from'], 'practiceDays': [1, 2, 3, 4, 5], 'practiceIntensity': {'1': 'hard', '3': 'hard', '5': 'hard'}} for c in changes]
        e += [ev('outsideWorkout', d, value='full', minutes=50, effort=7) for d in range(1, DAYS, 7)]
    if model == 'G-little-data': e.append(ev('noWearable', 0, DAYS))
    seasons.sort(key=lambda s: s['from']); changes.sort(key=lambda c: c['from'])
    if not keeps: seasons = seasons[:1]
    seasons[0]['from'] = 0
    e = [x for x in e if x['day'] < DAYS]; e = [x for x in e if x['day'] >= 0]
    name = f"{p['id']}--{model or ('kept' if keeps else 'set-once')}--{seed}"
    return name, {'title': name, 'focus': 'stage 3B, four invented years', 'days': DAYS, 'seed': str(seed),
        'athlete': {'id': name, 'sport': p['sport'], 'age': p['age'], 'experience': p['level'], 'equipment': p['eq'], 'goals': p['goals'],
                    **({'position': p['pos']} if 'pos' in p else {}), **({'availableMinutes': p['minutes']} if 'minutes' in p else {})},
        'schedule': {'practiceDays': p['outP'], 'seasonStartDay': seasons[0]['start'], 'seasonEndDay': seasons[0]['end'], 'seasons': seasons, 'changes': changes},
        'events': sorted(e, key=lambda x: x['day']), 'response': r}

if __name__ == '__main__':
    out = sys.argv[1]; os.makedirs(out, exist_ok=True); n = 0
    runs = [life(p, s, k) for p in P for s in (1, 2) for k in (True, False)]
    runs += [life(p, s, True, m) for p in P if p['id'] in ('basketball-guard', 'volleyball-hitter', 'experienced-lifter') for m in MODELS for s in (1, 2)]
    for i, (name, req) in enumerate(runs):
        d = os.path.join(out, str(i % 4)); os.makedirs(d, exist_ok=True)
        json.dump(req, open(os.path.join(d, name + '.json'), 'w'), indent=1); n += 1
    print(n, 'runs')
