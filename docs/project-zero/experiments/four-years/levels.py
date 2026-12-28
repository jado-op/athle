#!/usr/bin/env python3
"""One setting changed on day 56, nothing else. python3 levels.py make <dir> | read <results dir>. 16 weeks of off-season, no holidays."""
import glob, json, os, sys
if sys.argv[1] == 'make':
    n = 0
    for sport, pos in (('cross-country', None), ('basketball', 'guard'), ('volleyball', 'outside-hitter')):
        for name, start, e in (('beginner to intermediate', 'beginner', ('experienceChange', 'intermediate')), ('intermediate to experienced', 'intermediate', ('experienceChange', 'experienced')),
                               ('60 to 30 minutes', 'intermediate', ('minutesChange', 30)), ('nothing changed', 'intermediate', None)):
            a = {'id': sport + name, 'sport': sport, 'age': 16, 'experience': start, 'equipment': 'fullGym', 'goals': ['strength'], 'availableMinutes': 60}
            if pos: a['position'] = pos
            ev = [] if not e else [{'day': 56, 'kind': e[0], **({'minutes': e[1]} if e[0] == 'minutesChange' else {'value': e[1]})}]
            d = f'{sys.argv[2]}/{n % 4}'; os.makedirs(d, exist_ok=True); n += 1
            json.dump({'title': f'{sport} · {name}', 'focus': 'one setting changed', 'days': 112, 'seed': '1', 'athlete': a, 'schedule': {'practiceDays': [2, 4], 'seasonStartDay': 300, 'seasonEndDay': 400}, 'events': ev}, open(f'{d}/{sport}-{name.replace(" ", "-")}.json', 'w'))
else:
    B = ('primaryStrength', 'secondaryStrength', 'accessory')
    for p in sorted(glob.glob(sys.argv[2] + '/**/*.json', recursive=True)):
        d = json.load(open(p)); D = d['days']
        def f(a, b):
            X = [x for x in D[a:b] if not x['deloadWeek']]; g = [x for x in X if x.get('sessionType') == 'gymDevelopment']
            return f"{sum(i['sets'] for x in X for i in x['items'] if i['block'] in B) / (len(X) / 7):5.1f} strength sets a week, {len(g) / (len(X) / 7):.1f} gym days, {sum(x['minutesEngine'] or 0 for x in g) / max(1, len(g)):3.0f} min each"
        print(f"{d['title']:46} before: {f(0, 56)}\n{'':47}after:  {f(56, 112)}")
