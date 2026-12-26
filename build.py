from fetch import *
import hashlib,tarfile,zipfile,collections,datetime,re
C=D/'cache'
def g(*a,b=None):return s.check_output(['git',*a],input=b)
def git(*a,b=None):return g(*a,b=b).decode().strip()
def obj(t,b):return git('hash-object','-w','--stdin','-t',t,b=b)
def files(h):
 return {p.decode(errors='surrogateescape'):(m.decode(),oid.decode()) for line in g('ls-tree','-rz',h).split(b'\0') if line for info,p in [line.split(b'\t',1)] for m,t,oid in [info.split()]}
def tree(base,changes):
 env=dict(os.environ,GIT_INDEX_FILE=str(C/'index'))
 def ix(*a,b=None):return s.check_output(['git',*a],env=env,input=b).decode().strip()
 ix('read-tree',base)
 lines=[]
 for p,v in changes.items():
  assert not p.startswith('/') and not set(p.split('/'))&{'..','.git',''}
  m,h=v or ('0','0'*40)
  lines.append(f'{m} {h}\t{p}\0')
 ix('update-index','-z','--index-info',b=''.join(lines).encode(errors='surrogateescape'))
 return ix('write-tree')
def commit(t,parents,msg,when):
 stamp=int(datetime.datetime.fromisoformat(when).timestamp())
 who=f'Inferno history reconstruction <history@inferno.invalid> {stamp} +0000'
 return obj('commit',('tree '+t+'\n'+''.join('parent '+git('rev-parse',p)+'\n' for p in parents)+f'author {who}\ncommitter {who}\n\n'+msg+'\n').encode())
def replay(h,t,parents,note=''):
 head,msg=g('cat-file','commit',h).split(b'\n\n',1)
 info=b''.join(l+b'\n' for l in head.splitlines() if l.startswith((b'author ',b'committer ',b'encoding ')))
 return obj('commit',('tree '+t+'\n'+''.join('parent '+p+'\n' for p in parents)).encode()+info+b'\n'+msg.rstrip()+b'\n\n'+note.encode()+b'\nSource-commit: '+h.encode()+b'\n')
def blob(b,x=False):return ('100755' if x else '100644',obj('blob',b))
def tar(k,prefix=''):
 with tarfile.open(C/k) as a:return {prefix+f.name.lstrip('/'):blob(a.extractfile(f).read(),f.mode&73) for f in a if f.isfile()}
def base(date):return git('rev-list','--first-parent','-1','--before='+date,'origin/master')
branches={};maps={}
def ports():
 for r,n,root,prefix in [('mjl-/inferno-ds','ds','5f2c52f9','os/ds/'),('mjl-/inferno-kirkwood','kirkwood','8d8ff66e','os/kirkwood/'),('commshare/inferno-gec6410','gec6410','8328c5aa','os/gec6410/'),('santucco/inferno-fb','fb','4d5741c9',''),('Plan9-Archive/inferno-bls','bls','3e3756a1','')]:
  print(n,flush=True)
  remote=r.replace('/','-')
  refs=git('for-each-ref','--format=%(refname:strip=3) %(objectname)','refs/remotes/'+remote+'/').splitlines()
  assert refs
  root=git('rev-parse',root)
  for line in git('rev-list','--reverse','--topo-order','--parents',*[l.split()[1] for l in refs]).splitlines():
   h,*ps=line.split();delta={}
   for path,v in files(h).items():
    p=prefix+path
    if n=='gec6410' and path.startswith('port/'):p='os/'+path
    if n=='fb':
     if path.startswith(('inferno-os/','inferno/')):p=path.split('/',1)[1]
     else:p='emu/Linux-fb/distribution/'+path
    if n=='bls' and path=='README.md':p='README.bls.md'
    delta[p]=v
    if (n,path) in [('ds','dsinit.b'),('kirkwood','sheevainit.b')]:delta['os/init/'+path]=v
   t=tree(root,delta)
   maps[h]=replay(h,t,[maps[p] for p in ps] or [root],f'Reconstructed from {r} on {root}. Base inferred from date and distribution context. Standalone files mapped into Inferno. See fork-catalog for path rules.')
  for l in refs:
   b,h=l.split();branches['inferno-'+n+('' if b=='master' else '-'+b)]=maps[h]
def miller():
 for name,k,dt,root,pre in [('wrt54g','linksys/wrt54g-src.tar.gz','2006-10-07T18:10:40Z','74a4d8c2',''),('wrt54g','linksys/wrt54g.tar.gz','2009-03-31T13:37:32Z',None,'Linux/spim/wrt54g/'),('plan9-arm','Plan9-arm/src.tgz','2011-01-16T12:00:00Z','b6b4a404','')]:
  r=root or branches['inferno-wrt54g'];delta=tar('miller/inferno/'+k,pre)
  if pre:delta[pre+'README']=blob((C/'miller/inferno/linksys/README').read_bytes())
  branches['inferno-'+name]=commit(tree(r,delta),[r],f'Richard Miller: {k} distribution\n\nhttps://9p.io/sources/contrib/miller/inferno/{k}\nArchive snapshot. WRT dates from gzip headers, Plan9-arm from listing at assumed noon UTC. Base inferred. October 2006 sources predate the Git import of the March release. Runtime isolated to preserve the standard root.',dt)
