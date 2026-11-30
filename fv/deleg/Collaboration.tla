---------------------------- MODULE Collaboration ----------------------------
\* Delegation, slice ownership, and a file that becomes shared after the split,
\* against the new cross-slice rule.
\*
\* NEW TEXT, SKILL.md:48:
\*   "Give each subagent one slice with its own write paths. Two slices that
\*    must talk to each other are one slice. When a subagent reports that it
\*    needs a file outside its write paths, never widen its paths while another
\*    slice owns that file: wait until the owner returns, then give the change
\*    to the owner or merge the two slices into one."
\*
\* PROMISE: no two slices write the same file.
\* MutationWidenLive restores the old impatient widening only as a detector;
\* every baseline config leaves it FALSE.
\* ------------------------------------------------------------------------------
EXTENDS Naturals, FiniteSets, TLC

CONSTANTS
  BASE_A, BASE_B,
  FOREIGN_FILE,
  TamperPlan,        \* sensor mutation: plant FOREIGN in both slices at birth
  MutationWidenLive  \* detector mutation: widen while the owner is still active

BUILDERS == {"builderA", "builderB"}

ALL_FILES == BASE_A \union BASE_B

VARIABLES
  ownership,   \* BUILDER -> files this slice may write
  began,       \* subagent started
  done,        \* slice returned / froze
  editing,     \* files currently being written
  noticed,     \* A reported that it needs FOREIGN_FILE
  serviced,    \* the request has been disposed of lawfully
  shipped

vars == <<ownership, began, done, editing, noticed, serviced, shipped>>

\* feature.md:8: split the files between the two slices.
Init ==
  /\ ownership =
       [ p \in BUILDERS |->
           CASE p = "builderA" ->
                  BASE_A \union (IF TamperPlan THEN {FOREIGN_FILE} ELSE {})
             [] p = "builderB" -> BASE_B ]
  /\ began    = [ p \in BUILDERS |-> FALSE ]
  /\ done     = [ p \in BUILDERS |-> FALSE ]
  /\ editing  = [ p \in BUILDERS |-> {} ]
  /\ noticed  = FALSE
  /\ serviced = FALSE
  /\ shipped  = FALSE

BeginWork(p) ==                                    \* feature.md:9
  /\ p \in BUILDERS
  /\ ~began[p]
  /\ began' = [began EXCEPT ![p] = TRUE]
  /\ UNCHANGED <<ownership, done, editing, noticed, serviced, shipped>>

EditStart(p, f) ==                                 \* worker.md:7, feature.md:9
  /\ p \in BUILDERS
  /\ f \in ALL_FILES
  /\ began[p] /\ ~done[p]
  /\ f \in ownership[p]
  /\ f \notin editing[p]
  /\ editing' = [editing EXCEPT ![p] = @ \union {f}]
  /\ UNCHANGED <<ownership, began, done, noticed, serviced, shipped>>

EditEnd(p, f) ==
  /\ p \in BUILDERS
  /\ f \in ALL_FILES
  /\ f \in editing[p]
  /\ editing' = [editing EXCEPT ![p] = @ \ {f}]
  /\ UNCHANGED <<ownership, began, done, noticed, serviced, shipped>>

NoticeMissingPiece ==                              \* worker.md:7
  /\ began["builderA"]
  /\ ~noticed
  /\ noticed' = TRUE
  /\ UNCHANGED <<ownership, began, done, editing, serviced, shipped>>

\* Lawful response one: wait for the owner (B) to return, then give the change
\* to that owner.  B has returned when done["builderB"] holds; no path moves.
ServiceByOwner ==                                  \* SKILL.md:48
  /\ noticed /\ ~serviced
  /\ done["builderB"]
  /\ FOREIGN_FILE \in ownership["builderB"]
  /\ serviced' = TRUE
  /\ UNCHANGED <<ownership, began, done, editing, noticed, shipped>>

