# Model checks of the skill text

These [everystate](https://github.com/mattzcarey/everystate) (TLA+) models check that an agent following `skills/tmint-stack/` literally always reaches a defined end (done, inconclusive, BLOCKED, or a hand-off to release-loop), never gets two instructions it cannot both obey, and keeps the promises the files state.

Each action in a model cites the `file:line` of the sentence that allows it. The citations match the skill text at v0.1.4, except `style/`, which matches v0.2.2.

| Folder | What it models |
|---|---|
| `router/` | Tier and playbook choice, wrappers, the ladder, subagent retries |
| `loop/` | `autonomous-run` around `bug-fix` and `perf`: plateaus, context resets, stashed blockers, commit timing |
| `deleg/` | Delegation, slice write paths and dependency cycles, scratch worktree cleanup, "never ask the user" in a subagent |
| `style/` | The working-style sections from v0.2.0: review independence and its label, push/PR/merge after the commit step, no-push and no-merge orders, relayed approvals, failing required checks, a task that grows mid-run |

## Run

```sh
npm install -g everystate@0.4.3
python3 fv/citations.py
fv/check.sh
```

`citations.py` checks that every `file:line` a model cites still has the text the model was written against. `citations.lock` holds a hash of each cited line. The check fails when a cited line changed, moved, or went blank, or when a model cites a line the lock does not list.

`check.sh` runs every config and compares its exit code with `expected.tsv`: 0 means the property holds, 11 a deadlock, 12 a broken invariant, 13 a run that never ends. A config that expects a non-zero exit is a mutant: the model with one skill sentence taken out. It must keep failing, which shows the passing configs depend on that sentence.

## When you change the skill text

1. Run `python3 fv/citations.py`. It lists each cited line whose text changed and the model line that cites it.
2. Update those model actions to what the new sentence allows. Do not flip a constant to its mutant value to get a pass. If lines only moved, update the citations.
3. Run `fv/check.sh`. A new deadlock or violation is a finding about the text: fix the text, not the model.
4. Run `python3 fv/citations.py --update` to record the reviewed text in `citations.lock`.

## Limits

A pass covers these models at small bounds (2–3 retries, resets, and approaches; up to 4 slices) and an agent that reads the text literally. It does not cover overlapping dependency cycles, a conflicting `git stash pop`, or how real agents behave; `everystate conform` against recorded transcripts would check the last.
