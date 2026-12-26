from build import *
import itertools,math,html
read=lambda p:json.loads((D/(p+'.json')).read_text())
B=read('publish');aliases=read('aliases');src=read('sources');src['origin']=['inferno-os',''];src['9ferno']=['plan9front/9ferno','']
tips={v:k for k,v in B.items()}
P={};T={};A={};S={};kids=collections.defaultdict(list)
for l in git('log','--topo-order','--reverse','--format=%H %ct %P%x09%an%x09%s',*tips).splitlines():
 meta,a,m=l.split('\t',2);h,t,*p=meta.split();P[h]=p;T[h]=int(t);A[h]=a;S[h]=m
 for q in p:kids[q].append(h)
def date(h):return datetime.datetime.fromtimestamp(T[h],datetime.timezone.utc).date().isoformat()
def names(k):
 ns=[]
 for r in aliases.get(k,[]):
  n,b=r.split('/',1);ns.append(src[n][0]+(' [BB]' if n.endswith('-bb') else '')+'/'+b)
 if not k.startswith('forks/') and k!='master':return [k]+ns
 return ns
short={'master':'Official Inferno','octopus':'Octopus distributed desktop','inferno-ds':'Nintendo DS','inferno-kirkwood':'Kirkwood / SheevaPlug','inferno-fb':'Linux framebuffer emu','inferno-gec6410':'Samsung GEC6410','inferno-gec6410-tutorial':'GEC6410 tutorial','inferno-bls':'USB, VGA and lapfs','inferno-devtls':'Experimental TLS device','inferno-wrt54g':'OpenWrt MIPS emulator','inferno-n800':'N800 X11 adaptation','inferno-plan9-arm':'Plan 9 ARM host'}
family={'9ferno':'Experimental amd64 emulator','acme-sac':'Standalone Acme','purgatorio':'Purgatorio lineage','inferno64':'64-bit port','inferno64-custom':'Custom 64-bit build','inferno64sdl':'64-bit SDL port','inferno64ng':'Console and icurses','infernode':'64-bit Infernode runtime','hellaphone':'Android phone system','inferno-openmoko':'Openmoko phone','inferno-arm7tdmi':'ARM7TDMI native port','ananta':'Ananta modernization','inferno-rpi':'Raspberry Pi kernel','aid':'Host application launcher','wonderland':'Pipe files and RUDP','inferno-os-sdl':'SDL display backend','taijios':'Taijios guest desktop','tomo-el-fuego':'Nix build experiments','inferno-os_gfx-engn':'Graphics engine'}
owners={'8l':'Android compiler support','9mine':'Docker and login automation','EchoCog':'Docker and PC boot changes','Notgnoshi':'Container build baseline','dboddie':'Debian build and ARM work','caerwynj':'Pico port baseline','Dinsmoor':'64-bit ARM and x86','edouardklein':'Modern GCC compatibility','pahihu':'Portable C host routines','snegovick':'Upstream baseline','doublec':'Android and phone support','npe9':'Code review tools','opless':'macOS and Linux amd64','neonfuz':'Apple Silicon port','bhgv':'Android ARM and VM changes','gitppc':'PowerPC host work','ianprime0509':'Linux build fixes','mjl-':'2011 upstream snapshot','Plan9-Archive':'Archived upstream import','madlambda':'2017 upstream snapshot','jayduhon':'Inferno AE fork','dufresnep':'C compiler compatibility','kalkins':'MIT licensing snapshot','metacoma':'Purgatorio mirror','kiljoy001':'9vm and dp9ik','xplshn':'64-bit integration','finleyd-jpg':'64-bit convergence'}
def desc(k):
 if k in short:return short[k]
 _,o,r,b=k.split('/',3)
 if b not in ['master','main','front']:
  if b.startswith('jessopher'):return 'Windows mkdir fix'
  return {'auth':'Authentication work','forse':'Forse drafts','hb':'Voice and clawfs','resize':'Window resizing','hosted-devds':'Hosted devds','ILP64':'64-bit integers and pointers','amd64jit':'x86-64 JIT','tls':'TLS support','pico':'RP2040 port','picow':'Pico W networking','pqc':'Post-quantum experiments'}.get(b,b.replace('feat/','').replace('-',' ').replace('_',' ')[:44])
 if r=='inferno-pico':return 'Upstream baseline for Pico'
 if r=='inferno64' and o=='caerwynj':return '64-bit port' if b=='main' else 'ARM64 Raspberry Pi 5'
 if r=='inferno-os-bitbucket':return 'Bitbucket upstream snapshot'
 return family.get(r,owners.get(o,S[B[k]][:44]))
marked=set(git('log','-i','--extended-regexp','--grep=(co-authored-by:.*(claude|copilot|codex|anthropic)|generated (with|by) (claude|codex))','--format=%H',*tips).split())
force={'703dc4c94a','60e10379c4','443e0173f2','e94a675faa','2a86588898'}
heavy={'Dinsmoor','infernode-os','kiljoy001','npe9','nobuyuki','pahihu'}
mask=collections.defaultdict(int);red=0;colors={};evidence=[]
for i,(k,h) in enumerate(B.items()):
 mask[h]|=1<<i
 if k.startswith('forks/') and k.split('/')[1] in heavy and not k.startswith(('forks/npe9/inferno/','forks/kiljoy001/purgatorio/')):red|=1<<i
for h in reversed(P):
 for p in P[h]:mask[p]|=mask[h]