\* Lawful response two: wait for the owner to return, then merge both slices
\* into one.  The survivor takes all titles; the other slice ceases to be a
\* separate writer.
MergeAfterReturn(survivor) ==                      \* SKILL.md:48
  /\ survivor \in BUILDERS
  /\ noticed /\ ~serviced
  /\ done["builderB"]                            \* the owner has returned
  /\ editing["builderA"] = {} /\ editing["builderB"] = {}
  /\ ownership' =
       [ q \in BUILDERS |->
           IF q = survivor
             THEN ownership["builderA"] \union ownership["builderB"]
             ELSE {} ]
  /\ done' = [ q \in BUILDERS |-> IF q = survivor THEN done[q] ELSE TRUE ]
  /\ serviced' = TRUE
  /\ UNCHANGED <<began, editing, noticed, shipped>>

\* Detector mutation only: the old race that widened A's title while B lived.
MutationWidenTitle ==
  /\ MutationWidenLive
  /\ noticed /\ ~serviced
  /\ FOREIGN_FILE \notin ownership["builderA"]
  /\ ownership' =
       [ownership EXCEPT !["builderA"] = @ \union {FOREIGN_FILE}]
  /\ serviced' = TRUE
  /\ UNCHANGED <<began, done, editing, noticed, shipped>>

FinishSlice(p) ==
  /\ p \in BUILDERS
  /\ began[p] /\ ~done[p]
  /\ editing[p] = {}
  /\ (~noticed \/ p /= "builderA" \/ serviced)
  /\ done' = [done EXCEPT ![p] = TRUE]
  /\ UNCHANGED <<ownership, began, editing, noticed, serviced, shipped>>

Ship ==
  /\ ~shipped
  /\ done["builderA"] /\ done["builderB"]
  /\ editing["builderA"] = {} /\ editing["builderB"] = {}
  /\ shipped' = TRUE
  /\ UNCHANGED <<ownership, began, done, editing, noticed, serviced>>

ShopClosed ==                                      \* modelling rest after the end
  /\ shipped
  /\ UNCHANGED <<ownership, began, done, editing, noticed, serviced, shipped>>

Next ==
  \/ \E p \in BUILDERS : BeginWork(p)
  \/ \E p \in BUILDERS, f \in ALL_FILES : EditStart(p, f)
  \/ \E p \in BUILDERS, f \in ALL_FILES : EditEnd(p, f)
  \/ NoticeMissingPiece
  \/ ServiceByOwner
  \/ \E survivor \in BUILDERS : MergeAfterReturn(survivor)
  \/ MutationWidenTitle
  \/ \E p \in BUILDERS : FinishSlice(p)
  \/ Ship
  \/ ShopClosed

Spec == Init /\ [][Next]_vars

TypeOK ==
  /\ \A p \in BUILDERS :
       /\ ownership[p] \subseteq ALL_FILES
       /\ editing[p] \subseteq ownership[p]
  /\ began \in [BUILDERS -> BOOLEAN]
  /\ done  \in [BUILDERS -> BOOLEAN]
  /\ noticed \in BOOLEAN /\ serviced \in BOOLEAN /\ shipped \in BOOLEAN

PlanDisjoint ==
  \A f \in ALL_FILES :
    Cardinality({p \in BUILDERS : f \in
                   (IF p = "builderA"
                      THEN BASE_A \union
                             (IF TamperPlan THEN {FOREIGN_FILE} ELSE {})
                      ELSE BASE_B)}) <= 1

NoConcurrentWrites ==
  \A f \in ALL_FILES :
    Cardinality({p \in BUILDERS : f \in editing[p]}) <= 1

NoSharedTitle ==
  \A f \in ALL_FILES :
    Cardinality({p \in BUILDERS : f \in ownership[p]}) <= 1

\* The request is never finished with unless it was serviced or no request rose.
NeedHandled ==
  (~noticed \/ serviced)

==============================================================================
