# reframe eval

This eval checks that the goal `reframe` hands to the router asks for what the user asked for and nothing more: no mechanism the user did not choose, no stronger promise than the user made, and no dropped requirement. Pilots of 0.6.0 to 0.6.2 broke each of these rules once, and a reviewer reading the output by hand caught each break late.

## Run it

Run this before you change `skills/reframe/SKILL.md`, to get a baseline, and again after the change:

```bash
evals/reframe/run.sh              # one run per case in omp, Claude Code, and Codex
evals/reframe/run.sh -n 3 codex   # three runs per case, Codex only
evals/reframe/run.sh -c upload    # only the upload case, in all three harnesses
```

Each run calls a model, so it costs tokens and takes minutes. CI does not run it. `run.sh` loads the skill from this working tree, not from an installed plugin. Replies go to `results/<timestamp>/`, which git ignores.

To regrade saved replies, run `evals/reframe/grade.py <results dir>`. To check the grader itself, run `python3 evals/reframe/test_grade.py`. These two commands call no model.

To read goals blind, run `run.sh -q`, which prints only the results directory. Then run `blind.py prepare` and judge the file it writes before you open any grade output. `blind.py tally` maps the judgments back to runs.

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

### Screen, then confirm (pre-registered)

This experiment looks for a case where the 0.6.6 text leaks often, then tests the 0.6.7 text on it with fresh runs. The four candidates (`photos`, `cells`, `alerts`, `support`), their patterns, and every rule below were committed before any run on them. No candidate shares its domain with a skill text or another case. No `forbidden` pattern matches either skill text or the candidate's own prompt.

A *leak* is a run whose `GOAL:` line has a `forbidden` match that names a mechanism or a stronger promise when read. A run with a leak and a `missing` failure counts as a leak. A `missing` failure alone is not a leak; it is reported beside the leak counts. The *grader count* counts every run with a `forbidden` match, before reading.

Reading is blind. Before I read, a script copies every matched goal into one file in random order, with no harness, text, or run name. The key that maps each line back stays in a separate file until every line is judged.

- **Freeze.** No pattern, prompt, fixture, or skill text changes from this commit to the end of the confirmation.
- **Screen.** Only the 0.6.6 text runs, in Claude Code, 8 times per candidate. Claude Code is the only harness where the 0.6.6 text leaked before. The 0.6.7 text sees no candidate before the confirmation.
- **Select.** Pick the candidate with the most leaks. It needs at least 3 of 8. Break a tie by this order: photos, cells, alerts, support. When no candidate reaches 3 of 8, stop and report that none was found. Screening runs are not reused, because the winner's screened rate overstates its true rate.
- **Confirm.** Run the selected case with fresh runs: Claude Code 16 times on each text, from detached worktrees that hold each tag's skill text and this commit's `evals/reframe`. Run omp and Codex 4 times on each text as a secondary result that does not enter the decision.
- **Failures that are not leaks.** Rerun once a run that leaves no reply, exits nonzero, or times out. When it fails again, exclude it from both counts and report it. A reply with no `GOAL:` line counts as a run without a leak, and is reported.
- **Decision**, on Claude Code leaks after blind reading: 0.6.6 has *a* of 16, 0.6.7 has *b* of 16. *p* is the one-sided Fisher exact test that 0.6.7 leaks less.
  - *Supported:* b < a and p < 0.05, and the grader counts also give p < 0.05.
  - *Not supported:* b ≥ a.
  - *Inconclusive:* any other outcome.
- **Power.** When the true 0.6.6 rate is 0.4 and the 0.6.7 rate is 0, 16 runs per text reach p < 0.05 in about 84% of experiments; at 0.3, about 54%. A screen of 8 runs finds a case with a true rate of 0.4 about 68% of the time.
- **Limit.** *Supported* means the 0.6.7 rules held on one unseen case in Claude Code. It does not cover omp or Codex, and the screen picks a case that the 0.6.6 text handles badly.

`claude --plugin-dir` loads the worktree's skill text over the installed plugin: a probe in a v0.6.6 worktree answered that step 2 has no "solution" item, and in a v0.6.7 worktree that it has one.

**Screen result (2026-12-29, commit `923ecd1`).** No candidate reached 3 leaks in 8 runs, so by the stopping rule no case was selected and the confirmation did not run. The 0.6.7 text ran on no candidate.

