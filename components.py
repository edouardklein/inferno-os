"""Replay component snapshots onto pinned Inferno trees in an isolated index."""
from functools import lru_cache
import os
from pathlib import Path
import subprocess
import tempfile

from build import C, D, blob, files, g, git, json, tree
from legacy import copy_commit

projects = json.loads((D / "components.json").read_text())
original = {k: v["tip"] for k, v in projects.items()}
# Only the reviewed installer blobs may run, in a scratch directory with
# copies of the specific build inputs. Never execute arbitrary checkout files.
INSTALLERS = {
    "2a5810ab9d5d71cf2530f497e7ba60112c0405a5",
    "944da4b0b9dedbda0ab6f88aead7b4282664e602",
    "e19f81029f4721f6e1c4bb9605ca8caa6b9db416",
    "600f2255f518bc1ba3db9c0e1b3aeafc8f3ffaf6",
    "8ef6d6c7748c98ba023eb6b214ada01991b0dd3f",
}
RE2_PATCH = "8a7bbcd4ff9829e96e1b4f1f947805bccfd7d4c6"
INPUTS = ("emu/Linux/emu", "emu/Linux/emu-g", "emu/Linux/mkfile",
          "libinterp/mkfile", "module/runt.m", "man/2/INDEX")


@lru_cache(None)
def install(base, name, script, page):
    with tempfile.TemporaryDirectory(dir=C) as tmp:
        if not script:
            # The later 20110330 refresh changes context to fit a newer OS.
            # Use the original diff throughout the pre-Perl period on this base.
            env = dict(os.environ, GIT_INDEX_FILE=str(Path(tmp)/"index"))
            subprocess.run(["git", "read-tree", base], check=True, env=env)
            subprocess.run(["git", "apply", "--cached", "-"], env=env, check=True,
                           input=g("cat-file", "blob", RE2_PATCH))
            patched = subprocess.check_output(["git", "write-tree"], env=env).decode().strip()
            src, dst = files(base), files(patched)
            changed = {p:v for p,v in dst.items() if src.get(p) != v}
            assert name == "re2" and set(changed) == set(INPUTS[:-1])
            return changed
        if script not in INSTALLERS:
            raise ValueError("Unreviewed installer " + script)
        root = Path(tmp)
        for p in INPUTS:
            (root/p).parent.mkdir(exist_ok=True, parents=True)
            (root/p).write_bytes(g("show", base+":"+p))
        if page:
            (root/"man/2"/name).write_bytes(g("cat-file", "blob", page))
        subprocess.run(["perl", "-"], input=g("cat-file", "blob", script), check=True,
                       cwd=tmp, env={"PATH": os.environ["PATH"], "LC_ALL": "C"})
        return {p:blob((root/p).read_bytes()) for p in INPUTS}


def location(name, prefix, path):
    if name == "owen" and "/" not in path:
        return "doc/owen/" + path
    if name == "plugin" and not path.startswith("appl/pi/"):
        return "plugin/" + path
    if name == "scheme" and "/" not in path:
        return "appl/scheme/" + path
    if name in ("re2", "cjson") and path in ("README.md", ".hgignore"):
        return "src/" + name + "/" + path
    return prefix + path


def overlay(name, project, h):
    src = files(h)
    base = project["base"]
    delta = {}
    for p,v in src.items():
        dest = location(name, project["prefix"], p)
        if dest in delta:
            assert delta[dest] == v
        delta[dest] = v
    index = "man/4/INDEX"
    if name == "spki" and index in delta:
        lines = g("show", base+":"+index).splitlines()
        extra = g("show", h+":"+index).splitlines()
        # Inferno groups aliases by page (second field), starting with 0intro.
        merged = sorted(dict.fromkeys(lines + extra), key=lambda row: row.split()[1])
        delta[index] = blob(b"\n".join(merged) + b"\n")
    if name in ("re2", "cjson"):
        script = src.get("patch."+name, ("", ""))[1]
        page = src.get("man/2/"+name, ("", ""))[1]
        delta.update(install(base, name, script, page))
    return delta


def rationale(name, spec):
    if name == "re2":
        evidence = "The initial re2wrap.patch names Inferno Hg d07fcec5578b, mapped to this Git snapshot."
    else:
        evidence = ("Synthetic installation base chosen by the first source commit time on "
                    "Inferno master. The component archive records no OS parent.")
    detail = {
        "owen":"INSTALL requests a root overlay. Project metadata is under doc/owen.",
        "scheme":"The loose files in the first uploads are projected into appl/scheme.",
        "plugin":"Keep appl/pi in place and the plug-in package and notices under plugin/.",
        "spki":"Overlay the archived SPKI files, retaining existing manual index entries.",
        "j2d":"The java/mkfile uses the parent tree's mkconfig.",
    }.get(name, "")
    if spec["prefix"]:
        detail = "Install as a package under /" + spec["prefix"]
    if name in ("re2", "cjson"):
        detail = ("Native registration is already applied to the Linux build. "
                  "Keep project metadata in src/"+name+". See COMPONENTS.md.")
    return "Reconstructed component integration on "+spec["base"]+".\n"+evidence+"\n"+detail


def graft(branches, mapping):
    copies = {}
    for k,spec in projects.items():
        base, tip = spec["base"], spec["tip"]
        assert branches[k] == tip
        name = k.split("/")[2].removeprefix("inferno-")
        ids = git("rev-list", "--reverse", tip).split()
        assert len(ids) == spec["count"] and ids[0] == spec["root"]
        parent = base
        for i,h in enumerate(ids):
            note = rationale(name, spec) if not i else ""
            if h.startswith("53e3b79927"):
                note = ("The archived patch now targets 20110330. Retain the original "
                        "registration on the fixed 2010 base until patch.re2 replaces it.")
            t = tree(base, overlay(name, spec, h))
            parent = copies[h] = copy_commit(h, [parent], t, note)
        branches[k] = parent
    assert len(set(copies.values())) == len(copies) == 298
    for h,v in list(mapping.items()):
        mapping[h] = copies.get(v,v)
    mapping.update(copies)
    # legacy.curate writes the source conversion first. Report final targets.
    path = D/"legacy-crosswalk.tsv"
    rows = [line.split("\t") for line in path.read_text().splitlines()]
    for row in rows[1:]:
        row[5] = copies.get(row[5], row[5])
    path.write_text("".join("\t".join(row)+"\n" for row in rows))
