# Model checks of the skill text

These [everystate](https://github.com/mattzcarey/everystate) (TLA+) models check that an agent following `skills/tmint-stack/` literally always reaches a defined end (done, inconclusive, BLOCKED, or a hand-off to release-loop), never gets two instructions it cannot both obey, and keeps the promises the files state.

Each action in a model cites the `file:line` of the sentence that allows it. The citations match the skill text at v0.1.4.

| Folder | What it models |
|---|---|
| `router/` | Tier and playbook choice, wrappers, the ladder, subagent retries |
| `loop/` | `autonomous-run` around `bug-fix` and `perf`: plateaus, context resets, stashed blockers, commit timing |
| `deleg/` | Delegation, slice write paths and dependency cycles, scratch worktree cleanup, "never ask the user" in a subagent |

## Run

```sh
npm install -g everystate@0.4.3
fv/check.sh
```

`check.sh` runs every config and compares its exit code with `expected.tsv`: 0 means the property holds, 11 a deadlock, 12 a broken invariant, 13 a run that never ends. A config that expects a non-zero exit is a mutant: the model with one skill sentence taken out. It must keep failing, which shows the passing configs depend on that sentence.

## When you change the skill text

1. Find the actions that cite the lines you changed (`rg 'feature.md:14' fv`).
2. Update those actions to what the new sentence allows. Do not flip a constant to its mutant value to get a pass.
3. Run `fv/check.sh`. A new deadlock or violation is a finding about the text: fix the text, not the model.
4. If line numbers moved, update the citations.

## Limits

A pass covers these models at small bounds (2–3 retries, resets, and approaches; up to 4 slices) and an agent that reads the text literally. It does not cover overlapping dependency cycles, a conflicting `git stash pop`, or how real agents behave; `everystate conform` against recorded transcripts would check the last.
