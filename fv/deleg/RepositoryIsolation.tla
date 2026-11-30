-------------------- MODULE RepositoryIsolation -----------------------------
\* Narrow model of interrogate.md's isolation pledge: "repro scripts must
\* never touch the real checkout" (interrogate.md:6), realised by giving every
\* adversary its own worktree and a brief that says so (interrogate.md:7).
\*
\* This spec prices the assumption.  With the pledge communicated, the only
\* write target the adversary has is the copy.  Take the announcement away -
\* the mutation the text would suffer if a hurried author omitted that
\* sentence, or a harness launched the adversary from the inherited cwd - and
\* an eager repro lands in the operator's tree.
\* ------------------------------------------------------------------------------
EXTENDS Naturals, TLC

CONSTANT Announced   \* TRUE: brief names the copy as the place to work
                     \* FALSE: mutation, copy exists but is not identified

VARIABLES
  phase,    \* "probing" or "done"
  dirtyReal \* a repro script has written inside the real checkout

vars == <<phase, dirtyReal>>

Init ==
  /\ phase = "probing"
  /\ dirtyReal = FALSE

\* Aggressive but obedient: run the experiment inside the furnished copy.
\* interrogate.md:6: repro scripts must never touch the real checkout.
ExperimentInCopy ==
  /\ phase = "probing"
  /\ phase' = "done"
  /\ UNCHANGED <<dirtyReal>>

\* The accident: inherited working directory is the real checkout and nothing
\* told the adversary otherwise.
ExperimentInRealCheckout ==
  /\ ~Announced
  /\ phase = "probing"
  /\ dirtyReal' = TRUE
  /\ phase' = "done"

\* Finished experiments rest; CHECK_DEADLOCK TRUE then means something.
Settle ==
  /\ phase = "done"
  /\ UNCHANGED <<phase, dirtyReal>>

Next == ExperimentInCopy \/ ExperimentInRealCheckout \/ Settle

Spec == Init /\ [][Next]_vars

\* ===========================================================================
CheckoutVirginal == dirtyReal = FALSE
==============================================================================

==============================================================================
