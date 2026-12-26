import threading
lock=threading.Lock()
import os,subprocess as s,concurrent.futures as cf,pathlib,json
D=pathlib.Path(__file__).resolve().parent
os.environ['GIT_TERMINAL_PROMPT']='0'
def fetch(url):
 repo=url.split('://')[1].split('/',1)[1].removesuffix('.git')
 n=repo.replace('/','-')+('-bb' if 'bitbucket' in url else '')
 with lock:
  if s.run(['git','remote','get-url',n],capture_output=True).returncode:s.run(['git','remote','add',n,url],check=True)
 src='tmp/purgatorio' if n=='henesy-purgatorio' else url
 ref=f'+refs/heads/*:refs/remotes/{n}/*'
 for i in range(3):
  p=s.run(['git','-c','gc.auto=0','fetch','--no-tags','--no-write-fetch-head','--no-recurse-submodules',src,ref],capture_output=True)
  if not p.returncode:break
 print(n,p.returncode,p.stderr[-300:] if p.returncode else '',flush=True)
 return n,[repo,url]
if __name__=='__main__':
 with cf.ThreadPoolExecutor(5) as pool:
  data=dict(pool.map(fetch,(D/'remotes').read_text().split()))
 (D/'sources.json').write_text(json.dumps(data,indent=2))
