"""Lossless file snapshots and source identities, separate from curated branches."""

from legacy_fetch import root, manifest
import datetime, hashlib, io, json, re, subprocess as sp, sys
from collections import defaultdict
from functools import lru_cache


def ident(user):
    user = re.sub(r"[\r\n\0]", " ", user).strip() or "unknown"
    match = re.search(r"[\w.+-]+@[\w.-]+", user)
    email = (
        match[0]
        if match
        else re.sub("[^a-z0-9._-]+", "-", user.lower()) + "@history.invalid"
    )
    name = (user[: match.start()].strip(" (<") if match else user) or email.split("@")[
        0
    ]
    return name.replace("<", "").replace(">", "") + " <" + email + ">"


def digest(kind, b):
    return hashlib.sha1(kind + b" " + str(len(b)).encode() + b"\0" + b).digest()


def tree_id(files):
    dirs = defaultdict(list)
    for path, (mode, oid) in files.items():
        d, _, name = path.rpartition(b"/")
        dirs[d].append((name, mode + b" " + name + b"\0" + oid))
        while d:
            d = d.rpartition(b"/")[0]
            dirs.setdefault(d, [])

    def finish(d):
        return digest(b"tree", b"".join(v for _, v in sorted(dirs[d])))

    while len(dirs) > 1 or dirs and b"" not in dirs:
        for d in sorted(list(dirs), reverse=True):
            if d:
                p, _, n = d.rpartition(b"/")
                dirs[p].append((n + b"/", b"40000 " + n + b"\0" + finish(d)))
                del dirs[d]
    return finish(b"").hex()


class Writer:
    def __init__(self, path):
        self.path = path
        self.rows = []
        self.roots = set()
        self.repo = path / "raw.git"
        sp.run(["git", "init", "-q", "--bare", self.repo], check=True)
        self.proc = sp.Popen(
            ["git", "fast-import", "--quiet", "--force", "--export-marks=../marks"],
            cwd=self.repo,
            stdin=sp.PIPE,
        )
        self.write = self.proc.stdin.write

    def emit(self, meta, ps, author, stamp, offset, msg, changes, tree):
        mark = len(self.rows) + 1
        zone = (
            "-" if offset < 0 else "+"
        ) + f"{abs(offset)//3600:02}{abs(offset)%3600//60:02}"
        who = f"{ident(author)} {int(stamp)} {zone}"
        # Two independent SVN imports in NPE create byte-identical empty
        # roots. Distinguish the second unknown email by its source ID.
        if not ps:
            key = (who, tree, msg)
            if key in self.roots:
                assert "@history.invalid>" in who
                who = who.replace(
                    "@history.invalid>", "+" + meta["node"][:12] + "@history.invalid>"
                )
            self.roots.add(key)
        self.write(
            f"reset refs/heads/staging\n\ncommit refs/heads/staging\nmark :{mark}\nauthor {who}\ncommitter {who}\ndata {len(msg)}\n".encode()
            + msg
            + b"\n"
        )
        for i, p in enumerate(ps):
            self.write(("merge" if i else "from").encode() + f" :{p}\n".encode())
        for path, value in changes.items():
            assert not path.startswith(b"/") and not set(path.lower().split(b"/")) & {
                b".git",
                b".",
                b"..",
                b"",
            }
            q = (
                b'"'
                + path.replace(b"\\", b"\\\\")
                .replace(b'"', b'\\"')
                .replace(b"\n", b"\\n")
                + b'"\n'
            )
            if value is None:
                self.write(b"D " + q)
            else:
                mode, b = value
                self.write(
                    b"M "
                    + mode
                    + b" inline "
                    + q
                    + f"data {len(b)}\n".encode()
                    + b
                    + b"\n"
                )
        self.write(b"\n")
        self.rows.append(
            dict(
                meta,
                author=author,
                identity=who,
                parents=ps,
                tree=tree,
                message=hashlib.sha256(msg).hexdigest(),
            )
        )
        return mark

    def finish(self, heads):
        self.proc.stdin.close()
        assert self.proc.wait() == 0
        marks = {
            int(k[1:]): v
            for k, v in (
                l.split() for l in (self.path / "marks").read_text().splitlines()
            )
        }

        def git(*args, data=None):
            return sp.check_output(["git", *args], cwd=self.repo, input=data)

        commits = io.BytesIO(
            git(
                "cat-file",
                "--batch",
                data="".join(v + "\n" for v in marks.values()).encode(),
            )
        )
        for i, h in marks.items():
            row = self.rows[i - 1]
            raw = commits.read(int(commits.readline().split()[2]))
            assert commits.read(1) == b"\n"
            header, msg = raw.split(b"\n\n", 1)
            lines = header.decode().splitlines()
            assert lines[0] == "tree " + row["tree"], (i, lines[0], row)
            assert lines[1:-2] == ["parent " + marks[p] for p in row["parents"]]
            assert lines[-2:] == [
                k + " " + row["identity"] for k in ("author", "committer")
            ]
            assert hashlib.sha256(msg).hexdigest() == row["message"]
            row["git"] = h
        for n, i in heads.items():
            git("update-ref", "refs/heads/" + n, marks[i])
        (self.path / "index.json").write_text(
            json.dumps(dict(heads=heads, rows=self.rows), sort_keys=True)
        )


