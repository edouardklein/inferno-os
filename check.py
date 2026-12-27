from build import *
import forse, equivalence, purgatorio
read=lambda n:json.loads((D/n).read_text())
B=read('publish.json')
alignment=read('metadata-alignment.json')
mapping=read('mapping.json')
refs=read('inventory.json')
def table(hs):
 return dict(l.split() for l in git('log','--format=%H %T',*hs).splitlines())
up=table(['--remotes']);pub=table(B.values())
assert all(git('rev-parse','refs/heads/'+n)==h for n,h in B.items())
for a,b in read('cache/joined').items():
 if b in pub:assert pub[b]==up[a]
assert set(refs)==set(read('excluded.json'))|{a for aa in read('aliases.json').values() for a in aa}
for k,v in read('aliases.json').items():
 for a in v:
  if k==forse.NAME:
   assert read('mapping.json')[refs[a]]==B[k]
  elif k.startswith('forks/') and pub[B[k]]!=up[refs[a]]:
   old=alignment['previous'][k]
   assert old in alignment['anchors'] and mapping[refs[a]]==B[k]
   assert git('rev-parse',old+'^{tree}')==up[refs[a]]
for k,r,d in [('ds','mjl--inferno-ds','5f2c52f9'),('kirkwood','mjl--inferno-kirkwood','8d8ff66e'),('gec6410','commshare-inferno-gec6410','8328c5aa'),('bls','Plan9-Archive-inferno-bls','3e3756a1'),('fb','santucco-inferno-fb','4d5741c9')]:
 for a in git('rev-list','--remotes='+r).splitlines():
  b=read('mapping.json')[a]
  assert git('show','-s','--format=%at/%ct',a)==git('show','-s','--format=%at/%ct',b)
  if k in ['ds','kirkwood'] and files(a):assert git('rev-parse',b+':os/'+k)==up[a]
  if k in ['ds','kirkwood','gec6410']:
   assert all(p.startswith(('os/'+k+'/', 'os/init/','os/port/')) for p in git('diff','--name-only',d,b).splitlines())
o=files('octopus^');z=files('dspearson-octopus/master')
assert {p:v[1] for p,v in o.items()}=={p:v[1] for p,v in z.items()}
assert all(files('inferno-devtls').get(k)==None for k in ['server.key','server.crt','portable'])
print(len(up),'source commits',len(pub),'published commits',len(B),'branches')

assert git('merge-base', B[forse.NAME], B['master']) == forse.BASE
originals = git('rev-list','--reverse',forse.SOURCE).split()
copies = git('rev-list','--reverse',forse.BASE+'..'+B[forse.NAME]).split()
assert len(originals) == len(copies) == 10
for old, new in zip(originals,copies):
 assert files(new) == files(forse.BASE) | files(old)
 assert git('show','-s','--format=%an %ae %aI %cn %ce %cI %s',old) == git('show','-s','--format=%an %ae %aI %cn %ce %cI %s',new)

import wonderland
for name,source in wonderland.SOURCES.items():
 assert git('merge-base', B[name], B['master']) == wonderland.BASE
 assert mapping[refs[source]] == B[name]
def snapshots(*args):
 records = {}
 for line in git('log','--format=%H %T %P%x09%an %ae %aI %cn %ce %cI %s',*args).splitlines():
  ids, metadata = line.split('\t',1)
  h,t,*parents = ids.split()
  records[h] = (t, parents, metadata)
 return records
original = snapshots(*(refs[r] for r in wonderland.SOURCES.values()))
copies = snapshots(*(B[n] for n in wonderland.SOURCES), '^'+wonderland.BASE)
assert len(original) == len(copies) == 204
for h,(t,parents,metadata) in original.items():
 assert copies[mapping[h]] == (t,[mapping[p] for p in parents] or [wonderland.BASE],metadata)

# Check each substitution and every descendant, including merge parent order.
old_heads = alignment['previous']
changes = alignment['changes']
anchors = alignment['anchors']
detached=read('purgatorio-heads.json')
records = snapshots(*old_heads.values(), *detached.values(), *B.values())
for name,h in old_heads.items():
 assert detached.get(name,B[name]) == changes[h]
for h,new in changes.items():
 t,ps,meta = records[h]
 assert mapping.get(new,new) in pub
 if h in anchors:
  target = anchors[h]
  assert new == changes.get(target,target)
  assert git('diff','--name-only',h,new) == '.hgtags'
  assert git('show','-s','--format=%at %s',h) == git('show','-s','--format=%at %s',new)
 else:
  assert records[new] == (t,[changes.get(p,p) for p in ps],meta)
