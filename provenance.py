"""Generate branch provenance from the pinned inventories during catalog creation."""
import csv
import json
from pathlib import Path

from legacy import extra

D = Path(__file__).resolve().parent


def read(name):
    return json.loads((D / (name + ".json")).read_text())


def rows(name):
    with (D / name).open(newline="") as f:
        yield from csv.DictReader(f, delimiter="\t")


def revision_map():
    name = "inferno-revision-map.tsv"
    original = D / "mercurial-new-finds" / name
    return original if original.is_file() else D / name


def generate():
    inventory = read("inventory")
    aliases = read("aliases")
    remotes = {key: pair[1] for key, pair in read("sources").items()}
    remotes.update(origin="https://github.com/inferno-os/inferno-os",
                   **{"9ferno": "git://git.9front.org/plan9front/9ferno"})
    legacy = read("legacy-sources")
    heads = read("legacy-heads")
    sweep = read("sweep")
    apps = read("bhgv")["apps"]
    components = read("components")
    archives = read("archives")
    hg = {r["git_commit"]: r for r in rows(revision_map())}
    google = {}
    for r in rows("legacy-crosswalk.tsv"):
        google.setdefault(r["Curated Git"], []).append(r)

    def source(remote, branch, tip, url=None):
        if url and remotes.setdefault(remote, url) != url:
            raise ValueError(f"Conflicting URLs for {remote}")
        return dict(kind="git", remote=remote, url=remotes[remote], branch=branch, tip=tip)

    def imported(key):
        remote, branch = key.split("/", 1)
        return source("sweep-" + remote, branch, sweep["raw"][key], sweep["sources"][remote])

    mirrors = {"inferno-java": "kabbi", "inferno-j2d": "j2d", "inferno-plugin": "plugin",
               "inferno-scheme": "inferno-scheme", "inferno-spki": "inferno-spki"}
    branches = {}
    for name, tip in read("publish").items():
        sources = []
        for alias in aliases.get(name, []):
            remote, branch = alias.split("/", 1)
            sources.append(source(remote, branch, inventory[alias]))
        if name in apps:
            _, owner, project, branch = name.split("/", 3)
            sources.append(source(owner + "-" + project, branch, apps[name]["tip"],
                                  f"https://github.com/{owner}/{project}"))
        if name in heads:
            project, branch = heads[name]
            if project not in legacy:
                owner = project.split("/")[0]
                sources.append(source(project.replace("/", "-"), branch, extra[owner][1],
                                      "https://github.com/" + project))
        if name in sweep["branches"]:
            info = sweep["branches"][name]
            key = info["source"]
            raw = sweep["raw"][key]
            if key.startswith("hg/"):
                sources.append(dict(kind="hg", url=info["url"], branch=hg[raw]["hg_branch"],
                                    revision=hg[raw]["hg_node"], converted_tip=raw))
            elif key.startswith("pr/"):
                sources.append(dict(kind="pull-request", url=info["url"], tip=raw))
            else:
                sources.append(imported(key))
        # A shared historical snapshot alone does not establish a fork's origin.
        for r in google.get(tip, []):
            project = r["Project"]
            if project != heads.get(name, [None])[0] and not (
                (name == "dried-dung" and project == "acme-sac") or
                name == project or (project == "inferno-npe" and name.startswith("forks/npe9/")) or
                (project == "inferno-openmoko" and "/inferno-openmoko/" in name) or
                (project == "inferno-os" and name.startswith("forks/inferno-os/inferno-os/"))
            ):
                continue
            info = legacy[project]
            sources.append(dict(kind=info["vcs"], url=info["url"], branch=r["Branch"],
                                revision=r["Source ID"], converted_tip=r["Raw Git"]))
            if project in mirrors:
                sources.append(dict(imported(mirrors[project] + "/master"), role="mirror"))
        if name == "octopus":
            sources.extend([dict(kind="archive", url="https://9p.io/sources/contrib/nemo/octopus/",
                                 checksums="archives.json"),
                            dict(kind="file", file="o.zip", sha256=(D/"zip.sha256").read_text().split()[0])])
        for path in {"inferno-plan9-arm": ["Plan9-arm/src.tgz"],
                     "inferno-n800": ["n800/win-x11a.c"],
                     "inferno-wrt54g": ["linksys/wrt54g-src.tar.gz", "linksys/wrt54g.tar.gz",
                                        "linksys/README"]}.get(name, []):
            path = "miller/inferno/" + path
            item = dict(kind="archive", url="https://9p.io/sources/contrib/" + path)
            if path in archives:
                item["sha256"] = archives[path][2]
            sources.append(item)
        if not sources:
            raise ValueError(f"No source for {name}")
        primary = sources[0]
        if name in components:
            method = "component"
        elif name == "octopus" or primary["kind"] == "archive":
            method = "snapshot"
        elif primary["kind"] == "pull-request":
            method = "pull-request"
        elif primary["kind"] in ("hg", "svn"):
            method = "conversion" if primary["converted_tip"] == tip else "conversion-replay"
        elif primary["tip"] == tip:
            method = "direct"
        else:
            method = "replay"
        branches[name] = dict(tip=tip, method=method, sources=sources)
        if name in components:
            branches[name]["base"] = components[name]["base"]
    return dict(remotes=remotes, branches=branches)


if __name__ == "__main__":
    (D / "provenance.json").write_text(json.dumps(generate(), indent=2, sort_keys=True) + "\n")