def hg_import(w, n):
    from mercurial import ui, hg

    repo = hg.repository(ui.ui(), bytes(w.path / n))
    heads = defaultdict(set)

    @lru_cache(None)
    def blob(p, node):
        return repo.filectx(p, fileid=node).data()

    @lru_cache(None)
    def oid(p, node):
        return digest(b"blob", blob(p, node))

    last = {}
    for i in range(len(repo)):
        c = repo[i]
        ps = [x.rev() + 1 for x in c.parents() if x.rev() >= 0]
        branch = c.branch().decode()
        heads[branch].difference_update(ps)
        heads[branch].add(i + 1)
        m = c.manifest()

        def content(m):
            return {
                p: (
                    {b"l": b"120000", b"x": b"100755", b"": b"100644"}[m.flags(p)],
                    oid(p, v),
                )
                for p, v in m.items()
            }

        current = content(m)
        base = last if ps and ps[0] == i else content(c.p1().manifest()) if ps else {}
        changes = {p: None for p in base.keys() - current.keys()}
        changes.update(
            {p: (v[0], blob(p, m[p])) for p, v in current.items() if base.get(p) != v}
        )
        t, o = c.date()
        w.emit(
            dict(
                rev=i,
                node=c.hex().decode(),
                branch=branch,
                extra={
                    k.decode(): v.decode(errors="replace") for k, v in c.extra().items()
                },
            ),
            ps,
            c.user().decode(),
            t,
            -o,
            c.description(),
            changes,
            tree_id(current),
        )
        last = current
    refs = {}
    for branch, ms in heads.items():
        for i in sorted(ms):
            refs[branch if i == max(ms) else branch + "-r" + str(i - 1)] = i
    for kind, items in [("tags", repo.tags()), ("bookmarks", repo._bookmarks)]:
        for k, v in items.items():
            if k != b"tip" and repo[v].rev() >= 0:
                refs[kind + "/" + k.decode()] = repo[v].rev() + 1
    return refs


def dump_records(stream):
    # Google Code's format-2 dumps contain fulltexts and replacement properties.
    while True:
        line = stream.readline()
        if not line:
            return
        if not line.strip():
            continue
        h = {}
        while line.strip():
            k, v = line.rstrip(b"\n").split(b": ", 1)
            h[k.decode()] = v.decode()
            line = stream.readline()
        assert "Text-delta" not in h and "Prop-delta" not in h
        props = {}
        if "Prop-content-length" in h:
            f = io.BytesIO(stream.read(int(h["Prop-content-length"])))

            def field(line):
                value = f.read(int(line[2:]))
                assert f.read(1) == b"\n"
                return value.decode(errors="surrogateescape")

            while (l := f.readline()) != b"PROPS-END\n":
                assert l.startswith(b"K ")
                key = field(l)
                props[key] = field(f.readline())
        text = (
            stream.read(int(h["Text-content-length"]))
            if "Text-content-length" in h
            else None
        )
        if "Text-content-md5" in h and text is not None:
            assert hashlib.md5(text).hexdigest() == h["Text-content-md5"]
        yield h, props, text