assert anchors[equivalence.ANANTA] == equivalence.OFFICIAL
for k in ('hall/ananta/master','madlambda/inferno-os/port-nt-amd64','madlambda/inferno-os/master'):
 assert git('merge-base', B['forks/'+k], B['master']) == equivalence.OFFICIAL
assert git('merge-base', B['forks/henesy/purgatorio/front'], B['forks/9mirrors/9ferno/master']) == mapping[purgatorio.SHARED]
print(len(anchors),'metadata matches and',len(changes)-len(anchors),'replayed commits verified')

# Validate both the previously aligned family and the final mainline graft.
base=purgatorio.BASE
stages=git('rev-list','--reverse',purgatorio.LAST).split()
base_files=files(base)
assert len(stages)==9 and len(base_files)==10186
archived=files(stages[-1])
assert len(base_files.items() & archived.items())==10111
missing=base_files.keys()-archived.keys()
restored=files('fcccaf74c54ecd44b7e8bf45a7b0c99572f6a949')
assert len(missing)==68 and all(restored[p]==base_files[p] for p in missing)
old_ids=git('rev-list',*detached.values()).split()
new_ids=[mapping[h] for h in old_ids]
assert len(detached)==80 and len(set(new_ids))==len(old_ids)==6395
assert set(new_ids)==set(git('rev-list',*[B[k] for k in detached],'^'+base).split())
for name,h in detached.items():
 assert B[name]==mapping[h] and pub[B[name]]==records[h][0]
 assert git('merge-base',B[name],B['master'])==base
signed=merges=0
for h,old,new in zip(old_ids,purgatorio.commits(old_ids),purgatorio.commits(new_ids)):
 t,ps,meta,msg,sig=old
 u,qs,info,text,signature=new
 signed+=sig
 merges+=len(ps)>1
 assert info==meta and not signature and qs==([mapping[p] for p in ps] or [base])
 if h in (stages[0],stages[-1]):assert text.startswith(msg.rstrip(b'\n')+b'\n\n')
 else:assert text==msg
 if h in stages[:-1]:assert files(u)==base_files|files(t)
 else:assert u==t
assert signed==12 and merges==37
print('Verified 80 Purgatorio-family tips and 6395 commits, including 37 merges')

import ae
ae_raw = git('rev-list','--first-parent','--reverse',refs[ae.SOURCE]).split()
ae_new = git('rev-list','--first-parent','--reverse',ae.BASE+'..'+B[ae.NAME]).split()
assert len(ae_raw)==len(ae_new)==10
assert git('merge-base',B[ae.NAME],B['master'])==ae.UPSTREAM
ae_records = snapshots(refs[ae.SOURCE], B[ae.NAME])
for h,new in zip(ae_raw,ae_new):
 t,ps,meta = ae_records[h]
 assert mapping[h]==new
 assert ae_records[new]==(t,[mapping[p] for p in ps] or [ae.BASE],meta)
print('Verified all ten Archive Edition commits including the upstream merge')

import legacy
by_project=collections.defaultdict(list)
for line in (D/'legacy-crosswalk.tsv').read_text().splitlines()[1:]:
 n,rev,node,br,raw,new,ps,svn=line.split('\t')
 by_project[n].append(None if new=='-' else new)
 if new!='-':assert new in pub,(n,rev,new)
assert by_project.keys()==legacy.projects.keys()
for n,d in legacy.projects.items():
 index=legacy.load(n)
 assert len(index['rows'])==len(by_project[n])
 for head,i in index['heads'].items():
  assert git('rev-parse','refs/imports/'+d['vcs']+'/google-code/'+n+'/'+head)==index['rows'][i-1]['git']
independent=set(git('merge-base','--independent',*B.values()).split())
for k in read('legacy-heads.json'):
 if k=='forks/google-code/inferno-lab/default':
  assert git('merge-base',B[k],B['forks/caerwynj/inferno-lab/master'])==B[k]
 else:assert B[k] in independent
for k in ('master','arm64'):
 name='forks/caerwynj/acme-sac/'+k
 assert pub[B[name]]==up[refs['caerwynj-acme-sac/'+k]]
