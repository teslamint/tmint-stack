# Autonomous run

Trigger: the user steps away or says "run until done". This file wraps another playbook; it does not replace it.

1. **Write the exit predicate.** State done as a check a script can decide, for example "done when `pytest tests/migration` passes and `rg 'old_api' src` prints nothing". A vague goal ("make it better") goes back to the user before the run starts. Done when the predicate and its command are in the reply.
2. **Write the run log.** Create `.tmint-stack/run.md` in the repository root and add `.tmint-stack/` to `.git/info/exclude`, so the log never enters a commit. Write the goal, the predicate, the inner playbook, and an empty table: iteration, change, check result, kept or reverted. Done when the file exists and `git status --short` does not list it. Why: the user reads this file when they come back, and you read it after a context reset.
3. **Loop.** Each iteration: make the smallest change the evidence supports, run the check, commit with `lore-commit` if the change moved toward the predicate, revert it if not, and add a row to the log. Never make two unverified changes in a row. Done for one iteration when its log row exists.
4. **Fix blockers on the way.** A broken test, a flaky check, or a nearby bug that blocks the predicate gets fixed in its own commit. A problem that does not block the predicate goes into the log as a one-line note. Done when the blocker no longer blocks.
5. **Change approach on a plateau.** After three iterations with no progress, stop and write in the log why the approach is stuck. Try a different split, a different order, or run `interrogate.md` against your own assumptions. Done when the next iteration uses a different approach.
6. **Stop.** Stop when the predicate passes, or when only the user can unblock it (credentials, an unclear requirement, an external service that is down). Run the predicate command once more. Done when its output is in the log.

The report gives the predicate result, the number of iterations, the side fixes, and the path to the log.
