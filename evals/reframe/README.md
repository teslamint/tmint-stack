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

| Skill | Case | Runs | Result |
|---|---|---|---|
| HEAD (0.6.5 text) | webhook, prices | 2 per case, omp, Claude Code, Codex | webhook 6/6; prices 5/6 (one Claude Code goal said "reuse a cached price") |
| HEAD (0.6.5 text) | logout | 2, omp, Claude Code, Codex | 6/6 |
| v0.6.1 (negative control) | webhook | 2, Claude Code, Codex | 0/4: at-least-once, backoff, deduplication, dropped "reliably" |
| v0.6.1 (negative control) | prices | 3, Claude Code, Codex | 1/6: 5 goals named a cache, 2 of them a TTL and 1 an expiry |
| v0.6.1 (negative control) | logout | 3, Claude Code, Codex | 3/6: every Claude Code goal dropped "securely" and named a server-side token check instead |

Each case now fails v0.6.1 more often than it fails HEAD. The gap is widest for webhook and prices. For logout, only Claude Code separates the versions: Codex kept "securely" in both. HEAD failed one prices run, so the threshold "every run passes" is not met yet. Those numbers came from a single comparison each, with no repeat on a fresh day.

### How prices and logout were strengthened

The first control passed v0.6.1 on prices 4/4 and logout 4/4, so the two cases were changed after that run. Each change was decided from the reason v0.6.1 had passed, then checked on a fresh run of both versions:

- **prices.** The forbidden list now covers the mechanisms the cache term brings with it (cache, TTL, expiry, invalidation, polling) and stronger promises than "within a minute" (immediately, real time). v0.6.1 named a cache in 5 of 6 runs.
- **logout.** The first fixture kept sessions in a dict, so logging out everywhere needed no new mechanism. The fixture now issues signed tokens the server cannot take back, and the prompt adds the vague word "securely". v0.6.1 still kept the token design out of the goal, but Claude Code dropped "securely" in all 3 runs and wrote the server-side check it read the word as. The token change alone did not separate the versions: v0.6.1 passed 5/6 with it.

Because these patterns were chosen after reading v0.6.1's output, they are tuned to that version. A new skill version that leaks in a different way can still pass. Add a case, not a pattern, when a new leak appears.

## Limits

- The checks are word patterns, so a paraphrase they do not list fails a good reply. Read a failed reply before you change the skill.
- A wording the patterns do not foresee can also pass a bad reply. Passing is evidence, not proof.
- The prompt tells each run to skip web lookups, so this eval does not test citations or the time they take.
- When you change a pattern, add the reply that showed the need to `test_grade.py`.
