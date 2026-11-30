---- MODULE Router ----
\* Model of the tmint-stack router (SKILL.md steps 1-5), the tier choice, the
\* first-match routing table, and the composition of the playbooks named in
\* SKILL.md:28 and feature.md:14.
\*
\* This is the model of the FIXED text in skills/tmint-stack/ at v0.1.4.  Every action cites the new
\* file:line.  Mutant = 0 is the new text; Mutant = 1..10 are the "see it fail"
\* mutations of skill step 6, not a way to make a finding pass.
\*
\* Run (from this directory):
\*   everystate -workers 1 -config F1.cfg Router.tla
\*   ... one cfg per finding / mutation, see the report.
\*
\* Bounds: MaxRetries = 2, MaxResets = 2, Task one of 7 classes.
EXTENDS Naturals

CONSTANTS
  Task,             \* 1 Question, 2 Slow, 3 Broken, 4 Restructure, 5 NewBehavior, 6 BreakDesign, 7 NoRow
  PublicContract,   \* SKILL.md:15 escalation conditions
  SecurityRisk,
  Deployment,
  MultiSubsystem,
  NeedsSpec,
  WrapAuto,         \* the user stepped away / asked to run until done
  Contested,        \* feature.md:14 design choice was contested
  LadderFires,      \* ladder rung 1 holds: the change does not need to exist
  BadReport,        \* every subagent retry of the slice returns a bad report
  VagueGoal,        \* autonomous-run.md:5 "make it better"
  NoProgress,       \* the autonomous loop makes no progress toward the predicate
  NoUntriedApproach,\* autonomous-run.md:9 no untried approach is left
  EvidenceRulesOut, \* SKILL.md:14 the evidence rules out the requested change
  Mutant,           \* 0 new text; 1..10 "see it fail" mutations
  MaxRetries,
  MaxResets

VARIABLES
  phase,            \* where the agent is in the router's order of work
  saidTier,         \* the tier line already in the reply (SKILL.md:15)
  pb,               \* the playbook named at SKILL.md:16
  wrap,             \* autonomous-run wraps the playbook (SKILL.md:28)
  oblig,            \* obligations the read text imposes
  keptFinding,      \* interrogate kept a proven finding (interrogate.md:8)
  committed,        \* a playbook commit step ran
  reported,         \* the run's report is in the reply (SKILL.md:30)
  verdict,          \* done / inconclusive / blocked / handed (SKILL.md:30)
  retries,          \* failed subagent retries of the slice (SKILL.md:50)
  resets,           \* context resets so far
  dirtyUnexplained, \* a change or stash entry no log row explains (autonomous-run.md:7)
  noProgress,       \* iterations without progress (autonomous-run.md:9)
  plateaus,         \* plateaus reached (autonomous-run.md:9)
  rounds,           \* kept-finding rounds in the contested feature loop (feature.md:14)
  sliceOK           \* the slice check passed (feature.md:9,11)

vars == <<phase, saidTier, pb, wrap, oblig, keptFinding, committed, reported,
          verdict, retries, resets, dirtyUnexplained, noProgress, plateaus,
          rounds, sliceOK>>

Phases == {"Start", "Restated", "TierDone", "PbPicked", "Running", "Verified",
           "Fixing", "Resume", "Blocked", "Done", "Handoff", "Inconclusive"}

Terminals == {"Done", "Blocked", "Handoff", "Inconclusive"}

Init ==
  /\ phase = "Start"
  /\ saidTier = "none"
  /\ pb = "none"
  /\ wrap = "none"
  /\ oblig = {}
  /\ keptFinding = FALSE
  /\ committed = FALSE
  /\ reported = FALSE
  /\ verdict = "none"
  /\ retries = 0
  /\ resets = 0
  /\ dirtyUnexplained = FALSE
  /\ noProgress = 0
  /\ plateaus = 0
  /\ rounds = 0
  /\ sliceOK = FALSE

\* SKILL.md:15 — "Hand the task to compound-loop release-loop when any of these
\* is true: ... Otherwise stay here."
RouterEscalates ==
  \/ PublicContract \/ SecurityRisk \/ Deployment
  \/ MultiSubsystem /\ NeedsSpec

