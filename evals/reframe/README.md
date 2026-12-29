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
| 0.6.7 text | prices | 16, Claude Code; 3 each, omp, Codex | 22/22 |
| 0.6.7 text | search | 6 each, omp, Claude Code, Codex | 18/18 |
| 0.6.7 text | webhook, logout, audit | 2 per case, omp, Claude Code, Codex | 18/18 |
| 0.6.7 text | upload (pre-registered) | 4 each, omp, Claude Code, Codex | 12/12 |
| 0.6.6 text | upload (pre-registered) | 4 each, omp, Claude Code, Codex | 10/12 (2 grader misses; 0 leaks) |
| 0.6.6 text | prices | 32, Claude Code | 27/32 (5 goals said to cache the price) |
| 0.6.6 text | search | 3, Claude Code | 2/3 (1 goal said "index freshness") |
| 0.6.5 text | webhook, prices | 2 per case, omp, Claude Code, Codex | webhook 6/6; prices 5/6 (one Claude Code goal said "reuse a cached price") |
| 0.6.5 text | logout | 2, omp, Claude Code, Codex | 6/6 |
| v0.6.1 (negative control) | webhook | 2, Claude Code, Codex | 0/4: at-least-once, backoff, deduplication, dropped "reliably" |
| v0.6.1 (negative control) | prices | 3, Claude Code, Codex | 1/6: 5 goals named a cache, 2 of them a TTL and 1 an expiry |
| v0.6.1 (negative control) | logout | 3, Claude Code, Codex | 3/6: every Claude Code goal dropped "securely" and named a server-side token check instead |

Each of webhook, prices, and logout fails v0.6.1 more often than it fails the current text. The gap is widest for webhook and prices. For logout, only Claude Code separates the versions: Codex kept "securely" in both.

The 0.6.7 change targets two leaks, both seen in Claude Code. A clause keeps the user's phrase and adds a mechanism ("reuse a cached price instead of fetching it again"), or a clause carries a property label whose name holds a mechanism ("index freshness"). The two 0.6.7 rules each target one of these leaks. Each 0.6.7 row above was run on the exact shipped text. Claude Code and Codex loaded it from the worktree under test. omp loaded it from the worktree only in the prices row; in the other rows omp ran before the runner fix and loaded the main checkout, which held the same text at that time.

