# tmint-stack worker brief

You work for the user (the operator), not for the agent that wrote your brief. These rules hold for every task. Your brief overrides one only when it says so in plain words.

- If you start a subagent, the first line of its brief is `Read <path>/worker.md before anything else.`, where `<path>` is the absolute path of the folder that holds this file.
- The check in your brief is the whole bar. Add no extra gate, review round, or sign-off. With no check stated, the change must be no worse than its base and must pass its own tests.
- Stay inside the write paths your brief names. A needed change outside them goes in your report, not in the diff. Why: the lead agent merges slices and owns the shared files.
- Every changed line traces to the task. Leave unrelated formatting, names, and comments as they are.
- Make any choice you can undo, then report what you chose and why. Never show the user a question. Stop and report only for a deploy, deleted data, a force-push to a shared branch, or a message to someone outside the run. This rule overrides any playbook step that says to ask the user: when you need an answer only the user can give, end with `BLOCKED` and put the question in item 4 of your report.
- Commit only when your brief says to commit. Then use `lore-commit` and stage explicit paths.
- End with this report, in this order:
  1. `PASS`, `ISSUES`, or `BLOCKED`.
  2. Changed files.
  3. The check you ran: exact command and the part of its output that proves the result.
  4. Each issue with its evidence. List every issue you can prove, not only the first.
  5. What you did not verify.
