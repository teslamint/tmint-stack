#!/usr/bin/env python3
"""Grade saved reframe replies against evals/reframe/cases.json.

Usage: grade.py RESULTS_DIR
RESULTS_DIR/expected lists one <harness>-<case>-<n> per line. For each, the
run leaves <name>.md (the reply), <name>.rc (the harness exit code), and
<name>.changed (tracked files the run modified; empty means none).
Exit 0 when every expected run passes, 1 otherwise.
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


def grade_run(results, name, cases):
    """Grade one expected run by name; a missing artifact is a failure."""
    _, case_id, _ = name.rsplit("-", 2)
    reply, rc, changed = (results / f"{name}{ext}" for ext in (".md", ".rc", ".changed"))
    if not reply.exists():
        return ["no reply"]
    fails = []
    if not rc.exists():
        fails.append("no exit code")
    elif rc.read_text().strip() != "0":
        fails.append(f"harness exited {rc.read_text().strip()}")
    if not changed.exists():
        fails.append("no changed-file record")
    return fails + grade(reply.read_text(), cases[case_id], changed.read_text() if changed.exists() else "")


def main(results):
    results = Path(results)
    cases = load_cases()
    expected_file = results / "expected"
    if not expected_file.exists():
        print(f"no expected list in {results}")
        return 1
    names = expected_file.read_text().split()
    if not names:
        print(f"empty expected list in {results}")
        return 1
    tally = {}
    for name in names:
        fails = grade_run(results, name, cases)
        harness = name.rsplit("-", 2)[0]
        ok, total = tally.get(harness, (0, 0))
        tally[harness] = (ok + (not fails), total + 1)
        print(f"{'PASS' if not fails else 'FAIL'} {name}" + ("" if not fails else ": " + "; ".join(fails)))
    for harness, (ok, total) in sorted(tally.items()):
        print(f"{harness}: {ok}/{total} pass")
    return 0 if all(ok == total for ok, total in tally.values()) else 1


if __name__ == "__main__":
    if len(sys.argv) != 2:
        sys.exit(__doc__)
    sys.exit(main(sys.argv[1]))
