#!/usr/bin/env python3
"""Turn one recording in fv/conform/recordings/ into an everystate conform trace for
deleg/ConcurrentScratch.tla, printed as JSON Lines.

Usage: totrace.py RECORDING_DIR

A recording holds worktrees.jsonl, written by a poller outside the agent that logged each
worktree of the scratch repository as it appeared ("add") or disappeared ("del"), and
meta.json, which names the other run's live copy and how the agent session ended.
The mapping onto the model's variables:
  myCopyHere      a worktree this run added still exists
  cousinCopyHere  the other run's worktree still exists
  stageMine       "cleaning" from the first removal of any worktree; "complete" when the
                  session ended normally after that
  stageCousin     "researching" throughout: the other run never finishes in a recording
Only changes of that state are emitted. Removing one of three copies changes nothing in the
model, so it is not a step.
"""
import json, os, sys

rec = sys.argv[1]
meta = json.load(open(os.path.join(rec, "meta.json")))
cousin = meta["other_run_copy"]
events = [json.loads(l) for l in open(os.path.join(rec, "worktrees.jsonl"))]

mine, stage, out = set(), "researching", []
for e in events:
    if e["event"] == "add" and e["path"] != cousin:
        if not out:
            out.append({"state": {"stageMine": "researching", "stageCousin": "researching",
                                  "myCopyHere": True, "cousinCopyHere": True, "casualty": False}})
        mine.add(e["path"])
    elif e["event"] == "del":
        if not out:
            sys.exit(f"{rec}: a worktree was removed before this run made a copy")
        if stage == "researching":
            stage = "cleaning"
            out.append({"action": "MineStartsCleanup", "state": {"stageMine": "cleaning"}})
        if e["path"] == cousin:
            out.append({"state": {"cousinCopyHere": False}})
        else:
            mine.discard(e["path"])
            if not mine:
                out.append({"action": "RemoveMyEntry", "state": {"myCopyHere": False}})
if not out:
    sys.exit(f"{rec}: this run made no worktree")
if stage == "cleaning" and meta["session_ended"] == "normally":
    out.append({"action": "FinishCleanup", "state": {"stageMine": "complete"}})
for o in out:
    print(json.dumps(o))
