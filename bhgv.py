"""Reconcile bhgv's Android extraction and Clutter3D's pinned core."""
from build import D, g, git, json
from legacy import copy_commit

config = json.loads((D / "bhgv.json").read_text())
original, apps = config["original"], config["apps"]
BASE = "8823998c509302a526d8711095f664dd06997234"
ANDROID = "4b3a7fd4036f231e39e7e40c6501b3b50a67969c"
SPLIT = "4abd27fc04a5380cd00d69819e67d3788e1e4aa4"
CORE = "b786f20bbab5a59046aa78a2c6c2a11536497202"
RETURN = "2ee5bf39e266a01a5cc700aa919df515521b05b0"
CLUTTER = "2a616b264f0045a3ba00ce77aa1930ca905956ea"
UPDATE = "284c5ecc837a9fec292a136173d23d7a77194fcc"
FIRST_PIN = "4f791e70fbee965278c7881be83f1c86f6909fc3"
LAST_PIN = "1b66f1e52af8dbf4ba5ceb32d1e96dcf457dfe01"
CLUTTER_NAME = "forks/bhgv/Inferno-OS_Android-Clutter3d/master"
notes = {
    ANDROID: """Reconstructed from bhgv/Inferno-OS_Android, projecting inferno-os/
to the root through 4abd27fc04. Application-only events keep the prior tree.
The parent is inferred from the five April 20 Linux assembly edits and the
absence of the next five May Limbo edits. The original import had no parent.""",
    CORE: """Reconstructed split from bhgv/Inferno-OS_Android 4abd27fc04.
The extracted tree retains 9,888 entries exactly, including the last devgui.c
edit. The source message describes the separation but records no Git parent.
The archived standalone tree is preserved including missing Dis outputs.""",
    RETURN: """Resume the full Android Studio project after the projected core
history. The wrapper already existed before this commit. Its embedded core
matches 72f4c783ff except for 20 omitted object files. This is a snapshot copy.""",
    CLUTTER: """Reconstructed Clutter3D integration. The original parent 288a8c4c0b
belongs to the separate Android-Clutter build framework. Attach here to the
exact core pinned by the inferno-os gitlink, expanding that link in place.
This is a dependency-based parent. Original histories remain in refs/imports/bhgv.""",
    UPDATE: """Expand the new inferno-os gitlink to the tree of 1b66f1e52a.
This records a dependency update without introducing a merge parent.""",
}


def url(name):
    return "https://github.com/" + name.split("/", 1)[1].rsplit("/", 1)[0]


def restore():
    existing = dict(line.split() for line in git(
        "for-each-ref", "--format=%(refname) %(objectname)", "refs/imports/bhgv"
    ).splitlines())
    for name, info in apps.items():
        ref, tip = info["ref"], info["tip"]
        if ref not in existing:
            git("fetch", "--no-tags", "--no-write-fetch-head", url(name), tip+":"+ref)
        assert git("rev-parse", ref) == tip


def lines(*tips):
    return [l.split() for l in git(
        "rev-list", "--reverse", "--topo-order", "--parents", *tips
    ).splitlines()]


def expand(h, pin):
    entries = g("ls-tree", "-z", h)
    link = f"160000 commit {pin}\tinferno-os\0".encode()
    assert entries.count(link) == 1
    tree = git("rev-parse", pin+"^{tree}")
    return git("mktree", "-z", b=entries.replace(
        link, f"040000 tree {tree}\tinferno-os\0".encode()))


def histories():
    for info in apps.values():
        assert git("rev-parse", info["ref"]) == info["tip"]
    android = lines(*(v["tip"] for k,v in apps.items() if k != CLUTTER_NAME))
    core = lines(*original.values())
    clutter = lines(apps[CLUTTER_NAME]["tip"], "^"+CLUTTER+"^")
    assert len(android) == 95 and android[0] == [ANDROID] and android[30] == [RETURN,SPLIT]
    assert len(core) == 1309 and core[0] == [CORE]
    assert len(clutter) == 15 and clutter[0][0] == CLUTTER
    return android, core, clutter


def graft(branches, mapping):
    assert all(branches[k] == h for k,h in original.items())
    android, core, clutter = histories()
    copied = {}

    def add(h, ps, tree=None):
        parents = [BASE if p == BASE else copied[p] for p in ps]
        copied[h] = copy_commit(h, parents, tree, notes.get(h, ""))

    for i, (h,*ps) in enumerate(android):
        add(h, ps or [BASE], git("rev-parse", h+":inferno-os") if i < 30 else None)
    for h,*ps in core:
        add(h, ps or [SPLIT])
    pin = FIRST_PIN
    for h,*ps in clutter:
        if h == UPDATE:
            pin = LAST_PIN
        assert pin in copied
        add(h, [FIRST_PIN] if h == CLUTTER else ps, expand(h, pin))

    assert len(set(copied.values())) == 1419
    for name, old in original.items():
        assert git("rev-parse", old+"^{tree}") == git("rev-parse", copied[old]+"^{tree}")
        branches[name] = copied[old]
    for name, info in apps.items():
        assert name not in branches
        branches[name] = copied[info["tip"]]
    for h, target in list(mapping.items()):
        mapping[h] = copied.get(target, target)
    mapping.update(copied)


if __name__ == "__main__":
    restore()
