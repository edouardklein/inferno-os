from build import *
import itertools
read=lambda p:json.loads((D/(p+'.json')).read_text())
import wonderland, bhgv
catalog=read('publish')
sweep_heads=read('sweep')['branches']
legacy_heads=read('legacy-heads')
legacy_sources=read('legacy-sources')
B={k:h for k,h in catalog.items() if k not in wonderland.SOURCES}
aliases=read('aliases');src=read('sources');src['origin']=['inferno-os',''];src['9ferno']=['plan9front/9ferno','']
heads=set(B.values())
P={};T={};A={};S={};
for l in git('log','--topo-order','--reverse','--format=%H %ct %P%x09%an%x09%s',*sorted(heads)).splitlines():
 meta,a,m=l.split('\t',2);h,t,*p=meta.split();P[h]=p;T[h]=int(t);A[h]=a;S[h]=m
def date(h):return datetime.datetime.fromtimestamp(T[h],datetime.timezone.utc).date().isoformat()
def names(k):
 if k in sweep_heads or k in legacy_heads or k in bhgv.apps:return [k.removeprefix("forks/")]
 ns=[]
 for r in aliases.get(k,[]):
  n,b=r.split('/',1);ns.append(src[n][0]+(' [BB]' if n.endswith('-bb') else '')+'/'+b)
 if not k.startswith('forks/') and k!='master':return [k]+ns
 return ns
short={'dried-dung':'Dried Dung · Acme SAC baseline','master':'Official Inferno','octopus':'Octopus distributed desktop','inferno-ds':'Nintendo DS','inferno-kirkwood':'Kirkwood / SheevaPlug','inferno-fb':'Linux framebuffer emu','inferno-gec6410':'Samsung GEC6410','inferno-gec6410-tutorial':'GEC6410 tutorial','inferno-bls':'USB, VGA and lapfs','inferno-devtls':'Experimental TLS device','inferno-wrt54g':'OpenWrt MIPS emulator','inferno-n800':'N800 X11 adaptation','inferno-plan9-arm':'Plan 9 ARM host'}
family={'9ferno':'Experimental amd64 emulator','acme-sac':'Standalone Acme','purgatorio':'Purgatorio lineage','inferno64':'64-bit port','inferno64-custom':'Custom 64-bit build','inferno64sdl':'64-bit SDL port','inferno64ng':'Console and icurses','infernode':'64-bit Infernode runtime','hellaphone':'Android phone system','inferno-openmoko':'Openmoko phone','inferno-arm7tdmi':'ARM7TDMI native port','ananta':'Ananta modernization','inferno-rpi':'Raspberry Pi kernel','aid':'Host application launcher','inferno-os-sdl':'SDL display backend','taijios':'Taijios guest desktop','tomo-el-fuego':'Nix build experiments','inferno-os_gfx-engn':'Graphics engine'}
owners={'8l':'Android compiler support','9mine':'Docker and login automation','EchoCog':'Docker and PC boot changes','Notgnoshi':'Container build baseline','dboddie':'Debian build and ARM work','caerwynj':'Pico port baseline','Dinsmoor':'64-bit ARM and x86','edouardklein':'Modern GCC compatibility','pahihu':'Portable C host routines','snegovick':'Upstream baseline','doublec':'Android and phone support','npe9':'Code review tools','opless':'macOS and Linux amd64','neonfuz':'Apple Silicon port','bhgv':'Android ARM and VM changes','gitppc':'PowerPC host work','ianprime0509':'Linux build fixes','mjl-':'2011 upstream snapshot','Plan9-Archive':'Archived upstream import','madlambda':'2017 upstream snapshot','jayduhon':'Archive Edition · EPUB and Acme SAC','dufresnep':'C compiler compatibility','kalkins':'MIT licensing snapshot','metacoma':'Purgatorio mirror','kiljoy001':'9vm and dp9ik','xplshn':'64-bit integration','finleyd-jpg':'64-bit convergence'}
def desc(k):
 if k in bhgv.apps:return bhgv.apps[k]["description"]
 if k in sweep_heads:return sweep_heads[k]["description"]
 if k in legacy_heads:
  project=legacy_heads[k][0]
  return {'floren/acme-sac':'amd64 build and plumbing','MrSparc/acme-sac':'Linux multilib fix','inferno-java':'Java on Dis','inferno-j2d':'Java class to Dis tools','inferno-lab':'Inferno programming labs','inferno-plugin':'Browser hosting','inferno-scheme':'Scheme interpreter','inferno-spki':'SPKI authentication'}.get(project,legacy_sources.get(project,{}).get('description','')[:44])
 if k in wonderland.SOURCES:
  return {'master':'Pipe files and RUDP','programs':'Distributed programs','vk':'VK filesystem'}[k.split('/')[-1]]
 if k in short:return short[k]
 _,o,r,b=k.split('/',3)
 if b not in ['master','main','front']:
  if b.startswith('jessopher'):return 'Windows mkdir fix'
  return {'auth':'Authentication work', 'forse':"Forsyth's Chan redesign and SSH experiments",'hb':'Voice and clawfs','resize':'Window resizing','hosted-devds':'Hosted devds','ILP64':'64-bit integers and pointers','amd64jit':'x86-64 JIT','tls':'TLS support','pico':'RP2040 port','picow':'Pico W networking','pqc':'Post-quantum experiments'}.get(b,b.replace('feat/','').replace('-',' ').replace('_',' ')[:44])
 if r=='inferno-pico':return 'Upstream baseline for Pico'
 if r=='inferno64' and o=='caerwynj':return '64-bit port' if b=='main' else 'ARM64 Raspberry Pi 5'
 if r=='inferno-os-bitbucket':return 'Bitbucket upstream snapshot'
 return family.get(r,owners.get(o,S[B[k]][:44]))
