# Investigation

Trigger: a question about how or why code works, or a choice between options. No edits, no commit, no PR.

1. **Trace the real flow.** Start at the entry point and follow calls until the answer is complete. Use the language server for definitions and references. For an external API or spec, read the primary source. Done when every claim you plan to make points to a `file:line` or a source URL.
2. **Check runtime behavior when the code is ambiguous.** Run a read-only command (a test, a query, a `--help`) that settles the question. Done when the ambiguity is settled or listed as unknown.
3. **Write the answer.** For a "how" question: overview, key concepts, the flow step by step with `file:line`, and gotchas. For a choice: the recommendation first, then a table of options and their tradeoffs. Mark each claim as observed or inferred. Done when the first line answers the question.

If you find a bug, put it under gotchas with its evidence and do not fix it. Why: the user asked a question, not for a patch.
