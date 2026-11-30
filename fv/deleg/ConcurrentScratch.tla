-------------------------- MODULE ConcurrentScratch --------------------------
\* AUDIT of the scratch-copy removal step (interrogate.md:9).
\*
\* The round-two text (before v0.1.4 shipped) removed every entry under the
\* temporary directory, including copies left by an earlier run. It did not
\* say whether that root is exclusive to this run, so a shared root let the
\* sweep remove another live run's copies.
\*
\* interrogate.md:9 now says: "Run `git worktree list`, then `git worktree
\* remove --force` for every entry inside this run's directory, including
\* copies made before a context reset. Never remove a worktree outside it:
\* another run may still use it."
\*
\* The model has no action that removes a worktree outside this run's
\* directory, so NoForeignCasualty holds; CSMutationCrossRun adds that action
\* and breaks it (exit 12).  Namespace is set in the configs but no action
\* reads it, so CSSharedTemp and CSDividedRoots check the same states.  Context
\* resets are modelled in ScratchCleanup.tla, not here.
\*
\* PROMISE EXAMINED: interrogate cleanup does not destroy anybody else's work.
\* ------------------------------------------------------------------------------
EXTENDS Naturals, FiniteSets, TLC

CONSTANTS
  Namespace,             \* "shared-root" or "divided-roots": ambient hosting
  MutationIgnorePerimeter \* detector only: tear down an entry outside this run's directory

VARIABLES
  stageMine,     \* placing/researching/cleaning/complete
  stageCousin,   \* researching/finished
  myCopyHere,    \* this run's scratch worktree exists
  cousinCopyHere,\* a concurrent interrogate run's worktree exists
  casualty       \* the forced sweep destroyed the cousin's live copy

vars == <<stageMine, stageCousin, myCopyHere, cousinCopyHere, casualty>>

Init ==
  /\ stageMine       = "researching"
  /\ stageCousin     = "researching"
  /\ myCopyHere      = TRUE
  /\ cousinCopyHere  = TRUE
  /\ casualty        = FALSE

\* Both runs are underway.  The cousin may finish its research at any time.
\* Background: the other run pursues its own verification.
CousinFinishes ==
  /\ stageCousin = "researching"
  /\ stageCousin' = "finished"
  /\ UNCHANGED <<stageMine, myCopyHere, cousinCopyHere, casualty>>

\* This run reaches interrogate.md:8 and then :9.
MineStartsCleanup ==
  /\ stageMine = "researching"
  /\ stageMine' = "cleaning"
  /\ UNCHANGED <<stageCousin, myCopyHere, cousinCopyHere, casualty>>

\* Remove an entry that belongs to this run.
\* interrogate.md:9: remove this run's own listed entry.
RemoveMyEntry ==
  /\ stageMine = "cleaning"
  /\ myCopyHere
  /\ myCopyHere' = FALSE
  /\ UNCHANGED <<stageMine, stageCousin, cousinCopyHere, casualty>>

\* Detector only: ignore interrogate.md:9's "never remove a worktree outside
\* it" and tear down the cousin's live copy.
SweepOutsideRunDirectory ==
  /\ MutationIgnorePerimeter
  /\ stageMine = "cleaning"
  /\ cousinCopyHere
  /\ cousinCopyHere' = FALSE
  /\ casualty' = TRUE
  /\ UNCHANGED <<stageMine, stageCousin, myCopyHere>>

\* interrogate.md:9: done when no entry remains inside THIS run's directory;
\* the cousin's worktree is outside it and therefore irrelevant to completion.
FinishCleanup ==
  /\ stageMine = "cleaning"
  /\ ~myCopyHere                              \* no entry inside this run's dir
  /\ stageMine' = "complete"
  /\ UNCHANGED <<stageCousin, myCopyHere, cousinCopyHere, casualty>>

\* Both shops dark; stillness after completion is not a deadlock.
ClosingTime ==
  /\ stageMine = "complete"
  /\ UNCHANGED <<stageMine, stageCousin, myCopyHere, cousinCopyHere, casualty>>

Next ==
  \/ CousinFinishes
  \/ MineStartsCleanup
  \/ RemoveMyEntry
  \/ SweepOutsideRunDirectory
  \/ FinishCleanup
  \/ ClosingTime

Spec == Init /\ [][Next]_vars

BookKeeping ==
  /\ stageMine \in {"researching", "cleaning", "complete"}
  /\ stageCousin \in {"researching", "finished"}
  /\ casualty \in BOOLEAN

\* THE PROMISE: cleanup removes only corpses this run owns.
NoForeignCasualty ==
  casualty = FALSE

==============================================================================
