from build import *
src=json.loads((D/'sources.json').read_text())
refs=json.loads((D/'inventory.json').read_text())
def check(n):
 url='tmp/purgatorio' if n=='henesy-purgatorio' else src[n][1]
 out=git('ls-remote','--heads',url)
 assert {n+'/'+p[11:]:h for h,p in map(str.split,out.splitlines())}=={k:h for k,h in refs.items() if k.startswith(n+'/')},n
with cf.ThreadPoolExecutor(5) as pool:list(pool.map(check,src))
print('All source heads verified.')
