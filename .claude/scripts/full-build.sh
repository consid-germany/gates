#!/usr/bin/env bash
# The final build: format check, build, all tests, linter, docs index, architecture, diagrams, file sizes, secrets
# and known vulnerabilities. CI calls exactly this script (docs/architecture.md, "Build, CI and releases").
# Main session only, after the last review (delegate skill, "Final build"). Refuses while another build is running in
# this tree. The full output is in .agent/full-build/full-build.log; the output here names every step with its result
# and, on failures, the profile's summary.
# Usage: .claude/scripts/full-build.sh
# Exit: 0 all green, 1 a step failed, 2 refused, 4 the profile lacks something.

source "$(dirname "$0")/lib.sh"
need stack_compile; need stack_test_all
take_lock
slot_env 0
cd "$ROOT" || exit 2
mkdir -p "$OUT/full-build"
log="$OUT/full-build/full-build.log"
: >"$log"
status=0
start=$(date +%s)

run() {
  local name="$1"; shift
  echo "== $name" >>"$log"
  local t0=$(date +%s)
  if traced "$name" "$@" >>"$log" 2>&1; then
    echo "ok      $name ($(( $(date +%s) - t0 )) s)"
  else
    echo "FAILED  $name ($(( $(date +%s) - t0 )) s)"
    status=1
  fi
}

declare -f stack_format_check >/dev/null && run "Format" stack_format_check
run "Build" stack_compile
run "All tests" stack_test_all
declare -f stack_lint >/dev/null && run "Linter" stack_lint
run "Docs index" "$ROOT/.claude/scripts/check-docs-index.sh"
declare -f stack_module_deps >/dev/null && run "Architecture" "$ROOT/.claude/scripts/check-architecture.sh"
run "Diagrams" "$ROOT/.claude/scripts/check-diagrams.sh"
run "File sizes" "$ROOT/.claude/scripts/check-file-sizes.sh" --fail
run "Secrets" "$ROOT/.claude/scripts/secret-scan.sh" --all
declare -f stack_audit >/dev/null && run "Vulnerabilities" "$ROOT/.claude/scripts/deps.sh" audit

if [ $status -ne 0 ]; then
  echo "--- Summary"
  if declare -f stack_digest >/dev/null; then stack_digest "$log"; fi
  grep -E '^(Not in the index|docs/index.md:|architecture.md: |docs/.*\.md:[0-9]+: |too large:|audit: |.* (missing|fehlt): )' "$log" | head -n 40
  echo "full-build: FAILED after $(( $(date +%s) - start )) s (log: ${log#"$ROOT"/})"
else
  echo "full-build: OK after $(( $(date +%s) - start )) s"
fi
exit $status
