#!/usr/bin/env python3
"""The same dates entered as games or as meets. python3 calendars-read.py <results dir> <out.json>"""
import collections as C, glob, json, sys
O = {}
for p in glob.glob(sys.argv[1] + '/**/*.json', recursive=True):
    d = json.load(open(p)); X = [x for x in d['days'] if 28 <= x['day'] < 196]
    sport, every, kind = d['title'].rsplit('-', 2); w = len(X) / 7
    r = O.setdefault((sport, int(every[5:])), {'sport': {'swimming-diving': 'Swimming', 'cross-country': 'Cross country', 'basketball': 'Basketball'}[sport], 'every': int(every[5:])})
    B = ('primaryStrength', 'secondaryStrength', 'accessory')
    r[kind] = round(sum(i['sets'] for x in X for i in x['items'] if i['block'] in B) / w, 1)
    r[kind + 'Types'] = dict(C.Counter(str(x.get('sessionType')) for x in X))
    r[kind + 'Taper'] = sum(any('TAPER' in q or 'TOURNAMENT' in q for q in x['reasons']) for x in X)
    r[kind + 'Reasons'] = dict(C.Counter(q for x in X for q in x['reasons']).most_common(12))
R = [O[k] for k in sorted(O)]; json.dump(R, open(sys.argv[2], 'w'), indent=1)
for r in R: print(r['sport'], 'every', r['every'], 'week(s): games', r['gameAdded'], 'meets', r['keyEvent'], 'sets a week |', r['gameAddedTypes'], r['keyEventTypes'], r['keyEventTaper'], r['gameAddedTaper'])
