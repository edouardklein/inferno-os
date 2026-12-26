from build import *
src=json.loads((D/'sources.json').read_text())
src.update(origin=['inferno-os/inferno-os','https://github.com/inferno-os/inferno-os']) 
src['9ferno']=['plan9front/9ferno','git://git.9front.org/plan9front/9ferno']
refs=dict(l.split() for l in git('for-each-ref','--format=%(refname:strip=2) %(objectname)','refs/remotes').splitlines() if '/HEAD ' not in l)
P={};T={};time={};roots={};group={}
for l in git('log','--remotes','--topo-order','--reverse','--format=%H %T %ct %P').splitlines():
 h,t,d,*ps=l.split();P[h]=ps;T[h]=t;time[h]=int(d);roots[h]=roots[ps[0]] if ps else h
 group.setdefault(roots[h],[]).append(h)
priority=['origin/master','henesy-purgatorio/front','9ferno/master','caerwynj-inferno64/main','caerwynj-acme-sac/master']
order=list(dict.fromkeys([roots[refs[k]] for k in priority]+sorted(group,key=lambda k:-len(group[k]))))
official=set(git('rev-list','--remotes=origin').split())
seen=collections.defaultdict(list);M={};anchors={}
for r in order:
 A=group[r]
 for h in A:
  if h in official:seen[T[h]].append(h)
for r in order:
 A=group[r]
 for h in A:
  if h in official or T[h].startswith('4b825dc') or r.startswith(('32f114','84453')):continue
  options=[a for a in seen[T[h]] if roots[a]!=r and time[a]<=time[h]+86400 and (time[a]==time[h] or len(P[h])==0 or len(P[a])>0 and abs(time[h]-time[a])<86400)]
  if options:anchors[h]=min(options,key=lambda a:abs(time[h]-time[a]))
 for h in A:
  if h not in official:seen[T[h]].append(h)
active=set()
def link(h):
 if h in M:return M[h]
 if h in active:raise ValueError(h)
 active.add(h)
 if h in anchors:
  new=link(anchors[h])
 else:
  pp=list(dict.fromkeys(link(p) for p in P[h]))
  new=h if pp==P[h] else replay(h,T[h],pp,'Parallel import aligned by identical Git tree. Original parents: '+' '.join(P[h]))
 active.remove(h)
 M[h]=new
 return new
if __name__=='__main__':
 import sys
 sys.setrecursionlimit(100000)
 while True:
  try:
   for h in P:link(h)
   break
  except ValueError:
   for a in active:
    anchors.pop(a,None)
   active.clear()
 (C/'joined').write_text(json.dumps({h:a for h,a in M.items() if h!=a}))
 (D/'anchors.json').write_text(json.dumps(anchors,indent=1))
 print(len(anchors),sum(h!=a for h,a in M.items()))
