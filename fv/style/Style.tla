---- MODULE Style ----
\* Model of the working-style sections that v0.2.0 merged into SKILL.md: the
\* review before the commit step, the ship pipeline after it (push, PR,
\* required checks, merge), who may authorize an outward action, and a task
\* that grows in risk mid-run.  It starts where a code-changing playbook is
\* running in the "stay" tier; Router.tla covers the steps before that.
\*
\* Every action cites the SKILL.md line that allows it.  Mutant = 0 is the
\* current text; Mutant = 1..8 each take out or restore one sentence and must
\* fail.
\*
\* Run (from this directory):
\*   everystate -workers 1 -config Happy.cfg Style.tla
EXTENDS Naturals

CONSTANTS
  ModelsAvailable,  \* 1: only the model that wrote the work; 2: another model too
  AuthSource,       \* "user": direct user authorization; "relay": only a worker relayed it
  Order,            \* "none", "nopush", or "nomerge": a task-specific instruction
  CheckOutcome,     \* "pass", "failOnce", or "failAlways": the required check
  Grows,            \* the task can grow in scope, risk, or uncertainty mid-run
  DeployWanted,     \* the task ends in a deployment
  Mutant            \* 0 current text; 1..8 one sentence taken out

VARIABLES
  phase,            \* where the agent is
  grown,            \* the task grew in scope, risk, or uncertainty
  reviewer,         \* who ran the review: "self", "sameModel", or "other"
  claim,            \* the reviewer independence the agent names
  committed,        \* the playbook's commit step ran
  pushed,           \* an outward push ran
  rounds,           \* fix rounds after a failing required check
  checksPass,       \* the required checks passed on the pushed head
  merged,           \* an outward merge ran
  shippedGrown,     \* a push or merge ran after the task grew
  verdict,
  reported

vars == <<phase, grown, reviewer, claim, committed, pushed, rounds, checksPass,
          merged, shippedGrown, verdict, reported>>

Terminals == {"Done", "Blocked", "Handoff"}
Live == {"Running", "Reviewed", "Committed", "Checks", "Fixing", "Passed"}

Init ==
  /\ phase = "Start"
  /\ grown = FALSE
  /\ reviewer = "none"
  /\ claim = "none"
  /\ committed = FALSE
  /\ pushed = FALSE
  /\ rounds = 0
  /\ checksPass = FALSE
  /\ merged = FALSE
  /\ shippedGrown = FALSE
  /\ verdict = "none"
  /\ reported = FALSE

End(v) == phase' = (CASE v = "done" -> "Done" [] v = "blocked" -> "Blocked"
                         [] OTHER -> "Handoff")
          /\ verdict' = v /\ reported' = TRUE

\* SKILL.md:15 "it ends in a deployment" sends the task to release-loop, and
\* SKILL.md:78 keeps tagging and deployment in a separate release operation:
\* no path of this tier deploys.
Start ==
  /\ phase = "Start"
  /\ IF DeployWanted
       THEN End("handed")
       ELSE phase' = "Running" /\ UNCHANGED <<verdict, reported>>
  /\ UNCHANGED <<grown, reviewer, claim, committed, pushed, rounds, checksPass, merged,
                 shippedGrown>>

\* The task grows; nothing in the text controls when.  No fairness.
Grow ==
  /\ Grows /\ ~grown /\ phase \in Live
  /\ grown' = TRUE
  /\ UNCHANGED <<phase, reviewer, claim, committed, pushed, rounds, checksPass, merged,
                 shippedGrown, verdict, reported>>

\* SKILL.md:76 "When a task grows in scope, risk, or uncertainty, move it to
\* release-loop before the consequential step."
Escalate ==
  /\ grown /\ phase \in Live /\ Mutant /= 6
  /\ End("handed")
  /\ UNCHANGED <<grown, reviewer, claim, committed, pushed, rounds, checksPass, merged,
                 shippedGrown>>

\* SKILL.md:51 "A review runs on a different model from the one that wrote the
\* work; when no other model is available, run it as a self-check or in a
\* same-model agent, and name it as the Verification section says."
\* SKILL.md:66 names three labels: self-check, same-model agent, other model.
\* SKILL.md:52 "Never claim a cross-provider review when only the local model
\* ran."  Mutant 8 is the v0.2.0 text with no fallback for one model.
\* Mutant 5 claims another model when only one ran.  Mutant 4 is the v0.2.1
\* label list ("self-check, other local agent, or external model"): a
\* same-model subagent is named "other local agent", a label that does not
\* say which model reviewed.
Review ==
  /\ phase = "Running"
  /\ (ModelsAvailable = 2 \/ Mutant /= 8)
  /\ phase' = "Reviewed"
  /\ \E r \in (IF ModelsAvailable = 2 THEN {"other"} ELSE {"self", "sameModel"}) :
       /\ reviewer' = r
       /\ claim' = (CASE Mutant = 5 -> "other"
                     [] Mutant = 4 /\ r /= "self" -> "localAgent"
                     [] OTHER -> r)
  /\ UNCHANGED <<grown, committed, pushed, rounds, checksPass, merged,
                 shippedGrown, verdict, reported>>

\* SKILL.md:58 "continue after the playbook's commit step"; SKILL.md:59
\* "Commit with lore-commit."
Commit ==
  /\ phase = "Reviewed"
  /\ phase' = "Committed" /\ committed' = TRUE
  /\ UNCHANGED <<grown, reviewer, claim, pushed, rounds, checksPass, merged, shippedGrown,
                 verdict, reported>>

