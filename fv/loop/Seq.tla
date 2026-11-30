------------------------------ MODULE Seq ------------------------------
\* Composition after the fix: FIXED autonomous-run.md wrapped around
\* bug-fix.md. NR<n> = playbooks/autonomous-run.md:<n> in the fixed tree;
\* BF<n> = playbooks/bug-fix.md:<n>; SR<n> = SKILL.md:<n>.
\*
\* NR7 keeps an improving change and commits it only at the inner playbook's
\* commit step (BF10); NR10 refuses success until the inner completion checks,
\* including bug-fix step 5 (BF9), hold.
EXTENDS Naturals

CONSTANTS
  LegacyOuterCommit,  \* mutation: v0.1.3 per-iteration commit before BF9/BF10
  LegacyGreedyStop,   \* mutation: pre-fix stop that ignored inner checks
  LatentFlaw          \* a wider-than-predicate regression exists to be found

VARIABLES
  milestone,     \* 1..6 following BF5-BF10
  narrowWorks,   \* exit predicate nominated at NR5 (step-3 test file)
  surface,       \* "Untested" | "Healthy" | "Regressed" for callers' surface
  earlyCommit,   \* the per-iteration NR7 commit (before BF9 spoke)
  lawfulCommit,  \* BF10's commit requirement discharged
  halted,        \* NR10 stop reached
  victory,       \* ended claiming success
  exposed        \* latent regression discovered after an illicit early stop

vars == <<milestone, narrowWorks, surface, earlyCommit, lawfulCommit,
          halted, victory, exposed>>

Init ==
  /\ milestone = 1
  /\ narrowWorks = FALSE
  /\ surface = "Untested"
  /\ earlyCommit = FALSE
  /\ lawfulCommit = FALSE
  /\ halted = FALSE
  /\ victory = FALSE
  /\ exposed = FALSE

\* BF5 "Hit the bug ... Done when you have a command that shows the wrong output."
ReproduceWrong ==
  /\ milestone = 1
  /\ milestone' = 2
  /\ UNCHANGED <<narrowWorks, surface, earlyCommit, lawfulCommit, halted, victory, exposed>>

\* BF6 "Write two or three hypotheses ... Done when one hypothesis survives"
EstablishCause ==
  /\ milestone = 2
  /\ milestone' = 3
  /\ UNCHANGED <<narrowWorks, surface, earlyCommit, lawfulCommit, halted, victory, exposed>>

\* BF7 "Turn the reproduction into a regression test ... Done when the test
\*      fails with the expected message."
WriteRedTest ==
  /\ milestone = 3
  /\ milestone' = 4
  /\ UNCHANGED <<narrowWorks, surface, earlyCommit, lawfulCommit, halted, victory, exposed>>

\* BF8 "Make the smallest change ... Done when the test from step 3 passes."
\* Under fixed NR7 this iteration KEEPs the change in the working tree; it is
\* not committed here - only BF10's inner commit step may commit it.
LandSmallestFix ==
  /\ milestone = 4
  /\ milestone' = 5
  /\ narrowWorks' = TRUE
  /\ UNCHANGED <<surface, earlyCommit, lawfulCommit, halted, victory, exposed>>

\* MUTATION only (LegacyOuterCommit): the abolished reading where NR7's
\* keep was a git commit before BF9/BF10.
LegacyEarlyCommit ==
  /\ LegacyOuterCommit
  /\ milestone = 5
  /\ narrowWorks
  /\ ~earlyCommit
  /\ earlyCommit' = TRUE
  /\ UNCHANGED <<milestone, narrowWorks, surface, lawfulCommit, halted, victory, exposed>>

\* BF9 "Rerun the step 1 command and the test files of the changed code and
\*      its callers. Done when the symptom is gone and those tests pass."
VerifySameSurface ==
  /\ milestone = 5
  /\ surface = "Untested"
  /\ surface' = "Healthy"
  /\ UNCHANGED <<milestone, narrowWorks, earlyCommit, lawfulCommit, halted, victory, exposed>>

\* The same BF9 command when the hidden callers'-suite flaw is real.
VerifyCatchesRegression ==
  /\ LatentFlaw
  /\ milestone = 5
  /\ surface = "Untested"
  /\ surface' = "Regressed"
  /\ exposed' = TRUE
  /\ UNCHANGED <<milestone, narrowWorks, earlyCommit, lawfulCommit, halted, victory>>