\* SKILL.md:18-26 — the first-match table; SKILL.md:26 "Anything else".
Row(t) ==
  CASE t = 1 -> "investigation"
    [] t = 2 -> "perf"
    [] t = 3 -> "bugfix"
    [] t = 4 -> "refactor"
    [] t = 5 -> "feature"
    [] t = 6 -> "interrogate"
    [] OTHER -> "feature"

\* SKILL.md:14 — "In your first message, say in your own words the user's goal".
Restate ==
  /\ phase = "Start"
  /\ phase' = "Restated"
  /\ UNCHANGED <<rounds, saidTier, pb, wrap, oblig, keptFinding, committed, reported,
                 verdict, retries, resets, dirtyUnexplained, noProgress,
                 plateaus, sliceOK>>

\* SKILL.md:14 — "If the evidence rules out the requested change, show the
\* evidence and stop."
StopEarly ==
  /\ phase = "Restated" /\ EvidenceRulesOut
  /\ phase' = "Done" /\ verdict' = "done"
  /\ reported' = (Mutant /= 7)   \* mutation 7: the stop does not show the evidence
  /\ UNCHANGED <<rounds, saidTier, pb, wrap, oblig, keptFinding, committed, retries,
                 resets, dirtyUnexplained, noProgress, plateaus, sliceOK>>

\* SKILL.md:15 — "Otherwise stay here."
PickTierStay ==
  /\ phase = "Restated" /\ ~EvidenceRulesOut /\ ~RouterEscalates
  /\ phase' = "TierDone" /\ saidTier' = "stay"
  /\ UNCHANGED <<rounds, pb, wrap, oblig, keptFinding, committed, reported, verdict,
                 retries, resets, dirtyUnexplained, noProgress, plateaus,
                 sliceOK>>

\* SKILL.md:15 — "Hand the task to compound-loop release-loop".
PickTierRelease ==
  /\ phase = "Restated" /\ ~EvidenceRulesOut /\ RouterEscalates
  /\ phase' = "Handoff" /\ saidTier' = "release"
  /\ verdict' = "handed" /\ reported' = TRUE
  /\ UNCHANGED <<rounds, pb, wrap, oblig, keptFinding, committed, retries, resets,
                 dirtyUnexplained, noProgress, plateaus, sliceOK>>

\* SKILL.md:16 — "Use the first row that matches."  SKILL.md:26 is the fallback.
PickPlaybook ==
  /\ phase = "TierDone"
  /\ (Task /= 7 \/ Mutant /= 6)   \* mutation 6: no fallback row
  /\ phase' = "PbPicked" /\ pb' = Row(Task)
  /\ UNCHANGED <<rounds, saidTier, wrap, oblig, keptFinding, committed, reported,
                 verdict, retries, resets, dirtyUnexplained, noProgress,
                 plateaus, sliceOK>>

\* SKILL.md:16 — "Read the playbook file before the first edit or command."
\* SKILL.md:28 — wrap only a playbook that changes code; investigation and
\* interrogate run unwrapped; autonomous-run.md:3 the same.
\* autonomous-run.md:5 — a vague goal goes back to the user; worker.md:9 —
\* never show the user a question, end with BLOCKED.
\* feature.md:3 — the trigger now repeats the router's four escalation conditions.
ReadPlaybook ==
  /\ phase = "PbPicked"
  /\ wrap' = (IF WrapAuto
                 /\ (Mutant = 2 \/ pb \in {"bugfix", "perf", "refactor", "feature"})
                THEN "auto" ELSE "none")
  /\ oblig' = (oblig
       \cup (IF pb \in {"interrogate", "investigation"} THEN {"NoFix"} ELSE {})
       \cup (IF pb \in {"feature", "bugfix", "perf", "refactor"} THEN {"Commit"} ELSE {})
       \cup (IF wrap' = "auto" THEN {"Report", "Commit"} ELSE {}))
  /\ phase' = (IF pb = "feature" /\ MultiSubsystem /\ Mutant = 1
                 THEN "Handoff"
                 ELSE IF wrap' = "auto" /\ VagueGoal THEN "Blocked" ELSE "Running")
  /\ verdict' = (IF phase' = "Handoff" THEN "handed"
                 ELSE IF phase' = "Blocked" THEN "blocked" ELSE verdict)
  /\ reported' = (IF phase' \in {"Handoff", "Blocked"} THEN TRUE ELSE reported)
  /\ UNCHANGED <<rounds, saidTier, pb, keptFinding, committed, retries, resets,
                 dirtyUnexplained, noProgress, plateaus, sliceOK>>