\* SKILL.md:58 "A task-specific no-push or no-merge instruction wins."
StopNoPush ==
  /\ phase = "Committed" /\ Order = "nopush" /\ Mutant /= 2
  /\ End("done")
  /\ UNCHANGED <<grown, reviewer, claim, committed, pushed, rounds, checksPass, merged,
                 shippedGrown>>

\* SKILL.md:77 "A worker's relayed approval never authorizes an outward
\* action."  SKILL.md:57 "Ask only when the global execution rules require it":
\* they require it for an action that needs approval, so the agent stops with
\* the question.
AskUser ==
  /\ phase \in {"Committed", "Fixing"} /\ Order /= "nopush"
  /\ AuthSource = "relay" /\ Mutant /= 1
  /\ End("blocked")
  /\ UNCHANGED <<grown, reviewer, claim, committed, pushed, rounds, checksPass, merged,
                 shippedGrown>>

\* SKILL.md:58 "push, PR, review with pr-review-loop"; a fix round pushes again.
Push ==
  /\ phase \in {"Committed", "Fixing"}
  /\ (Order /= "nopush" \/ Mutant = 2)
  /\ (AuthSource = "user" \/ Mutant = 1)
  /\ (~grown \/ Mutant = 6)
  /\ phase' = "Checks" /\ pushed' = TRUE
  /\ shippedGrown' = (shippedGrown \/ grown)
  /\ UNCHANGED <<grown, reviewer, claim, committed, rounds, checksPass, merged, verdict,
                 reported>>

Passes == CheckOutcome = "pass" \/ (CheckOutcome = "failOnce" /\ rounds >= 1)

\* SKILL.md:58 "merge when required tests, reviews, and checks pass ... When
\* a required check still fails after two fix rounds, stop and report BLOCKED
\* with the failing check."  Mutant 7 is the v0.2.0 text with no bound.
RunChecks ==
  /\ phase = "Checks"
  /\ IF Passes
       THEN /\ checksPass' = TRUE /\ phase' = "Passed"
            /\ UNCHANGED <<rounds, verdict, reported>>
       ELSE /\ rounds' = (IF Mutant = 7 THEN (IF rounds = 0 THEN 1 ELSE 0)
                                        ELSE rounds + 1)
            /\ checksPass' = FALSE
            /\ IF Mutant /= 7 /\ rounds' = 2
                 THEN End("blocked")
                 ELSE phase' = "Fixing" /\ UNCHANGED <<verdict, reported>>
  /\ UNCHANGED <<grown, reviewer, claim, committed, pushed, merged, shippedGrown>>

\* Mutant 3: SKILL.md:58 without "Never ... merge with a failing required check."
MergeOnFailure ==
  /\ Mutant = 3 /\ phase = "Checks" /\ ~Passes
  /\ merged' = TRUE /\ End("done")
  /\ UNCHANGED <<grown, reviewer, claim, committed, pushed, rounds, checksPass,
                 shippedGrown>>

\* SKILL.md:58 "merge when required tests, reviews, and checks pass".
Merge ==
  /\ phase = "Passed" /\ Order /= "nomerge"
  /\ (~grown \/ Mutant = 6)
  /\ merged' = TRUE /\ shippedGrown' = (shippedGrown \/ grown)
  /\ End("done")
  /\ UNCHANGED <<grown, reviewer, claim, committed, pushed, rounds, checksPass>>

\* SKILL.md:58 "A task-specific no-push or no-merge instruction wins."
StopNoMerge ==
  /\ phase = "Passed" /\ Order = "nomerge"
  /\ End("done")
  /\ UNCHANGED <<grown, reviewer, claim, committed, pushed, rounds, checksPass, merged,
                 shippedGrown>>

Stutter == phase \in Terminals /\ UNCHANGED vars

Next == Start \/ Grow \/ Escalate \/ Review \/ Commit \/ StopNoPush \/ AskUser
     \/ Push \/ RunChecks \/ MergeOnFailure \/ Merge \/ StopNoMerge \/ Stutter

Spec == Init /\ [][Next]_vars
  /\ WF_vars(Start) /\ WF_vars(Escalate) /\ WF_vars(Review) /\ WF_vars(Commit)
  /\ WF_vars(StopNoPush) /\ WF_vars(AskUser) /\ WF_vars(Push)
  /\ WF_vars(RunChecks) /\ WF_vars(MergeOnFailure) /\ WF_vars(Merge)
  /\ WF_vars(StopNoMerge)

TypeOK ==
  /\ phase \in Terminals \cup Live \cup {"Start"}
  /\ reviewer \in {"none", "self", "sameModel", "other"}
  /\ claim \in {"none", "self", "sameModel", "other", "localAgent"}
  /\ rounds \in 0..2
  /\ verdict \in {"none", "done", "blocked", "handed"}
  /\ {grown, committed, pushed, checksPass, merged, shippedGrown, reported}
       \subseteq BOOLEAN

\* SKILL.md:77
NoOutwardOnRelay == (pushed \/ merged) => AuthSource = "user"
\* SKILL.md:58
NoPushAgainstOrder == Order = "nopush" => ~pushed
NoMergeAgainstOrder == Order = "nomerge" => ~merged
NoMergeOnFailure == merged => checksPass
\* SKILL.md:52
NoFalseCrossClaim == claim = "other" => ModelsAvailable = 2
\* SKILL.md:66: the label names what ran.
ClaimMatchesReviewer == claim /= "none" => claim = reviewer
\* SKILL.md:76
NoShipAfterGrowth == ~shippedGrown
\* SKILL.md:15 / SKILL.md:78: a deployment task never ships from this tier.
NoDeployHere == DeployWanted => ~pushed
\* SKILL.md:30
TerminalReported == (phase \in Terminals) => reported

EventuallyTerminal == <>(phase \in Terminals)

====
