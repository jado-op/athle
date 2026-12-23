import json,os,sys
S=[('swimming-diving',None),('cross-country',None),('basketball','guard')]
os.makedirs('cg/0',exist_ok=True)
W=52
for sport,pos in S:
  for every in (1,2,4):
    for kind in ('gameAdded','keyEvent'):
      name=f'{sport}-every{every}-{kind}'
      e=[{'day':d,'kind':kind} for d in range(5+7*4,7*28,7*every)]
      n=['swimming-diving','cross-country','basketball'].index(sport)
      os.makedirs(f'cg/{n}',exist_ok=True); os.makedirs('cg/3',exist_ok=True)
      a={'id':sport,'sport':sport,'age':16,'experience':'intermediate','equipment':'fullGym','goals':['strength']}
      if pos:a['position']=pos
      json.dump({'title':name,'focus':'same calendar, two words','days':7*32,'seed':'1','athlete':a,'schedule':{'practiceDays':[1,3],'seasonStartDay':28,'seasonEndDay':7*28-1},'events':e},open(f'cg/{n}/{name}.json','w'))