marked=set(git('log','-i','--extended-regexp','--grep=(co-authored-by:.*(claude|copilot|codex|anthropic)|generated (with|by) (claude|codex))','--format=%H',*sorted(heads)).split())
npe_boundary=read('mapping')['2a86588898b149790098ffb15f51f0bbf0772a4f'][:10]
force={'703dc4c94a','60e10379c4','443e0173f2','e94a675faa',npe_boundary}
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
from simplify import simplify, display_times
# Pin the two snapshots for display only. Never feed code transfers into P.
sac_source='91895b1ef012f06be8b541ebf1f6997301a2dec5'
ae_import='ad5416b9e57241a31528fe2cefd8d4e2181f0856'
transfer_labels={sac_source:'Acme SAC',ae_import:'Archive Edition'}
assert S[ae_import]=='add acme from acme-sac' and len(P[ae_import])==1
tips,fixed,units,members,edges=simplify(P,heads,{B["master"],*transfer_labels})
assert tips==set(git('merge-base','--independent',*sorted(heads)).split())
assert collections.Counter(itertools.chain.from_iterable(members.values()))==collections.Counter(P.keys())
master=B['master']
trunk=list(dict.fromkeys(units[h] for h in git('rev-list','--first-parent','--reverse',master).split()))
main_edges=set(zip(trunk,trunk[1:]))
assert main_edges<=edges
labels={h:names(k)+[desc(k)] for k,h in B.items() if h in tips and h!=master}
clock=display_times(P,T)
def utc(t):return datetime.datetime.fromtimestamp(t,datetime.timezone.utc).isoformat()
(D/'groups.json').write_text(json.dumps({h:m for h,m in members.items() if h not in fixed}))
palette=['#255675','#d56500','#c21c30']
green='#007960'
def render(*, neutral=False):
 def level_for(h):return 0 if neutral else colors[h]
 settings='nodesep=0.25,ranksep=0.42,splines=polyline'
 dot=['digraph Inferno {',f'graph [rankdir=LR, bgcolor="#fafbfc", outputorder=edgesfirst, pad=0.4,{settings}];','node [fontname="DejaVu Sans Mono",fontsize=10,style=filled,penwidth=1.6];','edge [arrowsize=0.55,penwidth=1.2];']
 for h,items in members.items():
  counts=collections.Counter(level_for(v) for v in items)
  level=max(counts)
  color=palette[level];bg=['#eef6fb','#fff2dd','#ffeaee'][level]
  lab=h[:10]+'\n'+utc(clock[h])[:10] if h in fixed else '+'+str(len(items))
  if h in transfer_labels:lab=transfer_labels[h]+'\n'+lab
  shape='box' if h in fixed else 'ellipse'
  tooltip=S[h]
  if h not in fixed:
   breakdown=', '.join(f'{counts[i]} {kind}' for i,kind in enumerate(('neutral','limited AI','heavy AI')) if counts[i])
   dates=[clock[v] for v in items]
   tooltip=f'{len(items)} commits from {utc(min(dates))[:10]} to {utc(max(dates))[:10]}'
   if not neutral:tooltip+=f' · {breakdown}'
  for v in items:
   if clock[v]!=T[v]:tooltip+=f' | {v[:10]} recorded {utc(T[v])}, layout {utc(clock[v])}'
  if h in trunk:color=green;bg='#daf6ec'
  if h==master:lab='inferno-os/master\n'+lab;color='white';bg=green
  dot.append(f'n{h} [shape={shape},color="{green if h==master else color}",fillcolor="{bg}",fontcolor="{color}",label={json.dumps(lab)},tooltip={json.dumps(tooltip,ensure_ascii=False)}];')
  if h in labels:
   lines=labels[h]
   label='\\l'.join(t.replace('"','\\"') for t in lines)+'\\l'
   dot.append(f'l{h} [shape=box,style=filled,color="#fafbfc",fillcolor="#fafbfc",fontcolor="{color}",label="{label}"];')
   dot.append(f'n{h} -> l{h} [style=dotted,arrowhead=none,color="#8097a8",weight=500,minlen=1];')
 for p,h in sorted(edges):
  main=(p,h) in main_edges
  dot.append(f'n{p} -> n{h} [color="{green if main else palette[level_for(h)]}",weight={100 if main else 1},penwidth={3.5 if main else 1.2}];')
 # Keep the direction left-to-right while leaving the trunk's weight intact.
 dot.append(f'n{sac_source} -> n{ae_import} [class="transfer",style=dashed,color="#1464ed",penwidth=2.2,arrowhead=vee,arrowsize=0.85,weight=30,tooltip="Selective import of Acme SAC into Archive Edition · source revision inferred · no Git merge"];')
 return '\n'.join(dot+['}'])+'\n'
