# Bug fix

Trigger: a reported symptom or failing behavior. Use the `debugging` skill for the cause search and `tdd` for the fix.

1. **Reproduce it yourself.** Hit the bug with a test, a command, or the real surface. Ask the user only after your own attempts fail, and list what you tried. Done when you have a command that shows the wrong output. Why: a bug you cannot trigger is a fix you cannot prove.
2. **Find the root cause.** Write two or three hypotheses. For each, collect runtime evidence that confirms or eliminates it. Find every caller of the function you plan to change. Done when one hypothesis survives and you can state the causal chain from cause to symptom. If none survives, your model of the code is wrong; reread the code.
3. **Write the failing test.** Turn the reproduction into a regression test and watch it fail for the reason in step 2. Done when the test fails with the expected message.
4. **Fix at the shared point.** Make the smallest change that removes the cause. One guard in the shared function beats a guard in each caller. Delegate only when the fix is large and mechanical. Done when the test from step 3 passes.
5. **Verify on the same surface.** Rerun the step 1 command and the test files of the changed code and its callers. Done when the symptom is gone and those tests pass.
6. **Commit.** Use `lore-commit`. Commit the failing test before the fix when the repository accepts red commits; otherwise one commit with the test and the fix. Done when `git log -1` shows the commit.

Every shipped line traces to the evidence in step 2. A line added because it "might help" gets deleted.
