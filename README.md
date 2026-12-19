# tmint-stack

A small software factory for coding agents. It is modeled on [pstack](https://github.com/cursor/plugins/tree/main/pstack), but it has seven skills instead of 54.

- `skills/tmint-stack/SKILL.md` is the router. It restates the goal, picks a tier, and picks a playbook.
- `skills/tmint-stack/playbooks/` has seven playbooks: investigation, bug-fix, feature, refactoring, perf, autonomous-run, and interrogate.
- `skills/tmint-stack/worker.md` is the brief that every subagent reads first.
- `skills/tmint-stack/agents-repo.md` holds the upkeep rules for `~/.agents` instructions and skills. The router points to it only for those edits.
- `skills/lore-commit/SKILL.md` is the commit protocol: split work into one concern per commit, run the validation gate, and write each message as a decision record with an `Assisted-by:` trailer. It loads on its own for any commit request, and the playbooks' commit steps name it.
- `skills/pr-review-loop/SKILL.md` carries a committed change through push, PR, review, and merge. It picks the review path, names the reviewer's model, triages findings, and finishes only when the latest remote head has the required review and checks. The router's "Autonomy and git" section names it.
- `skills/engineering-judgment/SKILL.md` is the decision lens: ground a change in the real code and contract, test each claim against the artifact, and report what was observed. The router's "Verification" section names it.
- `skills/implementation-verification/SKILL.md` maps a finished change to its requirements and runs the check that would fail if each claim were false. The router names it for the check before "done".
- `skills/plan-review/SKILL.md` reviews an existing plan against the repository and the user's goal. The router's "Autonomy and git" section names it.
- `skills/reframe/SKILL.md` teaches the expert words for what the user is building and rewrites their description with them. The rewrite keeps only what the user asked for, each clause traced to the phrase it renames; every requirement or mechanism the new words bring with them is listed apart as a proposal. It changes no file and runs only when the user invokes it: `/tmint-stack:reframe` (Claude Code), `$tmint-stack:reframe` (Codex), or `/skill:reframe` (omp). In Codex, use the plugin name: oh-my-claudecode also ships a `reframe` skill, and a plain `$reframe` loaded that one in a pilot run. It is adapted from pstack's `reframe` under the MIT license in `skills/reframe/LICENSE.txt`.

The router also holds the user's working style: autonomy and git, verification, the release-loop hand-off, and reply format. It replaces the former `teslamint-mode` skill.

The router and playbooks do not repeat discipline that other skills already hold. They call these skills by name: `tdd`, `debugging`, `eval-driven-development`, and `orchestration`, plus the five process skills from this plugin. Large or risky work goes to compound-loop `release-loop`. Without those skills installed, the playbooks still work, but the named steps lose their detail.

## Install

Claude Code (the user runs these in a terminal):

```bash
claude plugin marketplace add teslamint/tmint-stack
claude plugin install tmint-stack@tmint-stack
```

Claude Code lists the plugin's skills under the plugin name, for example `tmint-stack:lore-commit`. When a user-level skill with an overlapping trigger is also installed, Claude Code may choose that one: in pilot runs it chose a user-level `commit` skill over `lore-commit` for a plain commit request. To keep the plain names, link the process skills into the user skills directory:

```bash
git clone https://github.com/teslamint/tmint-stack ~/workspace/tmint-stack
for s in lore-commit pr-review-loop engineering-judgment implementation-verification plan-review; do
  ln -s ~/workspace/tmint-stack/skills/$s ~/.claude/skills/$s
done
```

Codex:

```bash
codex plugin marketplace add teslamint/tmint-stack
codex plugin add tmint-stack@tmint-stack
```

omp does not load this plugin from the Claude Code plugin cache, so clone the repository and link each skill folder into omp's user skills directory:

```bash
git clone https://github.com/teslamint/tmint-stack ~/workspace/tmint-stack
for s in tmint-stack lore-commit pr-review-loop engineering-judgment implementation-verification plan-review reframe; do
  ln -s ~/workspace/tmint-stack/skills/$s ~/.omp/agent/skills/$s
done
```

Invoke it as `/tmint-stack:tmint-stack` (Claude Code), `$tmint-stack` (Codex), or `/skill:tmint-stack` (omp), followed by the task.

## Change a playbook

Edit the file in `playbooks/`. Each step ends with a "Done when" sentence; keep that pattern, because the agent uses it to decide when to move on. To add a playbook, add one row to the routing table in `SKILL.md`.

## Change reframe

Before and after an edit to `skills/reframe/SKILL.md`, run `evals/reframe/run.sh`. It runs reframe on fixed descriptions in omp, Claude Code, and Codex and checks that each hand-off goal keeps every requirement the user stated, names no mechanism they did not choose, and promises no more than they did. Each run calls a model, so CI does not run it; see `evals/reframe/README.md`.
