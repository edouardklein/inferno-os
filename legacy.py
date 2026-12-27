"""Install locally verified conversions and curate selected histories."""

from build import D, C, json, git, g, obj, s, tree, collections, re, hashlib
from legacy_fetch import root, manifest

projects = json.loads(manifest.read_text())
extra = {
    "floren": ("oldacme", "fe109220cf4e80af58f797f32a032f9e47e6695a"),
    "MrSparc": ("MrSparc", "7065591cda2cc575f23b3cd5bd8b2819121e25c7"),
    "jaeschrich": ("jaeschrich", "3c8b215f62df775ab9638f3f115c7f54e933f60d"),
}


def load(n):
    return json.loads((root / n / "index.json").read_text())


def install():
    def fetch(src, refs):
        git(
            "fetch",
            "--no-write-fetch-head",
            "--no-tags",
            "--no-recurse-submodules",
            "--atomic",
            str(src),
            *refs
        )

    for owner, (cache, h) in extra.items():
        src = C / "google" / (cache + ".git")
        if not src.exists():
            src = "https://github.com/" + owner + "/acme-sac"
        ref = "refs/imports/git/" + owner + "/acme-sac/master"
        fetch(src, [(h or "refs/heads/master") + ":" + ref])
        assert git("rev-parse", ref).startswith(h or "3c8b215")
    for n, d in projects.items():
        idx = load(n)
        dest = "refs/imports/" + d["vcs"] + "/google-code/" + n + "/"
        fetch(
            root / n / "raw.git",
            ["refs/heads/" + k + ":" + dest + k for k in idx["heads"]],
        )
        for k, i in idx["heads"].items():
            assert git("rev-parse", dest + k) == idx["rows"][i - 1]["git"]


def normalized(trees):
    # Compare root entries without Mercurial's tag history.
    ts = sorted(set(trees))
    from io import BytesIO

    f = BytesIO(g("cat-file", "--batch", b=("\n".join(ts) + "\n").encode()))
    result = {}
    for t in ts:
        size = int(f.readline().split()[2])
        data = f.read(size)
        assert f.read(1) == b"\n"
        kept = b""
        pos = 0
        while pos < len(data):
            end = data.index(b"\0", pos)
            if data[pos:end] not in (b"100644 .hgtags", b"100755 .hgtags"):
                kept += data[pos : end + 21]
            pos = end + 21
        result[t] = hashlib.sha1(
            b"tree " + str(len(kept)).encode() + b"\0" + kept
        ).hexdigest()
    return result


if __name__ == "__main__":
    install()


def copy_commit(h, parents, t=None, note=""):
    header, msg = g("cat-file", "commit", h).split(b"\n\n", 1)
    lines = header.splitlines()
    info = [l for l in lines if l.startswith((b"author ", b"committer ", b"encoding "))]
    if note:
        msg += b"\n\n" + note.encode() + b"\n"
    return obj(
        "commit",
        b"\n".join(
            [b"tree " + t.encode() if t else lines[0]]
            + [b"parent " + p.encode() for p in parents]
            + info
        )
        + b"\n\n"
        + msg,
    )


def source_matches(rows, remote, mapping):
    logs = [
        l.split()
        for l in git("log", "--format=%at %T %H", "--remotes=" + remote).splitlines()
    ]
    norm = normalized([t for _, t, _ in logs] + [v["tree"] for v in rows])
    hits = collections.defaultdict(set)
    for date, t, h in logs:
        hits[date, norm[t]].add(mapping.get(h, h))
    out = []
    for v in rows:
        options = hits[v["identity"].split()[-2], norm[v["tree"]]]
        out.append(next(iter(options)) if len(options) == 1 else None)
    return out


# Exact tips accepted for a one-time migration of the previously detached history.
DETACHED_ACME = {
    "forks/MrSparc/acme-sac/master": "d121e65cf61066af4b1b4516c2f57b8bdcd326b0",
    "forks/caerwynj/acme-sac/arm64": "d5ad933633a0f30e10ed443f5f1912b7205737ee",
    "forks/caerwynj/acme-sac/master": "448dbc8aa65ca1f424ea1a344627537639cfdc22",
    "forks/floren/acme-sac/master": "c4f6f406eec1ef96786404656ebdbf330da227a3"
}
ACME_BASE = "74a4d8c26dd3c1e9febcb717cfd6cb6512991a7a"
LAB = "56b26c0ca5302a4b1c2f538e0d8b3b40056d2cb9"
LAB_PATHS = {
    "gui.b": "appl/acme/gui.b",
    "wm.b": "appl/wm/wm.b",
    "devwmsz.c": "sys/emu/port/devwmsz.c",
}


