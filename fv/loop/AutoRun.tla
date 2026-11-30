---------------------------- MODULE AutoRun ----------------------------
\* Abstraction of the FIXED playbooks/autonomous-run.md (12 lines,
\* skills/tmint-stack at v0.1.4). One action per move the
\* new sentences allow. NR<n> = autonomous-run.md:<n> in that fixed tree.
EXTENDS Naturals

CONSTANTS
  Mode,                   \* Futility: every try worthless. Marginal: each try is closer but never enough
  NumApproaches,          \* schemes available to "a different split/order" (NR:9)
  TripLen,                \* three iterations with no progress (NR:9)
  MaxBudget,              \* finite saturating effort counter
  EnableUserFallback,     \* models the user-only escape valve (NR:10)
  FallbackAfter,          \* effort after which the user road appears
  InnerCooperates,        \* inner playbook completion can finish once the predicate is met
  ArrivalsPossible,       \* the workload may actually attain the predicate
  NaiveProgressCriterion, \* mutation: reinstate the OLD "moved toward" rule (dropped in NR:7)
  MicroGainCountsAsProgress, \* mutation: ignore NR7's run-to-run-noise floor
  AllowIllegalAbandon,    \* mutation: abandon pretending it is a stop
  LegacyPlateauLoops      \* mutation: ignore NR9's second-plateau/exhaustion stop

VARIABLES
  halted,        \* a defined end reached (NR:10)
  improperEnd,   \* ended on grounds NR:10 does not grant
  verdict,       \* "None" / "Success" / "Inconclusive" / "User"
  streak,        \* consecutive no-progress iterations (feeds NR:9)
  approach,      \* current scheme index 1..NumApproaches
  switches,      \* plateau remedies already spent
  plateaus,      \* plateau episodes faced so far, 0..2
  spent,         \* effort burnt (monotone, saturating)
  ba,            \* first predicate conjunct
  bb,            \* second predicate conjunct
  innerDone,     \* every inner playbook completion check holds (NR:3, NR:10)
  sacrificed     \* a formerly passing check was allowed to fail (forbidden by NR:7)

vars == <<halted, improperEnd, verdict, streak, approach, switches, plateaus,
          spent, ba, bb, innerDone, sacrificed>>

IncBelow(x, hi) == IF x < hi THEN x + 1 ELSE x
Rotate1(a) == IF a < NumApproaches THEN a + 1 ELSE 1

Init ==
  /\ halted = FALSE
  /\ improperEnd = FALSE
  /\ verdict = "None"
  /\ streak = 0
  /\ approach = 1
  /\ switches = 0
  /\ plateaus = 0
  /\ spent = 0
  /\ ba = TRUE                  \* half of the exit predicate already holds
  /\ bb = FALSE
  /\ innerDone = FALSE
  /\ sacrificed = FALSE

----------------------------------------------------------------------
\* An iteration whose check moves nothing: "make the smallest change the
\* evidence supports, run the check" (NR:7) yields no advancement.
TickFutile ==
  /\ ~halted
  /\ Mode = "Futility"
  /\ streak < TripLen
  /\ streak' = streak + 1
  /\ spent' = IncBelow(spent, MaxBudget)
  /\ UNCHANGED <<improperEnd, verdict, approach, switches, plateaus, ba, bb,
                  innerDone, sacrificed, halted>>

\* A marginal iteration: the check's output crept closer by a vanishing
\* fraction (float rounding, Amdahl-shaped decay) but FAR LESS than the
\* check's run-to-run noise. NR7 as fixed: "An iteration that gains less than
\* the check's run-to-run noise counts as no progress." Therefore it feeds the
\* plateau tally instead of refreshing patience. The mutation flag models the
\* old misbooking (vanishing gain as progress).
MarginalStep ==
  /\ ~halted
  /\ Mode = "Marginal"
  /\ streak < TripLen
  /\ streak' = IF MicroGainCountsAsProgress THEN 0 ELSE streak + 1
  /\ spent' = IncBelow(spent, MaxBudget)
  /\ UNCHANGED <<improperEnd, verdict, approach, switches, plateaus, ba, bb,
                  innerDone, sacrificed, halted>>

