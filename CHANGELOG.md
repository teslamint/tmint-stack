# Changelog

All notable changes to this project are recorded here. The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and versions follow [Semantic Versioning](https://semver.org/).

## [0.6.7] - 2026-12-21

### Fixed

- `reframe` let a clause keep the user's phrase and add a mechanism to it. With the 0.6.6 text, Claude Code failed the `prices` eval in 5 of 32 runs with goals such as "reuse a cached price for the same SKU instead of fetching it over and over". The trace table matched that clause to "stop fetching the same price", so step 5's check passed. Each failed reply had named a cache as an expert term, and no step kept a solution term apart from a need. Step 2 now marks a term that names a component or technique as "solution". Step 5 keeps solution terms out of the rewrite, and it requires each clause to add nothing to its original phrase. It also keeps out a property term whose name holds a mechanism ("index freshness" holds an index), a leak seen in the new `search` case. The new examples come from a domain no eval case uses. Step 5 is now a list, so each rule can be checked on its own. With the 0.6.7 text, Claude Code passed `prices` 16/16 (Fisher's exact test against 5 of 32: p ≈ 0.15, a direction, not proof). All three programs passed `search` 18/18 and webhook, logout, and audit 18/18.
- `evals/reframe` adds two cases, `search` and `audit`. Both are post-hoc: their prompts were fixed before any run, and their patterns were tuned after reading goals from both texts. `audit` allows "append-only", which names the property the user asked for. omp now loads the skill from the working tree under test; before, it loaded the installed copy. The fixture commit skips signing, which had failed one omp run.

## [0.6.6] - 2026-12-20

### Changed

- The `prices` and `logout` eval cases now fail v0.6.1, which leaks requirements into its goal. Before, only `webhook` did. `prices` forbids the mechanisms a cache brings with it (cache, TTL, expiry, invalidation, polling) and promises stronger than "within a minute". v0.6.1 now passes 1/6 instead of 4/4. The `logout` fixture now issues signed tokens the server cannot take back, and its prompt adds "securely", a vague word the goal must keep. v0.6.1 now passes 3/6 instead of 4/4: every Claude Code goal dropped "securely". The current skill passes logout 6/6 and prices 5/6. The patterns came from reading v0.6.1's output, so they are tuned to that version; the eval README records this limit.

## [0.6.5] - 2026-12-20

### Fixed

- `evals/reframe/` could pass with runs missing. `run.sh` ignored harness exit codes and discarded worker failures, and `grade.py` graded only the replies it found, so a harness that died before writing a reply left the other runs to pass. `run.sh` now records the expected runs and each harness's exit code, and `grade.py` fails any expected run with no reply, a nonzero exit code, or no changed-file record.
- The grader missed the Korean wording "수명이 길다" for "stay logged in", which failed a good logout reply in the negative control.

### Added

- CI runs `test_grade.py` and checks that `run.sh` parses.
- The eval README records the baselines: v0.6.4 passes 9/9; v0.6.1, as a negative control, fails all 4 webhook runs in Claude Code and Codex.

## [0.6.4] - 2026-12-20

### Added

- `evals/reframe/`: a local regression eval for `reframe`. `run.sh` runs the skill from the working tree on three fixed descriptions (webhook delivery, price fetching, logout) in omp, Claude Code, and Codex, then `grade.py` checks the `GOAL:` line of each reply: no forbidden mechanism or stronger promise, every stated requirement present, and no tracked file changed. `test_grade.py` pins the grader to goals from the 0.6.0 to 0.6.3 pilots. The eval calls models, so CI does not run it.

## [0.6.3] - 2026-12-19

### Fixed

- `reframe` step 5 gave "the receiver processes each event once" as its example property, which turns the user's "never twice" (at most once) into exactly once. The example now says at most once, and the step keeps a property's strength. The clause table also now checks the other direction: every requirement phrase of the original must have a clause, so the rewrite can no longer drop one. In a 0.6.2 pilot, Codex's goal dropped "reliably".

## [0.6.2] - 2026-12-19

### Fixed

- `reframe` still let the hand-off goal choose mechanisms. After 0.6.1, the goals from omp and Claude Code required an idempotency key, and Claude Code's also required exponential backoff; the user asked only to retry and never process an event twice. The rewrite now names properties, not ways to get them, and leaves out behavior the code already has. It keeps a vague word such as "reliably" as written when every expert term for it promises more, and asks about the stronger reading instead. A table traces each clause of the rewrite to the original phrase it renames; a clause with no original phrase moves to the proposals.

## [0.6.1] - 2026-12-19

### Fixed

- `reframe` kept proposals out of the rewrite only by listing them, so a pilot run in omp still put three proposals (a `webhook-id` header, a 2xx-only success rule, and a dead-letter store) into the goal it handed to the router. Router step 1 does not wait for confirmation, so those proposals would have been built as requirements. The rewrite and the hand-off goal now state only what the user asked for; a proposal enters the goal only when the user names it.

## [0.6.0] - 2026-12-19

The plugin now ships `reframe`, distilled from pstack's skill of the same name. It runs only when the user invokes it.

### Added

- `skills/reframe/SKILL.md`: separates the readings of an unclear description, gives the expert terms ranked by how much each changes what gets built, borrows terms from neighboring fields with the point where each analogy breaks, and rewrites the description with the new words. Compared with pstack's text (cursor/plugins `9e278fe`), the term count is a ceiling of 10 instead of a fixed 8 to 12; each citation quotes the sentence that uses the term; terms the user already uses get one line; internal terms cite `file:line` or say "no public source"; gaps are questions; requirements the rewrite adds are listed as proposals; and the rewrite goes to router step 1 instead of being the end of the run. `skills/reframe/LICENSE.txt` keeps pstack's MIT notice.

## [0.5.0] - 2026-12-01

The plugin now ships the three process skills the router names for judgment, verification, and plan review. They move here from `~/.agents`, so the plugin no longer depends on skills installed elsewhere for those steps.

### Added

- `skills/engineering-judgment/SKILL.md`, `skills/implementation-verification/SKILL.md`, and `skills/plan-review/SKILL.md`. The text comes from `~/.agents` commit `8f3d02c`. Each keeps its name and trigger, so other skills that name it still find it.

### Fixed

- `engineering-judgment` named reviews "self-check, another local agent, or external reviewer", the label list that 0.2.2 replaced in the router. It now uses the router's labels: self-check, same-model agent, or other model, with the reviewer's model.

## [0.4.0] - 2026-12-01

The plugin now ships `pr-review-loop`, the skill the router names for push, PR, review, and merge after the commit step. It moves here from `~/.agents`, so the plugin no longer depends on a skill installed elsewhere for that step.

### Added

- `skills/pr-review-loop/SKILL.md`: picks the review path (CodeRabbit or another available reviewer, else a local review named self-check, same-model agent, or other model), triages each finding, re-checks the latest remote head after every push, and merges only after the required review and checks pass. The text is unchanged from `~/.agents` commit `1474856`. It keeps its name and its PR trigger, so other skills that name `pr-review-loop` still find it.

## [0.3.0] - 2026-12-01

The plugin now ships `lore-commit`, the commit skill that every playbook's commit step names. It moves here from `~/.agents`, so the plugin no longer depends on a skill installed elsewhere.

### Added

- `skills/lore-commit/SKILL.md`: the commit protocol (one concern per commit, the validation gate, explicit staging, and the decision-record message with its `Assisted-by:` trailer). The text is unchanged from `~/.agents` commit `7fdfeea`. It keeps its name and its commit-request trigger, so other skills that name `lore-commit` still find it.

## [0.2.3] - 2026-12-01

No change to the skill text. This release checks real agent runs against the scratch-cleanup model.

### Added

- `fv/conform/`: six recorded `interrogate` runs (Claude Code, Codex, and omp, each with the current text and with the v0.1.3 step 2 that makes no run directory), checked with `everystate conform` against `fv/deleg/ConcurrentScratch.tla`. CI runs `fv/conform/check.sh`. In every run the agent made its own subdirectory and left the other run's live worktree alone.

## [0.2.2] - 2026-12-01

### Fixed

- A review subagent on the author's model now has its own label, "same-model agent". Before, the labels were "self-check, other local agent, or external model", and a live Codex pilot named such a review "other local agent", which hides that no other model reviewed. Each label now says what ran, and the report names the reviewer's model.

## [0.2.1] - 2026-12-01

A model check of the sections merged in 0.2.0 found two runs with no defined end. The text now ends both.

### Added

- `fv/style/`: an everystate model of the working-style sections, with 16 configs (7 mutants).

### Fixed

- With only one model available, a review now runs as a named self-check. Before, the "different model" rule left no way to review.
- A required check that still fails after two fix rounds now stops the run as BLOCKED. Before, the push, check, fix loop had no bound.

## [0.2.0] - 2026-12-01

The router absorbs the `teslamint-mode` skill, so one skill holds both the order of work and the user's working style.

### Added

- `SKILL.md` sections from `teslamint-mode`: autonomy and git, verification, the release-loop hand-off, and replies. The delegation section gains the Claude or Antigravity delegation rule and progress reports for long runs.
- `agents-repo.md`: the `~/.agents` upkeep rules, read only before an edit there.
- The skill description now also triggers on edits to `~/.agents` instructions or skills and on "work in my style".

### Removed

- The line that pointed to `teslamint-mode` as a separate skill.

## [0.1.5] - 2026-11-30

No change to the skill text. This release adds checks that keep the skill and its models in step.

### Added

- `fv/`: the everystate (TLA+) models that drove the 0.1.4 fixes, with `fv/check.sh` and expected exit codes for all 98 configs.
- `fv/citations.py` and `fv/citations.lock`: fail when a skill line that a model cites changes, moves, or goes blank.
- CI job `model-check`, which runs both checks on every push.

### Fixed

- Five model comments quoted skill text that differs from the cited line. They now quote the line exactly.

## [0.1.4] - 2026-11-30

Every agent path through the skill now reaches a defined end. A TLA+ model check with everystate found deadlocks, endless loops, and contradictory instructions in the text. The fixes below remove them, and the same models pass against the new text.

### Fixed

- Subagent retries stop after two failures with a BLOCKED report.
- `autonomous-run` stops as inconclusive on its second plateau. A gain smaller than the check's noise counts as no progress.
- `autonomous-run` stops only when every completion check of the inner playbook holds, and it commits only at the inner playbook's commit step.
- `autonomous-run` wraps only playbooks that change code.
- Every `autonomous-run` iteration, and every resume after a context reset, starts with `git status --short` and `git stash list`.
- A blocker fix stashes the open change first, so two unverified changes never coexist.
- In a subagent, `worker.md`'s "never ask the user" overrides playbook steps that ask: the subagent reports BLOCKED with the question.
- `feature.md` uses the router's exact release-loop conditions, runs interrogate before its commit step, and stops BLOCKED after two rounds that still end with a kept finding.
- Ladder rung 1 ends the run with no commit.
- The routing table has an "Anything else" row.
- The lead reruns the check from its own brief, not a command from a subagent's report.
- Slices never share a file: a lead waits for the owner, and merges every slice in a dependency cycle at once.
- Interrogate puts its copies in a per-run `mktemp -d` directory and removes only those. It lists other runs' leftover copies instead of removing them.
- The report's verdict can be done, inconclusive, BLOCKED, or handed to release-loop.

## [0.1.3] - 2026-11-30

### Added

- Plugin icon (`.claude-plugin/icon.png`).
- Marketplace description, so `claude plugin validate` passes with no warnings.

## [0.1.2] - 2026-11-30

### Added

- MIT license.

### Changed

- The README installs the plugin from the GitHub repository instead of a local path.

### Fixed

- The interrogate playbook no longer lets the agent skip the adversary step on a small diff. The agent's own checks do not replace the adversaries.

## [0.1.1] - 2026-11-30

### Fixed

- The router makes the agent load a skill before it does a playbook step that names that skill. Before this fix, agents skipped `lore-commit` and wrote the harness's default commit trailer.

## [0.1.0] - 2026-11-30

### Added

- `tmint-stack` router skill: restates the goal, picks a tier, and picks a playbook. Large or risky work goes to compound-loop `release-loop`.
- Seven playbooks: investigation, bug-fix, feature, refactoring, perf, autonomous-run, and interrogate.
- `worker.md`, the brief that every subagent reads first.
- Claude Code and Codex plugin manifests.

[0.6.7]: https://github.com/teslamint/tmint-stack/compare/v0.6.6...v0.6.7
[0.6.6]: https://github.com/teslamint/tmint-stack/compare/v0.6.5...v0.6.6
[0.6.5]: https://github.com/teslamint/tmint-stack/compare/v0.6.4...v0.6.5
[0.6.4]: https://github.com/teslamint/tmint-stack/compare/v0.6.3...v0.6.4
[0.6.3]: https://github.com/teslamint/tmint-stack/compare/v0.6.2...v0.6.3
[0.6.2]: https://github.com/teslamint/tmint-stack/compare/v0.6.1...v0.6.2
[0.6.1]: https://github.com/teslamint/tmint-stack/compare/v0.6.0...v0.6.1
[0.6.0]: https://github.com/teslamint/tmint-stack/compare/v0.5.0...v0.6.0
[0.5.0]: https://github.com/teslamint/tmint-stack/compare/v0.4.0...v0.5.0
[0.4.0]: https://github.com/teslamint/tmint-stack/compare/v0.3.0...v0.4.0
[0.3.0]: https://github.com/teslamint/tmint-stack/compare/v0.2.3...v0.3.0
[0.2.3]: https://github.com/teslamint/tmint-stack/compare/v0.2.2...v0.2.3
[0.2.2]: https://github.com/teslamint/tmint-stack/compare/v0.2.1...v0.2.2
[0.2.1]: https://github.com/teslamint/tmint-stack/compare/v0.2.0...v0.2.1
[0.2.0]: https://github.com/teslamint/tmint-stack/compare/v0.1.5...v0.2.0
[0.1.5]: https://github.com/teslamint/tmint-stack/compare/v0.1.4...v0.1.5
[0.1.4]: https://github.com/teslamint/tmint-stack/compare/v0.1.3...v0.1.4
[0.1.3]: https://github.com/teslamint/tmint-stack/compare/v0.1.2...v0.1.3
[0.1.2]: https://github.com/teslamint/tmint-stack/releases/tag/v0.1.2
[0.1.1]: https://github.com/teslamint/tmint-stack/commit/23c26f0
[0.1.0]: https://github.com/teslamint/tmint-stack/commit/0ad796e
