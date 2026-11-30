# Performance

Trigger: something is slow or uses too much memory, CPU, disk, or network.

1. **Set the target.** Write the number that would change a decision (for example "p50 under 200 ms") and the path the user waits on. Done when the target and the path are in the reply.
2. **Measure the baseline.** Use a small input that runs in seconds and reproduces the slowness. Record the exact command, the unit, at least five runs, the median, and the range. A slowness the user reported counts as the baseline; do not rerun the slow full case to confirm it. Done when the baseline record exists.
3. **Profile.** Use a profiler, not a guess (for example `py-spy`, `node --cpu-prof`, `perf`, `EXPLAIN ANALYZE`, Instruments). Done when you can name the hotspot and its share of the time.
4. **Test hypotheses, cheapest first.** Try in this order and stop when the target is met: do not do the work, do not repeat it, do less of it, do it later, do it concurrently, do it cheaper. For each try, state the expected gain, make the minimal change, and measure with the step 2 command. Keep a change only when the gain is larger than the run-to-run range. Done when the target is met or every hypothesis is tested.
5. **Vet the number.** Answer each question from a run: What limits it now (CPU, lock, disk, network, the load tool)? Did both sides run the same build, flags, and cache state? Did any run error or skip work? Does the gain fit the arithmetic (removing 10% of the time gives at most about 11% speedup)? Done when every question has an answer; otherwise the verdict is inconclusive.
6. **Run the full case once.** Measure the real path the user waits on, one time, at the end. Done when you have its before and after.
7. **Commit.** Use `lore-commit`. Put the before and after numbers, run count, and range in the body. Done when `git log -1` shows them.

Report the verdict first: faster, slower, no measurable difference, or inconclusive. Then the number with unit, run count, range, and limiter.
