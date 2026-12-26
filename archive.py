from fetch import *
import re,html,hashlib
C=D/'cache'
def get(k):
 f=C/k
 if f.is_file():return f.read_bytes()
 for host in ['9p.io','plan9.io','9p.io']:
  p=s.run(['curl','-fsSL','--max-time','15','https://'+host+'/sources/contrib/'+k],capture_output=True)
  if p.returncode:continue
  b=p.stdout
  if b.startswith(b'<?xml') and b'<!-- END HEADER -->' in b:
   b=html.unescape(b.split(b'<!-- END HEADER -->\n')[1].split(b'<!-- BEGIN TAIL -->')[0].decode('utf8','surrogateescape')).encode('utf8','surrogateescape')
  if not k.endswith('/'):
   f.parent.mkdir(exist_ok=True,parents=True);f.write_bytes(b)
  return b
 print('missing',k,flush=True);return b''
def walk(k):
 for line in get(k).decode().splitlines():
  m=re.search(r'sys\s+(\d+) .*?(\d{4}) <a href="([^"]+)"',line)
  if not m:continue
  size,y,n=m.groups()
  if n.endswith('/'):yield from walk(k+n)
  elif y=='2007' or n.endswith('.tgz'):yield k+n,int(size),line[3]=='x'
if __name__=='__main__':
 def test(t):
  k,size,x=t;b=get(k)
  if len(b)!=size: print(k,len(b),size,flush=True)
  return k,[len(b),x,hashlib.sha256(b).hexdigest()]
 with cf.ThreadPoolExecutor(8) as pool:
  rows=list(pool.map(test,[('miller/inferno/linksys/'+n,0,False) for n in ('README','wrt54g-src.tar.gz','wrt54g.tar.gz')]+[('miller/inferno/Plan9-arm/src.tgz',0,False),('miller/inferno/n800/win-x11a.c',32683,False)]))
  print(get('miller/inferno/n800/'))
  rows+=list(pool.map(test,walk('nemo/octopus/')))
 (D/'archives.json').write_text(json.dumps(dict(rows),indent=1))