a=by_project['acme-sac']
assert len(set(a))==272
assert git('rev-list','--count','--merges',a[-1])=='4'
assert B['dried-dung']==a[2] and a[2] not in independent
prototype=git('rev-parse',a[0]+'^')
selection=git('rev-parse',prototype+'^')
assert git('rev-parse',selection+'^')==legacy.ACME_BASE
base_files=files(legacy.ACME_BASE)
selected={p:base_files[p] for p in files(a[2]) if p in base_files}
assert len(selected)==866 and files(selection)==selected
lab_files=files(legacy.LAB+':59')
assert files(prototype)==selected|{dest:lab_files[src] for src,dest in legacy.LAB_PATHS.items()}
for name in legacy.DETACHED_ACME:
 assert git('merge-base',B[name],B['master'])==legacy.ACME_BASE
 assert git('merge-base',B[name],a[2])==a[2]
assert pub[a[2]]=='0cf46a1e75d8ed45ea057a7619bf747717fb5f59'
for who,(_,h) in legacy.extra.items():
 if who!='jaeschrich':
  tip=B['forks/'+who+'/acme-sac/master']
  assert pub[tip]==git('rev-parse',h+'^{tree}')
  assert git('merge-base',tip,B['forks/caerwynj/acme-sac/master'])==a[-1]
java=B['forks/google-code/inferno-java/default']
assert git('rev-list','--count',java,'^'+B['master'])=='70'
assert git('merge-base',java,B['master']).startswith('bd2d0217cb')
parents={l.split()[0]:l.split()[1:] for l in git('log','--format=%H %P',*B.values()).splitlines()}
for n,ids in by_project.items():
 for v,h in zip(legacy.load(n)['rows'],ids):
  if not h:continue
  if n=='acme-sac' or n=='inferno-java' and v['rev']>=551 or n=='inferno-npe' and v['rev']>=616 and len(v['parents'])>1 or n=='inferno-openmoko' and 112<=v['rev']<=123:
   if n=='acme-sac' and v['rev']<2:
    assert parents[h]==([prototype] if v['rev']==0 else [a[0]])
    assert files(h)==files(prototype)|files(v['tree'])
    continue
   assert parents[h]==[ids[p-1] for p in v['parents']],(n,v['rev'])
   if n!='inferno-npe':assert pub[h]==v['tree']
print('Verified legacy heads, Acme SAC, Java, NPE and Openmoko ancestry')

import sweep, components
for k,d in sweep.config['branches'].items():
 raw=sweep.raw[d['source']]
 assert git('rev-parse',components.original.get(k,B[k])+'^{tree}')==git('rev-parse',raw+'^{tree}'),k
 assert B[k] in independent,k

# Compare raw and replayed commits byte for byte except for parent IDs.
def verify_replay(old):
 new=mapping[old]
 head,msg=g('cat-file','commit',old).split(b'\n\n',1)
 head2,msg2=g('cat-file','commit',new).split(b'\n\n',1)
 def split(h):
  return ([l for l in h.splitlines() if not l.startswith(b'parent ')],
          [l[7:].decode() for l in h.splitlines() if l.startswith(b'parent ')])
 metadata,ps=split(head)
 assert split(head2)==(metadata,[mapping[p] for p in ps]),old
 assert msg==msg2 and new in pub
entries=[l.split('\t') for l in (D/'sweep-crosswalk.tsv').read_text().splitlines()[1:]]
assert len(entries)==1508 and len({l[0] for l in entries})==1508
for node,h,k,status in entries:
 assert mapping[h]==k
 if status=='replayed':verify_replay(h)
lab=git('rev-list','--reverse',sweep.raw['inferno-lab/master']).split()
assert len(lab)==41
for h in lab[10:]:verify_replay(h)
assert git('merge-base',B['master'],B['forks/paul-anokhin/inferno-os/auth']).startswith('a9a2bdd7c')
assert git('rev-parse',B['forks/matthewsalim/inferno/android']+'^').startswith('1a8924b4b')
print('Verified all archived heads, 66 Mercurial and 31 lab replays')
sweep.verify_mirrors(B | components.original)

# Compare the Android subtree projection, original core and Clutter3D app.
import bhgv
android,core,clutter=bhgv.histories()
initial={h for h,*_ in android[:30]}
clutter_ids={h for h,*_ in clutter}
ids=[h for h,*_ in android+core+clutter]
targets=[mapping[h] for h in ids]
assert len(set(targets))==1419 and set(targets)<=pub.keys()
pin=bhgv.FIRST_PIN
for h,old,new in zip(ids,purgatorio.commits(ids),purgatorio.commits(targets)):
 t,ps,meta,msg,sig=old
 u,qs,info,text,signature=new
 assert meta==info and not sig and not signature
 special={bhgv.ANDROID:bhgv.BASE,bhgv.CORE:mapping[bhgv.SPLIT],bhgv.CLUTTER:mapping[bhgv.FIRST_PIN]}
 assert qs==([special[h]] if h in special else [mapping[p] for p in ps])
 if h in bhgv.notes:
  assert text==msg+b'\n\n'+bhgv.notes[h].encode()+b'\n'
 else:assert text==msg
 if h in initial:
  assert u==git('rev-parse',h+':inferno-os')
 elif h in clutter_ids:
  if h==bhgv.UPDATE:pin=bhgv.LAST_PIN
  assert git('rev-parse',h+':inferno-os')==pin
  assert git('rev-parse',u+':inferno-os')==pub[mapping[pin]]
  assert not git('diff','--name-only',t,u,'--','.',':(exclude)inferno-os')
 else:assert u==t
