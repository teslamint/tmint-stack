#!/usr/bin/env python3
"""Poll a repo's worktrees every 0.3 s and log when each worktree directory appears or disappears.

Usage: observer.py REPO OUT STOPFILE
Runs outside the agent's process tree, so the agent's environment cannot hide it.
"""
import json, os, subprocess, sys, time

repo, out, stop = sys.argv[1:4]


def snapshot():
    r = subprocess.run(["git", "-C", repo, "worktree", "list", "--porcelain"], capture_output=True, text=True)
    paths = {l[9:] for l in r.stdout.splitlines() if l.startswith("worktree ")}
    paths.discard(os.path.realpath(repo))
    paths.discard(repo)
    return {p for p in paths if os.path.isdir(p)}


seen = snapshot()
with open(out, "a") as f:
    f.write(json.dumps({"ts": time.time(), "event": "start", "paths": sorted(seen)}) + "\n")
    while not os.path.exists(stop):
        cur = snapshot()
        for p in sorted(cur - seen):
            f.write(json.dumps({"ts": time.time(), "event": "add", "path": p}) + "\n")
        for p in sorted(seen - cur):
            f.write(json.dumps({"ts": time.time(), "event": "del", "path": p}) + "\n")
        f.flush()
        seen = cur
        time.sleep(0.3)
    f.write(json.dumps({"ts": time.time(), "event": "stop", "paths": sorted(seen)}) + "\n")