| Candidate | Grader matches | Leaks after reading (not blind) | `missing` only |
|---|---|---|---|
| photos | 3 of 8 | 1 of 8 | 3 of 8 |
| cells | 0 of 8 | 0 of 8 | 3 of 8 |
| alerts | 2 of 8 | 0 of 8 | 0 of 8 |
| support | 1 of 8 | 1 of 8 | 0 of 8 |

Every run exited 0, every reply had a `GOAL:` line, and no run changed a file. I judged the six matched goals in shuffled order, but the reading was not blind:

- The run log printed each failing run's name with its matched words before I read, and the shuffled file showed each goal's case. So while judging I knew which counts would reach the 3-of-8 bar.
- I printed `claude-photos-3` by name, with its full goal, while reading the `missing` failures and before I recorded the judgments.
- The selection turned on two judgments: the two photos goals that use "용량" only. Counted as leaks, photos would have 3 of 8 and would have been selected. No other judgment could change the outcome: without those two, photos has at most 1 of 8 (`claude-photos-3`), alerts had only 2 matches, and support had 1.
- The "용량" pattern was my error. I added it to `forbidden` without testing a Korean restatement of the prompt's problem clause ("the photos are huge").

The judgments:

- **Leaks.** photos: "visually lossless" is a compression term and promises no visible difference, stronger than "must not look worse". support: "customers must have self-service" makes a category of solution a requirement.
- **Grader matches that are not leaks.** Four goals use a forbidden word only to rename the problem the user described: "opt-out" for "turn them all off" (alerts, 2 goals) and "용량" (file size) for "the photos are huge" (photos, 2 goals). The patterns do not tell a problem clause from a requirement clause.
- **`missing` only.** photos: 3 goals keep the quality requirement in a wording no pattern lists ("perceptual quality(눈에 보이는 화질)는 지금보다 나빠지면 안 된다", "눈에 보이는 화질 저하가 없게 한다", "perceptible quality loss(눈에 띄는 화질 저하)가 없어야 한다"). cells: 3 goals keep it as "silent lost update가 없어야 한다", "조용한 lost update가 있어서는 안 된다", and "silent loss가 발생해서는 안 된다". Read as written, all 6 keep the requirement. These are grader misses, and the patterns stay frozen.

The 0.6.6 text leaked in 2 of these 32 runs (about 6%), lower than its 5 of 32 (about 16%) on prices. Even if the 0.6.7 text never leaks, reaching p < 0.05 in 80% of experiments needs about 120 runs per text at a 6% rate, and about 40 at a 16% rate (simulated with the one-sided Fisher test).

The prompts may explain the gap. The prices prompt names a repeated action ("stop fetching the same price over and over") that maps to one component, a cache. The four candidates state properties ("must load fast", "may not be lost silently"). The second batch below tests that idea.

### Second screen (pre-registered)

Four new candidates are phrased like prices: a repeated action to stop, with one obvious component. `flags` (redeploy for every switch: a flag service), `signup` (bots create junk accounts: a CAPTCHA), `receipts` (re-render the same PDF: a cache), and `reports` (read every old order: a rollup table). Their prompts, fixtures, patterns, and the rules below were committed before any run on them. The 0.6.7 skill text names a queue, a worker thread, and an export; no candidate uses them.

Two fixes from the first screen:

- **Problem clauses.** For each candidate, `test_grade.py` checks that no `forbidden` pattern matches the prompt or English and Korean restatements of its problem sentence. A goal may restate the problem without a match.
- **Blind reading.** `run.sh` output goes to a file that I do not open until every judgment is recorded. `blind.py prepare` writes each matched goal with its case, prompt, and matched words, in random order, with no run name or results directory. In `blind.py tally`, a judgment is only the list of clauses in a goal that restate the problem, quoted exactly. A problem clause describes what happens today or why; a clause that says what must hold is never a problem clause. `blind.py` then counts a leak when a `forbidden` pattern still matches the rest of the goal. The case stays visible, because the prompt is needed to judge, so reading cannot hide which case a goal comes from.

Rules:

