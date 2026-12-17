#!/usr/bin/env bash
# Base check and handover report for an implementer in a linked git worktree.
#
#   worktree-check.sh start [<commit of the main branch>]
#       Brings the worktree onto the main branch and records the base in refs/worktree/agent-base:
#       - HEAD is an ancestor of the main branch (no own commits yet): fast-forward.
#       - A recorded base is an ancestor of HEAD: move the own commits <base>..HEAD onto the main branch
#         (`rebase --onto`), even if the old base has since been rewritten there.
#       - Otherwise: `git rebase <main branch>`.
#       A conflict aborts the rebase, lists the files and ends with exit 3. Refuses with uncommitted changes; with
#       <commit> also if the main branch does not contain that commit (the brief is out of date).
#   worktree-check.sh report [--expect <path>...]
#       Prints branch, worktree, the own commits, the diff stat against the main branch, uncommitted changes and
#       untracked files; with --expect also every changed file outside the paths as UNEXPECTED.
# Exit: 0 ok, 1 report found something unexpected or untracked, 2 usage or refusal, 3 rebase conflict.

source "$(dirname "$0")/lib.sh"
cd "$ROOT" || exit 2
BASE_REF=refs/worktree/agent-base

if [ "$(git rev-parse --git-dir)" = "$(git rev-parse --git-common-dir)" ]; then
  echo "Not in a linked worktree: implementers never work in the main checkout." >&2
  exit 2
fi

case "${1:-}" in
  start)
    want="${2:-}"
    if [ -n "$(git status --porcelain --untracked-files=no)" ]; then
      echo "Uncommitted changes; commit or discard them first." >&2; exit 2
    fi
    main="$(git rev-parse "$MAIN_BRANCH")"
    if [ -n "$want" ] && ! git merge-base --is-ancestor "$want" "$main" 2>/dev/null; then
      echo "The main branch does not contain $want (rewritten?); get a new base commit." >&2; exit 2
    fi
    if git merge-base --is-ancestor HEAD "$main"; then
      git reset --keep "$main" >/dev/null || exit 2
    else
      old="$(git rev-parse -q --verify "$BASE_REF" || true)"
      if [ -n "$old" ] && git merge-base --is-ancestor "$old" HEAD; then
        git rebase --onto "$main" "$old" >/dev/null 2>&1 || rebase_failed=1
      else
        git rebase "$main" >/dev/null 2>&1 || rebase_failed=1
      fi
      if [ -n "${rebase_failed:-}" ]; then
        echo "Rebase conflict in:" >&2
        git diff --name-only --diff-filter=U >&2
        git rebase --abort
        exit 3
      fi
    fi
    git update-ref "$BASE_REF" "$main"
    echo "base: $(git rev-parse --short "$main") ($MAIN_BRANCH)"
    echo "head: $(git rev-parse --short HEAD), own commits: $(git rev-list --count "$main"..HEAD)"
    ;;
  report)
    shift
    [ "${1:-}" = "--expect" ] && shift
    status=0
    echo "branch: $(git rev-parse --abbrev-ref HEAD)"
    echo "worktree: $ROOT"
    echo "commits:"; git log --format='  %h %s' "$MAIN_BRANCH"..HEAD
    echo "diff:"; git diff --stat "$MAIN_BRANCH"...HEAD | sed 's/^/  /'
    dirty="$(git status --porcelain --untracked-files=no)"
    [ -n "$dirty" ] && { echo "UNCOMMITTED:"; echo "$dirty" | sed 's/^/  /'; status=1; }
    if [ $# -gt 0 ]; then
      while IFS= read -r f; do
        ok=0
        for p in "$@"; do case "$f" in "$p"|"$p"/*) ok=1 ;; esac; done
        [ $ok -eq 0 ] && { echo "UNEXPECTED: $f"; status=1; }
      done < <(git diff --name-only "$MAIN_BRANCH"...HEAD)
    fi
    untracked="$(git ls-files --others --exclude-standard)"
    [ -n "$untracked" ] && { echo "UNTRACKED:"; echo "$untracked" | sed 's/^/  /'; status=1; }
    # Note for the review, not an error: diagrams whose sources the package changes without changing their page.
    diagrams="$("$ROOT/.claude/scripts/check-diagrams.sh" --range "$MAIN_BRANCH...HEAD" 2>/dev/null | grep -v '^diagrams: OK$')"
    [ -n "$diagrams" ] && { echo "CHECK DIAGRAMS:"; echo "$diagrams" | sed 's/^/  /'; }
    exit $status
    ;;
  *)
    sed -n '2,17p' "$0"; exit 2 ;;
esac
