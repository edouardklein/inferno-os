"""Cache source archives or snapshot a repository before conversion."""

import concurrent.futures
import gzip
import hashlib
import json
from pathlib import Path
import re
import shutil
import subprocess as s
import tempfile
import zipfile

D = Path(__file__).resolve().parent
root = D / "cache/legacy"
manifest = D / "legacy-sources.json"


def snapshot(n, d, dest):
    url = d["url"]
    if d.get("input", "archive") == "archive":
        if "://" in url:
            s.run(["curl", "-fsSL", "--retry", "3", "-o", dest, "--", url], check=True)
        else:
            shutil.copyfile(url, dest)
        return
    assert d["input"] == "repository"
    if d["vcs"] == "hg":
        with tempfile.TemporaryDirectory(dir=dest.parent) as tmp:
            repo = Path(tmp) / n
            s.run(["hg", "clone", "-U", "--", url, repo], check=True)
            with zipfile.ZipFile(dest, "w", zipfile.ZIP_DEFLATED) as z:
                for f in sorted((repo / ".hg").rglob("*")):
                    if f.is_file() and not f.is_symlink() and f.name != "hgrc":
                        z.write(f, f.relative_to(tmp))
    else:
        cmd = (
            ["svnrdump", "dump", "--non-interactive", "--", url]
            if "://" in url
            else ["svnadmin", "dump", url]
        )
        with dest.open("wb") as out:
            s.run(cmd, stdout=out, check=True)


def fetch(item):
    n, d = item
    assert re.fullmatch("[a-zA-Z0-9][a-zA-Z0-9._-]*", n)
    assert d["vcs"] in ("hg", "svn")
    p = root / n
    p.mkdir(parents=True, exist_ok=True)
    a = p / "archive"
    if not a.exists():
        snapshot(n, d, p / "tmp")
        (p / "tmp").replace(a)
    sha = hashlib.sha256(a.read_bytes()).hexdigest()
    assert d.setdefault("sha256", sha) == sha, n
    marker = p / "verified"
    if marker.exists():
        assert (
            marker.read_text() == sha
        ), "Use a new cache directory for a changed archive"
        return
    with (p / "verify.log").open("wb") as log:

        def run(*cmd, stdin=None, stdout=log):
            s.run(cmd, cwd=p, stdin=stdin, stdout=stdout, stderr=log, check=True)

        if d["vcs"] == "hg":
            with zipfile.ZipFile(a) as z:
                z.extractall(
                    p,
                    [
                        i
                        for i in z.namelist()
                        if i.startswith(n + "/.hg/")
                        and "hgrc" not in i
                        and ".." not in i.split("/")
                    ],
                )
            run("hg", "-R", n, "verify")
        else:
            with tempfile.TemporaryDirectory(dir=p) as temp:
                repo = Path(temp) / "repo"
                run("svnadmin", "create", repo)
                with a.open("rb") as f:
                    compressed = f.read(2) == b"\x1f\x8b"
                with (gzip.open if compressed else open)(a, "rb") as f, (
                    p / "dump"
                ).open("wb") as out:
                    shutil.copyfileobj(f, out)
                with (p / "dump").open("rb") as f:
                    run("svnadmin", "load", repo, stdin=f)
                run("svnadmin", "verify", repo)
                if d.get("input") == "repository":
                    with (p / "dump").open("wb") as out:
                        run("svnadmin", "dump", repo, stdout=out)
                repo.rename(p / "repo")
    marker.write_text(sha)
    print(n, flush=True)


if __name__ == "__main__":
    m = json.loads(manifest.read_text())
    with concurrent.futures.ThreadPoolExecutor(4) as pool:
        list(pool.map(fetch, m.items()))
    manifest.write_text(json.dumps(m, indent=2, sort_keys=True) + "\n")
