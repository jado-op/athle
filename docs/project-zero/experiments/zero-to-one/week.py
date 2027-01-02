#!/usr/bin/env python3
"""python3 week.py requests <dir> | skip <out> <requests> | collect <out> <json>: "Try it first" for one invented athlete.
Mia, 17, soccer midfielder, in season, practice Tuesday and Thursday, game Saturday 13:00. Three ordinary weeks run first so that
the engine has a history; week 4 (Monday 27 January to Sunday 2 February 2031) is the one that is changed."""
import json, os, sys
W = 21
def ev(kind, day, until=None, **k): return {'day': W + day, 'kind': kind, **({'until': W + until} if until is not None else {}), **k}
OPTIONS = [
    ('base', 'The week as it is', []),
    ('game-sunday', 'Game moves from Saturday to Sunday', [ev('gameMoved', 5, to=W + 6)]),
    ('extra-practice', 'Extra practice on Wednesday', [ev('extraPractice', 2, intensity='normal')]),
    ('exam-week', 'Exams all week', [ev('examWeek', 0, 6)]),
    ('trip', 'Away on Thursday and Friday, no gym, practice missed', [ev('travelNoGym', 3, 4), ev('practiceCancelled', 3)]),
    ('second-game', 'A second game on Wednesday', [ev('gameAdded', 2)]),
    ('skip-gym', 'The first planned workout is skipped', []),            # its day comes from the base week (skip)
    ('no-jumping', 'The same week without jumping (test filter, not in the app)', []),
    ('no-running', 'The same week without running exercises (test filter, not in the app)', []),
    ('preseason', 'A pre-season week, for comparison', []),
    ('preseason-no-jumping', 'The pre-season week without jumping (test filter, not in the app)', []),
]
AGAINST = {'preseason-no-jumping': 'preseason'}
DAYS = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday']

def requests(out):
    os.makedirs(out, exist_ok=True)
    for key, title, events in OPTIONS:
        pre = key.startswith('preseason')
        json.dump({'title': title, 'days': W + 14, 'seed': '1',
                   'athlete': {'id': 'mia', 'sport': 'soccer', 'position': 'midfielder', 'age': 17, 'experience': 'intermediate', 'equipment': 'fullGym', 'goals': ['strength', 'power']},
                   'schedule': {'practiceDays': [2, 4], 'gameDays': [] if pre else [6], 'seasonStartDay': W + 21 if pre else -40, 'seasonEndDay': 90},
                   'events': sorted(events, key=lambda e: e['day'])}, open(f'{out}/{key}.json', 'w'), indent=1)

def day(d, i):
    items = [{'name': x['name'], 'dose': x['dose'], 'block': x['block'], 'role': x['role']} for x in d['items']]
    main = [x['name'] for x in d['items'] if x['role'] in ('primary', 'secondary', 'power', 'speed')][:4]
    trained = bool(items) and d['performed']
    return {'day': DAYS[i], 'date': d['date'], 'game': d['game'], 'practice': bool(d.get('practice')),
            'workout': {'kind': d.get('sessionType'), 'focus': d.get('gymFocus'), 'title': d.get('title'), 'minutes': d.get('minutesEngine'), 'main': main, 'items': items} if trained else None,
            'skipped': bool(items) and not d['performed'], 'gate': d['gate'], 'reasons': d['reasons']}

def label(d):
    parts = (['Game'] if d['game'] else []) + (['Practice'] if d['practice'] else [])
    if d['workout']: parts.append(f"{d['workout']['title']}, {d['workout']['minutes']} min")
    if d['skipped']: parts.append('Skipped')
    return ' + '.join(parts) or 'Nothing planned'

def diff(a, b):
    out = []
    for x, y in zip(a, b):
        names = lambda d: [i['name'] for i in d['workout']['items']] if d['workout'] else []
        gone, new = [n for n in names(x) if n not in names(y)], [n for n in names(y) if n not in names(x)]
        dose = [i['name'] for i in (y['workout'] or {'items': []})['items'] for j in (x['workout'] or {'items': []})['items'] if i['name'] == j['name'] and i['dose'] != j['dose']]
        if label(x) != label(y) or gone or new or dose:
            out.append({'day': x['day'], 'before': label(x), 'after': label(y), 'removed': gone, 'added': new, 'otherDose': dose})
    return out

def collect(out, target):
    weeks = {}
    for key, title, _ in OPTIONS:
        r = json.load(open(f'{out}/{key}.json'))
        weeks[key] = {'id': key, 'title': title, 'days': [day(d, i) for i, d in enumerate(r['days'][W:W + 7])], 'nextMonday': label(day(r['days'][W + 7], 0))}
    for w in weeks.values():
        w['minutes'] = sum(d['workout']['minutes'] for d in w['days'] if d['workout'])
        w['changes'] = [] if w['id'] in ('base', 'preseason') else diff(weeks[AGAINST.get(w['id'], 'base')]['days'], w['days'])
        w['comparedWith'] = None if w['id'] in ('base', 'preseason') else AGAINST.get(w['id'], 'base')
    json.dump({'about': 'Invented athlete. Every workout is output of the app\'s engine (devportal simulator), nothing is written by hand.',
               'athlete': {'name': 'Mia', 'age': 17, 'sport': 'Soccer', 'position': 'Midfielder', 'phase': 'in season', 'practice': ['Tuesday', 'Thursday'], 'game': 'Saturday'},
               'weeks': list(weeks.values())}, open(target, 'w'), indent=1, ensure_ascii=False)
    print('| Option | ' + ' | '.join(DAYS) + ' | Workout minutes |\n|' + '---|' * 9)
    for w in weeks.values(): print(f"| {w['title']} | " + ' | '.join(label(d) for d in w['days']) + f" | {w['minutes']} |")
    print('\n**What differs from the week as it is**\n')
    for w in weeks.values():
        for c in w['changes']:
            print(f"- *{w['id']}*, {c['day']}: {c['before']} → {c['after']}" + (f". Out: {', '.join(c['removed'])}" if c['removed'] else '') + (f". In: {', '.join(c['added'])}" if c['added'] else ''))

def skip(out, reqdir):
    """The base week with its first gym workout skipped."""
    d = json.load(open(f'{out}/base.json'))['days']
    first = next(x['day'] for x in d[W:W + 7] if x['items'])
    r = json.load(open(f'{reqdir}/skip-gym.json')); r['events'] = [{'day': first, 'kind': 'missedSession'}]
    json.dump(r, open(f'{reqdir}/skip-gym.json', 'w'), indent=1)

if __name__ == '__main__':
    {'requests': requests, 'collect': collect, 'skip': skip}[sys.argv[1]](*sys.argv[2:])
