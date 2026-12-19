#!/usr/bin/env python3
"""Grade saved reframe replies against evals/reframe/cases.json.

Usage: grade.py RESULTS_DIR
Each reply is RESULTS_DIR/<harness>-<case>-<n>.md; a sibling .changed file,
when present, lists tracked files the run modified (empty means none).
Exit 0 when every reply passes, 1 otherwise.
"""
import json
import re
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
GOAL = re.compile(r"^\W*GOAL:\s*(.+)$", re.MULTILINE)


def load_cases(path=HERE / "cases.json"):
    return {c["id"]: c for c in json.loads(Path(path).read_text())["cases"]}


def goal_line(reply):
    found = GOAL.findall(reply)
    return found[-1].strip() if found else None


def grade(reply, case, changed=""):
    """Return a list of failure reasons; empty means the reply passes."""
    goal = goal_line(reply)
    if goal is None:
        return ["no GOAL: line"]
    fails = []
    for pattern in case["forbidden"]:
        hit = re.search(pattern, goal, re.IGNORECASE)
        if hit:
            fails.append(f"forbidden {hit.group(0)!r}")
    for name, alternatives in case["required"].items():
        if not any(re.search(p, goal, re.IGNORECASE) for p in alternatives):
            fails.append(f"missing {name!r}")
    if changed.strip():
        fails.append("changed files: " + " ".join(changed.split()))
    return fails


def main(results):
    cases = load_cases()
    replies = sorted(Path(results).glob("*.md"))
    if not replies:
        print(f"no replies in {results}")
        return 1
    tally = {}
    for reply in replies:
        harness, case_id, _ = reply.stem.rsplit("-", 2)
        changed_file = reply.with_suffix(".changed")
        changed = changed_file.read_text() if changed_file.exists() else ""
        fails = grade(reply.read_text(), cases[case_id], changed)
        ok, total = tally.get(harness, (0, 0))
        tally[harness] = (ok + (not fails), total + 1)
        print(f"{'PASS' if not fails else 'FAIL'} {reply.name}" + ("" if not fails else ": " + "; ".join(fails)))
    for harness, (ok, total) in sorted(tally.items()):
        print(f"{harness}: {ok}/{total} pass")
    return 0 if all(ok == total for ok, total in tally.values()) else 1


if __name__ == "__main__":
    if len(sys.argv) != 2:
        sys.exit(__doc__)
    sys.exit(main(sys.argv[1]))
