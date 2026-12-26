from join import *
branches,maps=json.loads((C/'special').read_text())
joined=json.loads((C/'joined').read_text());maps.update(joined)
other={'DIDIer5454-inferno':'inferno-devtls','mjl--inferno-ds':'inferno-ds','mjl--inferno-kirkwood':'inferno-kirkwood','santucco-inferno-fb':'inferno-fb','Plan9-Archive-inferno-bls':'inferno-bls','commshare-inferno-gec6410':'inferno-gec6410'}
used={};skips={};aliases=collections.defaultdict(list)
def rank(k):
 n,b=k.split('/',1)
 return (0 if n=='origin' else 1 if n.startswith(('caerwynj','9mirrors','henesy','dboddie','infernode-os')) else 3 if n=='9ferno' else 2,b not in ('front','main','master'),k)
for k in sorted(refs,key=rank):
 n,b=k.split('/',1);h=refs[k];repo=src[n][0]
 if n in other or n.endswith('-octopus'):
  name=other.get(n,'octopus')+('-tutorial' if b=='tutorial' else '')
  aliases[name].append(k);continue
 if 'infernode' in n and b not in 'master caldavfs feat/dis-multivm feat/js-interp feat/pi5-port feat/bt-hci-transport feat/ios-phase-b feat/devhci feat/pi5-camera feat/cellnet integ/pi5-all sdrfs-finish 9vm-display 9vm-ring amd64-9vm amd64-virtionet amd64-jit osport-vm'.split():
  skips[k]='Infernode task series';continue
 if b.startswith(('copilot/','devin/','cursor/','codex/')):skips[k]='Agent task branch';continue
 if b=='wiki' or h.startswith('1b1f76598'):skips[k]='Wiki or placeholder';continue
 h=joined.get(h,h)
 if h in used:
  aliases[used[h]].append(k);continue
 name=('master' if k=='origin/master' else 'forks/'+repo+('-bitbucket' if n.endswith('-bb') else '')+'/'+b)
 branches[name]=h;used[h]=name;aliases[name].append(k)
def save(p,x):(D/p).write_text(json.dumps(x,indent=1,sort_keys=True)+'\n')
save('inventory.json',refs);save('mapping.json',maps);save('publish.json',branches);save('aliases.json',aliases);save('excluded.json',skips)
if __name__=='__main__':
 print(len(branches),len(skips),len(refs))
 for n,h in branches.items():
  if not n.startswith('forks/') or n.split('/')[-1] in ('master','main','front'):print(n,git('show','-s','--format=%s',h)[:58])
 existing=dict(l.split() for l in git('for-each-ref','--format=%(refname:strip=2) %(objectname)','refs/heads').splitlines())
 cmd=''
 for n,h in branches.items():
  if n in existing:assert existing[n]==h,(n,h)
  else:cmd+=f'create refs/heads/{n} {h}\n'
 if cmd:git('update-ref','--stdin',b=cmd.encode())
