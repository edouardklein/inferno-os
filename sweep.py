"""Reconcile the Software Heritage bundle with the pre-sweep catalog."""

import csv
from collections import defaultdict
from legacy import D, git, g, json, normalized, copy_commit

config = json.loads((D / "sweep.json").read_text())
raw = config["raw"]
prefix = "refs/imports/sweep/"


def history(tips):
    result = {}
    for line in git(
        "log",
        "--topo-order",
        "--reverse",
        "--format=%H %T %at %P%x09%s",
        *sorted(set(tips)),
    ).splitlines():
        fields, _, subject = line.partition("\t")
        h, t, at, *parents = fields.split()
        result[h] = (t, at, subject, parents)
    return result


def restore():
    """Fetch missing pinned sources without refreshing any existing remote."""
    import hashlib, subprocess, datetime, os, tempfile

    bundle = D / "mercurial-new-finds/inferno-hg.bundle"
    if bundle.exists():
        assert (
            hashlib.sha256(bundle.read_bytes()).hexdigest()
            == "37644faf8d212a08e854faf157826e6c54eae5ef5a87f3befd1e73ebb51e2312"
        )
    refs = dict(
        line.split()
        for line in git(
            "for-each-ref", "--format=%(refname:strip=3) %(objectname)", prefix
        ).splitlines()
    )
    missing = defaultdict(list)
    for name, h in raw.items():
        remote, branch = name.split("/", 1)
        if name in refs:
            assert refs[name] == h, name
        elif name != "pr/7":
            source = "refs/heads/" + branch if remote == "hg" else h
            missing[remote].append(source + ":" + prefix + name)
    for remote, spec in missing.items():
        url = str(bundle) if remote == "hg" else config["sources"][remote]
        git("fetch", "--no-write-fetch-head", "--no-tags", "--atomic", url, *spec)
    if "pr/7" not in refs:
        url = "https://api.bitbucket.org/2.0/repositories/inferno-os/inferno-os/pullrequests/7/"

        def get(part):
            return subprocess.check_output(["curl", "-fsSL", url + part])

        v = json.loads(get("commits"))["values"][0]
        assert v["hash"] == raw["pr/7"]
        parent = v["parents"][0]["hash"]
        with tempfile.TemporaryDirectory(dir=D / "cache") as tmp:
            env = dict(os.environ, GIT_INDEX_FILE=tmp + "/index")

            def ix(*args, data=None):
                return subprocess.check_output(["git", *args], env=env, input=data)

            ix("read-tree", parent)
            ix("apply", "--cached", "--whitespace=nowarn", "-", data=get("patch"))
            t = ix("write-tree").decode().strip()
        who = (
            v["author"]["raw"]
            + " "
            + str(int(datetime.datetime.fromisoformat(v["date"]).timestamp()))
            + " +0200"
        )
        payload = (
            f"tree {t}\nparent {parent}\nauthor {who}\ncommitter {who}\n\n"
            + v["message"]
        )
        h = git("hash-object", "-t", "commit", "-w", "--stdin", b=payload.encode())
        assert h == v["hash"]
        git("update-ref", prefix + "pr/7", h, "0" * 40)


