---
name: pr-review-loop
description: Use when requested code delivery reaches PR creation or review, or the user asks for a PR. Review and revise the latest head, verify required gates, and merge when the task and repository permit.
---

# PR review loop

Use this skill when requested code delivery reaches PR creation or the user asks to carry a PR through review. OMP or the active orchestrator owns waiting and resumption; this skill supplies decisions and evidence. The requested-code workflow covers routine commit, push, PR, review, and merge after required gates; this skill alone grants no authority outside that workflow. Task restrictions, repository protection, and tool or formal action-time approval still apply. Deployment is separate.

## Establish the run

Inspect the actual repository, branch, worktree, remote, instructions, PR and review history. Keep user changes and signing intact. Identify the requested completion criterion: a formal `APPROVED` review, a named bot's clean or no-actionable verdict, or another explicit condition. Do not substitute CI or local review for external approval. Record the PR number and current remote head SHA; on resumption, reread remote state before acting. If a create, comment, review request, or push has an uncertain outcome, check whether it landed before retrying.

Before creating a PR, use `lore-commit` for any commit: load its current instructions and follow its inventory, validation, explicit staging, message, and verification procedure. If unavailable, stop before committing and report that dependency. Choose labels from the repository's real label set and apply only those that fit the change. Do not create a duplicate PR or add repeat comments or labels.

## Select a review path

Inspect repository configuration, PR checks, installed apps or bot activity, and prior review records. A config file or mention of CodeRabbit alone does not prove it runs on this repository or PR. Within the requested-code workflow, use CodeRabbit if current evidence shows it is available. Otherwise use an existing, authorized reviewer or review bot. If none is available, perform a **local review**, preferably by a separate agent on a different model, and name what ran and its model: self-check (the session that wrote the change), same-model agent (a separate session or subagent on the author's model), or other model. Do not call a same-model agent independent. Do not invite a human reviewer, install or activate a bot, or contact another external agent without task authorization. If the requested external approval cannot be obtained, report the blocker and retain the original criterion.

Use the review mechanism's documented request method and current PR state. Prefer verified automatic review on push when supported; do not add a trigger comment for a review already queued or running. A pending check, queued review, or rate limit is a wait condition, not a reason to spam requests. Respect its retry advice and backoff. Re-request only when needed for a new head and supported by the mechanism; minimize and deduplicate trigger comments, and confirm that the request was accepted. If a review mechanism is unavailable, state the evidence and the fallback used.

## Triage and revise

For every new review thread or finding, inspect the exact diff, surrounding code, history, relevant tests, repository contract, and original user-approved goal. Seek a reproduction or deterministic check when the claim is testable. Classify it as warranted, already resolved, false positive, or needing context. Avoid routine fixed, addressed, or completion replies after a fix because each thread comment sends email. Comment only when an exceptional explanation is necessary, such as false-positive evidence, clarification or a decision needed from the reviewer, or an explicit reviewer or user request; keep it concise and avoid duplicates. Do not change correct code solely to silence a bot or prolong speculative review rounds. Implement warranted fixes with focused regression coverage when practical. Verify the change actually landed and did not undo unrelated work.

Apply `lore-commit` again for each revision commit. Push within the requested-code workflow unless the task restricts it; respect tool and repository gates. After every push, capture the new **remote** head SHA, rerun relevant repo-local validation, and inspect CI/checks for that head. Treat earlier approvals, clean verdicts, and test results as stale for completion until their applicability to the new head is established. Reopen the review loop for the new head.

## Finish or pause

Finish only when the requested review criterion is evidenced on the latest remote head, actionable threads are addressed, required local validation passes, and applicable required CI for that head passes. If no CI exists or applies, record the evidence and mark CI not applicable; expected CI that never ran remains a blocker. A bot comment saying “looks good” is not a formal GitHub `APPROVED` event. If a mechanism never issues formal approvals, report its actual verdict and the unmet approval criterion. When the task and repository permit, merge the latest reviewed head after required tests, reviews, and checks pass; verify the resulting merge. Stop for a required action-time approval, failed or missing gate, conflict, denied access, unknown target, unsafe or serious consequence. Report PR link, head SHA, reviewer and verdict, thread disposition, tests and CI, merge result, and any remaining blocker. Do not deploy without separate authorization.
