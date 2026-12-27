import json
from pathlib import Path
import subprocess
import tempfile
import sys
import unittest

D = Path(__file__).resolve().parent


class ProvenanceTests(unittest.TestCase):
    def test_inventory(self):
        manifest = json.loads((D / "provenance.json").read_text())
        branches = manifest["branches"]
        expected = json.loads((D / "publish.json").read_text())
        self.assertEqual({k: v["tip"] for k, v in branches.items()}, expected)
        inventory = json.loads((D / "inventory.json").read_text())
        for name, aliases in json.loads((D / "aliases.json").read_text()).items():
            for key in aliases:
                remote, branch = key.split("/", 1)
                self.assertIn(dict(kind="git", remote=remote, branch=branch, tip=inventory[key],
                                   url=manifest["remotes"][remote]), branches[name]["sources"])
        for entry in branches.values():
            src = entry["sources"][0]
            if entry["method"] == "direct":
                self.assertEqual((src["kind"], src["tip"]), ("git", entry["tip"]))
        self.assertEqual(branches["octopus"]["method"], "snapshot")
        self.assertEqual(branches["dried-dung"]["sources"][0]["kind"], "hg")
        self.assertEqual(branches["forks/google-code/inferno-scheme/trunk"]["sources"][0]["kind"], "svn")

    def test_restore(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            script = root / "restore-remotes.py"
            script.write_bytes((D / script.name).read_bytes())

            def git(*args):
                return subprocess.check_output(["git", *args], cwd=root, text=True).strip()

            def run(*args, check=True):
                return subprocess.run([sys.executable, script, *args], cwd=root, text=True,
                                      capture_output=True, check=check)

            git("init", "-q", "-b", "master")
            git("-c", "user.name=Test", "-c", "user.email=test@example.org",
                "commit", "-qm", "test", "--allow-empty")
            tip = git("rev-parse", "HEAD")
            git("remote", "add", "origin", str(root))
            url = "https://example.invalid/repo"
            git("config", "url." + root.as_uri() + ".insteadOf", url)
            entries = {}
            for name in ("direct", "replayed", "existing", "moved"):
                git("branch", name)
                entries[name] = dict(tip=tip if name != "moved" else "0"*40,
                                     method="replay" if name == "replayed" else "direct",
                                     sources=[dict(kind="git", remote="origin", branch="master", tip=tip)])
            git("config", "branch.existing.remote", "origin")
            git("config", "branch.existing.merge", "refs/heads/master")
            (root / "provenance.json").write_text(json.dumps(
                dict(remotes={"origin": url, "another": url}, branches=entries)))
            run("--dry-run", "--fetch", "--track")
            self.assertEqual(git("remote"), "origin")
            run("--only", "origin", "--fetch", "--track")
            self.assertEqual(git("remote").splitlines(), ["origin", "source-origin"])
            self.assertEqual(git("config", "branch.direct.remote"), "source-origin")
            self.assertEqual(git("config", "branch.existing.remote"), "origin")
            self.assertEqual(git("config", "--name-only", "--get-regexp", "^branch\\..*\\.remote$").splitlines(),
                             ["branch.existing.remote", "branch.direct.remote"])
            run("--only", "origin", "--track")
            git("remote", "set-url", "source-origin", "https://example.invalid/changed")
            self.assertNotEqual(run(check=False).returncode, 0)
            self.assertNotIn("source-another", git("remote").splitlines())
