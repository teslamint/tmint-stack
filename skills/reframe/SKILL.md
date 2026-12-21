---
name: reframe
description: "Teach the expert words for what the user is building, borrow words from neighboring fields that solved the same problem, then rewrite the user's description with them. Use only when the user invokes reframe."
disable-model-invocation: true
---

# reframe

Teach the user the expert words for what they are building, so that they can ask an agent for it precisely. Start from their own files, code, and description, not from a summary. This skill changes no file. Adapted from pstack's `reframe` (cursor/plugins `9e278fe`, MIT, Copyright (c) 2026 Lauren Tan; see `LICENSE.txt`).

## Steps

1. **Separate the readings.** When the description could name more than one problem, list the two or three problems it could be. For each, give the one term that names it and the sign that tells it apart from the others. Pick the most likely one and say why. Done when one reading is chosen, or the description has only one.
2. **Give the terms.** Give at most 10 terms, ranked by how much each would change what gets built. Stop when the next term would not change it; a short list is a valid result. For each term, give:
   - the word, and its meaning in one plain sentence;
   - the part of the description it names;
   - "solution" when it names a component or technique that could meet the need (a queue, a worker thread, a connection pool), not the need or a property of it;
   - one real project, paper, or system that uses the word that way, with a link and a short quote from that page that shows the use;
   - what the word lets the user ask an agent for.

   When the description or the code already uses a term correctly, give that term one line marked "already yours" and no explanation. When a term is internal to the user's code and has no public source, cite the `file:line` that uses it, or write "no public source". Done when every listed term has its source or its mark.
3. **Borrow from neighbors.** Name two or three neighboring fields that solved the same shape of problem under other names. For each, say what carries over, where the analogy breaks, and which terms come back from it. Done when each field has its break point.
4. **Name the gaps.** List what the user did not mention but should care about. Write each item as a question, not a requirement. Done when the list is in the reply.
5. **Rewrite the description.** Rewrite the user's description with the new words. The rewrite states only what the original asks for: a new word may rename a phrase of the original, never add a requirement or choose a mechanism.
   - Say what must hold, not how. Name the property ("the receiver processes each event at most once", for "never twice"; "the app stays responsive while the export runs", for "the export must not freeze the app"), not a way to get it ("an idempotency key in a header"; "run the export in a worker thread"). A term marked "solution" in step 2 stays out of the rewrite, also beside a phrase of the original. So does a property term whose name holds a mechanism ("queue lag" holds a queue), also as a label in parentheses: say the property in the user's words.
   - Keep the property's strength: "never twice" is at most once, not exactly once. Behavior the code already has is not a requirement either, unless the user asked to keep it.
   - Keep a vague word ("reliably", "fast", "secure") as the user wrote it when every expert term for it makes a stronger promise ("reliably" read as "at least once" promises that no event is lost); put the stronger reading in step 4 as a question.
   - Under the rewrite, give a table with one row per clause: the clause, and the original phrase it renames. A clause holds nothing its phrase lacks: move the extra part ("in a worker thread"), and any clause with no original phrase, into the proposals. Then check the other direction: every requirement phrase of the original appears in the table. Add a row for each phrase that is missing.
   - List every requirement or mechanism the new words bring with them, each marked as a proposal.

   Why: an expert term carries its field's requirements with it ("deduplicate" becomes an "idempotency key", which brings a key store and an expiry time), and the user did not ask for them. A clause can keep the user's phrase and still add a mechanism to it ("run the export in a worker thread so the app does not freeze"), so tracing each clause to a phrase is not enough. Done when every clause of the rewrite has its original phrase in the table and adds nothing to it, every requirement phrase of the original has a clause, and the proposals are listed apart.
6. **Hand off.** End with the rewrite as the goal that tmint-stack router step 1 restates. Leave every proposal out of that goal: step 1 does not wait for confirmation, so a proposal in the goal gets built as a requirement. The user adds a proposal by naming it. Build nothing. When the user goes on to build, route the goal through the router: step 2 picks the tier from the goal alone, so release-loop starts at its first phase, never at `designing` alone. Done when the reply ends with a goal that holds no proposal and no file changed.

## Evidence

Open every link before you cite it, and quote the sentence that uses the term. Cut any citation you could not open or that uses the term another way. Never cite from memory. No padding: drop a term, a field, or a gap that would not change what gets built.
