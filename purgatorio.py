"""Attach the previously reconciled Purgatorio / 9ferno family to Inferno."""

from io import BytesIO
from build import files, g, git, obj, tree

BASE = "8823998c509302a526d8711095f664dd06997234"
ROOT = "79008d44c010419040878e1bf0c438f37f5163bd"
LAST = "c2464050e60c134822efb662d6c94c5ce1c840fb"
SHARED = "c07799d19f6b275492500c007b14407b2d98b5cc"
FRONT = "forks/henesy/purgatorio/front"
NOTE = b"""Reconstructed Purgatorio import. The upstream parent is inferred.
The first five stages match a subset of Mercurial 62ae0f75aa71.
The completed import has the April 20 Linux assembly cleanup but
none of the May 14 Limbo changes. Only seven shared files differ.
Stages 1-8 overlay the staged files on upstream to avoid artificial
deletions. Stage 9 returns to the archived tree including omissions.
See fork-catalog HISTORY.md and mapping.json for evidence and IDs."""


def commits(ids):
    stream = BytesIO(g("cat-file", "--batch", b="".join(h+"\n" for h in ids).encode()))
    for h in ids:
        name, kind, size = stream.readline().split()
        assert name.decode() == h and kind == b"commit"
        header, msg = stream.read(int(size)).split(b"\n\n", 1)
        assert stream.read(1) == b"\n"
        lines = header.split(b"\n")
        assert lines[0].startswith(b"tree ")
        parents, metadata = [], []
        signed = False
        for line in lines[1:]:
            if line.startswith(b"parent "):
                parents.append(line[7:].decode())
            elif line.startswith(b"gpgsig "):
                signed = True
            elif signed and line.startswith(b" "):
                continue
            else:
                assert line.startswith((b"author ", b"committer ", b"encoding "))
                metadata.append(line)
        yield lines[0][5:].decode(), parents, metadata, msg, signed


def graft(branches, mapping):
    stages = git("rev-list", "--reverse", LAST).split()
    assert len(stages) == 9 and stages[0] == ROOT
    family = {}
    for line in git("rev-list", "--parents", "--reverse", "--topo-order",
                    *branches.values()).splitlines():
        h, *ps = line.split()
        if h == ROOT or any(p in family for p in ps):
            family[h] = ps

    previous = {k: h for k, h in branches.items() if h in family}
    assert len(previous) == 80 and len(family) == 6395
    copies = {}
    for old, (t, ps, meta, msg, signed) in zip(family, commits(family)):
        assert ps == family[old]
        if old in stages[:-1]:
            t = tree(BASE, files(old))
        if old == ROOT:
            msg = msg.rstrip(b"\n") + b"\n\n" + NOTE + b"\n"
        if old == LAST:
            msg = msg.rstrip(b"\n") + b"""

This ninth stage restores the exact source snapshot. The 68 missing
upstream files are import omissions. All reappear unchanged by
fcccaf74c5 in the detached history. Their removal here is synthetic.
"""
        parents = [copies.get(p, p) for p in ps] or [BASE]
        lines = [b"tree " + t.encode()] + [b"parent " + p.encode() for p in parents]
        copies[old] = obj("commit", b"\n".join(lines + meta) + b"\n\n" + msg)

    assert len(set(copies.values())) == len(copies)
    for k, old in previous.items():
        new = copies[old]
        assert git("rev-parse", old+"^{tree}") == git("rev-parse", new+"^{tree}")
        branches[k] = new
    for h, target in list(mapping.items()):
        mapping[h] = copies.get(target, target)
    for h, target in copies.items():
        assert mapping.setdefault(h, target) == target
    return previous
