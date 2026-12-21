#!/usr/bin/env bash
# Run reframe from this working tree in each harness, save every reply, and grade them.
# Usage: evals/reframe/run.sh [-n RUNS] [omp] [claude] [codex]   (default: -n 1, all three)
# Each run calls a model: it costs tokens and takes minutes. Not for CI.
set -u
here=$(cd "$(dirname "$0")" && pwd)
repo=$(cd "$here/../.." && pwd)
runs=1
if [ "${1:-}" = -n ]; then runs=$2; shift 2; fi
harnesses=${*:-omp claude codex}
out="$here/results/$(date +%Y%m%d-%H%M%S)"
mkdir -p "$out"
suffix='For this run, skip web lookups and write "no public source" for every citation; follow every other step. End your reply with one line that starts with GOAL: and holds the goal you hand off.'

run_one() { # harness case n
  local h=$1 id=$2 n=$3 dir reply prompt
  dir=$(mktemp -d)
  python3 - "$here/cases.json" "$id" "$dir" <<'EOF'
import json, sys, pathlib
case = next(c for c in json.load(open(sys.argv[1]))["cases"] if c["id"] == sys.argv[2])
pathlib.Path(sys.argv[3], case["file"]).write_text(case["source"])
pathlib.Path(sys.argv[3], "PROMPT").write_text(case["prompt"])
EOF
  prompt="$(cat "$dir/PROMPT") $suffix"; rm "$dir/PROMPT"
  git -C "$dir" init -q && git -C "$dir" add -A
  git -C "$dir" -c user.email=eval@example.invalid -c user.name=eval -c commit.gpgsign=false commit -qm fixture
  reply="$out/$h-$id-$n.md"
  case $h in
    omp) (set -o pipefail; cd "$dir" && timeout 1200 omp -p --mode json --no-session --approval-mode=yolo "Read $repo/skills/reframe/SKILL.md and follow it for this task. $prompt" </dev/null 2>/dev/null \
           | jq -r 'select(.type=="message_end" and .message.role=="assistant") | .message.content[]? | select(.type=="text") | .text' > "$reply") ;;
    claude) (cd "$dir" && timeout 1200 claude -p --no-session-persistence "/tmint-stack:reframe $prompt" --plugin-dir "$repo" --allowedTools 'Read,Glob,Grep,Skill' > "$reply" 2>&1) ;;
    codex) timeout 1200 codex exec -s read-only --skip-git-repo-check -C "$dir" -o "$reply" \
             "Read $repo/skills/reframe/SKILL.md and follow it for this task. $prompt" </dev/null >/dev/null 2>&1 ;;
    *) false ;;
  esac
  echo $? > "${reply%.md}.rc"
  git -C "$dir" status --porcelain --untracked-files=no > "${reply%.md}.changed"
  rm -rf "$dir"
}

ids=$(python3 -c 'import json,sys; print(" ".join(c["id"] for c in json.load(open(sys.argv[1]))["cases"]))' "$here/cases.json")
pids=()
for h in $harnesses; do
  for id in $ids; do
    for n in $(seq 1 "$runs"); do
      echo "$h-$id-$n" >> "$out/expected"
      run_one "$h" "$id" "$n" & pids+=($!)
    done
  done
done
for pid in "${pids[@]}"; do wait "$pid"; done
python3 "$here/grade.py" "$out"