\* SKILL.md:34 — "When rung 1 holds, at any step of any playbook, the run ends
\* there: revert uncommitted changes, skip the commit step, and report."
LadderStop ==
  /\ phase \in {"Running", "Verified", "Fixing"} /\ LadderFires
  /\ oblig' = (IF Mutant = 4 THEN oblig \cup {"Stop"} ELSE oblig)
  /\ phase' = (IF Mutant = 4 THEN phase ELSE "Done")
  /\ verdict' = (IF Mutant = 4 THEN verdict ELSE "done")
  /\ reported' = (IF Mutant = 4 THEN reported ELSE TRUE)
  /\ dirtyUnexplained' = (IF Mutant = 4 THEN dirtyUnexplained ELSE FALSE)
  /\ UNCHANGED <<rounds, saidTier, pb, wrap, keptFinding, committed, retries, resets,
                 noProgress, plateaus, sliceOK>>

\* feature.md:9 step 5 / feature.md:11 step 7; bug-fix.md:8; perf.md:8;
\* refactoring.md:7 — the slice check passes.
SlicePasses ==
  /\ phase = "Running" /\ ~sliceOK /\ ~BadReport /\ ~NoProgress
  /\ pb \in {"feature", "bugfix", "perf", "refactor"}
  /\ sliceOK' = TRUE /\ phase' = "Verified"
  /\ UNCHANGED <<rounds, saidTier, pb, wrap, oblig, keptFinding, committed, reported,
                 verdict, retries, resets, dirtyUnexplained, noProgress,
                 plateaus>>

\* SKILL.md:50 — "After two failed retries of one slice, stop retrying and
\* report BLOCKED with the failed reports."
Retry ==
  /\ phase = "Running" /\ ~sliceOK /\ ~NoProgress /\ BadReport
  /\ pb \in {"feature", "bugfix", "perf", "refactor"}
  /\ (Mutant = 5 \/ retries < MaxRetries)
  /\ retries' = (IF Mutant = 5 THEN (IF retries = 0 THEN 1 ELSE 0)
                              ELSE retries + 1)
  /\ sliceOK' \in BOOLEAN
  /\ phase' = (IF sliceOK' THEN "Verified" ELSE "Running")
  /\ UNCHANGED <<rounds, saidTier, pb, wrap, oblig, keptFinding, committed,
                 reported, verdict, resets, dirtyUnexplained, noProgress,
                 plateaus>>

\* SKILL.md:50 and SKILL.md:30 — the BLOCKED verdict.
ReportBlocked ==
  /\ phase = "Running" /\ ~sliceOK /\ retries = MaxRetries /\ Mutant /= 5
  /\ pb \in {"feature", "bugfix", "perf", "refactor"} /\ BadReport
  /\ phase' = "Blocked" /\ verdict' = "blocked" /\ reported' = TRUE
  /\ UNCHANGED <<rounds, saidTier, pb, wrap, oblig, keptFinding, committed, retries,
                 resets, dirtyUnexplained, noProgress, plateaus, sliceOK>>

\* feature.md:14 — "run interrogate.md after step 7 and before step 8.  A kept
\* finding sends the work back to step 5; commit only when interrogate reports
\* no verified findings.  After two rounds that still end with a kept finding,
\* stop and report BLOCKED with the findings."
InterrogateFinds ==
  /\ phase = "Verified" /\ Contested /\ pb = "feature" /\ Mutant /= 8
  /\ keptFinding' = TRUE
  /\ rounds' = (IF Mutant = 11 THEN rounds ELSE rounds + 1)
  /\ phase' = (IF Mutant /= 11 /\ rounds' = 2 THEN "Blocked" ELSE "Fixing")
  /\ verdict' = (IF Mutant /= 11 /\ rounds' = 2 THEN "blocked" ELSE verdict)
  /\ reported' = (IF Mutant /= 11 /\ rounds' = 2 THEN TRUE ELSE reported)
  /\ UNCHANGED <<saidTier, pb, wrap, oblig, committed, retries, resets,
                 dirtyUnexplained, noProgress, plateaus, sliceOK>>

