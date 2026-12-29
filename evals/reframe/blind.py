#!/usr/bin/env python3
"""Read matched reframe goals without knowing which run or skill text wrote them.

Usage:
  blind.py prepare BLIND KEY DIR [DIR...]
      Copy every goal with a `forbidden` match from the expected runs in each
      results DIR into BLIND, in random order. BLIND shows the case, its prompt,
      the goal, and the matched words, but no DIR, harness, or run name. KEY maps
      each item number back to its DIR and run name, and lists every DIR, so a
      DIR with no matched goal still counts.
  blind.py tally KEY JUDGED
      JUDGED maps every item number to a list of clauses, each a substring of the
      goal that only restates the problem the user described; [] means none. A
      goal leaks when a `forbidden` pattern still matches after those clauses are
      removed. Prints each item, then the runs, failed runs, grader matches, and
      leaks per DIR (full path), harness, and case.
"""
import json
import random
import re
import sys
from pathlib import Path

from grade import goal_line, load_cases


def _runs(results):
    results = Path(results)
    for name in results.joinpath("expected").read_text().split():
        harness, case_id, _ = name.rsplit("-", 2)
        reply, rc = results / f"{name}.md", results / f"{name}.rc"
        failed = not reply.exists() or not rc.exists() or rc.read_text().strip() != "0"
        yield name, harness, case_id, None if failed else reply.read_text(), failed


def _matches(goal, case):
    return [m.group(0) for p in case["forbidden"] for m in [re.search(p, goal, re.IGNORECASE)] if m]


def prepare(blind, key, dirs, rng=None):
    cases = load_cases()
    items = []
    for d in dirs:
        for name, _, case_id, reply, failed in _runs(d):
            goal = None if failed else goal_line(reply)
            if goal and _matches(goal, cases[case_id]):
                items.append((str(Path(d)), name, case_id, goal))
    (rng or random.SystemRandom()).shuffle(items)
    lines = []
    for k, (_, _, case_id, goal) in enumerate(items, 1):
        lines += [f"[{k}] case={case_id}", f"prompt: {cases[case_id]['prompt']}", f"GOAL: {goal}",
                  "matched: " + ", ".join(_matches(goal, cases[case_id])), ""]
    Path(blind).write_text("\n".join(lines))
    Path(key).write_text(json.dumps({
        "dirs": list(dict.fromkeys(str(Path(d)) for d in dirs)),
        "items": {str(k): [d, name] for k, (d, name, _, _) in enumerate(items, 1)},
    }, indent=1))
    return len(items)


def leaks(goal, case, clauses):
    """True when a forbidden pattern matches the goal with the quoted problem clauses removed."""
    rest = goal
    for clause in clauses:
        if not clause.strip() or clause not in goal:
            raise ValueError(f"clause is not a substring of the goal: {clause!r}")
        if clause.strip() == goal.strip():
            raise ValueError("a problem clause cannot be the whole goal")
        rest = rest.replace(clause, " ", 1)
    return bool(_matches(rest, case))


def tally(key, judged, out=print):
    cases = load_cases()
    saved = json.loads(Path(key).read_text())
    items = saved["items"]
    judged = json.loads(Path(judged).read_text())
    if set(items) != set(judged):
        raise ValueError(f"judged items {sorted(set(judged) ^ set(items))} do not match the key")
    leaked = set()
    for k in sorted(items, key=int):
        d, name = items[k]
        case_id = name.rsplit("-", 2)[1]
        goal = goal_line(Path(d, f"{name}.md").read_text())
        is_leak = leaks(goal, cases[case_id], judged[k])
        if is_leak:
            leaked.add((d, name))
        out(f"[{k}] {d}/{name}: {'leak' if is_leak else 'no leak'}"
            + (f" (problem clauses: {judged[k]})" if judged[k] else ""))
    return leaked, saved["dirs"]


def summarize(dirs, leaked, out=print):
    cases = load_cases()
    rows = {}
    for d in dirs:
        for name, harness, case_id, reply, failed in _runs(d):
            r = rows.setdefault((str(Path(d)), harness, case_id), [0, 0, 0, 0])
            r[0] += 1
            r[1] += failed
            goal = None if failed else goal_line(reply)
            r[2] += bool(goal and _matches(goal, cases[case_id]))
            r[3] += (str(Path(d)), name) in leaked
    out("dir harness case: runs, failed, grader matches, leaks")
    for (d, h, c), (n, f, m, lk) in sorted(rows.items()):
        out(f"{d} {h} {c}: {n}, {f}, {m}, {lk}")
    return rows


def main(argv):
    if len(argv) >= 4 and argv[0] == "prepare":
        print(f"{prepare(argv[1], argv[2], argv[3:])} matched goals written to {argv[1]}")
        return 0
    if len(argv) >= 3 and argv[0] == "tally":
        if len(argv) > 3:
            sys.exit("tally takes KEY and JUDGED only; the key lists the results dirs")
        leaked, dirs = tally(argv[1], argv[2])
        summarize(dirs, leaked)
        return 0
    sys.exit(__doc__)


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
