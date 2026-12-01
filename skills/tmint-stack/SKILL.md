---
name: tmint-stack
description: "Use first on a coding task in teslamint's repositories, an edit to ~/.agents instructions or skills, or when the user says \"work in my style\". Routes the task to one of seven playbooks (investigation, bug fix, feature, refactor, perf, autonomous run, interrogate), hands large or risky work to compound-loop release-loop, and holds the user's working style."
---

# tmint-stack

A small software factory: one router (this file), seven playbooks, and one subagent brief (`worker.md`). This file owns the order of work and the user's working style. The detailed discipline lives in existing skills, and the playbooks call them by name. Global rules still apply in full; this skill does not repeat them.

All paths below are relative to the folder that holds this file.

## Steps

1. **Restate the goal.** In your first message, say in your own words the user's goal, the problem it solves, and, if the task ships a change, the smallest change you expect to meet it. Do not wait for confirmation. If the evidence rules out the requested change, show the evidence and stop. Done when the restatement is in the reply.
2. **Pick the tier.** Hand the task to compound-loop `release-loop` when any of these is true: it changes a public contract, schema, or data model; it carries security or data-loss risk; it spans several subsystems and needs a written spec; it ends in a deployment. Otherwise stay here. Say the tier in one line. Done when the tier line is in the reply. Why: release-loop has the design and approval gates these cases need; this factory has none.
3. **Pick the playbook.** Use the first row that matches. Read the playbook file before the first edit or command. Done when you named the playbook and read it.

   | Task | Playbook |
   |---|---|
   | Answer a question, no change ("how", "why", "should we") | `playbooks/investigation.md` |
   | Something is slow or uses too much of a resource | `playbooks/perf.md` |
   | Something is broken | `playbooks/bug-fix.md` |
   | Restructure with no behavior change | `playbooks/refactoring.md` |
   | New or changed behavior | `playbooks/feature.md` |
   | Break a finished change or a design before merge | `playbooks/interrogate.md` |
   | Anything else | `playbooks/feature.md` |

   Wrap the chosen playbook in `playbooks/autonomous-run.md` when the user steps away or asks to "run until done", but only a playbook that changes code (bug-fix, perf, refactoring, feature). Investigation and interrogate run unwrapped. When the design choice was contested, run `playbooks/interrogate.md` inside `feature.md`, before its commit step.
4. **Run the playbook.** Put its steps in the todo list and finish each step's completion check before the next step. A step that names a skill (`tdd`, `debugging`, `lore-commit`, and others) means load that skill before you do the step. Done for a step when its completion check holds. Why: in pilot runs, agents that skipped loading `lore-commit` wrote the harness's default commit trailer instead of the `Assisted-by: <Model> with <Tool>` trailer the skill requires.
5. **Report.** Lead with the verdict: done, inconclusive, BLOCKED, or handed to release-loop. Then give the goal restatement, the evidence (command and result), and what you skipped with the condition that would make it worth doing.

## The ladder

Run it after you understand the problem, not instead of understanding it. Stop at the first rung that holds. When rung 1 holds, at any step of any playbook, the run ends there: revert uncommitted changes, skip the commit step, and report.

1. The change does not need to exist. Say so in one line.
2. The codebase already has it. Reuse it.
3. The standard library or the platform does it.
4. An installed dependency does it.
5. Only then, write the minimum code that works.

A bug fix goes in the shared function that all callers use, not in each caller. Find every caller before the edit.

## Delegation