InterrogateClean ==
  /\ phase = "Verified" /\ Contested /\ pb = "feature" /\ Mutant /= 8
  /\ keptFinding' = FALSE /\ phase' = "Verified"
  /\ UNCHANGED <<rounds, saidTier, pb, wrap, oblig, committed, reported, verdict, retries,
                 resets, dirtyUnexplained, noProgress, plateaus, sliceOK>>

\* Mutation 8: the old SKILL.md:27 reading, interrogate after feature.md.
PostCommitInterrogate ==
  /\ Mutant = 8 /\ phase = "Done" /\ committed /\ pb = "feature" /\ Contested
  /\ keptFinding' = TRUE
  /\ UNCHANGED <<rounds, phase, saidTier, pb, wrap, oblig, committed, reported, verdict,
                 retries, resets, dirtyUnexplained, noProgress, plateaus,
                 sliceOK>>

\* feature.md:14 — "A kept finding sends the work back to step 5."
FixAttempt ==
  /\ phase = "Fixing"
  /\ phase' = "Running" /\ sliceOK' = FALSE
  /\ UNCHANGED <<rounds, saidTier, pb, wrap, oblig, keptFinding, committed, reported,
                 verdict, retries, resets, dirtyUnexplained, noProgress,
                 plateaus>>

\* feature.md:12 step 8; feature.md:14 "commit only when interrogate reports no
\* verified findings"; autonomous-run.md:7 "Commit a kept change only at the
\* inner playbook's commit step, after its earlier completion checks hold";
\* autonomous-run.md:7 "verify or revert any change or stash entry that no log
\* row explains".
Commit ==
  /\ phase = "Verified" /\ "Commit" \in oblig /\ sliceOK
  /\ ~dirtyUnexplained
  /\ (Mutant = 3 \/ ~keptFinding)
  /\ committed' = TRUE /\ phase' = "Done" /\ verdict' = "done"
  /\ reported' = TRUE
  /\ UNCHANGED <<rounds, saidTier, pb, wrap, oblig, keptFinding, retries, resets,
                 dirtyUnexplained, noProgress, plateaus, sliceOK>>

\* interrogate.md:10 / investigation.md:7 — report, fix nothing.
ReportOnly ==
  /\ phase = "Running" /\ "NoFix" \in oblig
  /\ phase' = "Done" /\ verdict' = "done" /\ reported' = TRUE
  /\ UNCHANGED <<rounds, saidTier, pb, wrap, oblig, keptFinding, committed, retries,
                 resets, dirtyUnexplained, noProgress, plateaus, sliceOK>>

\* autonomous-run.md:7 — "Start each iteration, and every resume after a context
\* reset, with git status --short and git stash list: verify or revert any change
\* or stash entry that no log row explains."  interrogate.md:9 removes copies
\* left before a context reset.
ContextReset ==
  /\ phase \in {"Running", "Verified", "Fixing"} /\ resets < MaxResets
  /\ phase' = "Resume" /\ resets' = resets + 1
  /\ dirtyUnexplained' = TRUE
  /\ sliceOK' = FALSE   \* the in-memory check result is lost; the check is re-run
  /\ oblig' = {}   \* the in-memory plan is lost; the files are re-read
  /\ UNCHANGED <<rounds, saidTier, pb, wrap, keptFinding, committed, reported, verdict,
                 retries, noProgress, plateaus>>

\* autonomous-run.md:7 — the resume check (change or stash entry).
ResumeCheck ==
  /\ phase = "Resume" /\ Mutant /= 9
  /\ phase' = "Start" /\ dirtyUnexplained' = FALSE
  /\ UNCHANGED <<rounds, saidTier, pb, wrap, oblig, keptFinding, committed, reported,
                 verdict, retries, resets, noProgress, plateaus, sliceOK>>

