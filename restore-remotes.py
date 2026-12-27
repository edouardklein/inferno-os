#!/usr/bin/env python3
"""Restore source remotes in the current Git repository from the adjacent catalog."""
import argparse
import json
from pathlib import Path
import re
import subprocess
import sys
from urllib.parse import urlsplit


def git(*args):
    return subprocess.check_output(["git", *args], text=True).strip()


def restore(data, args):
    urls = data["remotes"]
    names = sorted(set(args.only or urls))
    existing = set(git("remote").splitlines())
    missing = []
    # Check every selected name before making any change.
    for key in names:
        if key not in urls or not re.fullmatch(r"[a-zA-Z0-9._-]+", key):
            raise ValueError(f"Unknown or invalid source {key!r}")
        remote = "source-" + key
        url = urls[key]
        parsed = urlsplit(url)
        if parsed.scheme not in ("https", "git") or not parsed.hostname or parsed.username:
            raise ValueError(f"Invalid source URL for {key}")
        git("check-ref-format", "refs/remotes/" + remote + "/test")
        if remote in existing:
            if git("config", "--get-all", f"remote.{remote}.url") != url:
                raise ValueError(f"{remote} already has a different URL")
            expected = f"+refs/heads/*:refs/remotes/{remote}/*"
            if git("config", "--get-all", f"remote.{remote}.fetch") != expected:
                raise ValueError(f"{remote} has a custom fetch rule")
        else:
            missing.append(remote)
    for remote in missing:
        url = urls[remote.removeprefix("source-")]
        print(f"add {remote} {url}")
        if not args.dry_run:
            git("remote", "add", remote, url)

    failed = set()
    if args.fetch:
        for key in names:
            remote = "source-" + key
            print(f"fetch {remote}", flush=True)
            if not args.dry_run and subprocess.call(
                ["git", "fetch", "--no-tags", "--no-recurse-submodules", remote]
            ):
                failed.add(key)
    tracked = 0
    if args.track:
        local = {}
        for line in git("for-each-ref", "--format=%(refname) %(objectname) %(upstream)",
                        "refs/heads", "refs/remotes").splitlines():
            ref, tip, *upstream = line.split()
            local[ref] = (tip, upstream)
        for name, entry in data["branches"].items():
            if entry["method"] != "direct":
                continue
            src = entry["sources"][0]
            key = src["remote"]
            if key not in names or key in failed:
                continue
            remote_ref = "refs/remotes/source-" + key + "/" + src["branch"]
            tip = entry["tip"]
            if (src["tip"] != tip or local.get("refs/heads/" + name) != (tip, [])
                    or local.get(remote_ref, (None,))[0] != tip):
                continue
            # Respect even a configured upstream whose tracking ref is missing.
            if subprocess.call(["git", "config", "--get", f"branch.{name}.remote"],
                               stdout=subprocess.DEVNULL) == 0:
                continue
            print(f"track {name} -> {remote_ref}")
            if not args.dry_run:
                git("branch", "--set-upstream-to=" + remote_ref, "--", name)
            tracked += 1
    print(f"{len(names)} sources, {len(missing)} new remotes, {tracked} upstreams")
    if failed:
        raise ValueError("Fetch failed for " + ", ".join(sorted(failed)))


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--only", action="append", metavar="KEY",
                        help="select a provenance remote key, repeatable")
    parser.add_argument("--dry-run", action="store_true", help="preview without changes or network access")
    parser.add_argument("--fetch", action="store_true", help="fetch live branches without tags")
    parser.add_argument("--track", action="store_true",
                        help="set missing upstreams on existing direct branches with exact tips")
    args = parser.parse_args()
    data = json.loads(Path(__file__).with_name("provenance.json").read_text())
    try:
        restore(data, args)
    except (ValueError, subprocess.CalledProcessError) as error:
        sys.exit(str(error))


if __name__ == "__main__":
    main()
