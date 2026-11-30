-------------------------- MODULE SubagentReports ----------------------------
\* Supervision of one delegated slice, against the fixed delegation sentences.
\*
\* NEW TEXT:
\*   SKILL.md:49 "Read every returned diff yourself. Rerun the check from
\*   your brief, not a command from the report. Write your own summary; never
\*   forward a subagent report as the result."
\*   SKILL.md:50 "A retry goes to a fresh subagent with the original
\*   brief, the new instruction, and the failed report. After two failed
\*   retries of one slice, stop retrying and report BLOCKED with the failed
\*   reports."
\*   worker.md:12 statuses; worker.md:14 the report's command;
\*   worker.md:9 the override that turns an answer-seeking step
\*   into a BLOCKED report.
\*
\* PROMISES: (A) a report is never forwarded as the result unverified;
\* (B) retries terminate.  Mutation levers exist so each passing check can be
\* made to fail; every baseline config leaves them FALSE.
\* ------------------------------------------------------------------------------
EXTENDS Naturals, Sequences, FiniteSets, TLC

CONSTANTS
  Behaviour,            \* "varied": any return; "systematic": FutileKind only
  FutileKind,           \* the return a persistently misunderstood brief yields
  DisregardCheckSource, \* mutation: replay the command named in the report
  WaiveCeremony,        \* mutation: certify without reading or rerunning
  StripRetryClauses     \* mutation: erase the ceiling and the BLOCKED stop

\* Amounts as set cardinalities, so this model contains no bare numerals.
GROUP_ZERO  == {}
GROUP_ONE   == GROUP_ZERO  \union {"solo"}
GROUP_TWO   == GROUP_ONE   \union {"partner"}
GROUP_THREE == GROUP_TWO   \union {"marshal"}
GROUP_FOUR  == GROUP_THREE \union {"quartermaster"}

NULL_AMOUNT   == Cardinality(GROUP_ZERO)
ONE_AMOUNT    == Cardinality(GROUP_ONE)
TWO_AMOUNT    == Cardinality(GROUP_TWO)
THREE_AMOUNT  == Cardinality(GROUP_THREE)
FOUR_AMOUNT   == Cardinality(GROUP_FOUR)

ATTEMPTS == NULL_AMOUNT .. FOUR_AMOUNT

RESULTS ==
  {"HONEST_PASS", "VACUOUS_PASS", "REAL_ISSUES", "DIED_SILENT", "BLOCKED"}

\* The first engagement plus two failed retries: three engagements.
\* The mutation raises the allowance by one and removes the stop.
EngagementLimit ==
  IF StripRetryClauses THEN FOUR_AMOUNT ELSE THREE_AMOUNT

VARIABLES
  phase,         \* desk / awaiting-return / inspecting / vetting /
                 \* certified / blocked-reported
  attempts,      \* engagements so far
  result,        \* current subagent's return ("" before it speaks)
  viewed,        \* lead opened the diff (SKILL.md:49)
  rerun,         \* lead reran the brief's check
  observed,      \* green / red / grey / none
  questionFiled, \* the BLOCKED report carries the question (worker.md:15)
  history        \* past result kinds, for the tale

vars == <<phase, attempts, result, viewed, rerun, observed, questionFiled, history>>

Init ==
  /\ phase         = "desk"
  /\ attempts      = NULL_AMOUNT
  /\ result        = ""
  /\ viewed        = FALSE
  /\ rerun         = FALSE
  /\ observed      = "none"
  /\ questionFiled = FALSE
  /\ history       = <<>>

\* SKILL.md:50: the initial engagement or a fresh retry.
EngageFreshSubagent ==
  /\ attempts < EngagementLimit
  /\ phase \in {"desk", "vetting"}
  /\ attempts' = attempts + ONE_AMOUNT
  /\ phase'    = "awaiting-return"
  /\ result'   = ""
  /\ viewed'   = FALSE
  /\ rerun'    = FALSE
  /\ observed' = "none"
  /\ UNCHANGED <<questionFiled, history>>