def curate(branches, mapping):
    refs = dict(
        line.split()
        for line in git(
            "for-each-ref", "--format=%(refname:strip=3) %(objectname)", prefix
        ).splitlines()
    )
    assert all(
        refs.get(n) == h for n, h in raw.items()
    ), "Run sweep.py to restore pinned refs"
    # Anchor only at a unique snapshot with the same author instant and subject.
    existing = history(branches.values())
    bundle = history(raw["hg/" + k] for k in config["bundle"])
    norm = normalized(
        [r[0] for r in existing.values()] + [r[0] for r in bundle.values()]
    )
    hits = defaultdict(list)
    for h, (t, at, _, _) in existing.items():
        hits[norm[t], at].append(h)
    prior = {}
    for row in list(csv.reader((D / "legacy-crosswalk.tsv").open(), delimiter="\t"))[
        1:
    ]:
        prior[row[2]] = row[5] if row[5] != "-" else row[4]
    nodes = {}
    fields = git(
        "log", "--format=%H%x00%B%x00", *[raw["hg/" + k] for k in config["bundle"]]
    ).split("\0")
    for h, message in zip(fields[::2], fields[1::2]):
        nodes[h.strip()] = message.split("HG-Node: ")[-1].splitlines()[0]
    assert len(nodes) == len(set(nodes.values())) == len(bundle) == 1508
    recovered = {}
    cross = []
    anchors = set()
    for h, (t, at, subject, ps) in bundle.items():
        options = hits[norm[t], at]
        node = nodes[h]
        if len(options) == 1:
            k = options[0]
            status = "represented"
        elif node in prior:
            k = prior[node]
            status = "archive"
        else:
            assert ps and not options, (h, options)
            for p in ps:
                if p not in recovered:
                    base = mapping[p]
                    assert hits[norm[bundle[p][0]], bundle[p][1]] == [base]
                    assert bundle[p][2] == existing[base][2]
                    assert git("diff", "--name-only", base, p) in ("", ".hgtags")
                    anchors.add(p)
            k = copy_commit(h, [mapping[p] for p in ps])
            recovered[h] = k
            status = "replayed"
        mapping[h] = k
        cross.append([node, h, k, status])
    assert len(recovered) == 66 and len(anchors) == 12
    (D / "sweep-crosswalk.tsv").write_text(
        "Hg node\tBundle Git\tTarget Git\tDisposition\n"
        + "".join("\t".join(row) + "\n" for row in cross)
    )
    # All ten Google Code lab commits have identical snapshots and author dates.
    labs = "forks/google-code/inferno-lab/default"
    labline = history([branches[labs]])
    labsrc = history([raw["inferno-lab/master"]])
    for i, (h, (t, at, subject, ps)) in enumerate(labsrc.items()):
        if i < len(labline):
            target = list(labline)[i]
            assert labline[target][:3] == (t, at, subject)
            mapping[h] = target
        else:
            mapping[h] = copy_commit(h, [mapping[p] for p in ps])
    for name, details in config["branches"].items():
        h = raw[details["source"]]
        new = mapping.get(h, h)
        assert name not in branches and new not in branches.values()
        assert git("rev-parse", h + "^{tree}") == git("rev-parse", new + "^{tree}")
        branches[name] = new
    print(
        len(recovered),
        "replayed Hg commits and",
        len(config["branches"]),
        "additional heads",
    )


def verify_mirrors(branches):
    """Check normalized snapshots, not just repository names or tip subjects."""
    for alias, name in [("kabbi", "inferno-java"), ("j2d", "inferno-j2d")]:
        src = history([raw[alias + "/master"]])
        dst = history([branches["forks/google-code/" + name + "/default"]])
        trees = normalized([r[0] for rows in (src, dst) for r in rows.values()])

        def events(rows):
            return sorted((trees[t], at) for t, at, _, _ in rows.values())

        assert events(src) == events(dst)
    plugin = branches["forks/google-code/inferno-plugin/trunk"]
    diff = git(
        "diff", "--raw", "--no-abbrev", raw["plugin/master"], plugin
    ).splitlines()
    assert len(diff) == 42 and all(l.split()[2] == l.split()[3] for l in diff)
    for project, path in [("inferno-spki", ""), ("inferno-scheme", ":appl/scheme")]:
        a = raw[project + "/master"]
        b = branches["forks/google-code/" + project + "/trunk"] + path
        assert not git("diff", "--name-only", a, b)
    db = {k.removeprefix("db/"): h for k, h in raw.items() if k.startswith("db/")}
    assert all(
        git("rev-parse", "refs/remotes/dboddie-inferno-os-bb/" + k) == h
        for k, h in db.items()
    )


if __name__ == "__main__":
    restore()
