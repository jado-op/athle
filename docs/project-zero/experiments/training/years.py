import json,sys,collections as C
for f in sys.argv[1:]:
    r=json.load(open(f)); D=r['days']
    print('\n##',f.split('/')[-1], 'fails',len([x for x in r['findings'] if x['severity']=='fail']))
    Q=13*7
    ph=[]
    for q in range(8):
        d=[x for x in D if q*Q<=x['day']<(q+1)*Q]
        s=[x for x in d if x.get('sessionType') not in (None,'rest') and x.get('performed')]
        types=C.Counter(x['sessionType'] for x in s)
        items=[i for x in s for i in x['items']]
        w=[i for i in items if i['role'] in('primary','secondary','accessory')]
        phases=C.Counter(x['phase'] for x in d)
        print('Q%d'%(q+1),dict(phases),'sess',len(s),dict(types),'sets/wk %.0f'%(sum(i['performedSets'] or 0 for i in w)/13),'distinct lifts',len({i['slug'] for i in w}),'deloadwk',len({x['week'] for x in d if x.get('deloadWeek')}), 'min/wk %.0f'%(sum(x.get('minutesEngine') or 0 for x in s)/13))
    L=r['loads']; 
    for n,v in sorted(L.items(),key=lambda x:-len(x[1]))[:7]: print('  ',n,len(v),'first',v[0],'25%',v[len(v)//4],'50%',v[len(v)//2],'last',v[-1],'max',max(v))
    n=C.Counter(len(v) for v in L.values()); print('   loaded lifts',len(L),'done once or twice',sum(1 for v in L.values() if len(v)<=2))

# --- "stalled" said on gym days, for an athlete who completes every set: which lifts caused it
import re
for f in sys.argv[1:]:
    r=json.load(open(f)); D=r['days']
    why=C.Counter(); n=0; slugs=C.Counter()
    for x in D:
        if 'stalled' not in (x.get('advisor') or '') or x.get('sessionType')!='gymDevelopment': continue
        n+=1; d=x['day']; b=C.defaultdict(list)
        for y in D:
            if d-42<=y['day']<d and y.get('performed'):
                best={}
                for i in y['items']:
                    if i['role'] not in('primary','secondary') or not i['performedSets']: continue
                    m=re.search(r'(\d+) reps',i['dose'])
                    if not m: continue
                    reps=int(m.group(1)); L=i.get('load')
                    best[i['slug']]=(L*(1+reps/30) if L else reps,y['deloadWeek'],bool(L),reps,L,i['lower'])
                for s,v in best.items(): b[s].append(v)
        kinds=set()
        for s,v in b.items():
            if len(v)>=4 and max(a[0] for a in v[-3:])<=max(a[0] for a in v[:-3])+1e-9:
                if ('Legs stalled' in x['advisor'])!=v[-1][5]: continue
                slugs[s]+=1
                kinds.add('bodyweight: plan caps the reps' if not v[-1][2] else 'loaded')
        why[' + '.join(sorted(kinds)) or '?']+=1
    print(f,n,dict(why),slugs.most_common(5))
