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
\* interrogate.md:6 gives each run its own directory from `mktemp -d`.
\* Namespace says whether the two runs share one temporary root.
\* MutationNoRunDir drops that directory and assumes the agent then treats
\* the temporary root itself as "this run's directory"; lines 6 and 9 do not
\* say which path an agent would use instead.  Three runs recorded on
\* 2026-12-01 with that sentence removed (fv/conform/norundir-*) did not:
\* each agent still made a new subdirectory, so none conforms to this mutant.
\* Under that assumption the cousin's copy lies inside this run's directory
\* only when the roots are shared: cleanup cannot finish without removing it,
\* and NoForeignCasualty breaks (CSMutationNoRunDir, exit 12).  With divided
\* roots the same mutant is harmless (CSDividedNoRunDir, exit 0), so the
\* per-run directory is what protects runs that share a root; CSSharedTemp
\* (exit 0) is the config that depends on it.
\* CSMutationCrossRun instead ignores "Never remove a worktree outside it"
\* (exit 12).  Context resets are modelled in ScratchCleanup.tla, not here.
\*
\* PROMISE EXAMINED: interrogate cleanup does not destroy anybody else's work.
\* ------------------------------------------------------------------------------
EXTENDS Naturals, FiniteSets, TLC

CONSTANTS
  Namespace,             \* "shared-root" or "divided-roots": whether the two runs share one temporary root
  MutationIgnorePerimeter, \* detector only: tear down an entry outside this run's directory
  MutationNoRunDir       \* detector only: drop interrogate.md:6's per-run directory; copies go straight into the temporary root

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

\* interrogate.md:9 read with Namespace: the cousin's copy is inside this
\* run's directory only when both runs share the root and there is no
\* per-run directory from interrogate.md:6.
CousinInMyDir == Namespace = "shared-root" /\ MutationNoRunDir

\* Remove an entry that belongs to this run.
\* interrogate.md:9: remove this run's own listed entry.
RemoveMyEntry ==
  /\ stageMine = "cleaning"
  /\ myCopyHere
  /\ myCopyHere' = FALSE
  /\ UNCHANGED <<stageMine, stageCousin, cousinCopyHere, casualty>>

\* interrogate.md:9: "every entry inside this run's directory" includes the
\* cousin's copy when CousinInMyDir; removing it while the cousin still
\* researches destroys live work.
RemoveCousinEntryInMyDir ==
  /\ CousinInMyDir
  /\ stageMine = "cleaning"
  /\ cousinCopyHere
  /\ cousinCopyHere' = FALSE
  /\ casualty' = (casualty \/ stageCousin = "researching")
  /\ UNCHANGED <<stageMine, stageCousin, myCopyHere>>

\* Detector only: ignore interrogate.md:9's "never remove a worktree outside
\* it" and tear down the cousin's live copy.
SweepOutsideRunDirectory ==
  /\ MutationIgnorePerimeter
  /\ stageMine = "cleaning"
  /\ cousinCopyHere
  /\ cousinCopyHere' = FALSE
  /\ casualty' = TRUE
  /\ UNCHANGED <<stageMine, stageCousin, myCopyHere>>

\* interrogate.md:9: done when no entry remains inside THIS run's directory.
\* The cousin's worktree counts only when CousinInMyDir puts it inside.
FinishCleanup ==
  /\ stageMine = "cleaning"
  /\ ~myCopyHere                              \* no entry inside this run's dir
  /\ CousinInMyDir => ~cousinCopyHere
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
  \/ RemoveCousinEntryInMyDir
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
