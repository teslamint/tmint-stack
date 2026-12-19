# reframe eval

This eval checks that the goal `reframe` hands to the router asks for what the user asked for and nothing more: no mechanism the user did not choose, no stronger promise than the user made, and no dropped requirement. Pilots of 0.6.0 to 0.6.2 broke each of these rules once, and a reviewer reading the output by hand caught each break late.

## Run it

Run this before you change `skills/reframe/SKILL.md`, to get a baseline, and again after the change:

```bash
evals/reframe/run.sh              # one run per case in omp, Claude Code, and Codex
evals/reframe/run.sh -n 3 codex   # three runs per case, Codex only
```

Each run calls a model, so it costs tokens and takes minutes. CI does not run it. `run.sh` loads the skill from this working tree, not from an installed plugin. Replies go to `results/<timestamp>/`, which git ignores.

To regrade saved replies, run `evals/reframe/grade.py <results dir>`. To check the grader itself, run `python3 evals/reframe/test_grade.py`. These two commands call no model.

## What passes

Each case in `cases.json` gives a fixture file, the user's description, and two lists that apply to the `GOAL:` line at the end of the reply:

- `forbidden` lists patterns that name a mechanism or a stronger promise, such as `idempotency key` or `exactly once`. A match fails the reply.
- `required` lists each requirement of the description with its accepted wordings in English and Korean, such as `retry` or `재시도`. A requirement with no matching wording fails the reply.

A reply also fails when it has no `GOAL:` line or when the run changed a tracked file. The threshold is every reply passing. Three runs per case give a rough rate, not a confidence interval.

## Baselines

| Skill | Runs | Result |
|---|---|---|
| v0.6.4 | 1 per case, omp, Claude Code, Codex | 9/9 pass |
| v0.6.1 (negative control) | 2 per case, Claude Code, Codex | webhook 0/4: at-least-once, backoff, deduplication, dropped "reliably"; prices 4/4; logout 4/4 after the grader learned "수명이 길다" |

The control shows the eval fails a skill version known to leak. prices and logout did not catch v0.6.1, so only the webhook case separates the two versions today.

## Limits

- The checks are word patterns, so a paraphrase they do not list fails a good reply. Read a failed reply before you change the skill.
- A wording the patterns do not foresee can also pass a bad reply. Passing is evidence, not proof.
- The prompt tells each run to skip web lookups, so this eval does not test citations or the time they take.
- When you change a pattern, add the reply that showed the need to `test_grade.py`.
