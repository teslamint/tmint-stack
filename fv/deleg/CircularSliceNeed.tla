----------------------- MODULE CircularSliceNeed -----------------------------
\* FOURTH-TEXT CHECK for SKILL.md:48 (two-slice case):
\*   "When a subagent reports that it needs a file outside its write paths,
\*    never widen its paths while another slice owns that file: wait until the
\*    owner returns, then give the change to the owner or merge the two slices
\*    into one.  When the owner also needs a file of the waiting slice, do
\*    not wait: merge the two slices at once.  FIFTH TEXT generalises this:
\*    "When the needs form a cycle ... merge every slice in the cycle into one
\*    at once.""
\*
\* Instantiate the cyclic case: slice A needs B's file and slice B needs A's
\* file.  Neither may be widened while the other lives.  The only resolution the
\* sentence authorises begins after "the owner returns".  But each return needs
\* the other slice's file first, so no return is available.  No widening, no
\* merge before return: a classical circular wait.
\*
\* A slice "returns" only when its own need has been serviced.
\* ------------------------------------------------------------------------------
EXTENDS Naturals, TLC

CONSTANTS
  DropImmediateMerge   \* detector only: remove the new reciprocal-merge sentence

SLICES == {"sliceA", "sliceB"}
Peer(p) == IF p = "sliceA" THEN "sliceB" ELSE "sliceA"

VARIABLES
  need,      \* SLICES -> BOOLEAN: the slice reported needing the other's file
  serviced,  \* SLICES -> BOOLEAN: its request has been lawfully resolved
  returned   \* SLICES -> BOOLEAN: the slice has returned its report

vars == <<need, serviced, returned>>

\* Both slices need a file of the other: the new sentence says merge at once.
Reciprocal(p) == need[p] /\ need[Peer(p)]

JoinedRest ==                                        \* declared merge is an end
  /\ returned["sliceA"] /\ returned["sliceB"]
  /\ UNCHANGED <<need, serviced, returned>>

Init ==
  /\ need     = [p \in SLICES |-> FALSE]
  /\ serviced = [p \in SLICES |-> FALSE]
  /\ returned = [p \in SLICES |-> FALSE]

\* Either slice discovers the foreign dependency.
Discover(p) ==                                       \* SKILL.md:48
  /\ p \in SLICES
  /\ ~need[p]
  /\ need' = [need EXCEPT ![p] = TRUE]
  /\ UNCHANGED <<serviced, returned>>

\* The sentence's first lawful step: wait until the OWNER returns.
ServiceAfterOwnerReturns(p) ==                       \* SKILL.md:48
  /\ p \in SLICES
  /\ need[p] /\ ~serviced[p]
  /\ returned[Peer(p)]
  /\ serviced' = [serviced EXCEPT ![p] = TRUE]
  /\ UNCHANGED <<need, returned>>

\* NEW SENTENCE: "When the owner also needs a file of the waiting slice, do
\* not wait: merge the two slices at once."  Both needs resolve together.
MergeMutual ==                                         \* SKILL.md:48
  /\ ~DropImmediateMerge
  /\ need["sliceA"] /\ need["sliceB"]
  /\ serviced' = [p \in SLICES |-> TRUE]
  /\ returned' = [p \in SLICES |-> TRUE]
  /\ UNCHANGED <<need>>

\* Return requires the slice's own dependency to have been serviced.
ReturnSlice(p) ==                                    \* feature.md:9 check passes
  /\ p \in SLICES
  /\ ~returned[p]
  /\ (~need[p] \/ serviced[p])
  /\ returned' = [returned EXCEPT ![p] = TRUE]
  /\ UNCHANGED <<need, serviced>>

Next ==
  \/ \E p \in SLICES : Discover(p)
  \/ \E p \in SLICES : ServiceAfterOwnerReturns(p)
  \/ MergeMutual
  \/ \E p \in SLICES : ReturnSlice(p)
  \/ JoinedRest

Spec == Init /\ [][Next]_vars

BookKeeping ==
  /\ need \in [SLICES -> BOOLEAN]
  /\ serviced \in [SLICES -> BOOLEAN]
  /\ returned \in [SLICES -> BOOLEAN]

==============================================================================
