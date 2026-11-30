------------------------------ MODULE Perf ------------------------------
\* Third edition: FIXED autonomous-run.md (stash survey, keep-vs-commit split,
\* noise floor) wrapped around perf.md. NR<n> = autonomous-run.md:<n>;
\* PF<n> = perf.md:<n>.
\*
\* Central changes modelled:
\*  - NR7: an iteration KEEPS a closer change; "Commit a kept change only at
\*    the inner playbook's commit step, after its earlier completion checks
\*    hold (for example perf's repeated runs)."
\*  - NR7: "An iteration that gains less than the check's run-to-run noise
\*    counts as no progress."
\*  - NR10 still refuses success until predicate AND inner checks.
EXTENDS Naturals

CONSTANTS
  AgreementPossible,     \* repeat series may vindicate the sample
  NoiseCanLie,           \* repeat series may dissolve it
  LegacySampleCommit,    \* mutation: old "commit on favourable sample"
  LegacySampleVictory,   \* mutation: old "celebrate on favourable sample"
  AllowInconclusiveStop, \* mutation knob: omit NR9's exhaustion exit
  TripLen

VARIABLES
  stage,        \* 1..7 following PF5-PF11
  favSample,    \* a cheap measurement crossed the target
  kept,         \* working-tree change kept, uncommitted (NR7's keep)
  replicable,   \* five-run series (PF8 noise rule) agreed
  confounds,    \* PF9 questionnaire answered
  fullPath,     \* PF10 awaited path run
  committed,    \* PF11 commit exists
  halted,
  victory,
  verdict,      \* "None" | "Success" | "Inconclusive"
  debunked,     \* last repeat series dissolved its sample
  np            \* consecutive no-progress iterations (dissents; NR9 tally)

vars == <<stage, favSample, kept, replicable, confounds, fullPath, committed,
          halted, victory, verdict, debunked, np>>

Inc(x) == IF x < TripLen THEN x + 1 ELSE x

Init ==
  /\ stage = 1
  /\ favSample = FALSE
  /\ kept = FALSE
  /\ replicable = FALSE
  /\ confounds = FALSE
  /\ fullPath = FALSE
  /\ committed = FALSE
  /\ halted = FALSE
  /\ victory = FALSE
  /\ verdict = "None"
  /\ debunked = FALSE
  /\ np = 0

SetTarget ==
  /\ stage = 1 /\ stage' = 2
  /\ UNCHANGED <<favSample, kept, replicable, confounds, fullPath, committed,
                  halted, victory, verdict, debunked, np>>

MeasureBaseline ==
  /\ stage = 2 /\ stage' = 3
  /\ UNCHANGED <<favSample, kept, replicable, confounds, fullPath, committed,
                  halted, victory, verdict, debunked, np>>

ProfileHotspot ==
  /\ stage = 3 /\ stage' = 4
  /\ UNCHANGED <<favSample, kept, replicable, confounds, fullPath, committed,
                  halted, victory, verdict, debunked, np>>

\* PF8 minimal change + one favourable measurement; NR7 says KEEP it (not
\* commit it), because only a later inner check can license the commit.
LandMinimalChange ==
  /\ stage = 4 /\ stage' = 5
  /\ favSample' = TRUE
  /\ kept' = TRUE
  /\ UNCHANGED <<replicable, confounds, fullPath, committed, halted, victory,
                  verdict, debunked, np>>

\* MUTATION only (LegacySampleCommit): the abolished bank-on-sample.
LegacyBank ==
  /\ LegacySampleCommit
  /\ stage = 5 /\ favSample
  /\ ~committed
  /\ committed' = TRUE
  /\ UNCHANGED <<stage, favSample, kept, replicable, confounds, fullPath,
                  halted, victory, verdict, debunked, np>>

\* PF8's noise rule: the series beats the run-to-run range.
RepeatSeriesAgrees ==
  /\ AgreementPossible
  /\ ~halted
  /\ stage = 5 /\ favSample
  /\ stage' = 6
  /\ replicable' = TRUE
  /\ debunked' = FALSE
  /\ np' = 0
  /\ UNCHANGED <<favSample, kept, confounds, fullPath, committed, halted,
                  victory, verdict>>

\* Below-noise gains (sampled) dissolve under repetition; by NR7's new noise
\* floor this iteration is NO progress.
RepeatSeriesDissents ==
  /\ NoiseCanLie
  /\ ~halted
  /\ stage = 5 /\ favSample
  /\ stage' = 6
  /\ replicable' = FALSE
  /\ debunked' = TRUE
  /\ np' = Inc(np)
  /\ UNCHANGED <<favSample, kept, confounds, fullPath, committed, halted,
                  victory, verdict>>

\* Probation failed: the kept (never committed) change is reverted.
DropKeptChange ==
  /\ ~halted
  /\ stage = 6
  /\ debunked
  /\ kept
  /\ kept' = FALSE
  /\ UNCHANGED <<stage, favSample, replicable, confounds, fullPath, committed,
                  halted, victory, verdict, debunked, np>>

\* Next hypothesis while the patience budget lasts.
ReworkHypothesis ==
  /\ ~halted
  /\ stage = 6
  /\ debunked
  /\ ~kept
  /\ np < TripLen
  /\ stage' = 4
  /\ favSample' = FALSE
  /\ debunked' = FALSE
  /\ UNCHANGED <<kept, replicable, confounds, fullPath, committed, halted,
                  victory, verdict, np>>

\* PF9 vetting.
VetTheNumber ==
  /\ ~halted
  /\ stage = 6
  /\ replicable
  /\ confounds' = TRUE
  /\ stage' = 7
  /\ UNCHANGED <<favSample, kept, replicable, fullPath, committed, halted, victory,
                  verdict, debunked, np>>

\* PF10 full case once.
RunFullPath ==
  /\ ~halted
  /\ stage = 7
  /\ confounds
  /\ fullPath' = TRUE
  /\ UNCHANGED <<stage, favSample, kept, replicable, confounds, committed, halted,
                  victory, verdict, debunked, np>>

\* The only legal commit venue under NR7: the inner playbook's commit step,
\* PF11, after PF8's repeated runs and PF9/PF10.
InnerCommit ==
  /\ ~halted
  /\ stage = 7
  /\ kept
  /\ replicable
  /\ confounds
  /\ fullPath
  /\ ~committed
  /\ committed' = TRUE
  /\ UNCHANGED <<stage, favSample, kept, replicable, confounds, fullPath, halted, victory,
                  verdict, debunked, np>>

InnerChecksHold ==
  /\ favSample /\ replicable /\ confounds /\ fullPath

\* NR10: predicate passes and every inner completion check holds.
SuccessStop ==
  /\ ~halted
  /\ committed
  /\ InnerChecksHold
  /\ halted' = TRUE
  /\ victory' = TRUE
  /\ verdict' = "Success"
  /\ UNCHANGED <<stage, favSample, kept, replicable, confounds, fullPath,
                  committed, debunked, np>>

\* NR9 exhaustion + NR10 third stop ground.
InconclusiveAfterPlateau ==
  /\ AllowInconclusiveStop
  /\ ~halted
  /\ stage = 6
  /\ debunked
  /\ np >= TripLen
  /\ halted' = TRUE
  /\ verdict' = "Inconclusive"
  /\ UNCHANGED <<stage, favSample, kept, replicable, confounds, fullPath,
                  committed, victory, debunked, np>>

\* MUTATION only: celebrate on the first favourable sample.
LegacyCelebrate ==
  /\ LegacySampleVictory
  /\ stage = 5 /\ favSample
  /\ ~halted
  /\ halted' = TRUE
  /\ victory' = TRUE
  /\ committed' = TRUE
  /\ verdict' = "Success"
  /\ UNCHANGED <<stage, favSample, kept, replicable, confounds, fullPath,
                  debunked, np>>

Next ==
  \/ SetTarget \/ MeasureBaseline \/ ProfileHotspot \/ LandMinimalChange
  \/ LegacyBank \/ RepeatSeriesAgrees \/ RepeatSeriesDissents
  \/ DropKeptChange \/ ReworkHypothesis \/ VetTheNumber \/ RunFullPath
  \/ InnerCommit \/ SuccessStop \/ InconclusiveAfterPlateau \/ LegacyCelebrate

Spec == Init /\ [][Next]_vars
             /\ WF_vars(SetTarget)
             /\ WF_vars(MeasureBaseline)
             /\ WF_vars(ProfileHotspot)
             /\ WF_vars(LandMinimalChange)
             /\ WF_vars(RepeatSeriesAgrees)
             /\ WF_vars(RepeatSeriesDissents)
             /\ WF_vars(DropKeptChange)
             /\ WF_vars(ReworkHypothesis)
             /\ WF_vars(VetTheNumber)
             /\ WF_vars(RunFullPath)
             /\ WF_vars(InnerCommit)
             /\ WF_vars(InconclusiveAfterPlateau)
             /\ WF_vars(SuccessStop)

----------------------------------------------------------------------
TypeOK ==
  /\ stage \in 1..7
  /\ favSample \in BOOLEAN
  /\ kept \in BOOLEAN
  /\ replicable \in BOOLEAN
  /\ confounds \in BOOLEAN
  /\ fullPath \in BOOLEAN
  /\ committed \in BOOLEAN
  /\ halted \in BOOLEAN
  /\ victory \in BOOLEAN
  /\ verdict \in {"None", "Success", "Inconclusive"}
  /\ debunked \in BOOLEAN
  /\ np \in 0..TripLen

\* Former fatal promise; NR10 parenthesis enforces it.
VictoryCarriesPerfEvidence ==
  (halted /\ victory) => InnerChecksHold

\* Former residual promise, now demanded by NR7's "Commit a kept change only at
\* the inner playbook's commit step, after its earlier completion checks hold".
CommitBeatsNoise ==
  committed => replicable

\* Fuller form of the same clause (vetting and real-path run too).
CommitWaitsForEntireInnerStory ==
  committed => (replicable /\ confounds /\ fullPath)

EventuallyConcludes == <>halted
=======================================================================
