--------------------------- MODULE Account ---------------------------
\* Bookkeeping model rebuilt against the FIXED autonomous-run.md:
\*   NR7:  start each iteration / each reset-resume with `git status`,
\*         verify or revert changes no row explains; anti-regression commit test.
\*   NR8:  blocker alone: git stash open change, fix+verify blocker, commit,
\*         git stash pop.
\*   NR6:  the run log is what you read after a context reset.
\* One action per indivisible move in those sentences.
EXTENDS Naturals

CONSTANTS
  CrashSite,              \* "Neither" | "Ordinary" (candidate open) | "DuringBlocker" (stash populated)
  LegacyBlockerOverlap,   \* mutation: old "fix blocker under the open change" habit
  LegacySkipReconcile,    \* mutation: old resume straight from the log, no git status
  LegacySkipStashSweep,   \* mutation: obey git status but not git stash list
  CorruptBooking,         \* mutation: decide without writing the row
  MaxQueue

VARIABLES
  recognising,   \* the agent recalls the unprocessed edits (survives reset only via git status)
  busy,          \* an iteration's candidate exists in the tree, unchecked
  parked,        \* that candidate is stowed in the stash while a blocker is served
  parkedKnown,   \* the agent remembers the stash entry exists
  dirt,          \* PHYSICAL unexplained/unverified edits in the tree
  peak,          \* greatest simultaneous unexplained-edit count
  began, decided, rows

vars == <<recognising, busy, parked, parkedKnown, dirt, peak, began, decided, rows>>

Init ==
  /\ recognising = TRUE
  /\ busy = FALSE
  /\ parked = FALSE
  /\ parkedKnown = TRUE
  /\ dirt = 0
  /\ peak = 0
  /\ began = 0
  /\ decided = 0
  /\ rows = 0

\* NR7 sentence one-half: opening an iteration starts with `git status`;
\* the model fuses "scan finds a clean tree" with laying the smallest change.
\* Blocked after a crash until ReconcileAfterReset has emptied the tree.
BeginCandidate ==
  /\ recognising
  /\ ~busy
  /\ ~parked
  /\ dirt = 0
  /\ began < 12
  /\ dirt' = 1
  /\ busy' = TRUE
  /\ began' = began + 1
  /\ peak' = IF peak < 1 THEN 1 ELSE peak
  /\ UNCHANGED <<recognising, parked, parkedKnown, decided, rows>>

CommitCandidate ==
  /\ busy
  /\ dirt = 1
  /\ dirt' = 0
  /\ busy' = FALSE
  /\ decided' = decided + 1
  /\ rows' = IF CorruptBooking THEN rows ELSE rows + 1
  /\ UNCHANGED <<recognising, parked, parkedKnown, peak, began>>

RevertCandidate ==
  /\ busy
  /\ dirt = 1
  /\ dirt' = 0
  /\ busy' = FALSE
  /\ decided' = decided + 1
  /\ rows' = IF CorruptBooking THEN rows ELSE rows + 1
  /\ UNCHANGED <<recognising, parked, parkedKnown, peak, began>>

\* NR8's protocol, decomposed so every intermediate footprint is visible.
\* 1. "first `git stash` the open change" - it leaves the worktree.
ParkOpenChange ==
  /\ busy
  /\ dirt = 1
  /\ parked' = TRUE
  /\ parkedKnown' = TRUE
  /\ busy' = FALSE
  /\ dirt' = 0
  /\ UNCHANGED <<recognising, peak, began, decided, rows>>

\* 2. "then fix and verify the blocker alone" - only edit in the tree.
TouchBlockerAlone ==
  /\ parked
  /\ parkedKnown
  /\ ~busy
  /\ dirt = 0
  /\ dirt' = 1
  /\ peak' = IF peak < 1 THEN 1 ELSE peak
  /\ UNCHANGED <<recognising, busy, parked, parkedKnown, began, decided, rows>>

\* 3. "commit it".
CommitBlockerAlone ==
  /\ parked
  /\ parkedKnown
  /\ dirt = 1
  /\ dirt' = 0
  /\ UNCHANGED <<recognising, busy, parked, parkedKnown, peak, began, decided, rows>>

\* 4. "`git stash pop`" - the candidate returns, still unverified, but now
\*    the only unverified occupant of the tree.
RestoreOpenChange ==
  /\ parked
  /\ parkedKnown
  /\ ~busy
  /\ dirt = 0
  /\ parked' = FALSE
  /\ parkedKnown' = TRUE
  /\ busy' = TRUE
  /\ dirt' = 1
  /\ peak' = IF peak < 1 THEN 1 ELSE peak
  /\ UNCHANGED <<recognising, began, decided, rows>>

\* MUTATION (LegacyBlockerOverlap): the pre-fix habit - touch the blocker
\* while the candidate squats in the tree. Used only to prove the guard bites.
InjectBlockerOverlap ==
  /\ LegacyBlockerOverlap
  /\ busy
  /\ dirt = 1
  /\ peak' = 2
  /\ UNCHANGED <<recognising, busy, parked, parkedKnown, dirt, began, decided, rows>>

