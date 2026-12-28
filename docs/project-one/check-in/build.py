# python3 build.py combos.tsv : puts the engine's plans into the page.
import sys, json, re, pathlib
here=pathlib.Path(__file__).parent; plans=[]; keys={}
for l in open(sys.argv[1]):
    _,k,t,m,x=l.rstrip('\n').split('\t'); p=[t,int(m),x.split('|') if x else []]
    if p not in plans: plans.append(p)
    keys[k]=plans.index(p)
s=(here/'page.html').read_text().replace('/*PLANS*/',json.dumps({'w':plans,'k':keys},separators=(',',':')))
(here/'index.html').write_text(s); print(len(keys),'combinations,',len(plans),'different workouts')
