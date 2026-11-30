---
name: tmint-stack
description: "Use first on a coding task in teslamint's repositories. Routes the task to one of seven playbooks (investigation, bug fix, feature, refactor, perf, autonomous run, interrogate) and hands large or risky work to compound-loop release-loop."
---

# tmint-stack

A small software factory: one router (this file), seven playbooks, and one subagent brief (`worker.md`). This file owns the order of work. The detailed discipline lives in existing skills, and the playbooks call them by name. Global rules and `teslamint-mode` still apply in full; this skill does not repeat them.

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
- Model choice follows the user's model routing table. A review runs on a different model from the one that wrote the work.