assert sum(pub[mapping[h]]==pub[mapping[p]] for h,p in android[1:30])==4
assert len(files(bhgv.BASE).items()&files(bhgv.ANDROID+':inferno-os').items())==9974
assert len(files(bhgv.SPLIT+':inferno-os').items()&files(bhgv.CORE).items())==9888
for name,h in bhgv.original.items():
 assert B[name]==mapping[h] and pub[B[name]]==up[h]
for name,d in bhgv.apps.items():
 assert B[name]==mapping[d['tip']]
for name in list(bhgv.original)+list(bhgv.apps):
 assert git('merge-base',B[name],B['master'])==bhgv.BASE
assert git('merge-base',B[bhgv.CLUTTER_NAME],B['forks/bhgv/Inferno-OS-bhgv/master'])==mapping[bhgv.FIRST_PIN]
print('Verified bhgv Android, 1309 core commits and all 15 Clutter3D app snapshots')

# Compare every installation with its detached snapshot and upstream base.
for k,spec in components.projects.items():
 name=k.split('/')[2].removeprefix('inferno-')
 base=spec['base']
 assert git('merge-base',B['master'],B[k])==base
 if name!='re2':
  before=git('show','-s','--format=%ct',spec['root'])
  assert git('rev-list','-1','--first-parent','--before='+before,B['master'])==base
 else:
  assert git('show',spec['root']+':re2wrap.patch').startswith('diff -r d07fcec5578b ')
  assert by_project['inferno-os'][404]==base
 ids=git('rev-list','--reverse',spec['tip']).split()
 clones=git('rev-list','--reverse',base+'..'+B[k]).split()
 assert clones==[mapping[h] for h in ids] and len(ids)==spec['count']
 os_tree=files(base)
 for i,(h,old,new) in enumerate(zip(ids,purgatorio.commits(ids),purgatorio.commits(clones))):
  t,ps,meta,msg,sig=old
  u,qs,info,text,signature=new
  assert ps==ids[max(0,i-1):i] and qs==[clones[i-1] if i else base]
  assert meta==info and not sig and not signature
  if i and not h.startswith('53e3b79927'):assert text==msg
  else:assert text.startswith(msg+b'\n\n')
  src=files(t)
  if spec['prefix'] and src:
   assert git('rev-parse',u+':'+spec['prefix'].rstrip('/'))==t
  installed=files(u)
  expected={components.location(name,spec['prefix'],p):v for p,v in src.items()}
  if name=='spki' and 'man/4/INDEX' in src:
   p='man/4/INDEX'
   assert set(g('show',u+':'+p).splitlines())==set(g('show',base+':'+p).splitlines()+g('show',t+':'+p).splitlines())
   before=g('show',base+':'+p).splitlines()
   assert [l for l in g('show',u+':'+p).splitlines() if l in before]==before
   expected[p]=installed[p]
  if name in ('re2','cjson'):
   for path in components.INPUTS:expected[path]=installed[path]
   for path in ('emu/Linux/emu','emu/Linux/emu-g'):
    assert g('show',u+':'+path).splitlines().count(b'\t'+name.encode())==1
   assert g('show',u+':module/runt.m').count(('include "'+name+'.m";').encode())==1
   assert (name+'.$O').encode() in g('show',u+':libinterp/mkfile')
  assert installed==os_tree|expected,(k,h)
standalone=['forks/caerwynj/inferno-lab/master']+['forks/dboddie/'+n+'/master' for n in ('limbo-packager','limbo-programs','limbo-qt-bridge')]
roots=git('rev-list','--max-parents=0',*B.values()).split()
assert len(roots)==5 and set(roots)=={git('rev-list','--max-parents=0',B[n]) for n in ['master']+standalone}
assert all(B[k] in independent for k in standalone)
print('Verified all 298 component snapshots, 19 installations and four independent projects')
