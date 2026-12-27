from graph import *
B=catalog
# The guide also needs metadata for the three catalog-only branches.
for l in git('log','--format=%H %ct %an',*[catalog[k] for k in wonderland.SOURCES],'^'+wonderland.BASE).splitlines():
 h,t,a=l.split(' ',2);T[h]=int(t);A[h]=a
from urllib.parse import quote as url
refs=read('inventory');ex=read('excluded')
def patches(which,exclude=None):
 cmd=['git','log','--no-merges','-p','--remotes='+which]
 if exclude:cmd+=['--not','--remotes='+exclude]
 with s.Popen(cmd,stdout=s.PIPE) as log:
  return {h:p for p,h in map(str.split,g('patch-id','--stable',b=log.stdout.read()).decode().splitlines())}
bb='dboddie-inferno-os-bb';gh='dboddie-inferno-os'
bp=patches(bb,gh);gp={p:h for h,p in patches(gh).items()}
uniq=git('rev-list','--remotes='+bb,'--not','--remotes='+gh).split()
(D/'dboddie.tsv').write_text('Bitbucket-only hash\tGitHub stable patch match\n'+''.join(h+'\t'+gp.get(bp.get(h),'unmatched' if h in bp else 'merge/empty')+'\n' for h in uniq))
print(len(uniq),len(bp),sum(p in gp for p in bp.values()))
src['origin']=['inferno-os/inferno-os','https://github.com/inferno-os/inferno-os']
with (D/'SOURCES.md').open('w') as f:
 print('# Source inventory\n\n[Every ref and original hash](inventory.json) · [Archive checksums](archives.json) · [Original to reconstructed commits](mapping.json)\n\nRemote | Repository | Heads\n---|---|---:',file=f)
 for n,(r,u) in sorted(src.items()):print(f'{n} | [{r}]({u}) | {sum(k.startswith(n+"/") for k in refs)}',file=f)
 print('\nShithub was read through the supplied local clone. The pre-existing 9ferno ref was retained. Both tips matched their respective 9mirrors copies. Archive entries are relative to [9p.io contrib](https://9p.io/sources/contrib/). Tuples give byte count, listing execute flag and SHA-256 after decoding. The supplied ZIP is identified in [zip.sha256](zip.sha256).',file=f)
 print('\n## Converted repositories\n\n[Original revisions and Git commits](legacy-crosswalk.tsv) · [Archive checksums](legacy-sources.json) · [Reconstruction notes](GOOGLE-CODE.md)\n',file=f)
 for n,d in legacy_sources.items():
  print(f"- [{n}]({d['url']}) ({d['vcs']}) — {d['description']}",file=f)
 for owner in ('floren','MrSparc','jaeschrich'):
  print(f'- [{owner}/acme-sac](https://github.com/{owner}/acme-sac)',file=f)
 print('\n## Additional archives and forks\n\n[Audit and overlap](SWEEP.md) · [Mercurial revisions](sweep-crosswalk.tsv) · [Pinned inputs](sweep.json)\n',file=f)
 for k,d in sweep_heads.items():
  print(f"- [{k}]({d['url']}) — {d['description']}",file=f)
 print('\n## bhgv Android and Clutter3D\n\n[Reconstruction](HISTORY.md#bhgv-android-and-clutter3d) · [Original tips](bhgv.json)\n',file=f)
 for k,d in bhgv.apps.items():
  print(f"- [{k}]({bhgv.url(k)}/commit/{d['tip']}) — {d['description']}",file=f)
cats=collections.defaultdict(list)
def category(n):
 q=n.lower()
 for title,pat in [('Historical distributions','^master$|octopus|ananta|acme-sac|dried-dung|openmoko|hellaphone|tomo-el-fuego|wonderland'),('Devices and native ports','^inferno-(ds|gec|kirk|bls)|pico|rpi|rp2350|arm7|samd|stm32|apollo|teensy|nanonote|efika|a7000|cortex|9vm|odroid|multiboot|pi5'),('Networking and services','tls|auth|login|lethe|crypto|secstore|pqc|export|venti|whois|random|dp9ik|bluetooth'),('Hosted systems and graphics','^inferno-(fb|wrt|n800|plan9)|sdl|cocoa|netbsd|linux|x11|android|devds|emu-|display|gfx|docker|windows'),('64-bit and compilers','64|9ferno|jit|thumb|spim|pointer|compiler|mingw'),('Alternative lineages','infernode|purgatorio|taijios|aid/|inferno-ae')]:
  if re.search(pat,q):return title
 return 'Applications, tools and maintenance'
