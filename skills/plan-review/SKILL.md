---
name: plan-review
description: Review an existing software implementation plan against the repository and requested outcome, then revise an authorized plan document when needed. Use for plan review or plan feedback; not for creating a plan from scratch or executing a PR review loop.
---

# Plan review

Review the proposed plan as a claim about the current project. Use `engineering-judgment` as a decision lens when available. `create-plan` owns a new read-only plan; this skill checks an existing one. Do not turn review into implementation, a commit, or external publication without task authorization.

## Establish the baseline

Read the plan, user decisions, current repository instructions, relevant code and tests, data paths, contracts, and recent history. Check whether newer review feedback or project changes supersede a plan assumption. Keep the investigation proportional to the proposed change. Separate facts, unresolved choices, and proposed work.

## Find actionable gaps

For each material plan claim, ask whether the intended result follows from the proposed steps in the actual architecture and still serves the user-approved goal. Surface contradictions, omitted consumers or migrations, dependencies, rollback or compatibility concerns when relevant, and choices that materially change the result. Do not promote a test, reviewer suggestion, or one project's policy into a requirement without checking the contract and owner.

Check that acceptance criteria can be falsified in the intended artifact or environment. Name the decisive check and the boundary of what it proves: E2E for a cross-component journey, focused integration or fault injection for relevant failure paths, or a deterministic contract check where suitable. None is a universal gate; avoid exhaustive test inventories for small changes. Preserve explicit user choices. Ask only for a choice that cannot be resolved from the task and whose answer changes scope, compatibility, cost, or safety.

## Resolve and verify

If editing the plan is authorized, trace each warranted finding to a specific document change. For a rejected finding, record the concrete reason where useful. Read the full affected sections after editing, check internal references and consistency with the repo, and confirm every requested correction landed. Report unresolved choices and why they block implementation readiness. If no edit is authorized, return prioritized findings with locations and evidence. Do not call a local second-agent check an external review.
