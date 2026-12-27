from build import *
from provenance import generate, revision_map
(D / "provenance.json").write_text(json.dumps(generate(), indent=2, sort_keys=True) + "\n")
empty=obj('tree',b'')
data={p.name:blob(p.read_bytes()) for p in D.iterdir() if p.is_file() and (p.suffix in ('.md','.tsv','.html','.txt','.dot','.svg','.py','.json','.sha256') or p.name=='remotes')}
data[revision_map().name] = blob(revision_map().read_bytes())
t=tree(empty,data)
old=s.run(['git','rev-parse','--verify','refs/heads/fork-catalog'],capture_output=True).stdout.decode().strip()
if not old or git('rev-parse',old+'^{tree}')!=t:
 h=commit(t,[old] if old else [],'Catalog Inferno development histories, source inventories and graph',datetime.datetime.now(datetime.timezone.utc).isoformat())
 git('update-ref','refs/heads/fork-catalog',h,old or '0'*40)