for h,p in P.items():
 c=colors[p[0]] if p else 0
 if h in marked or h[:10] in force or A[h] in ('Claude','Copilot','OpenAI Codex'):
  c=max(c,2 if h[:10] in force or mask[h]&red and (not mask[h]&~red or A[h] in ['Noah Evans','pdfinn','Claude','Tyler']) else 1)
 if h==P[B['inferno-devtls']][0]:c=2
 if c and (not p or c!=colors[p[0]]):evidence.append(h+' '+date(h)+' '+['','orange','red'][c]+' '+A[h]+' '+S[h][:80])
 colors[h]=c
(D/'ai-boundaries.txt').write_text('\n'.join(evidence)+'\n')
# Collapse merged side work that has exactly the same surviving branch audience.
fixed={h for h in P if h in tips or not P[h] or len({mask[q] for q in kids[h]})>1}
anc=collections.defaultdict(set)
units={};members=collections.defaultdict(list);edges=set()
for h,ps in P.items():
 same=[units[p] for p in ps if p not in fixed and mask[p]==mask[h] and colors[p]==colors[h]]
 u=h if h in fixed or not same else same[0]
 if any(u in anc[units[p]] or mask[h]!=mask[p] for p in ps):u=h
 for p in ps:
  if units[p]!=u:anc[u].update(anc[units[p]]|{units[p]})
 units[h]=u;members[u].append(h)
 for p in ps:
  if units[p]!=u:edges.add((units[p],u))
# Merge-only groups remain count nodes. Eliminate redundant parallel paths.
before=collections.defaultdict(list);after=collections.defaultdict(list)
for p,h in sorted(edges):before[h].append(p);after[p].append(h)
def weight(h):return (bool(mask[h] & (1<<list(B).index('master'))),mask[h].bit_count(),-T[h],h)
primary={h:max(before[h],key=weight) for h in members if before[h]}
rows={};lanes=[]
def visit(h,row=None):
 if h in rows:return
 if row is None:row=len(lanes);lanes.append([])
 rows[h]=row;lanes[row].append(h)
 for j,q in enumerate(sorted([q for q in after[h] if primary[q]==h],key=weight,reverse=True)):visit(q,None if j else row)
import sys
sys.setrecursionlimit(100000)
for h in sorted(members,key=weight,reverse=True):
 if not before[h]:visit(h)
assert len(rows)==len(members),(len(rows),len(members))
labels={h:names(k)+[desc(k)] for h,k in tips.items()}
stamp={h:T[h] if h in fixed else sorted(T[v] for v in m)[len(m)//2] for h,m in members.items()}
import graphlib
list(graphlib.TopologicalSorter(before).static_order())
new=[]
for lane in lanes:
 tracks=[]
 for h in lane:
  j=next((i for i,l in enumerate(tracks) if stamp[h] not in {stamp[q] for q in l}),len(tracks))
  if j==len(tracks):tracks.append([])
  tracks[j].append(h);rows[h]=len(new)+j
 new.extend(tracks)
lanes=new
x={};y={};last=collections.defaultdict(int);cursor=0
for t,batch in itertools.groupby(sorted(members,key=stamp.get),stamp.get):
 batch=list(batch);cursor+=10
 for h in batch:
  w=max(map(len,labels.get(h,[''])))*7
  cursor=max(cursor,last[rows[h]]+max(65,w//2+12 if after[h] else 0))
 for h in batch:
  x[h]=cursor;w=max(map(len,labels.get(h,[''])))*7
  last[rows[h]]=cursor+max(58,w//2 if after[h] else 65+w)
yy=0
for lane in lanes:
 yy+=max([len(labels.get(h,[]))*14 for h in lane]+[0])+76
 for h in lane:y[h]=-yy
dot=['digraph Inferno {','graph [rankdir=LR, bgcolor="#fafbfc", outputorder=edgesfirst, pad=0.4, splines=line];','node [fontname="DejaVu Sans Mono",fontsize=10,style=filled,penwidth=1.6];','edge [arrowsize=0.55,penwidth=1.2];']
def quote(t):return json.dumps(t,ensure_ascii=False)
palette=['#255675','#d56500','#c21c30']
for h,items in members.items():
 color=palette[colors[h]];bg=['#eef6fb','#fff2dd','#ffeaee'][colors[h]]
 lab=h[:10]+'\n'+date(h) if h in fixed else '+'+str(len(items))
 shape='box' if h in fixed else 'ellipse'
 tooltip=(S[h] if h in fixed else f'{len(items)} commits from {date(items[0])} to {date(items[-1])}')
 dot.append(f'n{h} [pos="{x[h]},{y[h]}!",shape={shape},color="{color}",fillcolor="{bg}",fontcolor="{color}",label={quote(lab)},tooltip={quote(tooltip)}];')
 if h in labels:
  lines=labels[h];right=not after[h];xx=x[h]+62+max(map(len,lines))*3.1 if right else x[h];dy=0 if right else 34+len(lines)*7
  label='\\l'.join(t.replace('"','\\"') for t in lines)+'\\l'
  dot.append(f'l{h} [pos="{xx},{y[h]+dy}!",shape=box,style=filled,color="#fafbfc",fillcolor="#fafbfc",fontcolor="{color}",label="{label}"];')
for p,h in sorted(edges):
 dot.append(f'n{p} -> n{h} [color="{palette[colors[h]]}"];')
(D/'inferno-forks.dot').write_text('\n'.join(dot+['}'])+'\n')
print(len(P),len(members),len(fixed),len(lanes),cursor,yy,len(evidence))
(D/'groups.json').write_text(json.dumps({h:m for h,m in members.items() if h not in fixed}))
