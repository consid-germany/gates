#!/usr/bin/env bash
# Shared helpers of the command scripts. Loaded with `source`, never run directly.
# Loads .claude/stack.conf (the stack profile), sets ROOT (root of the current git tree, also in a worktree) and
# OUT (.agent/ in this tree, ignored by git).

set -uo pipefail

ROOT="$(git rev-parse --show-toplevel 2>/dev/null)" || { echo "not a git tree" >&2; exit 2; }
OUT="$ROOT/.agent"
mkdir -p "$OUT"

STACK_CONF="$ROOT/.claude/stack.conf"
if [ ! -f "$STACK_CONF" ]; then
  echo "Missing: .claude/stack.conf (stack profile, see agent-kit/stacks/)" >&2
  exit 2
fi
# shellcheck source=/dev/null
source "$STACK_CONF"

MAIN_BRANCH="${MAIN_BRANCH:-main}"
MAX_LINES="${MAX_LINES:-600}"
# Parallel jobs of a mutation run. Default: a third of the cores, at least 1. Up to three packages run at the same
# time (skill delegate, "Slots"), and even alone a package is fastest this way: more jobs make the run longer and
# produce false TIMEOUT gaps (measurement: ADR 0003 of the agent kit). A brief, the environment or the profile may
# override it.
if [ -z "${MUTATION_JOBS:-}" ]; then
  MUTATION_JOBS=$(( $(getconf _NPROCESSORS_ONLN 2>/dev/null || echo 3) / 3 ))
  [ "$MUTATION_JOBS" -ge 1 ] || MUTATION_JOBS=1
fi
export MUTATION_JOBS

# Sets up a slot's environment: AGENT_SLOT and AGENT_PORT_BASE (100 ports per slot from 20000). A profile can define
# stack_slot_env to derive more from it (DISPLAY, database name, ...).
slot_env() {
  local slot="${1:-0}"
  export AGENT_SLOT="$slot"
  export AGENT_PORT_BASE=$((20000 + slot * 100))
  if declare -f stack_slot_env >/dev/null; then stack_slot_env "$slot"; fi
}

# Whether a profile function exists; otherwise a message and exit 4 ("not configured in the profile").
need() {
  declare -f "$1" >/dev/null && return 0
  echo "Not configured in the stack profile: $1 (.claude/stack.conf)" >&2
  exit 4
}

# Files changed against the main branch: committed since the branch point, uncommitted and untracked.
changed_files() {
  local base
  base="$(git -C "$ROOT" merge-base HEAD "$MAIN_BRANCH" 2>/dev/null || git -C "$ROOT" rev-parse HEAD)"
  {
    git -C "$ROOT" diff --name-only "$base" --
    git -C "$ROOT" ls-files --others --exclude-standard
  } | sort -u | while IFS= read -r f; do [ -e "$ROOT/$f" ] && echo "$f"; done
}

# Cleanup at the end of the script: at_exit <function> appends instead of replacing another EXIT trap. Each
# function receives the exit code.
_AT_EXIT=()
at_exit() { _AT_EXIT+=("$1"); trap _run_at_exit EXIT; }
_run_at_exit() { local rc=$? f; for f in "${_AT_EXIT[@]}"; do "$f" "$rc"; done; }
_drop_lock() { rm -rf "$LOCK_DIR"; }

# One lock per tree against concurrent builds (verify, full-build, merge). mkdir is atomic and portable.
LOCK_DIR="$OUT/build.lock"
take_lock() {
  if mkdir "$LOCK_DIR" 2>/dev/null; then
    echo $$ >"$LOCK_DIR/pid"
    at_exit _drop_lock
    return 0
  fi
  local holder
  holder="$(cat "$LOCK_DIR/pid" 2>/dev/null || true)"
  if [ -n "$holder" ] && ! kill -0 "$holder" 2>/dev/null; then
    rm -rf "$LOCK_DIR"
    take_lock
    return
  fi
  echo "Another build is running in this tree (PID ${holder:-?}); try again later." >&2
  exit 2
}
build_running() { [ -d "$LOCK_DIR" ] && kill -0 "$(cat "$LOCK_DIR/pid" 2>/dev/null || echo 0)" 2>/dev/null; }

# Timing trace (trace.sh): if one is running, this script is recorded with duration and exit, nested scripts below
# it. Only once per process and only for scripts, not for `bash -c`.
source "$(dirname "${BASH_SOURCE[0]}")/trace-lib.sh"
TRACE_EVENTS="" TRACE_ID=""
if [ "${_TRACE_PID:-}" != "$$" ] && case "$0" in *.sh) true ;; *) false ;; esac; then
  TRACE_EVENTS="$(trace_events_file)"
fi
if [ -n "$TRACE_EVENTS" ]; then
  _TRACE_PID=$$
  TRACE_MAIN="$(trace_main)"
  TRACE_TREE="${ROOT#"$TRACE_MAIN"}"; TRACE_TREE="${TRACE_TREE#/}"; TRACE_TREE="${TRACE_TREE:-.}"
  TRACE_ID="s$$-$RANDOM"
  trace_event "$TRACE_EVENTS" script begin "$TRACE_ID" "${TRACE_PARENT:-}" "$TRACE_TREE" "$(basename "$0")" "$*" ""
  export TRACE_PARENT="$TRACE_ID"
  _trace_end() { trace_event "$TRACE_EVENTS" script end "$TRACE_ID" "" "$TRACE_TREE" "" "" "$1"; }
  at_exit _trace_end
fi

# traced <name> <command...>: runs the command; during a trace, recorded with its duration as a step of this script.
traced() {
  local name="$1"; shift
  [ -n "$TRACE_EVENTS" ] || { "$@"; return; }
  local id="t$$-$RANDOM" rc outer="${TRACE_PARENT:-}"
  trace_event "$TRACE_EVENTS" step begin "$id" "$TRACE_ID" "$TRACE_TREE" "$name" "" ""
  export TRACE_PARENT="$id"
  "$@"; rc=$?
  export TRACE_PARENT="$outer"
  trace_event "$TRACE_EVENTS" step end "$id" "" "$TRACE_TREE" "" "" "$rc"
  return $rc
}
