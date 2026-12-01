---
name: lore-commit
description: Commit protocol - partition work into logical commits, run the validation gate, and write each message as a decision record (intent subject, rationale body, Assisted-by trailer, other trailers only when needed). Use at the commit stage of requested code delivery and for requests to commit, stage, split, amend, draft, or review a commit message, including "커밋해줘", before any git add or git commit.
---

# Lore Commit Protocol

One commit = one concern, gated by verification, recorded as a decision.

## Procedure

1. **Inventory.** `git status --short` and `git diff --stat`. Read unfamiliar hunks
   with `git diff <path>` before staging anything.
2. **Partition.** One concern per commit. A doc change that documents a code change
   in the same unit belongs with it. Announce the planned commit list before staging.
3. **Validation gate — run ONCE before the first commit and paste the tail of its
   output.** A red gate blocks all commits. Detect in this order:
   - `scripts/validate.sh` exists → `bash scripts/validate.sh`
   - Node project → `node --test` or `pnpm vitest run`; TS also `pnpm exec tsc --noEmit`
   - Python/uv project → `UV_CACHE_DIR=.uv-cache uv run pytest -q`
   - Diff touches only docs/markdown → gate skipped; say so explicitly.
4. **Stage explicitly.** `git add <paths>` — never `git add -A` / `git add .`.
5. **Commit** with one `-m` per paragraph and one for the trailer block. Never embed
   literal `\n`; never open an interactive editor.
6. **Verify.** `git log --oneline -<n>` matches the announced plan; `git status --short`
   is clean, or leftover files are listed with a reason.
7. **Push** within the authorized requested-code workflow after validation and commit verification, unless the task restricts it. Respect repository protection and tool approval; stop on failed gates, denied access, or unclear remote/branch.

## Message format

Default message — subject, body, and `Assisted-by:` only:

```
<type>(<scope>): <intent — why the change was made, not what changed>

<optional body: constraints and approach rationale>

Assisted-by: <Model Name> with <Tool Name>
```

- Subject carries intent, not a restatement of the diff. `fix(retry): stop dropping
  jobs under backpressure`, not `fix(retry): change loop condition`.
- Imperative present tense, ≤70 characters, no trailing period. `!` before `:` for a
  breaking change. Keep every line under 100 characters.

Other trailers are exceptions, not slots to fill. Add one only when the purpose of
this commit needs it: without it, a future reader would misjudge this change. When
in doubt, leave it out.

| Trailer | Add only when |
|---|---|
| `Constraint:` | an external force shaped the decision and the diff does not show it |
| `Rejected: <alt> \| <reason>` | an obvious alternative was tried or weighed and future agents must not retry it |
| `Directive:` | a future modifier must follow a non-obvious warning |
| `Tested:` | the verification is not obvious from the diff or the repository gate |
| `Confidence:` | confidence is low or medium; never write `high` |
| `Scope-risk:` | a small diff has broad impact; never write `narrow` |
| `Not-tested:` | a reader would assume this commit's changed behavior was verified, and it was not |

- `Not-tested:` never records general gaps: no end-to-end agent session, no review
  yet, no live run of a docs or rules change. A missing live run counts only when the
  commit changes runtime behavior and the claim depends on it.
- A verification gap that does not meet that bar goes in your reply to the user,
  not in the commit.
- `Assisted-by:` is always present on AI-assisted commits
  (e.g. `Assisted-by: Claude Opus 4.6 with Claude Code`). Fill both names from the
  session, never from this example:
  - Model: the full name with its version, from the session's model ID
    (`claude-opus-5-5` → `Claude Opus 5.5`, `gpt-6` → `GPT-6`). Never drop the version.
  - Tool: the harness running this session (`omp`, `Claude Code`, `Codex`), not the
    vendor's CLI and not the tool named in an example.
- Never `Co-authored-by:` for AI attribution — reserve it for human co-authors.
- Never include customer or organization names, user emails, ticket contents,
  secrets, or PII. Describe the technical symptom instead.
- Teams may add domain-specific trailers without breaking compatibility.

```sh
git commit -m "fix(api): return 404 for deleted accounts instead of leaking 500s" \
  -m "The upstream user service returns null rather than an error for tombstoned
rows, so the null reached the serializer." \
  -m "Rejected: patching the serializer | hides the null at the wrong layer
Assisted-by: Claude Opus 4.6 with Claude Code"
```

In omp's eval `commit` helper, the body is a list of lines joined with single
newlines. Put an empty string before the trailer block, or git reads
`Assisted-by:` as body text and `git log --format='%(trailers)'` shows nothing:

```python
await d.commit("fix(api): return 404 for deleted accounts instead of leaking 500s",
               ["The upstream user service returns null for tombstoned rows.",
                "",
                "Assisted-by: Claude Opus 5.5 with omp"])
```

After any commit, `git log -1 --format='%(trailers:only)'` must print the
`Assisted-by:` line.

## Repository conventions override this

In a Sentry repository, apply the `commit` skill's additions on top of this format:
the restricted type list (`ref`, `meta`, …), `Fixes <issue>` / `Refs <issue>`
footers, and the guard against committing directly to `main`/`master`.
Where any repository documents its own commit convention, that convention wins for
the subject line and footers; the `Assisted-by:` rule still applies.

## Common mistakes

- Committing without running the existing `scripts/validate.sh` — the gate exists to
  be run, not discovered later
- Subject-only commit with no rationale and no `Assisted-by:` trailer
- Staging with `-A` and inheriting unrelated files — explicit paths only
- One mega-commit spanning concerns — repartition before staging
- Writing a trailer because the template lists it: `Confidence: high`,
  `Scope-risk: narrow`, or a `Not-tested:` general gap such as "no end-to-end agent
  session tested this"