def dung_prototype(snapshot):
    from build import files, commit

    # Restrict the comparison to paths attested by the August 4 import.
    upstream = files(ACME_BASE)
    selected = {p: upstream[p] for p in files(snapshot) if p in upstream}
    assert len(selected) == 866
    base = commit(
        tree(obj("tree", b""), selected), [ACME_BASE],
        """Reconstruct a comparison base for Dried Dung

Select the 866 upstream paths also present in Acme SAC Hg r2 (8828df2d9a35).
The omissions isolate the scope of the surviving import. They do not prove
that Caerwyn removed those files. No complete Dried Dung tree survives here.

Inferno 20060303 is the closest complete local release. Its December SVN
import postdates the fork. Lab 59 and the August 29 sys/include/version.h
identify the emulator as 20060227. The December 10 win-x11a update explicitly
takes later fixes from 20060303. This parent is a proxy for shared source,
not evidence of an exact checkout or a merge of those fixes.

March 13 is the publication date of Lab 58 at https://ipn.caerwyn.com/2006/.
The date labels the evidence. The time and file selection are synthetic.""",
        "2006-03-13T12:00:00Z",
    )
    lab = files(LAB + ":59")
    return commit(
        tree(base, {dest: lab[src] for src, dest in LAB_PATHS.items()}), [base],
        f"""Reconstruct Caerwyn Jones's Acme SAC resize prototype from Lab 59

Use gui.b, wm.b and devwmsz.c from inferno-lab Hg dc8222fbb541, directory 59
(Git {LAB}). Lab 59 describes the prototype.
Place the device under sys/emu/port to match its later Acme SAC location.
Only these three files are attested here. Their grouping and surroundings
are inferred. March 26 is the publication day at https://ipn.caerwyn.com/2006/
with a synthetic noon UTC time. The later archive may include revisions.

The following Hg directory setup and MapReduce commits retain this overlay
until the first real snapshot at r2. That snapshot omits all sys/ sources,
so the device disappears until August 29. No deletion by Caerwyn is inferred.""",
        "2006-03-26T12:00:00Z",
    )


def acme(rows, branches, mapping):
    # The Git export preserved the snapshots and identities but lost four edges.
    cross = (D / "acme-sac-crosswalk.tsv").read_text().splitlines()[1:]
    converted = []
    assert len(cross) == len(rows) == 272
    from build import files

    prototype = dung_prototype(rows[2]["tree"])
    for v, line in zip(rows, cross):
        _, node, _, h, *_ = line.split("\t")
        assert node == v["node"] and git("rev-parse", h + "^{tree}") == v["tree"]
        pp = [converted[p - 1] for p in v["parents"]]
        if v["rev"] < 2:
            overlay = tree(prototype, files(h))
            new = copy_commit(h, pp or [prototype], overlay)
        else:
            new = copy_commit(h, pp)
        mapping[h] = new
        converted.append(new)
    branches["dried-dung"] = converted[2]
    start = converted[-1]
    prefix = "forks/caerwynj/acme-sac/"
    tips = [branches[prefix + k] for k in ("master", "arm64")]
    for line in git(
        "log", "--reverse", "--topo-order", "--format=%H %P", *tips
    ).splitlines():
        h, *ps = line.split()
        if not ps:
            assert h.startswith("607657ad09")
            delta = files(h)
            assert set(delta) == {".gitignore", ".gitattributes"}
            mapping[h] = copy_commit(
                h,
                [start],
                tree(start, delta),
                "Reconstructed checkout over Acme SAC Hg 844e7ea3f40f. The original Git setup contained only the two Git configuration files. The following import matches all shared files after CRLF normalization.",
            )
        else:
            mapping[h] = copy_commit(h, [mapping[p] for p in ps])
    for k, h in zip(("master", "arm64"), tips):
        branches[prefix + k] = mapping[h]
    for owner, (_, tip) in extra.items():
        if owner == "jaeschrich":
            continue
        for line in git(
            "rev-list", "--reverse", "--parents", "a373100319.." + tip
        ).splitlines():
            h, *ps = line.split()
            mapping[h] = copy_commit(h, [mapping[p] for p in ps])
        branches["forks/" + owner + "/acme-sac/master"] = mapping[tip]
    return converted


