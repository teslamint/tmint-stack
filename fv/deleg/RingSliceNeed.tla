------------------------- MODULE RingSliceNeed ---------------------------------
\* FIFTH-TEXT check: SKILL.md:48 general cycle rule.
\*   "When the needs form a cycle (A needs B's file, B needs C's, ..., and the
\*    last needs A's), do not wait: merge every slice in the cycle into one at
\*    once."
\*
\* The model instantiates a single ring of two, three, or four slices.  Once
\* every arc of the ring is present, MergeCycle collapses all of them and the
\* run terminates.  DropCycleMerge is a detector that removes the new sentence.
\* ------------------------------------------------------------------------------
EXTENDS Naturals, TLC

CONSTANTS
  RingShape,       \* "two-slice", "three-slice", or "four-slice"
  DropCycleMerge   \* detector only: delete the cycle-merge sentence

Nodes ==
  CASE RingShape = "two-slice"   -> {"a", "b"}
    [] RingShape = "three-slice" -> {"a", "b", "c"}
    [] OTHER                    -> {"a", "b", "c", "d"}

Peer(p) ==
  CASE RingShape = "two-slice"
    -> IF p = "a" THEN "b" ELSE "a"
  [] RingShape = "three-slice"
    -> CASE p = "a" -> "b" [] p = "b" -> "c" [] OTHER -> "a"
  [] OTHER
    -> CASE p = "a" -> "b" [] p = "b" -> "c" [] p = "c" -> "d" [] OTHER -> "a"

VARIABLES
  need,       \* Nodes -> BOOLEAN: needs the file owned by Peer
  serviced,   \* Nodes -> BOOLEAN: its request was resolved
  returned    \* Nodes -> BOOLEAN: slice returned its report

vars == <<need, serviced, returned>>

Init ==
  /\ need     = [p \in Nodes |-> FALSE]
  /\ serviced = [p \in Nodes |-> FALSE]
  /\ returned = [p \in Nodes |-> FALSE]

Discover(p) ==                                      \* SKILL.md:48
  /\ p \in Nodes
  /\ ~need[p]
  /\ need' = [need EXCEPT ![p] = TRUE]
  /\ UNCHANGED <<serviced, returned>>

\* Ordinary wait path: wait until the owner returns.
ServiceAfterOwnerReturns(p) ==                      \* SKILL.md:48
  /\ p \in Nodes
  /\ need[p] /\ ~serviced[p]
  /\ returned[Peer(p)]
  /\ serviced' = [serviced EXCEPT ![p] = TRUE]
  /\ UNCHANGED <<need, returned>>

\* FIFTH SENTENCE: once every edge of the ring is present, merge the whole
\* cycle at once.  The ring is the cycle, so all members become one slice.
MergeCycle ==                                       \* SKILL.md:48
  /\ ~DropCycleMerge
  /\ \A p \in Nodes : need[p]
  /\ serviced' = [p \in Nodes |-> TRUE]
  /\ returned' = [p \in Nodes |-> TRUE]
  /\ UNCHANGED <<need>>

ReturnSlice(p) ==                                   \* feature.md:9
  /\ p \in Nodes
  /\ ~returned[p]
  /\ (~need[p] \/ serviced[p])
  /\ returned' = [returned EXCEPT ![p] = TRUE]
  /\ UNCHANGED <<need, serviced>>

AllRest ==                                          \* after all returned
  /\ \A p \in Nodes : returned[p]
  /\ UNCHANGED <<need, serviced, returned>>

Next ==
  \/ \E p \in Nodes : Discover(p)
  \/ \E p \in Nodes : ServiceAfterOwnerReturns(p)
  \/ MergeCycle
  \/ \E p \in Nodes : ReturnSlice(p)
  \/ AllRest

Spec == Init /\ [][Next]_vars

BookKeeping ==
  /\ need \in [Nodes -> BOOLEAN]
  /\ serviced \in [Nodes -> BOOLEAN]
  /\ returned \in [Nodes -> BOOLEAN]

==============================================================================
