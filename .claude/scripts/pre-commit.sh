#!/usr/bin/env bash
# Quality gates before every commit. Runs as a git hook (.claude/githooks/pre-commit, set up via core.hooksPath)
# for humans and agents in every worktree; can be run by hand to check beforehand. Checks what is staged:
#   Secrets       added lines and file names (secret-scan.sh; additionally gitleaks, if installed)
#   Format        stack_format_check, if code is staged
#   Linter        stack_lint, if code is staged
#   Docs index    check-docs-index.sh
#   Architecture  check-architecture.sh (modules, dependencies with reason, direction, cycles, module diagram), if the
#                 profile knows stack_module_deps
#   Diagrams      check-diagrams.sh (every diagram names its sources, and they exist)
#   File sizes    staged production files (MAIN_GLOBS) over MAX_LINES lines
#   Packages      deps.sh check --offline, if a lock file is staged
# Format, linter, docs index, architecture and diagrams check the working tree, not just the index. All tests,
# mutation run and review run before the merge (verify.sh, mutation-check.sh, reviewer), not here.
# A red gate is fixed, never bypassed (no --no-verify, no changing core.hooksPath; a hook blocks both
# for agents).
# Usage: .claude/scripts/pre-commit.sh
# Exit: 0 all gates green, 1 a gate red.

source "$(dirname "$0")/lib.sh"
cd "$ROOT" || exit 2
mkdir -p "$OUT/pre-commit"
log="$OUT/pre-commit/pre-commit.log"
: >"$log"
status=0

run() {
  local name="$1"; shift
  echo "== $name" >>"$log"
  if traced "$name" "$@" >>"$log" 2>&1; then echo "ok      $name"
  else echo "FAILED  $name"; status=1; sed -n '/^== '"$name"'$/,$p' "$log" | sed '1d' | tail -n 15 | sed 's/^/        /'; fi
}

staged="$(git diff --cached --name-only --diff-filter=ACMR)"
# Only docs staged: format and linter are skipped.
code=0
while IFS= read -r f; do
  [ -n "$f" ] || continue
  case "$f" in *.md|docs/*) ;; *) code=1 ;; esac
done <<<"$staged"

secrets() {
  "$ROOT/.claude/scripts/secret-scan.sh" --staged || return 1
  command -v gitleaks >/dev/null 2>&1 || return 0
  if gitleaks git --help >/dev/null 2>&1; then gitleaks git --pre-commit --staged --redact --no-banner
  else gitleaks protect --staged --redact --no-banner; fi
}

sizes() {
  local f n bad=0 specs=()
  for g in "${MAIN_GLOBS[@]}"; do specs+=(":(glob)$g"); done
  while IFS= read -r f; do
    [ -f "$f" ] || continue
    n=$(wc -l <"$f"); [ "$n" -gt "$MAX_LINES" ] && { echo "too large: $f ($n lines, limit $MAX_LINES)"; bad=1; }
  done < <(git diff --cached --name-only --diff-filter=ACMR -- "${specs[@]}")
  return $bad
}

lock_staged() {
  local lf
  for lf in ${LOCK_FILES[@]+"${LOCK_FILES[@]}"}; do grep -qxF -- "$lf" <<<"$staged" && return 0; done
  return 1
}

run "Secrets" secrets
if [ $code -eq 1 ]; then
  declare -f stack_format_check >/dev/null && run "Format" stack_format_check
  declare -f stack_lint >/dev/null && run "Linter" stack_lint
fi
run "Docs index" "$ROOT/.claude/scripts/check-docs-index.sh"
declare -f stack_module_deps >/dev/null && run "Architecture" "$ROOT/.claude/scripts/check-architecture.sh"
run "Diagrams" "$ROOT/.claude/scripts/check-diagrams.sh"
declare -p MAIN_GLOBS >/dev/null 2>&1 && run "File sizes" sizes
if declare -f stack_lock_packages >/dev/null && lock_staged; then
  run "Packages" "$ROOT/.claude/scripts/deps.sh" check --offline
fi

if [ $status -ne 0 ]; then
  echo "pre-commit: FAILED (log: ${log#"$ROOT"/}). Fix the gate and commit again; never --no-verify."
  exit 1
fi
echo "pre-commit: OK"
