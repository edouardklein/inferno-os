"""Find snapshots differing only in version-control housekeeping files."""
from collections import defaultdict
from functools import lru_cache
import hashlib
import subprocess
from build import D, git, json, replay

IGNORE = {b'.gitignore', b'.hgignore', b'.hgtags', b'.gitattributes', b'.hg_archival.txt'}


def signatures(trees):
    with subprocess.Popen(['git','cat-file','--batch'],stdin=subprocess.PIPE,stdout=subprocess.PIPE) as proc:
        @lru_cache(None)
        def signature(oid):
            proc.stdin.write(oid.encode()+b'\n')
            proc.stdin.flush()
            _, kind, size = proc.stdout.readline().split()
            assert kind == b'tree'
            raw = proc.stdout.read(int(size))
            assert proc.stdout.read(1) == b'\n'
            digest = hashlib.sha256()
            pos = count = 0
            while pos < len(raw):
                end = raw.index(b'\0',pos)
                mode, name = raw[pos:end].split(b' ',1)
                child = raw[end+1:end+21]
                pos = end+21
                if mode == b'40000':
                    child, n = signature(child.hex())
                    if not n:
                        continue
                elif name in IGNORE and mode in (b'100644',b'100755'):
                    continue
                else:
                    n = 1
                count += n
                digest.update(mode+b' '+name+b'\0'+child)
            return digest.digest(),count

        result = {tree: signature(tree) for tree in sorted(set(trees))}
        proc.stdin.close()
    assert proc.returncode == 0
    return result


ANANTA = '1c0b8cfc55c9618f64b5145a005aa94a2a1d3e5e'
OFFICIAL = '8823998c509302a526d8711095f664dd06997234'


def align(branches, mapping):
    """Match imports by content, original event and equivalent parents."""
    parents, trees, events = {}, {}, {}
    rows = git('log','--topo-order','--reverse','--format=%H %T %P%x09%at %s',
               *sorted(set(branches.values())))
    for row in rows.splitlines():
        ids, event = row.split('\t',1)
        h,tree,*ps = ids.split()
        parents[h],trees[h],events[h] = ps,tree,event
    sig = signatures(trees.values())
    assert events[ANANTA] == events[OFFICIAL]
    assert git('diff','--name-status',OFFICIAL,ANANTA) == 'A\t.hgtags'
    official = set(git('rev-list','--remotes=origin').split())
    # Prefer the lineage with more live descendants. Preserve the upstream
    # references even when a later conversion has been forked more often.
    reach = defaultdict(int)
    for i,h in enumerate(sorted(set(branches.values()))):
        reach[h] |= 1 << i
    for h in reversed(parents):
        for p in parents[h]:
            reach[p] |= reach[h]
    classes, grouped = {}, defaultdict(list)
    for h,ps in parents.items():
        key = (events[h],sig[trees[h]],tuple(sorted(classes[p] for p in ps)))
        if not key[1][1]:
            key = h
        family = grouped[key]
        family.append(h)
        classes[h] = family[0]
    anchors = {ANANTA:OFFICIAL}
    for group in grouped.values():
        if len({trees[h] for h in group}) < 2:
            continue
        target = max(group,key=lambda h:(h in official,reach[h].bit_count(),h))
        for h in group:
            if h != target and h not in official:
                anchors[h] = target
    # A direct Git diff is independent of the normalized signature.
    paths = defaultdict(int)
    for h,a in anchors.items():
        for path in git('diff','--no-renames','--name-only',a,h).splitlines():
            assert path.split('/')[-1].encode() in IGNORE
            paths[path] += 1
    print(len(anchors),'metadata alignments',dict(paths),flush=True)
    # Copy each distinct descendant once, keeping the complete source tree.
    copied = {}
    pending = set()
    def link(h):
        if h in copied:
            return copied[h]
        assert h not in pending, h
        pending.add(h)
        if h in anchors:
            new = link(anchors[h])
        else:
            pp = [link(p) for p in parents[h]]
            new = h
            if pp != parents[h]:
                note = 'Rebased across equivalent import metadata. Original parents: ' + ' '.join(parents[h])
                if ANANTA in parents[h]:
                    note += '\nBase inferred from matching Forsyth commit and identical files except .hgtags.'
                new = replay(h, trees[h], pp, note)
        pending.remove(h)
        copied[h] = new
        return new
    for h in parents:
        link(h)
    for h,v in list(mapping.items()):
        mapping[h] = copied.get(v,v)
    changes = {h:a for h,a in copied.items() if h!=a}
    for h,v in changes.items():
        mapping.setdefault(h,v)
    updates = {k:h for k,h in branches.items() if copied[h]!=h}
    branches.update({k:copied[h] for k,h in updates.items()})
    report = dict(anchors=anchors, changes=changes, previous=updates)
    (D/'metadata-alignment.json').write_text(json.dumps(report,indent=1,sort_keys=True)+'\n')
    print(len(updates),'heads affected,',len(changes)-len(anchors),'descendants replayed')
    return updates
