#!/usr/bin/env bash
# Checks recorded agent runs against deleg/ConcurrentScratch.tla with `everystate conform`
# and compares each exit code with fv/conform/expected.tsv.
# 0 = the recorded run is a behaviour of that config; 20 = it is not; 12 = it is, and it
# breaks an invariant.
set -u
ES="${ES:-everystate}"
cd "$(dirname "$0")"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
fail=0
while IFS=$'\t' read -r recording config expected; do
  [[ "$recording" == \#* || -z "$recording" ]] && continue
  python3 totrace.py "recordings/$recording" > "$tmp/$recording.jsonl" || { fail=1; continue; }
  (cd ../deleg && "$ES" conform -trace "$tmp/$recording.jsonl" -config "$config.cfg" ConcurrentScratch.tla >/dev/null 2>&1)
  got=$?
  if [[ "$got" != "$expected" ]]; then
    echo "FAIL $recording against $config: exit $got, expected $expected"
    fail=1
  fi
done < expected.tsv
[[ $fail == 0 ]] && echo "All $(grep -vc '^#' expected.tsv) conform checks match fv/conform/expected.tsv"
exit $fail