for k in B:cats[category(k)].append(k)
with (D/'FORKS.md').open('w') as f:
 print('# Branch guide\n\nOpen the local [viewer](explore.html) or select a branch below. Dates use the UTC committer clock. The author column lists frequent contributors on the divergent side, including imported work. The base is a merge base with master. A dash indicates independent history. No build certification is implied. See [sources](SOURCES.md) for all mirrors and [history](HISTORY.md) for inferred ancestry.\n',file=f)
 for title,ks in sorted(cats.items()):
  print('\n## '+title+'\n\nBranch | Contribution | Divergent dates | Base → tip | Authors | Source heads\n---|---|---|---|---|---',file=f)
  for k in sorted(ks):
   h=B[k];p=s.run(['git','merge-base',h,B['master']],capture_output=True).stdout.decode().strip()
   hs=git('rev-list',h,'^'+B['master']).split() or [h]
   dates=sorted(date(a) for a in hs)
   who=', '.join(a for a,n in collections.Counter(A[v] for v in hs).most_common(3))
   sources=[]
   if k=='dried-dung':
    sources.append('[Acme SAC Hg r2](GOOGLE-CODE.md#dried-dung)')
   if k in bhgv.apps:
    sources.append(f"[{k.removeprefix('forks/')}]({bhgv.url(k)}/commit/{bhgv.apps[k]['tip']})")
   if k in sweep_heads:
    d=sweep_heads[k]
    sources.append(f"[{d['source']}]({d['url']})")
   if k in legacy_heads:
    project,branch=legacy_heads[k]
    link=legacy_sources[project]['url'] if project in legacy_sources else 'https://github.com/'+project
    sources.append(f'[{project}/{branch}]({link})')
   for r in aliases.get(k,[]):
    n,b=r.split('/',1);u=src[n][1]
    if 'github.com' in u:u=u.removesuffix('.git')+'/commit/'+refs[r]
    sources.append(f'[{r}]({u})')
   target='HISTORY.md#wonderland' if k in wonderland.SOURCES else 'explore.html#'+url(k)
   print(f'[{k}]({target}) | {desc(k)} | {dates[0]} – {dates[-1]} | {p[:10] or "—"} → {h[:10]} | {who} | '+', '.join(sources or ['[Miller](https://9p.io/sources/contrib/miller/inferno/)']),file=f)
def omitted(ks):
 return set(git('rev-list','--stdin',b=('\n'.join([refs[k] for k in ks]+['^'+h for h in B.values()])+'\n').encode()).split())
with (D/'PRUNING.md').open('w') as f:
 print(f'''# How to read the omissions

Of {len(refs)} remote heads, {len(ex)} were left out of the public branch list. Together they reach {len(omitted(ex))} original commit IDs outside the selected histories. This counts IDs, including rewritten equivalents. Every original ref remains local. [Aliases](aliases.json) account for duplicate heads and sources represented by reconstructions.

The two Infernode repositories advertised 673 heads. Hundreds record individual fixes, repeated generated test campaigns, store assets, instrumentation or successive stages of the same feature. The collection follows the main development lines and keeps examples of distinct work including Raspberry Pi 5, Bluetooth, cellular support, 9vm, amd64, multiple VMs and JavaScript. Some unmerged ideas survive only in the originals. The choices below are editorial and use branch families and ancestry. They are not individual code reviews.

## Color evidence

Red follows the six supplied heavy-use classifications from the first evidenced or inferred fork-specific series. Infernode has explicit Claude credits at 60e10379c4. Dinsmoor starts with agent documentation in 703dc4c94a, with explicit credits by 4e6a7c5077. For npe9 the July boundary {npe_boundary} is approximate, preceding extensive explicit credits in August. Nobuyuki has credits in e94a675faa. For pahihu the December LP64 series beginning 443e0173f2 is a low-confidence estimate. The January compiler fixes are unclassified. DIDIer5454 credits AI for the device in the README. Its red marker flags a new AI-assisted experiment with no earlier independent track record. The proportion is unknown.

Orange indicates explicit assistance in established lineages, with extent and human review unverified. First-parent propagation keeps side merges from automatically recoloring an upstream line. Author names and trailers supply markers, with manual boundaries as above. Neutral includes unknown cases. See [transition commits](ai-boundaries.txt).

## Omitted heads

Counts below overlap between groups. “Covered” checks exact reachability in the selected commit graph. A separate tip outside it can still have equivalent or squashed changes.
''',file=f)
 pub=set(P)
 for cat in sorted(set(ex.values())):
  ks=sorted(k for k in ex if ex[k]==cat)
  reason={'Infernode task series':'Task or intermediate branch outside the selected technical lines. Compare the two Infernode master branches and selected subsystem tips.','Wiki or placeholder':'Separate wiki or README history without a system source tree.','Agent task branch':'Named agent workspace, omitted in favor of project and feature branches in the same repository.'}[cat]
  print(f'### {cat}\n\n{reason} {len(ks)} heads and {len(omitted(ks))} outside commit IDs.\n\nRef | Original tip | Coverage\n---|---|---',file=f)
  for k in ks:print(f'{k} | {refs[k][:12]} | '+('Covered' if refs[k] in pub else 'Separate tip'),file=f)