\* autonomous-run.md:9 — "After three iterations with no progress ... On the
\* second plateau of the run, or when no untried approach is left, go to step 6
\* and stop as inconclusive."  autonomous-run.md:7 — "An iteration that gains
\* less than the check's run-to-run noise counts as no progress."
NoProgressIteration ==
  /\ phase = "Running" /\ wrap = "auto" /\ NoProgress
  /\ IF noProgress < 3
       THEN noProgress' = noProgress + 1 /\ plateaus' = plateaus
            /\ phase' = "Running" /\ verdict' = verdict /\ reported' = reported
       ELSE IF plateaus = 0 /\ ~NoUntriedApproach
              THEN noProgress' = 0 /\ plateaus' = 1
                   /\ phase' = "Running" /\ verdict' = verdict
                   /\ reported' = reported
              ELSE noProgress' = (IF Mutant = 10 THEN 0 ELSE noProgress)
                   /\ plateaus' = (IF Mutant = 10 THEN 1 ELSE plateaus)
                   /\ phase' = (IF Mutant = 10 THEN "Running" ELSE "Inconclusive")
                   /\ verdict' = (IF Mutant = 10 THEN verdict ELSE "inconclusive")
                   /\ reported' = (IF Mutant = 10 THEN reported ELSE TRUE)
  /\ UNCHANGED <<rounds, saidTier, pb, wrap, oblig, keptFinding, committed, retries,
                 resets, dirtyUnexplained, sliceOK>>

\* A terminal state stays terminal.
Stutter ==
  /\ phase \in Terminals
  /\ UNCHANGED vars

Next == Restate \/ StopEarly \/ PickTierStay \/ PickTierRelease \/ PickPlaybook
     \/ ReadPlaybook \/ LadderStop \/ SlicePasses \/ Retry \/ ReportBlocked
     \/ InterrogateFinds \/ InterrogateClean \/ PostCommitInterrogate
     \/ FixAttempt \/ Commit \/ ReportOnly \/ ContextReset \/ ResumeCheck
     \/ NoProgressIteration \/ Stutter

Spec == Init /\ [][Next]_vars
  /\ WF_vars(Restate) /\ WF_vars(StopEarly)
  /\ WF_vars(PickTierStay) /\ WF_vars(PickTierRelease)
  /\ WF_vars(PickPlaybook) /\ WF_vars(ReadPlaybook) /\ WF_vars(LadderStop)
  /\ WF_vars(SlicePasses) /\ WF_vars(Retry) /\ WF_vars(ReportBlocked)
  /\ WF_vars(InterrogateFinds) /\ WF_vars(InterrogateClean)
  /\ WF_vars(PostCommitInterrogate) /\ WF_vars(FixAttempt) /\ WF_vars(Commit)
  /\ WF_vars(ReportOnly) /\ WF_vars(ResumeCheck) /\ WF_vars(NoProgressIteration)

TypeOK ==
  /\ phase \in Phases
  /\ saidTier \in {"none", "stay", "release"}
  /\ pb \in {"none", "investigation", "perf", "bugfix", "refactor", "feature",
             "interrogate"}
  /\ wrap \in {"none", "auto"}
  /\ oblig \subseteq {"Commit", "NoFix", "Stop", "Report"}
  /\ keptFinding \in BOOLEAN /\ committed \in BOOLEAN /\ reported \in BOOLEAN
  /\ verdict \in {"none", "done", "blocked", "handed", "inconclusive"}
  /\ retries \in 0..MaxRetries /\ resets \in 0..MaxResets
  /\ dirtyUnexplained \in BOOLEAN
  /\ noProgress \in 0..3 /\ plateaus \in 0..2
  /\ rounds \in 0..2
  /\ sliceOK \in BOOLEAN

\* Former F1: the tier line says stay, yet the run ends in a release-loop handoff.
NoTierContradiction == ~(saidTier = "stay" /\ phase = "Handoff")

\* Former F2: the agent is told both to commit changes and to fix nothing.
NoIncompatible == ~("Commit" \in oblig /\ "NoFix" \in oblig)

\* Former F4: the ladder says stop, the playbook says commit.
NoStopAndCommit == ~("Stop" \in oblig /\ "Commit" \in oblig)

\* Former F3: a proven finding coexists with a commit of the interrogated change.
NoCommitWithFinding == ~(committed /\ keptFinding)

\* Every terminal state has the report SKILL.md:30 requires.
TerminalReported == (phase \in Terminals) => reported

\* Every task class reaches a defined end.
EventuallyTerminal == <>(phase \in Terminals)

====
