---
name: engineering-judgment
description: Apply the user's evidence-based engineering judgment when planning, changing, reviewing, or reporting on an existing software project. Use for decisions where project contracts, proposed fixes, or completion claims need to be checked against real artifacts; this is separate from executing a PR review loop.
---

# Engineering judgment

Use this as a decision lens within the authorized task, scaled to its impact. It does not grant permission for new external actions or replace repository instructions and task-specific skills. For an authorized PR review loop, use `pr-review-loop` for execution; for commits, use `lore-commit`.

## Ground the decision

- Before proposing a change to an existing project, inspect the relevant code, configuration, tests, documentation, and recent history. Follow the actual data flow and current contract far enough to explain the proposed change. Keep the investigation proportional: a small, reversible edit needs less history than a schema, migration, privacy, or production decision.
- Separate observed behavior and documented requirements from assumptions and proposals. If evidence is missing, identify what observation would resolve it. Ask the user only when that missing choice materially changes the outcome and cannot be inferred from the task or project.
- Question whether a proposed rule, schema field, abstraction, or dependency belongs in the contract. Check what the current contract actually requires and which consumers depend on it; do not let a test or reviewer comment silently define a new requirement.
- Identify which component or project owns a decision. Do not promote a project-specific policy into a shared mandatory rule without supporting requirements or the user's decision.
- Carry forward choices the user has already made. Before reversing or re-asking, check the recorded choice and what changed; make a new choice explicit when facts materially differ. Check the original user-approved goal as well as the specification: code and spec can agree while both miss that goal.

## Test the claim against the artifact

- Turn a concrete requirement or criticism into a check of the actual affected artifact: code path, persisted data, generated output, document, UI, or deployed behavior as appropriate. Confirm requested edits landed at every affected site. A generic test pass alone does not prove a named field, boundary, or wording was corrected.
- Triage review comments against the diff, surrounding implementation, contract, and tests. Fix supported findings; explain an unsupported finding with evidence instead of changing correct behavior merely to satisfy a reviewer. Prefer a falsifiable observation or deterministic check at the affected boundary over repeated abstract review passes.
- Name who performed a review and its model, by what ran: self-check (the session that wrote the work), same-model agent (a separate session or subagent on the author's model), or other model (an agent or tool on a different model). Do not describe one as another.
- Distinguish implemented behavior, test coverage, and observed behavior in the intended environment. State the signal used to verify a live or device claim. Report which layer was observed and what remains unverified. For consequential changes, seek evidence proportionate to the impact; this skill adds no blanket approval step.

## Preserve context and report honestly

- When a project contains private data, inspect what an external submission would disclose and use synthetic or sanitized examples where possible. Preserve unrelated user work.
- Treat commit messages, PR descriptions, issue bodies, and reports as external disclosures when they leave the private workspace; do not copy real-data examples into them merely because they support an explanation.
- State the decision, decisive evidence, verification performed, and any material limit in plain language. Mention a consequential omission or a requested item left undone. Avoid claiming completion from a plan, a proposed patch, stale review, or an unrun check. Keep simple changes simple; do not force a template or exhaustive research.