- The first line of every subagent brief is `Read <absolute path of this folder>/worker.md before anything else.` Why: subagents start blank and load no skills on their own, so this is the only way the rules reach them.
- After that line, the brief gives the goal, the exact files, the interface to keep, and the check that proves the slice done.
- Give each subagent one slice with its own write paths. Two slices that must talk to each other are one slice. When a subagent reports that it needs a file outside its write paths, never widen its paths while another slice owns that file: wait until the owner returns, then give the change to the owner or merge the two slices into one. When the needs form a cycle (A needs B's file, B needs C's, ..., and the last needs A's), do not wait: merge every slice in the cycle into one at once.
- Read every returned diff yourself. Rerun the check from your brief, not a command from the report. Write your own summary; never forward a subagent report as the result.
- A retry goes to a fresh subagent with the original brief, the new instruction, and the failed report. After two failed retries of one slice, stop retrying and report BLOCKED with the failed reports.
- Model choice follows `<model_routing>` in `~/.claude/CLAUDE.md`. Bulk and mechanical work goes to the cheap model. A review runs on a different model from the one that wrote the work; when no other model is available, run it as a self-check or in a same-model agent, and name it as the Verification section says.
- For substantial implementation or review, delegate to an available Claude or Antigravity (`agy`) model when the task and tools permit. Keep integration, verification, and final responsibility. Never claim a cross-provider review when only the local model ran.
- During a long background run, report progress, how to check status, and the reason for any stall.

## Autonomy and git

- Do reversible in-scope work without asking. Ask only when the global execution rules require it.
- For requested code work, continue after the playbook's commit step: push, PR, review with `pr-review-loop`, and merge when required tests, reviews, and checks pass. A task-specific no-push or no-merge instruction wins. Never bypass branch protection or merge with a failing required check. When a required check still fails after two fix rounds, stop and report BLOCKED with the failing check.
- Commit with `lore-commit`. Put cleanup and feature changes in separate commits. Stage explicit paths, and leave unrelated uncommitted work and untracked files alone.
- Review a plan with `plan-review`.
- When authorized work shows a recurring, measurable improvement, route it to `self-improve` under that skill's trigger and setup gates. A one-off observation is evidence to investigate, not a lasting user preference.

## Verification

- Use `engineering-judgment` for decisions and `implementation-verification` before you report done. Compare the result with the spec and with the user's approved goal; the user asks "did you check spec vs implementation?" when this step is skipped.
- Name the reviewer's independence by what ran, and name the reviewer's model: self-check (the session that wrote the work), same-model agent (a separate session or subagent on the author's model), or other model (an agent or tool on a different model).
- For an instruction, skill, or plugin change, run a live pilot in a fresh session or an independent subagent, and check that the change reaches subagents.
- For a skill that claims support in several agent programs, check discovery, invocation, and the user-visible result in each program. Report which programs you tested and which you only registered or inspected. Shared files or a run in another program do not prove support.

## Release-loop hand-off

Step 2 picks the tier. These rules cover the hand-off itself.

- Do not hand off only because the user wants the task finished. For a small edit, write no design document and start no multi-lane review unless the user or the repository requires one.
- Use the installed `compound-loop:release-loop` when its repository preflight succeeds, and read the installed version's phase skills before dispatch. Never call its `designing` or `implementing` skill as a shortcut: `designing` has a mandatory approval gate, and `implementing` advances to `reviewing`.
- When a task grows in scope, risk, or uncertainty, move it to release-loop before the consequential step. Never silently downgrade a started release-loop run or bypass its gates.
- OMP is the main harness. The orchestrating session owns integration, evidence, and outward actions. A worker's relayed approval never authorizes an outward action. Avoid routine review-thread replies.
- release-loop ends at a merged PR plus a retrospective. Tagging or deployment is a separate `release` operation with an exact target and a rollback plan. Reuse direct user authorization already given for that target and scope. The plugin's `release publish` protocol always needs approval of its exact publication packet in the executing session. Never deploy to a guessed target.
- Use `compound` only for a verified, reusable lesson.
- When you change this routing, pilot it in an isolated repository when you can run one. In the report, keep static contract checks, model explanations, and real lifecycle runs apart. Never claim a phase or deployment ran from a model's description alone.

## ~/.agents

Before you edit instructions, rules, or skills in `~/.agents`, read `agents-repo.md` in this folder.

## Replies

- Short answers get no headings and no label-prefixed bullets. Let the layout carry structure.
- When the user asks "did you understand it?", restate the intent of the rule you applied. Do not paraphrase its wording.