def curate(branches, mapping):
    import ae

    before = branches.copy()
    upstream = {}
    sources = {}
    records = []
    remotes = {
        "inferno-os": "origin",
        "inferno-rpi": "yshurik-inferno-rpi",
        "inferno-npe": "npe9-inferno",
        "inferno-openmoko": "szhilkin-inferno-openmoko",
        "inferno-ds": "mjl--inferno-ds",
        "inferno-kirkwood": "mjl--inferno-kirkwood",
        "inferno-bls": "Plan9-Archive-inferno-bls",
    }
    order = ["inferno-os"] + sorted(set(projects) - {"inferno-os"})
    # Raw-only events are reported without a curated target.
    for n in order:
        d = projects[n]
        a = load(n)
        rows = a["rows"]
        out = [None] * len(rows)
        if n in remotes:
            out = source_matches(rows, remotes[n], mapping)
        if n == "inferno-os":
            assert not any(x is None for x in out[:-1])
            upstream = {v["node"]: h for v, h in zip(rows, out) if h}
        elif n == "acme-sac":
            out = acme(rows, branches, mapping)
        elif n == "caerwynj-inferno-ae":
            history = git(
                "rev-list",
                "--reverse",
                "--first-parent",
                ae.BASE + ".." + branches[ae.NAME],
            ).split()
            match = dict(zip(ae.HG, history))
            out = [match.get(v["node"]) or upstream[v["node"]] for v in rows]
        elif n == "inferno-npe":
            # Restore the actual parent order, including lost upstream merges.
            changed = {}
            for i, v in enumerate(rows):
                if i == 390:
                    continue  # merge between duplicate auth imports, unchanged tree
                old = out[i]
                assert old
                if i < 616:
                    continue
                ps = [out[p - 1] for p in v["parents"]]
                if len(ps) > 1 or any(p in changed for p in v["parents"]):
                    assert len(ps) == len(set(ps))
                    new = copy_commit(v["git"], ps, git("rev-parse", old + "^{tree}"))
                    changed[i + 1] = new
                    if old != new:
                        mapping[old] = out[i] = new
            branches["forks/npe9/inferno/master"] = out[-1]
        elif n == "inferno-openmoko":
            # SVN tag r111 was a fresh upload of upstream r363, not a trunk copy.
            for i, v in enumerate(rows):
                r = v["rev"]
                br = v["branch"]
                if r == 111:
                    base = git("rev-parse", "35da2feea7")
                    assert all(
                        l.split()[2] == l.split()[3]
                        for l in git(
                            "diff", "--raw", "--no-abbrev", base, v["git"]
                        ).splitlines()
                    )
                    out[i] = copy_commit(
                        v["git"],
                        [base],
                        note="Openmoko SVN r111 identifies inferno-os-r363. All file bytes match 35da2feea7. The inferred base differs in executable bits only.",
                    )
                elif (
                    112 <= r <= 123
                    and v["tree"] != "4b825dc642cb6eb9a060e54bf8d69288fbee4904"
                ):
                    out[i] = copy_commit(v["git"], [out[p - 1] for p in v["parents"]])
                    if br.startswith("branches/"):
                        k = "forks/szhilkin/inferno-openmoko/" + br.split("/")[1]
                        mapping[branches[k]] = branches[k] = out[i]
        elif d["strategy"] == "standalone":
            out = [v["git"] for v in rows]
        elif d["strategy"] == "fork":
            for i, v in enumerate(rows):
                if v["node"] in upstream:
                    out[i] = upstream[v["node"]]
                else:
                    ps = [out[p - 1] for p in v["parents"]]
                    assert ps or d.get("base"), (n, v["rev"])
                    out[i] = copy_commit(v["git"], ps or [git("rev-parse", d["base"])])
        elif n == "inferno-rpi":
            out = [h or upstream.get(v["node"]) for v, h in zip(rows, out)]
            assert all(out)
        else:
            assert n in remotes
        for br, i in a["heads"].items():
            h = out[i - 1]
            if (
                h
                and br != "wiki"
                and not br.startswith("tags/")
                and h not in branches.values()
                and d["strategy"] in ("fork", "standalone")
                and n != "inferno-bin"
            ):
                k = "forks/google-code/" + n + "/" + br
                branches[k] = h
                sources[k] = [n, br]
        for v, h in zip(rows, out):
            if (
                n == "inferno-bin"
                or n == "inferno-plugin"
                and v["branch"].startswith("tags/")
                or n == "inferno-npe"
                and v["rev"] in (1, 2)
            ):
                h = None
            records.append(
                [
                    n,
                    str(v["rev"]),
                    v["node"],
                    v["branch"],
                    v["git"],
                    h or "-",
                    ",".join(str(rows[p - 1]["rev"]) for p in v["parents"]) or "-",
                    v.get("extra", {}).get("convert_revision", "-"),
                ]
            )
    for owner in ("floren", "MrSparc"):
        sources["forks/" + owner + "/acme-sac/master"] = [owner + "/acme-sac", "master"]
    updates = {k: h for k, h in before.items() if branches[k] != h}
    for h, v in list(mapping.items()):
        if v in updates.values():
            mapping[h] = mapping[v]
    assert set(updates.values()) <= mapping.keys()
    (D / "legacy-crosswalk.tsv").write_text(
        "Project\tRevision\tSource ID\tBranch\tRaw Git\tCurated Git\tParent revisions\tSVN origin\n"
        + "".join("\t".join(r) + "\n" for r in records)
    )
    (D / "legacy-heads.json").write_text(
        json.dumps(sources, indent=1, sort_keys=True) + "\n"
    )
    print(
        len(records),
        "source events,",
        len(updates),
        "repaired branches,",
        len(sources),
        "new branches",
    )
    return updates