def svn_import(w, n):
    snapshots = {}
    heads = {}
    previous = {}
    state = {}
    history = {}
    seen = set()

    def flush():
        if not rev:
            return
        if not touched:
            touched.add("trunk")
        for branch in sorted(touched):
            prefix = branch + "/"
            snapshot = {
                p[len(prefix) :].encode(): v
                for p, v in state.items()
                if p.startswith(prefix)
            }
            old = previous.get(branch, {})
            ps = [heads[branch]] if branch in heads else []
            if branch in copies:
                src, r = copies[branch]
                ps = [history[r][src]]
                old = {
                    p[len(src) + 1 :].encode(): v
                    for p, v in snapshots[r].items()
                    if p.startswith(src + "/")
                }
            delta = {p: None for p in old.keys() - snapshot.keys()}
            delta.update({p: v for p, v in snapshot.items() if old.get(p) != v})
            t = datetime.datetime.fromisoformat(info["svn:date"]).timestamp()
            entry = dict(
                rev=rev,
                node=uuid + "@" + str(rev),
                branch=branch,
                properties=info,
                changes=details,
            )
            heads[branch] = w.emit(
                entry,
                ps,
                info.get("svn:author", "unknown"),
                t,
                0,
                info.get("svn:log", "").encode(),
                delta,
                tree_id({p: (m, digest(b"blob", b)) for p, (m, b) in snapshot.items()}),
            )
            previous[branch] = snapshot
        snapshots[rev] = state.copy()
        history[rev] = heads.copy()

    rev = 0
    with (w.path / "dump").open("rb") as stream:
        for h, props, b in dump_records(stream):
            if "UUID" in h:
                uuid = h["UUID"]
            if "Revision-number" in h:
                flush()
                rev = int(h["Revision-number"])
                info = props
                touched = set()
                copies = {}
                details = []
            if "Node-path" not in h:
                continue
            p = h["Node-path"]
            parts = p.split("/")
            if p in ("tags", "branches"):
                continue
            branch = (
                "/".join(parts[:2]) if parts[0] in ("tags", "branches") else parts[0]
            )
            assert parts[0] in ("trunk", "wiki", "tags", "branches"), p
            touched.add(branch)
            if props or "Node-copyfrom-path" in h:
                details.append(
                    [p, props, h.get("Node-copyfrom-path"), h.get("Node-copyfrom-rev")]
                )
            if h["Node-action"] in ("delete", "replace"):
                for k in list(state):
                    if k == p or k.startswith(p + "/"):
                        del state[k]
                if h["Node-action"] == "delete":
                    continue
            if "Node-copyfrom-path" in h:
                src = h["Node-copyfrom-path"]
                r = int(h["Node-copyfrom-rev"])
                if p == branch:
                    copies[p] = (src, r)
                for k, v in snapshots[r].items():
                    if k == src or k.startswith(src + "/"):
                        state[p + k[len(src) :]] = v
            if h.get("Node-kind") == "dir":
                continue
            mode, old = state.get(p, (b"100644", b""))
            if "Prop-content-length" in h:
                mode = (
                    b"120000"
                    if "svn:special" in props
                    else b"100755" if "svn:executable" in props else b"100644"
                )
            if mode == b"120000" and b is not None:
                assert b.startswith(b"link ")
                b = b[5:]
            state[p] = (mode, old if b is None else b)
        flush()
    assert rev == int(sp.check_output(["svnlook", "youngest", w.path / "repo"]))
    return heads


if __name__ == "__main__":
    for n, d in json.loads(manifest.read_text()).items():
        if len(sys.argv) > 1 and n not in sys.argv and d["vcs"] not in sys.argv:
            continue
        path = root / n
        assert (path / "verified").read_text() == d["sha256"]
        print(n, flush=True)
        w = Writer(path)
        w.finish((hg_import if d["vcs"] == "hg" else svn_import)(w, n))