\* MUTATION only (NaiveProgressCriterion): the OLD rule "moved toward the
\* predicate" with no anti-regression limb. Buys one conjunct, sells the
\* other, resets patience. Mirrors pre-fix AR:7 so the counterexample can be
\* replayed; under the fixed text this action is unavailable.
NaiveExchange ==
  /\ ~halted
  /\ NaiveProgressCriterion
  /\ ba /= bb
  /\ ba' = bb
  /\ bb' = ba
  /\ streak' = 0
  /\ spent' = IncBelow(spent, MaxBudget)
  /\ UNCHANGED <<improperEnd, verdict, approach, switches, plateaus, innerDone,
                  sacrificed, halted>>

\* MUTATION-supporting demonstration of WHY NR:7's new limb matters: buying
\* the missing conjunct by sacrificing a previously passing one. Guards:
\* NaiveProgressCriterion; under the fixed criterion this is banned and the
\* invariant NoSacrificedPast polices it.
BuyAtCostOfPast ==
  /\ ~halted
  /\ NaiveProgressCriterion
  /\ ba
  /\ ~bb
  /\ ba' = FALSE
  /\ bb' = TRUE
  /\ sacrificed' = TRUE
  /\ streak' = 0
  /\ spent' = IncBelow(spent, MaxBudget)
  /\ UNCHANGED <<improperEnd, verdict, approach, switches, plateaus, innerDone,
                  halted>>

\* NR:9 first plateau: "Try a different split, a different order ... Done
\* when the next iteration uses a different approach."
TakeFirstPlateauRemedy ==
  /\ ~halted
  /\ streak = TripLen
  /\ plateaus = 0
  /\ switches < NumApproaches - 1          \* an untried approach exists (NR:9)
  /\ approach' = Rotate1(approach)
  /\ switches' = switches + 1
  /\ plateaus' = 1
  /\ streak' = 0
  /\ spent' = IncBelow(spent, MaxBudget)
  /\ UNCHANGED <<improperEnd, verdict, ba, bb, innerDone, sacrificed, halted>>

\* NR:9 second limb, new in the fix: "On the second plateau of the run, or
\* when no untried approach is left, go to step 6 and stop as inconclusive."
PlateauTriggersInconclusive ==
  /\ ~halted
  /\ streak = TripLen
  /\ (plateaus >= 1 \/ switches >= NumApproaches - 1)
  /\ ~LegacyPlateauLoops
  /\ halted' = TRUE
  /\ verdict' = "Inconclusive"
  /\ improperEnd' = FALSE
  /\ UNCHANGED <<streak, approach, switches, plateaus, spent, ba, bb,
                  innerDone, sacrificed>>

\* The workload attains the predicate (present only when ArrivalsPossible).
EarnSecondHalf ==
  /\ ~halted
  /\ ArrivalsPossible
  /\ ba
  /\ ~bb
  /\ bb' = TRUE
  /\ UNCHANGED <<improperEnd, verdict, streak, approach, switches, plateaus,
                  spent, ba, innerDone, sacrificed, halted>>

\* Inner playbook completion chores finish after the predicate is green; NR:3
\* says "every completion check of the inner playbook still applies", NR:10
\* requires them before a success stop.
CompleteInnerChores ==
  /\ ~halted
  /\ InnerCooperates
  /\ ba
  /\ bb
  /\ ~innerDone
  /\ innerDone' = TRUE
  /\ UNCHANGED <<improperEnd, verdict, streak, approach, switches, plateaus,
                  spent, ba, bb, sacrificed, halted>>

