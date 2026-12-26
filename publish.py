from build import *
import sys
B=json.loads((D/'publish.json').read_text())
B['fork-catalog']=git('rev-parse','refs/heads/fork-catalog')
for n,h in B.items():assert git('rev-parse','refs/heads/'+n)==h
args=sys.argv[1:]
apply='--apply' in args
if apply:args.remove('--apply')
if len(args)!=1 or args[0].startswith('-'):sys.exit('publish.py DESTINATION [--apply]')
s.run(['git','push','--atomic','--no-follow-tags']+([] if apply else ['--dry-run'])+[args[0]]+[f'{h}:refs/heads/{n}' for n,h in B.items()],check=True)
