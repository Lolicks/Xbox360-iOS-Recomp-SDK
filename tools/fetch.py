"""Fetch exact revisions. Only tool builds require nested submodules."""
import json
from pathlib import Path
import subprocess
import sys

root = Path(__file__).resolve().parents[1] / "third_party"
lock = json.loads((root / "lock.json").read_text())
for name in sys.argv[1:] or lock:
    entry = lock[name]
    dest = root / "src" / name
    dest.mkdir(parents=True, exist_ok=True)
    sha = entry["commit"]
    url = "https://github.com/" + entry["repo"] + ".git"

    def git(*args):
        return subprocess.check_output(["git", "-C", dest, *args], text=True).strip()

    if not (dest / ".git").exists():
        git("init", "-q")
        git("remote", "add", "origin", url)
    if git("remote", "get-url", "origin") != url or git("status", "--porcelain"):
        sys.exit(f"Unexpected checkout: {dest}")
    if subprocess.call(["git", "-C", dest, "cat-file", "-e", sha], stderr=subprocess.DEVNULL):
        git("fetch", "--no-tags", "--depth=1", "origin", sha)
    git("checkout", "--detach", sha)
    if git("rev-parse", "HEAD") != sha:
        sys.exit(f"Wrong SHA: {name}")
    if name in ("XenonRecomp", "XenosRecomp"):
        git("submodule", "update", "--init", "--recursive", "--jobs", "4", "--depth", "1")
    print(name, sha, flush=True)
