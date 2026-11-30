# Changelog

All notable changes to this project are recorded here. The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and versions follow [Semantic Versioning](https://semver.org/).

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

[0.1.3]: https://github.com/teslamint/tmint-stack/compare/v0.1.2...v0.1.3
[0.1.2]: https://github.com/teslamint/tmint-stack/releases/tag/v0.1.2
[0.1.1]: https://github.com/teslamint/tmint-stack/commit/23c26f0
[0.1.0]: https://github.com/teslamint/tmint-stack/commit/0ad796e
