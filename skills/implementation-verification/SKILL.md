---
name: implementation-verification
description: Verify a completed software change against named requirements and actual artifacts, including regressions, migrations, outputs, or runtime behavior when relevant. Use when implementation completion needs evidence; not for the PR review loop, commits, or deployment.
---

# Implementation verification

Verify the current change, not a planned or stale state. Use `engineering-judgment` as a decision lens when available. `verify` provides general checks; this skill maps a completed implementation to its concrete requirements. `pr-review-loop` owns external PR review and latest remote head checks; `lore-commit` owns commit validation.

## Map claims to checks

Read the original approved goal, accepted decisions, relevant contract or plan, current diff, surrounding code, and repository test commands. Check both specification-to-code alignment and whether that aligned result satisfies the original goal. Identify each consequential claim and its observable artifact: behavior, persisted data, migration, generated output, document, UI, or deployed state. Choose a direct check that would fail if that claim were false. A green generic suite does not prove a named field, boundary, or data path was fixed.

## Run proportionate verification

Use repo-local tests and direct inspection first. Add targeted regression coverage when a lasting defect is otherwise untested and the task includes code changes. Choose E2E for a cross-component user journey, focused integration or fault injection for relevant failure paths, and deterministic contract or formal checks where appropriate; none is mandatory for every change. Use live checks only when authorized and needed. Keep test artifacts isolated; do not alter production data or publish results merely to verify. Inspect output and changed lines after checks, including failure cases and unchanged affected consumers. If an expected check cannot run, record the exact reason rather than substituting an unrelated pass.

## Decide what is proven

For every material claim, state the check, result, current commit or worktree state, and limit. Distinguish tests run, passed, failed, and unrun; code implementation from behavior observed in the target environment; and local work from remote or deployed state. Re-run checks made stale by subsequent edits. Name the reviewer and its independence if review contributed evidence. Report a failed or unverified requirement as such, with the smallest concrete next action. Verification alone authorizes no commit, push, PR comment, merge, or deploy.
