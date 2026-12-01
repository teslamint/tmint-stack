# tmint-stack

A small software factory for coding agents. It is modeled on [pstack](https://github.com/cursor/plugins/tree/main/pstack), but it has three skills instead of 54.

- `skills/tmint-stack/SKILL.md` is the router. It restates the goal, picks a tier, and picks a playbook.
- `skills/tmint-stack/playbooks/` has seven playbooks: investigation, bug-fix, feature, refactoring, perf, autonomous-run, and interrogate.
- `skills/tmint-stack/worker.md` is the brief that every subagent reads first.
- `skills/tmint-stack/agents-repo.md` holds the upkeep rules for `~/.agents` instructions and skills. The router points to it only for those edits.
- `skills/lore-commit/SKILL.md` is the commit protocol: split work into one concern per commit, run the validation gate, and write each message as a decision record with an `Assisted-by:` trailer. It loads on its own for any commit request, and the playbooks' commit steps name it.
- `skills/pr-review-loop/SKILL.md` carries a committed change through push, PR, review, and merge. It picks the review path, names the reviewer's model, triages findings, and finishes only when the latest remote head has the required review and checks. The router's "Autonomy and git" section names it.

The router also holds the user's working style: autonomy and git, verification, the release-loop hand-off, and reply format. It replaces the former `teslamint-mode` skill.

The router and playbooks do not repeat discipline that other skills already hold. They call these skills by name: `tdd`, `debugging`, `eval-driven-development`, and `orchestration`, plus `lore-commit` and `pr-review-loop` from this plugin. Large or risky work goes to compound-loop `release-loop`. Without those skills installed, the playbooks still work, but the named steps lose their detail.

## Install

Claude Code (the user runs these in a terminal):

```bash
claude plugin marketplace add teslamint/tmint-stack
claude plugin install tmint-stack@tmint-stack
```

Claude Code lists the plugin's commit skill as `tmint-stack:lore-commit`. When a user-level skill named `commit` is also installed, Claude Code chose that one for a plain commit request in pilot runs. To make it use `lore-commit`, link the skill into the user skills directory:

```bash
git clone https://github.com/teslamint/tmint-stack ~/workspace/tmint-stack
ln -s ~/workspace/tmint-stack/skills/lore-commit ~/.claude/skills/lore-commit
```

Codex:

```bash
codex plugin marketplace add teslamint/tmint-stack
codex plugin add tmint-stack@tmint-stack
```

omp does not load this plugin from the Claude Code plugin cache, so clone the repository and link the three skill folders into omp's user skills directory:

```bash
git clone https://github.com/teslamint/tmint-stack ~/workspace/tmint-stack
ln -s ~/workspace/tmint-stack/skills/tmint-stack ~/.omp/agent/skills/tmint-stack
ln -s ~/workspace/tmint-stack/skills/lore-commit ~/.omp/agent/skills/lore-commit
ln -s ~/workspace/tmint-stack/skills/pr-review-loop ~/.omp/agent/skills/pr-review-loop
```

Invoke it as `/tmint-stack:tmint-stack` (Claude Code), `$tmint-stack` (Codex), or `/skill:tmint-stack` (omp), followed by the task.

## Change a playbook

Edit the file in `playbooks/`. Each step ends with a "Done when" sentence; keep that pattern, because the agent uses it to decide when to move on. To add a playbook, add one row to the routing table in `SKILL.md`.
