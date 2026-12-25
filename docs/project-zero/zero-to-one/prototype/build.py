# python3 build.py   writes index.html from page.html and the real engine output of ../../experiments/zero-to-one/prototype-data.json
import json,os
h=os.path.dirname(os.path.abspath(__file__))
d=json.load(open(h+'/../../experiments/zero-to-one/prototype-data.json'))
keep=['base','game-sunday','extra-practice','exam-week','trip','second-game','skip-gym','preseason','preseason-no-jumping']
W={}
for w in d['weeks']:
    if w['id'] not in keep: continue
    W[w['id']]=dict(t=w['title'],m=w['minutes'],n=w['nextMonday'],d=[dict(d=x['day'],g=x['game'],p=x['practice'],s=x['skipped'],w=x['workout'] and dict(t=x['workout']['title'],m=x['workout']['minutes'],i=[[i['name'],i['dose']] for i in x['workout']['items']])) for x in w['days']],
      c={c['day']:dict(r=c['removed'],a=c['added']) for c in w['changes']})
assert set(W)==set(keep)
open(h+'/index.html','w').write(open(h+'/page.html').read().replace('/*DATA*/',json.dumps(W,ensure_ascii=False,separators=(',',':'))))
