from build import *
B=json.loads((D/'publish.json').read_text())
objects=g('rev-list','--objects',*B.values())
ids=[l.split(b' ',1)[0] for l in objects.splitlines()]
info=g('cat-file','--batch-check',b=b'\n'.join(ids)+b'\n').splitlines()
large=[l for l in info if int(l.split()[2])>50000000]
print(len(large),'objects over 50 MB')
assert not large
with (D/'gitlinks.tsv').open('w') as f:
 print('Branch\tPath\tDependency commit\tDeclared in .gitmodules',file=f)
 for n,h in B.items():
  fs=files(h);modules=g('cat-file','blob',fs['.gitmodules'][1]).decode(errors='replace') if '.gitmodules' in fs else ''
  for k,(m,a) in fs.items():
   if m=='160000':print(n,k,a,k in modules,sep='\t',file=f)
assert not any(k in objects.splitlines() for k in [git('rev-parse','DIDIer5454-inferno/main:server.key').encode()+b' server.key'])
