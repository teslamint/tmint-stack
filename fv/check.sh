#!/usr/bin/env bash
# Runs every everystate config in fv/ and compares its exit code with fv/expected.tsv.
# 0 = the property holds; 11 = deadlock; 12 = invariant violated; 13 = liveness violated.
# A config expected to fail is a mutant: the model with one skill sentence removed.
# A mutant that passes means the check no longer depends on that sentence.
set -u
ES="${ES:-everystate}"
cd "$(dirname "$0")"
fail=0
while IFS=$'\t' read -r angle module config expected; do
  [[ "$angle" == \#* || -z "$angle" ]] && continue
  (cd "$angle" && "$ES" -workers 1 -config "$config.cfg" "$module.tla" >/dev/null 2>&1)
  got=$?
  if [[ "$got" != "$expected" ]]; then
    echo "FAIL $angle/$config: exit $got, expected $expected"
    fail=1
  fi
done < expected.tsv
[[ $fail == 0 ]] && echo "All $(grep -vc '^#' expected.tsv) configs match fv/expected.tsv"
exit $fail