def octopus():
 a=json.loads((D/'archives.json').read_text());o='nemo/octopus/'
 z=zipfile.ZipFile('o.zip')
 orig=files('dspearson-octopus/master')
 assert len(orig)==9264 and all(hashlib.sha1(b'blob '+str(len(b)).encode()+b'\0'+b).hexdigest()==v[1] for p,v in orig.items() for b in [z.read(p)])
 checksum=hashlib.sha256(pathlib.Path('o.zip').read_bytes()).hexdigest()
 (D/'zip.sha256').write_text(checksum+'  o.zip\n')
 delta={'usr/octopus/'+k[len(o):]:blob((C/k).read_bytes(),v[1]) for k,v in a.items() if k.startswith(o) and not k.endswith('.tgz') and v[0]}
 assert delta
 prev=None
 for date,r,desc,ks in [('2007-10-08T12:00:00Z','c0b21416','Surviving source distribution. Noon UTC assumed from directory dates. HTML wrappers decoded.',''),('2008-03-14T16:14:31Z','89e4c40e','Op source and Dis overlay. Timestamp from gzip.','op.src op.dis'),('2008-04-24T14:51:13Z','bf712df1','Omero overlay. April 16 module version cited by INSTALL. Timestamp from gzip.','omero.src omero.dis'),('2008-11-13T14:30:19Z','48063faf','Second edition. VERSION gives 15:28 CET, final tar entries two minutes later. CHANGES ends Nov 7. ZIP matches dspearson d37c56aa in content. Relationship to Nemo unknown. fjballest 18003ff5 mirrors the overlay. ZIP lost permissions, recovered from upstream and tar. 20060303 describes the SVN series. ZIP SHA256 '+checksum,'octopus')]:
  if ks=='octopus':
   up=files(r);delta={p:None for p in up.keys()-orig.keys()}
   delta.update({p:(up.get(p,v)[0],v[1]) for p,v in orig.items()})
  for k in ks.split():delta.update(tar(o+k+'.tgz'))
  if ks=='octopus':
   assert all(delta[p][1]==v[1] for p,v in files('fjballest-octopus/master').items())
  msg='Octopus: '+desc+'\n\nhttps://9p.io/sources/contrib/nemo/octopus/\nSnapshot reconstruction. Inferno base '+r+' and synchronization parents inferred, not recorded merges. Missing intermediate edits unknown.\n'+'\n'.join(k+' '+v[2] for k,v in a.items() if k.startswith(o) and (k[len(o):] in [x+'.tgz' for x in ks.split()] or not ks and not k.endswith('.tgz')))
  prev=commit(tree(r,delta),([prev] if prev else [])+[r],msg,date)
 extra=tar(o+'9octopus.tgz','usr/octopus/plan9-companion/')
 extra.update({p:v for p,v in files('Plan9-Archive-octopus/master').items() if p.startswith('doc/') and p not in orig})
 branches['octopus']=commit(tree(prev,extra),[prev],'Octopus: preserve companion Plan 9 software and archival papers\n\nhttps://9p.io/sources/contrib/nemo/octopus/9octopus.tgz '+a[o+'9octopus.tgz'][2]+'\nPlan9-Archive/octopus 83022de0 adds three documentation paths. Synthetic supplement grouped at release time, not evidence of a separate release. Absolute paths rebased into usr/octopus/plan9-companion.',date)
def tls():
 root='d7b29f49';tip='DIDIer5454-inferno/main';fs=files(tip)
 early=files('f9a68ee9a')
 h=commit(tree(root,{'emu/port/devtls.c':early['inferno/inferno-os/devtls.c']}),[root],'TLS: alternate device source preserved in f9a68ee9a\n\nDIDIer5454/inferno. Both versions appear together. Order inferred for comparison only. README credits AI. Upstream inferred by file overlap.', '2026-01-05T18:45:03Z')
 changes={p:fs[p] for p in 'emu/port/devtls.c emu/port/devssl.c emu/port/kproc-pthreads.c emu/Linux/emu emu/Linux/mkfile mkconfig mkfiles/mkfile-Linux-386 client_ssl client_tcp client_tls create_cert server_ssl server_tcp server_tls'.split()}
 changes['README.devtls.md']=fs['README.md']
 branches['inferno-devtls']=commit(tree(h,changes),[h],'TLS: integrate hosted experiment and examples from DIDIer5454/inferno 91e78dc19\n\nRepeated imports and deletion consolidated. Excludes credentials, build products and unconfigured portable gitlink '+fs['portable'][1]+'. README describes LibreSSL. Dependency unverified. Snapshot date from final README.', '2026-01-06T09:32:57Z')
if __name__=='__main__':
 ports();miller();tls()
 (C/'ports').write_text(json.dumps([branches,maps]))
 r=base('2008-12-20T12:00:00Z')
 branches['inferno-n800']=commit(tree(r,{'emu/port/win-x11a.c':blob((C/'miller/inferno/n800/win-x11a.c').read_bytes())}),[r],'Richard Miller: N800 X11 adaptation\n\nhttps://9p.io/sources/contrib/miller/inferno/n800/win-x11a.c\nSingle surviving file. Destination inferred by upstream filename, base by listing date, noon UTC assumed.', '2008-12-20T12:00:00Z')
 octopus()
 (C/'special').write_text(json.dumps([branches,maps]))
