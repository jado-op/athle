#!/usr/bin/env python3
"""Project Zero stage 6: invented athletes, one busy stretch each. python3 journeys.py <out dir>
People and calendars are made up. The training is the app's own engine (devportal's simulator).
Day 0 is Monday 6 January 2031. Weekdays: 1 = Monday."""
import json, os, sys

def ev(kind, day, until=None, **k): return {'day': day, 'kind': kind, **({'until': until} if until is not None else {}), **k}

def run(id, title, sport, days, practice, season, events, pos=None, age=16, level='intermediate', games=None, hard=None, seasons=None, eq='fullGym'):
    return {'title': title, 'days': days, 'seed': '1',
            'athlete': {'id': id.split('--')[0], 'sport': sport, 'age': age, 'experience': level, 'equipment': eq, 'goals': ['strength', 'power'],
                        **({'position': pos} if pos else {})},
            'schedule': {'practiceDays': practice, 'seasonStartDay': season[0], 'seasonEndDay': season[1],
                         **({'gameDays': games} if games else {}), **({'practiceIntensity': hard} if hard else {}),
                         **({'seasons': seasons} if seasons else {})},
            'events': sorted(events, key=lambda e: e['day'])}

J = {}
# (a) Ski racer. Flight Fri 17 Jan (11), camp Sat 18 - Sun 26 (12-20), flight home Mon 27 (21), school, exams Mon 3 - Fri 7 Feb (28-32),
# races Sat 8 and Sun 9 (33, 34); Sunday's race is called off on Saturday and put on Wed 12 (37); races Sat 15, Sun 16 (40, 41).
SKI = dict(sport='skiing', days=49, practice=[2, 3, 4], season=(-52, 84))
life = [ev('examWeek', 28, 32)]
races = lambda kind: [ev(kind, d) for d in (33, 34, 40, 41)] + [ev('gameCancelled', 34, announced=33), ev(kind, 37, announced=33)]
camp_ski = ev('extraPractice', 12, 20, intensity='hard')
J['a1-camp-as-travel'] = run('ski--1', 'Trip told as "travelling" for all eleven days; races typed in as "Race"', events=life + races('gameAdded') + [camp_ski, ev('travelNoGym', 11, 21)], **SKI)
J['a2-camp-as-practice'] = run('ski--2', 'Two travel days, camp days as extra practice without a gym; races typed in as "Race"', events=life + races('gameAdded') + [camp_ski, ev('travelNoGym', 11), ev('travelNoGym', 21), ev('travelEquipment', 12, 20, value='bodyweight')], **SKI)
J['a3-races-as-meets'] = run('ski--3', 'As a2, races as "Meet" (what Tell and the calendar import store)', events=life + races('keyEvent') + [camp_ski, ev('travelNoGym', 11), ev('travelNoGym', 21), ev('travelEquipment', 12, 20, value='bodyweight')], **SKI)
J['a4-no-weather'] = run('ski--4', 'As a2, but Sunday\'s race takes place', events=life + [ev('gameAdded', d) for d in (33, 34, 40, 41)] + [camp_ski, ev('travelNoGym', 11), ev('travelNoGym', 21), ev('travelEquipment', 12, 20, value='bodyweight')], **SKI)
# (b) Soccer: double weekend Sat 11, Sun 12 (5, 6); league Sat 18 (12); tournament Fri 24 - Sun 26 (18-20).
SOC = dict(sport='soccer', pos='midfielder', age=15, days=28, practice=[2, 4], season=(-30, 60))
J['b1-tournament-one-entry'] = run('soc--1', 'Tournament entered once in the form: its first day', events=[ev('gameAdded', d) for d in (5, 6, 12)] + [ev('keyEvent', 18)], **SOC)
J['b2-tournament-each-day'] = run('soc--2', 'Tournament told as "Friday to Sunday": one entry a day', events=[ev('gameAdded', d) for d in (5, 6, 12)] + [ev('keyEvent', d) for d in (18, 19, 20)], **SOC)
# (c) Swimmer: a small meet every second Saturday, qualifier Sat 15 Feb (40), championship Fri 14 - Sun 16 March (67-69).
SWIM = dict(sport='swimming-diving', days=77, practice=[1, 2, 3, 4], season=(-60, 72))
small, big = (5, 19, 33, 54), (40, 67, 68, 69)
J['c1-all-meets'] = run('swim--1', 'Every meet stored as "Meet"', events=[ev('keyEvent', d) for d in small + big], **SWIM)
J['c2-only-big-ones'] = run('swim--2', 'Small meets as "Race", qualifier and championship as "Meet"', events=[ev('gameAdded', d) for d in small] + [ev('keyEvent', d) for d in big], **SWIM)
J['c3-not-qualified'] = run('swim--3', 'As c2, not qualified: championship removed on the evening of the qualifier (day 40)', events=[ev('gameAdded', d) for d in small] + [ev('keyEvent', 40)], **SWIM)
# (d) Two sports. Soccer club season ends Sun 19 Jan (13); basketball season runs 1 Dec - 9 March (-36..62).
two = [ev('gameAdded', d) for d in (5, 12)] + [ev('gameAdded', d) for d in (4, 8, 11, 15, 18, 22, 25, 29, 32, 36, 39)]
J['d1-soccer-stays-active'] = run('two--1', 'Soccer stays the active sport; its practice days are the ones stored', 'soccer', 42, [2, 4], (-120, 13), two, pos='midfielder', age=15)
J['d2-switched'] = run('two--2', 'Both practices entered as one week; athlete switches to basketball on day 14', 'soccer', 42, [1, 2, 3, 4], (-120, 13), two + [ev('sportChange', 14, value='basketball'), ev('positionChange', 14, value='guard')],
                       pos='midfielder', age=15, seasons=[{'from': 0, 'start': -120, 'end': 13}, {'from': 14, 'start': -36, 'end': 62}])
# (e) Second year. Season stored: last winter (ended day -300). This winter's games are in the app.
yr = [ev('gameAdded', d) for d in range(4, 42, 7)]
J['e1-old-dates'] = run('year--1', 'Last season\'s dates still stored, this season\'s games entered', 'basketball', 42, [1, 2, 3], (-420, -300), yr, pos='guard')
J['e2-confirmed'] = run('year--2', 'New dates confirmed', 'basketball', 42, [1, 2, 3], (-50, 62), yr, pos='guard')

if __name__ == '__main__':
    out = sys.argv[1]; os.makedirs(out, exist_ok=True)
    for name, r in J.items(): json.dump(r, open(os.path.join(out, name + '.json'), 'w'), indent=1)
    print(len(J), 'journeys', file=sys.stderr)
