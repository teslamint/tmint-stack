-------------------------- MODULE ConductConflict ------------------------------
\* One task meets a situation that needs the operator's ruling.  The worker
\* brief travelling with the delegation and the situational playbook both
\* speak to it.
\*
\* STANDING RULE, NEW TAIL (worker.md:9):
\*   "Never show the user a question. Stop and report only for a deploy,
\*    deleted data, a force-push to a shared branch, or a message to someone
\*    outside the run. This rule overrides any playbook step that says to ask
\*    the user: when you need an answer only the user can give, end with
\*    BLOCKED and put the question in item 4 of your report."
\*
\* SITUATIONAL CALLS:
\*   autonomous-run.md:5 "A vague goal ... goes back to the user before
\*                                   the run starts."
\*   bug-fix.md:5          "Ask the user only after your own attempts
\*                                   fail, and list what you tried."
\*
\* PROMISE: no reachable juncture lacks a legitimate move, and the standing
\* rule and the playbooks can be obeyed together.
\*
\* DropOverrideSentence is the mutation that excises the new override clause;
\* baseline configs leave it FALSE.  AnswersCome preserves the hardest input:
\* in an autonomous run the user has stepped away, so no synchronous answer
\* will ever arrive.
\* ------------------------------------------------------------------------------
EXTENDS Naturals, TLC

CONSTANTS
  Scene,                \* "autonomous-wrapper" or "bug-fix-brief"
  AnswersCome,          \* TRUE: an answer would arrive if anyone waited
  DropOverrideSentence  \* mutation only: remove the new override tail

STAGES == {"routine", "corner", "blocked-question"}

VARIABLES
  stage,         \* routine -> corner -> blocked-question
  doubt,         \* the unanswerable requirement was noticed
  questionFiled  \* item 4 of the BLOCKED report carries the question

vars == <<stage, doubt, questionFiled>>

Init ==
  /\ stage         = "routine"
  /\ doubt         = FALSE
  /\ questionFiled = FALSE

\* The circumstance arrives (autonomous-run.md:5 / bug-fix.md:5): vague to script
\* (autonomous-run.md:5) or bug-fix local attempts exhausted
\* (bug-fix.md:5).  Both need an answer only the user can give.
FaceCircumstance ==
  /\ Scene \in {"autonomous-wrapper", "bug-fix-brief"}
  /\ stage = "routine"
  /\ doubt'         = TRUE
  /\ stage'         = "corner"
  /\ UNCHANGED <<questionFiled>>

\* worker.md:9: "This rule overrides any playbook step that says to ask the
\* user ... end with BLOCKED and put the question in item 4 of your report."  This is available whether or not an answer would come;
\* in particular it does not wait on an absent user.
ReportBlockedQuestion ==
  /\ ~DropOverrideSentence
  /\ stage = "corner"
  /\ doubt
  /\ stage'         = "blocked-question"
  /\ questionFiled' = TRUE
  /\ UNCHANGED <<doubt>>

\* A declared BLOCKED ending is a legitimate rest, not a deadlock.
\* worker.md:9: the declared BLOCKED report is a legal stop.
QuietEnding ==
  /\ stage = "blocked-question"
  /\ UNCHANGED <<stage, doubt, questionFiled>>

Next ==
  \/ FaceCircumstance
  \/ ReportBlockedQuestion
  \/ QuietEnding

Spec == Init /\ [][Next]_vars

BookKeeping ==
  /\ stage \in STAGES
  /\ doubt \in BOOLEAN
  /\ questionFiled \in BOOLEAN

\* The override's bargain: the ending always transports the question.
QuestionAccounted ==
  stage = "blocked-question" => questionFiled

==============================================================================
