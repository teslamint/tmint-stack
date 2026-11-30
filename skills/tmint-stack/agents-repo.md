# ~/.agents instructions and skills

Read this before you edit an instruction, rule, or skill in `~/.agents`.

- `~/.agents` is the canonical source. Edit `AGENTS.md`, then render with `scripts/render_agent_instructions.py`. Never hand-edit `CLAUDE.md` or `GEMINI.md`: the render overwrites them.
- After a rule change, sync the per-agent files (Claude Code, Codex, and the Cursor `rules.mdc` hard links). Then run the gate: `scripts/test_instruction_contracts.py`, the render with `--check`, `scripts/test_agent_rule_conflicts.sh`, `scripts/check_agent_links.py`, and `git diff --check`.
- When you adopt an external skill or repository, distill it into the existing rules or skills. Do not copy it whole.
- Report the token cost on both sides: the rule bytes removed and the skill description bytes added. Keep the global payload inside its byte band.
- Merge duplicate skill copies. Record a removed skill worth reviving in `ROADMAP.md` instead of deleting it silently.
- Register a new local skill in `agents.toml` (`path:skills/<name>`), then check it with `dotagents doctor --user`.
- Capture durable lessons with `learn`. When a skill's instructions caused an error, fix that skill during the task.