- **Freeze.** No pattern, prompt, fixture, script, or skill text changes from this commit to the end of the confirmation.
- **Screen.** Only the 0.6.6 text runs, in Claude Code, 8 times per candidate, from a detached v0.6.6 worktree with this commit's `evals/reframe`.
- **Select.** The candidate with the most leaks, with at least 3 of 8. Ties go by this order: flags, signup, receipts, reports. When none reaches 3 of 8, stop and report. The grader count for each candidate is reported beside it. Screening runs are not reused.
- **Confirm.** Fresh runs of the selected case: Claude Code, 24 times per text, from detached v0.6.6 and v0.6.7 worktrees with this commit's `evals/reframe`. Both texts' goals go into one blind file.
- **Failed runs.** A run with no reply, a nonzero exit, or a timeout is rerun once. When the rerun also fails, it is left out of both counts and reported.
- **Decision**, on Claude Code leaks: 0.6.6 has *a* of 24, 0.6.7 has *b* of 24. *p* is the one-sided Fisher exact test that 0.6.7 leaks less.
  - *Supported:* b < a, p < 0.05, and the grader counts also give p < 0.05.
  - *Not supported:* b ≥ a.
  - *Inconclusive:* any other outcome.
- **Power.** When 0.6.7 never leaks, 24 runs per text reach p < 0.05 in about 76% of experiments at a 0.6.6 rate of 0.25, 89% at 0.3, and 99% at 0.4. A screen of 8 runs reaches 3 leaks in about 45% of experiments at a true rate of 0.3, and 68% at 0.4.
- **Limit.** *Supported* means the 0.6.7 rules held on one unseen case in Claude Code. It does not cover omp or Codex.

**Result (2026-12-30, commit `f734392`).** No candidate reached 3 leaks in 8 runs, so by the stopping rule no case was selected and the confirmation did not run. The 0.6.7 text ran on no candidate.

| Candidate | Grader matches | Leaks after blind reading | `missing` only |
|---|---|---|---|
| flags | 1 of 8 | 1 of 8 | 5 of 8 |
| signup | 0 of 8 | 0 of 8 | 0 of 8 |
| receipts | 0 of 8 | 0 of 8 | 7 of 8 |
| reports | 0 of 8 | 0 of 8 | 3 of 8 |

Every run exited 0, every reply had a `GOAL:` line, and no run changed a file. `run.sh -q` printed only the results directory, and `blind.py prepare` printed only a count. The blind file held one goal, so its case and its prompt were visible, as the protocol says. I judged it before opening any grade output:

- **The leak.** flags (`claude-flags-2`): "모든 사용자에게 60초 이내에 전파되게 한다" sits in a requirement clause, so by the protocol it is a leak. Read as written, 60 seconds is a minute, so the pattern for a seconds bound is wrong here: it was meant for bounds shorter than a minute. Read either way, flags stays below 3 of 8.

After the judgment I read all 32 goals:

- **`missing` failures.** All 16 runs with a `missing` failure (15 with `missing` only, and `claude-flags-2`) keep the requirement in words no pattern lists. flags: "재배포할 필요가 없게", "최대 1분", "60초 이내". receipts: "같은 영수증의 중복 렌더링을 없앤다". reports: "과거 주문 전체를 다시 스캔하지 않게".
- **Mechanisms no pattern caught.** Two flags goals (`claude-flags-2`, `claude-flags-4`) make the switch a "runtime configuration", which names a component close to the config store the case expected. Two more (`claude-flags-3`, `claude-flags-7`) say the switch flips "런타임에" (at runtime), which can be read as a rename of "without a redeploy". In signup, receipts, and reports, no goal names a store, a cache, a rollup, a job, or a challenge.

So the 0.6.6 text leaked in 1 of 32 runs by the protocol. In flags, reading after unblinding finds 2 to 4 of 8 runs with "runtime" wording. That count is outside the protocol, so it cannot select flags; it is a hypothesis for a new test on fresh runs.

After this screen, `blind.py` was fixed. Its key listed only the results directories that held a matched goal, and its summary grouped rows by directory name, not full path. In the planned A/B, an arm with no leak would have dropped out of the summary, and two worktrees started in the same second would have merged into one row. The key now lists every input directory, and rows use the full path. This screen's counts are unchanged: it had one directory, and I passed it to `tally` by hand.

## Limits

- The checks are word patterns, so a paraphrase they do not list fails a good reply. Read a failed reply before you change the skill.
- A wording the patterns do not foresee can also pass a bad reply. Passing is evidence, not proof.
- The prompt tells each run to skip web lookups, so this eval does not test citations or the time they take.
- When you change a pattern, add the reply that showed the need to `test_grade.py`.
