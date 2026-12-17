#!/usr/bin/env bash
# Helpers of the timing trace (trace.sh). Loaded with `source`, by lib.sh and trace.sh, never run directly.
# A trace is running as long as <main tree>/.agent/trace/active exists; it applies to the main tree and every
# worktree. If none is running, loading costs one git call and one file test.
# Events: one line per begin and end in .agent/trace/<run>/events.tsv, columns
#   time  kind  phase  id  parent  tree  name  detail  exit
# kind: script, step, agent, agent-call, mark; phase: begin, end, mark.

# Root of the main tree, also from inside a worktree.
trace_main() {
  local c
  c="$(git rev-parse --git-common-dir 2>/dev/null)" || return 1
  (cd "$c/.." 2>/dev/null && pwd -P)
}

# Event file of the running trace, empty if none is running.
trace_events_file() {
  local main run
  main="$(trace_main)" || return 0
  [ -f "$main/.agent/trace/active" ] || return 0
  run="$(head -n 1 "$main/.agent/trace/active" 2>/dev/null)"
  [ -n "$run" ] && [ -d "$main/.agent/trace/$run" ] && echo "$main/.agent/trace/$run/events.tsv"
  return 0
}

trace_now() {
  if [ -n "${EPOCHREALTIME:-}" ]; then echo "${EPOCHREALTIME/,/.}"
  else perl -MTime::HiRes=time -e 'printf "%.3f\n", time' 2>/dev/null || date +%s; fi
}

# trace_event <file> <kind> <phase> <id> <parent> <tree> <name> <detail> <exit>; tabs and line breaks become spaces,
# the detail is shortened. One line per printf, so parallel writers do not interleave.
trace_event() {
  local file="$1"; shift
  [ -n "$file" ] || return 0
  local out="" v i=0
  for v in "$@"; do
    i=$((i + 1))
    v="${v//$'\t'/ }"; v="${v//$'\n'/ }"; v="${v//$'\r'/ }"
    [ $i -eq 7 ] && [ ${#v} -gt 300 ] && v="${v:0:300}…"
    out="$out"$'\t'"$v"
  done
  printf '%s%s\n' "$(trace_now)" "$out" >>"$file" 2>/dev/null || true
}