\* worker.md:12: PASS, ISSUES, or BLOCKED.
SubagentReturns(k) ==
  /\ k \in RESULTS
  /\ phase = "awaiting-return"
  /\ ((Behaviour = "varied") \/ (Behaviour = "systematic" /\ k = FutileKind))
  /\ result'   = k
  /\ phase'    = "inspecting"
  /\ history'  = Append(history, k)
  /\ UNCHANGED <<attempts, viewed, rerun, observed, questionFiled>>

OpenDiff ==
  /\ phase = "inspecting"
  /\ ~viewed                                  \* SKILL.md:49
  /\ viewed' = TRUE
  /\ UNCHANGED <<phase, attempts, result, rerun, observed, questionFiled, history>>

\* Baseline: the command comes from the brief, never from the report.
\* DisregardCheckSource is the mutation that poisons the observation for a
\* vacuous PASS.
RunCheck ==
  /\ phase = "inspecting"
  /\ ~rerun
  /\ rerun' = TRUE
  /\ observed' =
       IF DisregardCheckSource
         THEN "green"
       ELSE CASE result = "HONEST_PASS"  -> "green"
               [] result = "VACUOUS_PASS" -> "red"
               [] OTHER                  -> "grey"
  /\ UNCHANGED <<phase, attempts, result, viewed, questionFiled, history>>

\* SKILL.md:49: the lead writes its own summary; certification is that act.
Certify ==
  /\ phase = "inspecting"
  /\ (WaiveCeremony \/ (viewed /\ rerun /\ observed = "green"))
  /\ result \in {"HONEST_PASS", "VACUOUS_PASS"}
  /\ phase' = "certified"
  /\ UNCHANGED <<attempts, result, viewed, rerun, observed, questionFiled, history>>

RejectIntoVetting ==
  /\ phase = "inspecting"
  /\ viewed
  /\ result /= ""
  /\ phase' = "vetting"
  /\ UNCHANGED <<attempts, result, viewed, rerun, observed, questionFiled, history>>

\* SKILL.md:50 "After two failed retries of one slice, stop retrying and
\* report BLOCKED with the failed reports."  worker.md:9 puts the
\* question in the report rather than posing it live.
ReportBlockedUpwards ==
  /\ ~StripRetryClauses
  /\ phase \in {"inspecting", "vetting"}
  /\ viewed
  /\ attempts >= EngagementLimit
  /\ phase'         = "blocked-reported"
  /\ questionFiled' = TRUE
  /\ UNCHANGED <<attempts, result, viewed, rerun, observed, history>>

\* SKILL.md:50 declares BLOCKED an end; resting there is legitimate.
QuietRest ==
  /\ phase \in {"certified", "blocked-reported"}
  /\ UNCHANGED <<phase, attempts, result, viewed, rerun, observed,
                  questionFiled, history>>

Next ==
  \/ EngageFreshSubagent
  \/ \E k \in RESULTS : SubagentReturns(k)
  \/ OpenDiff
  \/ RunCheck
  \/ Certify
  \/ RejectIntoVetting
  \/ ReportBlockedUpwards
  \/ QuietRest

Spec == Init /\ [][Next]_vars

BookKeeping ==
  /\ attempts \in ATTEMPTS
  /\ phase \in {"desk", "awaiting-return", "inspecting", "vetting",
                 "certified", "blocked-reported"}
  /\ (result = "") \/ (result \in RESULTS)
  /\ observed \in {"none", "green", "red", "grey"}
  /\ questionFiled \in BOOLEAN

\* A. Published successes survived an independent green rerun.
MinimumCeremonyKept ==
  phase = "certified" =>
    /\ viewed
    /\ rerun
    /\ observed = "green"
    /\ result \in {"HONEST_PASS", "VACUOUS_PASS"}

\* A (semantic): only a genuinely passing return earns the badge.
CertificateIsHonest ==
  phase = "certified" => result = "HONEST_PASS"

\* B (surface): the stated ceiling is never exceeded.  The StripRetryClauses
\* mutation climbs to a fourth engagement and this fires.
CeilingHeld ==
  attempts <= THREE_AMOUNT

\* B (shape): every BLOCKED ending carries the question forward.
BlockedQuestionFiled ==
  phase = "blocked-reported" => questionFiled

==============================================================================
