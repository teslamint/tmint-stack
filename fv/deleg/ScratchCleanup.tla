--------------------------- MODULE ScratchCleanup -----------------------------
\* Lifetime of scratch worktrees in interrogate's per-run directory, including a
\* context reset. Every copy here is inside this run's directory; the "Never
\* remove a worktree outside it" perimeter is checked in ConcurrentScratch.tla.
\*
\* NEW TEXT, playbooks/interrogate.md:6 and :9:
\*   "Make a new run directory with `mktemp -d -t interrogate`. Create one
\*    `git worktree add` copy per adversary inside it ... Write the run
\*    directory's path in the reply before the first copy."
\*   "Run `git worktree list`, then `git worktree remove --force` for every
\*    entry inside this run's directory, including copies made before a context
\*    reset. Never remove a worktree outside it: another run may still use it.
\*    ... Done when `git worktree list` shows no entry inside the run
\*    directory."
\*
\* The run-directory path is written in the reply before the first copy, so it
\* survives a context reset as a durable record (`runDirSaved`).  Volatile
\* recollection of individual copies still dies.
\*
\* PROMISE: no entry remains inside the run directory when interrogate finishes.
\* MutationForgetList restores the old remembered-only removal as a detector.
\* ------------------------------------------------------------------------------
EXTENDS Naturals, FiniteSets, TLC

CONSTANTS
  Pool,               \* copy ids, all created inside this run's directory
  CopiesNeeded,       \* two or three adversaries (interrogate.md:7)
  MaxGenerations,     \* interruptions this finite model allows
  MutationForgetList  \* detector only: remember individual copies instead of listing

PHASES ==
  {"registering", "starting", "responding", "verified", "cleaning", "complete"}

VARIABLES
  phase,       \* where the run stands
  runDirSaved, \* run-directory path recorded in the reply (survives reset)
  known,       \* individual copies this context remembers (volatile)
  physical,    \* copy ids extant inside the run directory
  replied,     \* adversaries that have spoken, including death/BLOCKED
  problems,    \* some adversary failed or returned no trustworthy report
  generation   \* interruption count

vars == <<phase, runDirSaved, known, physical, replied, problems, generation>>

Init ==
  /\ phase       = "registering"
  /\ runDirSaved = FALSE
  /\ known       = {}
  /\ physical    = {}
  /\ replied     = 0
  /\ problems    = FALSE
  /\ generation  = 0

\* interrogate.md:6: make the directory and write its path in the reply before
\* the first copy; that record is what survives a reset.
EstablishRunDirectory ==
  /\ phase = "registering"
  /\ ~runDirSaved
  /\ runDirSaved' = TRUE
  /\ UNCHANGED <<phase, known, physical, replied, problems, generation>>

RegisterCopy(t) ==
  /\ t \in Pool
  /\ t \notin physical
  /\ Cardinality(known) < CopiesNeeded
  /\ phase = "registering"
  /\ runDirSaved                              \* path recorded before first copy
  /\ known'    = known \union {t}
  /\ physical' = physical \union {t}
  /\ UNCHANGED <<phase, runDirSaved, replied, problems, generation>>

StartAdversaries ==                            \* interrogate.md:7
  /\ phase = "registering"
  /\ Cardinality(known) = CopiesNeeded
  /\ phase' = "starting"
  /\ UNCHANGED <<runDirSaved, known, physical, replied, problems, generation>>

LaunchRound ==                                 \* interrogate.md:7
  /\ phase = "starting"
  /\ phase' = "responding"
  /\ UNCHANGED <<runDirSaved, known, physical, replied, problems, generation>>

AdversarySpeaks(outcome) ==                    \* interrogate.md:7
  /\ outcome \in {"PASS-no-findings", "found-issues", "BLOCKED", "died"}
  /\ phase = "responding"
  /\ replied < CopiesNeeded
  /\ replied'  = replied + 1
  /\ problems' = IF outcome \in {"BLOCKED", "died"}
                   THEN TRUE ELSE problems
  /\ UNCHANGED <<phase, runDirSaved, known, physical, generation>>

AllRepliesIn ==                                \* interrogate.md:8
  /\ phase = "responding"
  /\ replied = CopiesNeeded
  /\ phase' = "verified"
  /\ UNCHANGED <<runDirSaved, known, physical, replied, problems, generation>>

LeadFinishesVerification ==                    \* interrogate.md:8
  /\ phase = "verified"
  /\ phase' = "cleaning"
  /\ UNCHANGED <<runDirSaved, known, physical, replied, problems, generation>>

\* interrogate.md:9 baseline: list this run's directory, remove every entry in
\* it, including ancestors made before the reset. Individual memory is unused.
RemoveListedCopy(t) ==
  /\ ~MutationForgetList
  /\ phase = "cleaning"
  /\ runDirSaved
  /\ t \in physical                          \* Pool is exactly this run's directory
  /\ known'    = known \ {t}
  /\ physical' = physical \ {t}
  /\ UNCHANGED <<phase, runDirSaved, replied, problems, generation>>

\* Detector only: the old remembered-only removal.
RemoveRememberedCopy(t) ==
  /\ MutationForgetList
  /\ phase = "cleaning"
  /\ t \in known
  /\ known'    = known \ {t}
  /\ physical' = physical \ {t}
  /\ UNCHANGED <<phase, runDirSaved, replied, problems, generation>>

\* Done when git worktree list shows no entry inside the run directory.  In
\* this abstraction every pooled id is inside it, so the set must be empty.
CallItDone ==
  /\ phase = "cleaning"
  /\ (IF MutationForgetList THEN known = {} ELSE physical = {})
  /\ phase' = "complete"
  /\ UNCHANGED <<runDirSaved, known, physical, replied, problems, generation>>

QuietDay ==                                    \* interrogate.md:9 declares the end
  /\ phase = "complete"
  /\ UNCHANGED <<phase, runDirSaved, known, physical, replied, problems, generation>>

\* Context reset clears volatile individual memory, but the reply already
\* carries the run-directory path; that durable record is not cleared.
ContextReset ==
  /\ generation < MaxGenerations
  /\ phase \in {"registering", "starting", "responding", "verified", "cleaning"}
  /\ generation' = generation + 1
  /\ known'      = {}
  /\ replied'    = 0
  /\ problems'   = FALSE
  /\ phase'      = "registering"
  /\ UNCHANGED <<runDirSaved, physical>>

Next ==
  \/ EstablishRunDirectory
  \/ \E t \in Pool : RegisterCopy(t)
  \/ StartAdversaries
  \/ LaunchRound
  \/ \E o \in {"PASS-no-findings", "found-issues", "BLOCKED", "died"} :
        AdversarySpeaks(o)
  \/ AllRepliesIn
  \/ LeadFinishesVerification
  \/ \E t \in Pool : RemoveListedCopy(t)
  \/ \E t \in Pool : RemoveRememberedCopy(t)
  \/ CallItDone
  \/ QuietDay
  \/ ContextReset

Spec == Init /\ [][Next]_vars

BookKeeping ==
  /\ known \subseteq physical
  /\ replied \in 0 .. CopiesNeeded
  /\ phase \in PHASES

\* THE PROMISE: completion leaves nothing inside this run's directory.
FinishedMeansSpotless ==
  phase = "complete" => physical = {}

==============================================================================
