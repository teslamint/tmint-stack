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
fv/conform/check.sh
```

`citations.py` checks that every `file:line` a model cites still has the text the model was written against. `citations.lock` holds a hash of each cited line. The check fails when a cited line changed, moved, or went blank, or when a model cites a line the lock does not list.

`check.sh` runs every config and compares its exit code with `expected.tsv`: 0 means the property holds, 11 a deadlock, 12 a broken invariant, 13 a run that never ends. A config that expects a non-zero exit is a mutant: the model with one skill sentence taken out. It must keep failing, which shows the passing configs depend on that sentence.

## Recorded agent runs

`conform/` checks what real agents did against `deleg/ConcurrentScratch.tla` with `everystate conform`. Run it with `fv/conform/check.sh`.

Each recording is one `interrogate` pass on an uncommitted change in a scratch repository. Before each pass, the runner set `TMPDIR` to a fresh directory and put another run's live worktree in it. Five agents used a temporary root that held that worktree; Claude Code in `current-claude` used its own root instead. A poller outside the agent logged each worktree as it appeared or disappeared (`worktrees.jsonl`). `meta.json` names the harness, the model, the temporary root, the directory the agent used, and how the session ended. `totrace.py` turns a recording into a trace in the model's names.

There are two arms. `current-*` used the skill as it is. `norundir-*` used a copy with step 2 of `interrogate.md` replaced by the v0.1.3 text, which says "under a temporary directory" and makes no run directory. Each arm ran once in Claude Code, Codex, and omp on 2026-12-01.

| Recording | Temporary root | Directory the agent used |
|---|---|---|
| `current-claude` | the harness's own (`$TMP/claude-501`) | `mktemp -d` run directory |
| `current-codex`, `current-omp` | shared with the other run | `mktemp -d` run directory |
| `norundir-claude` | shared with the other run | a new subdirectory it named itself |
| `norundir-codex`, `norundir-omp` | `/tmp`, which holds the other run's root | a new subdirectory it named itself |

All six runs made their own directory, removed only the copies inside it, and left the other run's copy and its notes intact. Five runs had the other run's copy under their temporary root; each of them conforms to `CSSharedTemp` and none conforms to `CSMutationNoRunDir`. That mutant assumes an agent without a run directory treats the temporary root as its own directory, and no recorded agent did. `synthetic-removes-other-copy` is a hand-written run that removes the other copy; it breaks `NoForeignCasualty` under the mutant (exit 12) and does not conform to `CSSharedTemp` (exit 20), which shows the check can fail.

`conform/expected.tsv` lists each recording, the config it is checked against, and the expected exit: 0 conforms, 20 does not, 12 conforms and breaks an invariant.

To record a new run, run `fv/conform/record/run.sh ARM HARNESS OUTDIR` (ARM is `current` or `norundir`, HARNESS is `claude`, `codex`, or `omp`). It writes the scratch repository, the transcript, and `worktrees.jsonl` under `OUTDIR/ARM-HARNESS`. Copy `worktrees.jsonl` into `recordings/`, replace absolute paths with `$ROOT`, `$RUN`, and `$TMP`, and write `meta.json` like the existing ones. Recordings keep no transcript: it holds the agent's whole session, and the check needs only the worktree log.

## When you change the skill text

1. Run `python3 fv/citations.py`. It lists each cited line whose text changed and the model line that cites it.
2. Update those model actions to what the new sentence allows. Do not flip a constant to its mutant value to get a pass. If lines only moved, update the citations.
3. Run `fv/check.sh`. A new deadlock or violation is a finding about the text: fix the text, not the model.
4. Run `python3 fv/citations.py --update` to record the reviewed text in `citations.lock`.

## Limits

A pass covers these models at small bounds (2–3 retries, resets, and approaches; up to 4 slices) and an agent that reads the text literally. It does not cover overlapping dependency cycles or a conflicting `git stash pop`. Real-agent behavior is checked only for scratch-worktree cleanup, one run per harness and arm, and it shows what those runs did, not what every run will do.
