# Refactoring

Trigger: a structural change with identical behavior (rename, extract, move, simplify, delete dead code).

1. **Capture the baseline.** Run the project's static check and the tests that cover the code. Save the output. When coverage is thin, write characterization tests that pin the current behavior and pass now. Done when you have a saved, passing baseline. Why: the baseline is the only oracle for "behavior unchanged".
2. **Plan the moves.** List the moves in order. Each move compiles and passes tests on its own and does not depend on a later move. Find every caller of each changed symbol with the language server. Done when the list exists and every caller is accounted for.
3. **Make one move at a time.** Change, then run the step 1 checks. Fix a break inside the same move. Migrate every caller and delete the old name; leave no alias. Done when the checks pass after each move.
4. **Compare with the baseline.** Rerun the step 1 checks and diff the output against the saved baseline. Done when the only differences are the intended names and locations. Any other difference is a bug: fix it or revert the move.
5. **Commit.** Use `lore-commit`; one commit per move or per coherent group of moves. Keep cleanup apart from feature changes. Done when `git log` shows the commits.