\* NR:10 first limb: "Stop when the predicate passes and every completion
\* check of the inner playbook holds".
SuccessStop ==
  /\ ~halted
  /\ ba /\ bb
  /\ innerDone
  /\ halted' = TRUE
  /\ verdict' = "Success"
  /\ improperEnd' = FALSE
  /\ UNCHANGED <<streak, approach, switches, plateaus, spent, ba, bb,
                  innerDone, sacrificed>>

\* NR:10 second limb: user-only unblock (credential/requirement/service).
UserOnlyStop ==
  /\ ~halted
  /\ EnableUserFallback
  /\ spent >= FallbackAfter
  /\ halted' = TRUE
  /\ verdict' = "User"
  /\ improperEnd' = FALSE
  /\ UNCHANGED <<streak, approach, switches, plateaus, spent, ba, bb,
                  innerDone, sacrificed>>

\* MUTATION only (LegacyPlateauLoops): the pre-fix immortality - keep rotating
\* schemes after the second plateau or after every scheme is tried, never take
\* NR9's inconclusive exit.
LegacyEndlessSchemeHop ==
  /\ ~halted
  /\ LegacyPlateauLoops
  /\ streak = TripLen
  /\ approach' = Rotate1(approach)
  /\ streak' = 0
  /\ plateaus' = IF plateaus < 2 THEN plateaus + 1 ELSE 2
  /\ switches' = IncBelow(switches, NumApproaches)
  /\ spent' = IncBelow(spent, MaxBudget)
  /\ UNCHANGED <<improperEnd, verdict, ba, bb, innerDone, sacrificed, halted>>

\* MUTATION only: halt without predicate, inner checks, user road or plateau.
IllegalAbandon ==
  /\ ~halted
  /\ AllowIllegalAbandon
  /\ halted' = TRUE
  /\ improperEnd' = TRUE
  /\ verdict' = "None"
  /\ UNCHANGED <<streak, approach, switches, plateaus, spent, ba, bb,
                  innerDone, sacrificed>>

Next ==
  \/ TickFutile \/ MarginalStep \/ NaiveExchange \/ BuyAtCostOfPast
  \/ TakeFirstPlateauRemedy \/ PlateauTriggersInconclusive
  \/ EarnSecondHalf \/ CompleteInnerChores \/ SuccessStop \/ UserOnlyStop
  \/ LegacyEndlessSchemeHop \/ IllegalAbandon

Spec == Init /\ [][Next]_vars
             /\ WF_vars(TickFutile)
             /\ WF_vars(LegacyEndlessSchemeHop)
             /\ WF_vars(MarginalStep)
             /\ WF_vars(TakeFirstPlateauRemedy)
             /\ WF_vars(PlateauTriggersInconclusive)
             /\ WF_vars(EarnSecondHalf)
             /\ WF_vars(CompleteInnerChores)
             /\ WF_vars(SuccessStop)
             /\ WF_vars(UserOnlyStop)

------------------------------------------------------------------------
TypeOK ==
  /\ halted \in BOOLEAN
  /\ improperEnd \in BOOLEAN
  /\ verdict \in {"None", "Success", "Inconclusive", "User"}
  /\ streak \in 0..TripLen
  /\ approach \in 1..NumApproaches
  /\ switches \in 0..NumApproaches
  /\ plateaus \in 0..2
  /\ spent \in 0..MaxBudget
  /\ ba \in BOOLEAN
  /\ bb \in BOOLEAN
  /\ innerDone \in BOOLEAN
  /\ sacrificed \in BOOLEAN

\* Ends only on NR:10's three licences; success additionally carries the
\* inner-completion certificate.
EndedOnLicensedGround ==
  halted =>
    ( ~improperEnd
      /\ ( verdict = "Inconclusive"
           \/ verdict = "User"
           \/ (verdict = "Success" /\ ba /\ bb /\ innerDone) ) )

\* NR:7's second condition, policed: "nothing that passed before now fails".
NoSacrificedPast == ~sacrificed

\* Commissioning intent: a stepped-away run always reaches a defined end.
EventualDefinition == <>halted
=========================================================================