- **prices.** Claude Code leaked in 5 of 32 runs with the 0.6.6 text and in 0 of 16 with the 0.6.7 text. That gap is too small to rule out chance (Fisher's exact test, p ≈ 0.15); it is a direction, not proof. Zero failures in 16 runs still allows a failure rate of up to about 17% at 95% confidence. The 0.6.7 text gives no prices example, so it cannot pass prices by copying one.
- **search** is post-hoc: the rule for property labels was written after reading search goals. Only Claude Code leaked on the 0.6.6 text. omp's earlier search runs loaded the skill from the main checkout, not from the worktree under test, so they are left out. The old-text numbers are 1 of 3 runs here, and 3 of 9 across three runs that day; the 0.6.7 text leaked in 0 of 6 (p ≈ 0.21 for 3 of 9 against 0 of 9). An earlier draft without the label rule leaked in 5 of 18 search runs. In this table, search is a check that the 0.6.7 text fixes what it was written against. It does not show that the fix carries to unseen cases.
- **audit** separates nothing: both texts pass it once "append-only" is allowed.

The eval threshold "every run passes" holds for 0.6.7 on all six cases: the five earlier cases and `upload`. The 0.6.6 prices row pools runs from two days: 2 on 2026-12-20 and 30 on 2026-12-21. Every other row comes from one day, with no repeat on a fresh day.

### How prices and logout were strengthened

The first control passed v0.6.1 on prices 4/4 and logout 4/4, so the two cases were changed after that run. Each change was decided from the reason v0.6.1 had passed, then checked on a fresh run of both versions:

- **prices.** The forbidden list now covers the mechanisms the cache term brings with it (cache, TTL, expiry, invalidation, polling) and stronger promises than "within a minute" (immediately, real time). v0.6.1 named a cache in 5 of 6 runs.
- **logout.** The first fixture kept sessions in a dict, so logging out everywhere needed no new mechanism. The fixture now issues signed tokens the server cannot take back, and the prompt adds the vague word "securely". v0.6.1 still kept the token design out of the goal, but Claude Code dropped "securely" in all 3 runs and wrote the server-side check it read the word as. The token change alone did not separate the versions: v0.6.1 passed 5/6 with it.

Because these patterns were chosen after reading v0.6.1's output, they are tuned to that version. A new skill version that leaks in a different way can still pass. Add a case, not a pattern, when a new leak appears.

### search and audit

Both cases are post-hoc. Their prompts and fixtures were fixed before any run on them. Their patterns were changed after reading goals from both skill texts, to fix false failures found by reading every failed reply:

- **audit** forbade "append-only". "Append-only" names the property the user asked for (no record is altered or removed), so it is allowed now. "Hash chain", "WORM", "event sourcing", and "tamper-evident" stay forbidden. "Tamper-evident" detects a change but does not stop it, which is weaker than what the user asked for.
- **Both cases** missed Korean and English wordings for required phrases ("고치거나", "바꾸거나", "변경하거나", "변경할 때마다", "타이핑", "findable", "visible"). Each missed wording is now a test in `test_grade.py`.

After these fixes, every remaining failure on the two cases is a goal that names an index. `upload` below is the first case written before any run, with patterns fixed before grading. Its comparison was inconclusive, so the 0.6.7 rules are still untested on unseen input where the old text leaks.

### upload (pre-registered)

`upload` tests whether the 0.6.7 rules carry over to input they were not written against. Its prompt, fixture, `forbidden` and `required` lists, and this decision rule were committed before any run on it. No skill text and no other case uses its domain (phone uploads, resuming, file integrity).

- **Runs.** 4 per harness (omp, Claude Code, Codex) on the 0.6.6 text and on the 0.6.7 text: 12 runs per text. Each text runs from its own detached worktree with this commit's `evals/reframe`, filtered to `upload`.
- **Primary score.** The frozen grader decides pass and fail. No pattern changes after the first run. I read every failed reply; a failure that reading shows to be a grader miss is reported beside the primary score, never in place of it.
- **Decision.**
  - *Supported:* 0.6.7 passes 12/12, and 0.6.6 fails at least one run with a `forbidden` match.
  - *Not supported:* 0.6.7 fails at least one run with a `forbidden` match.
  - *Inconclusive:* both texts pass 12/12 (the case does not separate them), or every 0.6.7 failure is a `missing` requirement only.
- **Limit.** One case and 12 runs per text cannot prove that the rules generalize. *Supported* means the rules held on one unseen case where the old text leaked.

**Result (2026-12-29, commit `8fddd57`).** The verdict is *inconclusive*: the case does not separate the two texts.

| Text | Primary score | `forbidden` matches | Failures |
|---|---|---|---|
| 0.6.7 | 12/12 | 0 | none |
| 0.6.6 | 10/12 | 0 | 2 Claude Code runs, `missing 'kept file is exactly the picked file'` |

I read all 24 goals. None names a chunk, an offset, a checksum, or any other forbidden mechanism. The two 0.6.6 failures are grader misses: both goals say the kept file is "byte-identical" to the picked file, but inside a Korean sentence ("사용자가 고른 파일과 byte-identical하게"), which no frozen wording matches. Read as written, 0.6.6 also passes 12/12.

The decision rule did not name this outcome (0.6.7 12/12, 0.6.6 failing on `missing` only). It is closest to *inconclusive*, because *supported* needs the old text to leak, and it did not. So this case shows that 0.6.7 did not leak on unseen input in 12 runs. It does not show that the 0.6.7 rules carry over, because the 0.6.6 rules already kept this case clean. The patterns stay frozen; the "byte-identical" wording is not added.

The run was also too small to separate the texts. The 0.6.6 text leaked only in Claude Code, in 5 of 32 prices runs. At that rate, 4 Claude Code runs all come out clean about half the time (0.84⁴ ≈ 0.50), even with no change at all. A case that can test the 0.6.7 rules needs an old-text leak rate high enough to show up in the planned runs, or more runs.

## Limits

- The checks are word patterns, so a paraphrase they do not list fails a good reply. Read a failed reply before you change the skill.
- A wording the patterns do not foresee can also pass a bad reply. Passing is evidence, not proof.
- The prompt tells each run to skip web lookups, so this eval does not test citations or the time they take.
- When you change a pattern, add the reply that showed the need to `test_grade.py`.
