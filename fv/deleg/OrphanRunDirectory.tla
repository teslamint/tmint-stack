---------------------- MODULE OrphanRunDirectory -----------------------------
\* FOURTH-TEXT check of orphaned run directories.
\*
\* interrogate.md:6 makes a fresh run directory per run.  :9 removes only
\* entries inside THIS run's directory and forbids touching anything outside:
\* "another run may still use it."  The fourth text adds:
\*   "List in the report any `interrogate` worktree from another run that
\*    `git worktree list` still shows, with its last-modified time, and do not
\*    remove it; the user decides whether that run is finished."
\*
\* INTENT USED HERE (as directed): every orphan is either removed or named in
\* a report.  The senior run dies and never resumes; the junior run cannot
\* remove its directory, but it must list it before finishing.  A mutation that
\* removes the listing sentence leaves the orphan unreported.
\*
\* NoForeignCasualty is preserved in ConcurrentScratch.tla; this model is about
\* accountability for an orphan, not about tearing one down.
\* ------------------------------------------------------------------------------
EXTENDS Naturals, TLC

CONSTANTS
  MutationDropForeignReport, \* detector: remove the new listing sentence
  MutationHideMtime          \* detector: list without the last-modified time

VARIABLES
  stageOld,  \* "working" then "crashed" (never revived)
  stageNew,  \* "working" -> "cleaning" -> "complete"
  oldCopy,   \* copy inside the dead run's own directory
  newCopy,    \* copy inside the live run's own directory
  reported,   \* the dead run's worktree was named in this run's report
  listedMtime \* that report line carries the worktree's last-modified time

vars == <<stageOld, stageNew, oldCopy, newCopy, reported, listedMtime>>

Init ==
  /\ stageOld = "working"
  /\ stageNew = "working"
  /\ oldCopy  = TRUE
  /\ newCopy  = TRUE
  /\ reported = FALSE
  /\ listedMtime = FALSE

\* The elder run dies before its removal step.
OldRunCrashes ==
  /\ stageOld = "working"
  /\ stageOld' = "crashed"
  /\ UNCHANGED <<stageNew, oldCopy, newCopy, reported, listedMtime>>

NewRunCleans ==
  /\ stageNew = "working"
  /\ stageNew' = "cleaning"
  /\ UNCHANGED <<stageOld, oldCopy, newCopy, reported, listedMtime>>

\* interrogate.md:9: remove every entry INSIDE this run's directory, never an
\* entry outside it.  Only newCopy is inside.
RemoveOwnCopy ==
  /\ stageNew = "cleaning"
  /\ newCopy
  /\ newCopy' = FALSE
  /\ UNCHANGED <<stageOld, stageNew, oldCopy, reported, listedMtime>>

\* NEW SENTENCE: list any foreign interrogate worktree still shown by
\* `git worktree list`, WITH its last-modified time, and do not remove it; the
\* user decides.  Reporting neither deletes the copy nor leaves the perimeter.
ReportForeignWorktree ==                     \* interrogate.md:9
  /\ ~MutationDropForeignReport
  /\ stageNew = "cleaning"
  /\ oldCopy
  /\ reported'    = TRUE
  /\ listedMtime' = IF MutationHideMtime THEN FALSE ELSE TRUE
  /\ UNCHANGED <<stageOld, stageNew, oldCopy, newCopy>>

\* Done when no entry remains inside this run's directory; before declaring the
\* run over, the foreign-worktree sentence must have been honoured.
FinishOwnCleanup ==
  /\ stageNew = "cleaning"
  /\ ~newCopy
  /\ (~oldCopy \/ (reported /\ listedMtime)
        \/ MutationDropForeignReport \/ MutationHideMtime)
  /\ stageNew' = "complete"
  /\ UNCHANGED <<stageOld, oldCopy, newCopy, reported, listedMtime>>

Stillness ==
  /\ stageNew = "complete"
  /\ UNCHANGED <<stageOld, stageNew, oldCopy, newCopy, reported, listedMtime>>

Next ==
  \/ OldRunCrashes
  \/ NewRunCleans
  \/ RemoveOwnCopy
  \/ ReportForeignWorktree
  \/ FinishOwnCleanup
  \/ Stillness

Spec == Init /\ [][Next]_vars

BookKeeping ==
  /\ stageOld \in {"working", "crashed"}
  /\ stageNew \in {"working", "cleaning", "complete"}
  /\ oldCopy \in BOOLEAN /\ newCopy \in BOOLEAN
  /\ reported \in BOOLEAN /\ listedMtime \in BOOLEAN

\* INTENT: every orphan is either removed (not possible for an outsider) or
\* named in a report, so the user has a defined end and an actionable item.
EveryOrphanRemovedOrReported ==
  (stageOld = "crashed" /\ stageNew = "complete") =>
    (~oldCopy \/ (reported /\ listedMtime))

==============================================================================
