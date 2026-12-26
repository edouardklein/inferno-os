from build import *
read=lambda n:json.loads((D/n).read_text())
B=read('publish.json')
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
  if k.startswith('forks/'):assert pub[B[k]]==up[refs[a]]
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
