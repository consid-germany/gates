#!/usr/bin/env bash
# The test loop in one call: format, build (with tests), run the chosen tests, short summary. The full output is in
# .agent/verify/verify.log. Last line: `verify: OK`,
# `verify: FAILED (log: ...)` or `verify: INCOMPLETE (...)`.
#
# Targets (what they mean in the stack is defined in the profile .claude/stack.conf):
#   :<module>    all tests of a module (crate, package, folder)
#   <name>       a test or name filter
#   --changed    adds the targets for all changed files (against the main branch, uncommitted, untracked),
#                via related-tests.sh
# Options:
#   --slot N     the agent's resource slot (AGENT_SLOT, AGENT_PORT_BASE; delegate skill, "Slots")
#   --no-format  do not format (reviewer)
#   --list       only print the resolved targets, build nothing
# Usage: .claude/scripts/verify.sh [--slot N] [--no-format] [--list] [--changed] [target...]
# Exit: 0 OK, 1 FAILED or INCOMPLETE, 2 usage error or refusal (another build running), 4 the profile lacks something.

source "$(dirname "$0")/lib.sh"

slot=0 format=1 list=0 changed=0 targets=()
while [ $# -gt 0 ]; do
  case "$1" in
    --slot) slot="${2:?--slot needs a number}"; shift 2 ;;
    --no-format) format=0; shift ;;
    --list) list=1; shift ;;
    --changed) changed=1; shift ;;
    -h|--help) sed -n '2,18p' "$0"; exit 0 ;;
    -*) echo "Unknown option: $1" >&2; exit 2 ;;
    *) targets+=("$1"); shift ;;
  esac
done

if [ $changed -eq 1 ]; then
  while IFS= read -r t; do [ -n "$t" ] && targets+=("$t"); done < <(changed_files | xargs "$ROOT/.claude/scripts/related-tests.sh" 2>/dev/null)
fi
# Remove duplicate targets, keep the order.
uniq_targets=()
for t in ${targets[@]+"${targets[@]}"}; do
  case " ${uniq_targets[*]-} " in *" $t "*) ;; *) uniq_targets+=("$t") ;; esac
done

if [ $list -eq 1 ]; then printf '%s\n' ${uniq_targets[@]+"${uniq_targets[@]}"}; exit 0; fi
if [ ${#uniq_targets[@]} -eq 0 ]; then
  echo "No targets (nothing changed or nothing given)." >&2
  echo "verify: INCOMPLETE (no tests selected)"
  exit 1
fi

need stack_compile; need stack_test
take_lock
slot_env "$slot"
cd "$ROOT" || exit 2
mkdir -p "$OUT/verify"
log="$OUT/verify/verify.log"
: >"$log"

step() { echo "== $*" >>"$log"; }
status=0

if [ $format -eq 1 ] && declare -f stack_format >/dev/null; then
  step format
  traced Format stack_format >>"$log" 2>&1 || { echo "Formatting failed"; status=1; }
fi

step compile
if ! traced Build stack_compile >>"$log" 2>&1; then
  echo "Build failed:"
  if declare -f stack_digest >/dev/null; then stack_digest "$log"; else tail -n 40 "$log"; fi
  echo "verify: FAILED (log: ${log#"$ROOT"/})"
  exit 1
fi

step "test ${uniq_targets[*]}"
echo "Targets: ${uniq_targets[*]}"
if ! traced Tests stack_test "${uniq_targets[@]}" >>"$log" 2>&1; then status=1; fi

if declare -f stack_digest >/dev/null; then stack_digest "$log"; else tail -n 30 "$log"; fi

if [ $status -eq 0 ]; then
  echo "verify: OK"
else
  echo "verify: FAILED (log: ${log#"$ROOT"/})"
fi
exit $status
