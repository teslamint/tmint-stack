# Feature

Trigger: new or changed behavior, small or medium in size. A task that changes a public contract, schema, or data model, carries security or data-loss risk, spans several subsystems and needs a written spec, or ends in a deployment goes to `release-loop` instead (router step 2).

1. **Map the subsystem.** Read every module the feature touches and one similar existing feature. Done when you can name the files to change and the pattern to copy.
2. **Name the data shape.** Write the types or data structures first, then the functions. Flag any choice that is hard to reverse (storage format, auth, public API name) with its reason. Done when the shape and the flagged choices are in the reply.
3. **Define done.** Write the user-visible behavior that proves the feature works and the command that checks it. For an LLM or prompt feature, use `eval-driven-development` and define the eval first. Done when the check exists as a command or a failing test.
4. **Split the work.** List the blocking first steps, the independent slices, and the files each slice writes. For three or more independent slices, use the orchestration skill for fan-out. Done when no two slices write the same file.
5. **Build.** Follow `tdd`. Delegate slices per the router's delegation rules, or do them yourself when they are small. Done when each slice's check passes.
6. **Review every diff.** Read each diff against step 2 and the ladder. Remove abstractions the task did not ask for. Done when each diff matches the design and nothing is unrequested.
7. **Verify on the real surface.** Run the step 3 check. For UI, use a browser or screenshot; for a CLI, run the program. Done when the observed output matches step 3.
8. **Commit.** Use `lore-commit`; one commit per logical change, each one passing its tests. Done when `git log` shows the commits.

When the design choice was contested in step 2, run `interrogate.md` after step 7 and before step 8. A kept finding sends the work back to step 5; commit only when interrogate reports no verified findings. After two rounds that still end with a kept finding, stop and report BLOCKED with the findings.