\* Necessary repair after BF9 convicted the first fix (loop iteration on the
\* same playbook step; NR7 anti-regression limb now forbids committing while
\* this redness stands).
FixFoundRegression ==
  /\ surface = "Regressed"
  /\ surface' = "Healthy"
  /\ UNCHANGED <<milestone, narrowWorks, earlyCommit, lawfulCommit, halted, victory, exposed>>

\* BF9 Done: advance to the commit point.
AdvanceToCommitPoint ==
  /\ milestone = 5
  /\ surface = "Healthy"
  /\ milestone' = 6
  /\ UNCHANGED <<narrowWorks, surface, earlyCommit, lawfulCommit, halted, victory, exposed>>

\* BF10 "Commit. Use lore-commit. ... Done when git log -1 shows the commit."
DischargeCommitStep ==
  /\ milestone = 6
  /\ surface = "Healthy"
  /\ ~lawfulCommit
  /\ lawfulCommit' = TRUE
  /\ UNCHANGED <<milestone, narrowWorks, surface, earlyCommit, halted, victory, exposed>>

\* NR10 first limb: "Stop when the predicate passes and every completion
\* check of the inner playbook holds (for example bug-fix step 5, perf's
\* repeated runs)"
InnerChecksHold ==
  /\ narrowWorks
  /\ surface = "Healthy"
  /\ lawfulCommit
  /\ milestone = 6

FinishSuccess ==
  /\ InnerChecksHold
  /\ ~halted
  /\ halted' = TRUE
  /\ victory' = TRUE
  /\ UNCHANGED <<milestone, narrowWorks, surface, earlyCommit, lawfulCommit, exposed>>

\* MUTATION only (LegacyGreedyStop): the abolished behaviour - celebrate at
\* BF8 on the narrow predicate, before BF9 ever speaks.
LegacyCelebrate ==
  /\ LegacyGreedyStop
  /\ milestone = 5
  /\ narrowWorks
  /\ ~halted
  /\ halted' = TRUE
  /\ victory' = TRUE
  /\ UNCHANGED <<milestone, narrowWorks, surface, earlyCommit, lawfulCommit, exposed>>

\* Observing world: the callers' suite that BF9 would have run finally
\* exercises the path, after an illicit stop sealed the run.
RevealLatentRegression ==
  /\ LatentFlaw
  /\ halted
  /\ surface = "Untested"
  /\ exposed' = TRUE
  /\ surface' = "Regressed"
  /\ UNCHANGED <<milestone, narrowWorks, earlyCommit, lawfulCommit, victory>>

Next ==
  \/ ReproduceWrong \/ EstablishCause \/ WriteRedTest \/ LandSmallestFix
  \/ LegacyEarlyCommit \/ VerifySameSurface \/ VerifyCatchesRegression
  \/ FixFoundRegression \/ AdvanceToCommitPoint \/ DischargeCommitStep
  \/ FinishSuccess \/ LegacyCelebrate \/ RevealLatentRegression

Spec == Init /\ [][Next]_vars
             /\ WF_vars(LandSmallestFix)
             /\ WF_vars(VerifySameSurface)
             /\ WF_vars(AdvanceToCommitPoint)
             /\ WF_vars(FinishSuccess)

----------------------------------------------------------------------
TypeOK ==
  /\ milestone \in 1..6
  /\ narrowWorks \in BOOLEAN
  /\ surface \in {"Untested", "Healthy", "Regressed"}
  /\ earlyCommit \in BOOLEAN
  /\ lawfulCommit \in BOOLEAN
  /\ halted \in BOOLEAN
  /\ victory \in BOOLEAN
  /\ exposed \in BOOLEAN

\* THE FORMER FATAL PROMISE, now supposedly prevented by NR10: reported
\* success rests on the inner completion checks, not merely the predicate.
SuccessIsBackedByVerification ==
  (halted /\ victory) => InnerChecksHold

\* Residual claim from the original review: no commit should outrun the
\* widest verification the inner playbook demands.
CommitWaitedForWholeStory ==
  (earlyCommit \/ lawfulCommit) => (surface = "Healthy")

\* Residual claim: every commit belongs to BF10's milestone.
CommitBelongsToStepSix ==
  (earlyCommit \/ lawfulCommit) => (milestone = 6)
=========================================================================