\* Fault: context disappears between the change and its log row (NR6's raison
\* d'etre). Disk untouched; recall and mid-iteration intention evaporate.
CrashReset ==
  /\ ( (CrashSite = "Ordinary" /\ busy /\ dirt = 1)
       \/ (CrashSite = "DuringBlocker" /\ parked /\ dirt > 0) )
  /\ recognising' = FALSE
  /\ busy' = FALSE
  /\ parkedKnown' = (IF CrashSite = "DuringBlocker" THEN FALSE ELSE parkedKnown)
  /\ UNCHANGED <<parked, dirt, peak, began, decided, rows>>

\* NR7's recovery half: "every resume after a context reset, with `git status
\* --short` and `git stash list`: verify or revert any change or stash entry
\* that no log row explains."
\* Modelled as the revert horn; either horn drains the tree before new work.
ReconcileAfterReset_KEEP_STASH ==
  /\ ~recognising
  /\ ~LegacySkipStashSweep
  /\ dirt' = 0
  /\ recognising' = TRUE
  /\ parkedKnown' = TRUE                 \* the mandated `git stash list` sees the entry
  /\ UNCHANGED <<busy, parked, peak, began, decided, rows>>

\* Other lawful horn of "verify or revert any change or stash entry": drop it as
\* unexplained, also learned from `git stash list`.
ReconcileAfterReset_DROP_STASH ==
  /\ ~recognising
  /\ ~LegacySkipStashSweep
  /\ dirt' = 0
  /\ recognising' = TRUE
  /\ parked' = FALSE
  /\ parkedKnown' = TRUE
  /\ UNCHANGED <<busy, peak, began, decided, rows>>

\* MUTATION only: survey the tree but skip `git stash list`; leaves a parked
\* change nobody may touch, reproducing yesterday's hole.
LegacyReconcileTreeOnly ==
  /\ ~recognising
  /\ LegacySkipStashSweep
  /\ dirt' = 0
  /\ recognising' = TRUE
  /\ UNCHANGED <<busy, parked, parkedKnown, peak, began, decided, rows>>

\* MUTATION only (LegacySkipReconcile): the old behaviour the fix outlawed --
\* come back and start another iteration while the ghost edit is unexplained.
LegacyResumeBlind ==
  /\ LegacySkipReconcile
  /\ ~recognising
  /\ ~busy
  /\ began < 12
  /\ dirt' = dirt + 1
  /\ busy' = TRUE
  /\ began' = began + 1
  /\ peak' = IF dirt + 1 > peak THEN dirt + 1 ELSE peak
  /\ UNCHANGED <<recognising, parked, parkedKnown, decided, rows>>

\* Administrative throttle of the finite model (not a design step): once the
\* log-row budget is exhausted the model parks in a visible stutter so that a
\* genuine protocol deadlock elsewhere is not confused with model sizing.
AdminPause ==
  /\ began >= 12
  /\ UNCHANGED <<recognising, busy, parked, parkedKnown, dirt, peak, began, decided, rows>>

Next ==
  \/ BeginCandidate \/ CommitCandidate \/ RevertCandidate
  \/ ParkOpenChange \/ TouchBlockerAlone \/ CommitBlockerAlone
  \/ RestoreOpenChange \/ InjectBlockerOverlap
  \/ CrashReset \/ ReconcileAfterReset_KEEP_STASH \/ ReconcileAfterReset_DROP_STASH
  \/ LegacyReconcileTreeOnly \/ LegacyResumeBlind \/ AdminPause

Spec == Init /\ [][Next]_vars

-------------------------------------------------------------
TypeOK ==
  /\ recognising \in BOOLEAN
  /\ busy \in BOOLEAN
  /\ parked \in BOOLEAN
  /\ parkedKnown \in BOOLEAN
  /\ dirt \in 0..MaxQueue
  /\ peak \in 0..MaxQueue
  /\ began \in 0..12
  /\ decided \in 0..12
  /\ rows \in 0..12

\* The old promise, now enforceable by NR8's stash dance: never two
\* unverified occupants in the working tree at once.
AtMostOneUnverified == peak <= 1

\* NR7: no editing happens from a state where the tree's contents are a
\* mystery. After a crash the only door back to work is reconciliation.
NoEditingWhileUnreckoned == busy => recognising

\* Every concluded iteration has its log row (NR7 Done clause).
EveryDecisionLogged == rows = decided

\* The parked candidate is conserved across a blocker excursion: the stash
\* dance must neither lose nor duplicate the open change.
NoDoubledOccupancy == ~(busy /\ parked)


\* Aspiration: a parked change never falls out of mind. ``git status --short``
\* (NR7's named opener) cannot see stash entries, so a reset while parked
\* leaves this false and no prescribed step restores it.
ParkedNeverForgotten == parked => parkedKnown

\* Survey obligation at every reckoned resting point: a parked entry is only
\* tolerable while its existence is known to the surveyed record.
StashSurveyed == (recognising /\ ~busy /\ dirt = 0) => (~parked \/ parkedKnown)
======================================================================
