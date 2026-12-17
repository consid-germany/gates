#!/usr/bin/env bash
# Merges a package worktree (an implementer's branch) onto the main branch in the main checkout in one step:
# checks, rebase onto the main branch if it has moved on, build, fast-forward. The worktree stays so the agent can
# still be resumed; --remove deletes it after review and final build.
#
#   merge-package.sh <worktree> [--expect <path>...] [--no-compile]
#   merge-package.sh --remove <worktree>
# <worktree> is a worktree path, its branch or a unique part of either (such as the agent ID).
#
# Refuses (exit 2) before anything is changed: uncommitted or untracked files in the worktree, a running build in the
# worktree or in the main checkout, the main checkout is not on the main branch or has changes.
# Exit: 0 ok, 1 check failed (unexpected files, new dependencies without approval, build after the rebase; the branch
# is then back at its state before the rebase), 2 usage or refusal, 3 rebase conflict (already aborted).

source "$(dirname "$0")/lib.sh"
MAIN_TREE="$(git worktree list --porcelain | sed -n '1s/^worktree //p')"

find_worktree() {
  local q="$1" matches
  matches="$(git worktree list --porcelain | awk -v q="$q" '
    /^worktree /{wt=substr($0,10)} /^branch /{br=substr($0,8); sub("refs/heads/","",br);
      if (index(wt,q) || index(br,q)) print wt "\t" br}' | grep -v "^$MAIN_TREE	" || true)"
  if [ -z "$matches" ]; then echo "No worktree matches: $q" >&2; exit 2; fi
  if [ "$(echo "$matches" | wc -l)" -gt 1 ]; then echo "Ambiguous: $q" >&2; echo "$matches" >&2; exit 2; fi
  echo "$matches"
}

if [ "${1:-}" = "--remove" ]; then
  IFS=$'\t' read -r wt br < <(find_worktree "${2:?--remove needs a worktree}")
  if ! git -C "$MAIN_TREE" merge-base --is-ancestor "$br" "$MAIN_BRANCH"; then
    echo "$br is not merged into the main branch; not removed. (After an autosquash: git cherry $MAIN_BRANCH $br)" >&2
    exit 2
  fi
  git -C "$MAIN_TREE" worktree remove "$wt" && git -C "$MAIN_TREE" branch -d "$br"
  exit $?
fi

query="${1:?Usage: merge-package.sh <worktree> [--expect <path>...] [--no-compile]}"; shift
expect=() compile=1
while [ $# -gt 0 ]; do
  case "$1" in
    --expect) shift; while [ $# -gt 0 ] && [ "${1#--}" = "$1" ]; do expect+=("$1"); shift; done ;;
    --no-compile) compile=0; shift ;;
    *) echo "Unknown: $1" >&2; exit 2 ;;
  esac
done
IFS=$'\t' read -r wt br < <(find_worktree "$query")

# Refusals.
[ -n "$(git -C "$wt" status --porcelain)" ] && { echo "Worktree $wt has uncommitted or untracked files." >&2; git -C "$wt" status --short >&2; exit 2; }
for tree in "$wt" "$MAIN_TREE"; do
  lock="$tree/.agent/build.lock"
  if [ -d "$lock" ] && kill -0 "$(cat "$lock/pid" 2>/dev/null || echo 0)" 2>/dev/null; then
    echo "A build is running in $tree; try again later." >&2; exit 2
  fi
done
[ "$(git -C "$MAIN_TREE" rev-parse --abbrev-ref HEAD)" = "$MAIN_BRANCH" ] || { echo "Main checkout is not on $MAIN_BRANCH." >&2; exit 2; }
[ -n "$(git -C "$MAIN_TREE" status --porcelain --untracked-files=no)" ] && { echo "Main checkout has uncommitted changes." >&2; exit 2; }

# Unexpected files.
if [ ${#expect[@]} -gt 0 ]; then
  bad=0
  while IFS= read -r f; do
    ok=0; for p in "${expect[@]}"; do case "$f" in "$p"|"$p"/*) ok=1 ;; esac; done
    [ $ok -eq 0 ] && { echo "UNEXPECTED: $f" >&2; bad=1; }
  done < <(git -C "$wt" diff --name-only "$MAIN_BRANCH"...HEAD)
  [ $bad -eq 1 ] && exit 1
fi

# Dependencies: only the main session records approvals; new direct packages need one (deps.sh).
if git -C "$wt" diff --name-only "$MAIN_BRANCH"...HEAD | grep -qxE '\.claude/deps-(approved|accepted)\.tsv'; then
  echo "The package changes .claude/deps-approved.tsv or deps-accepted.tsv; only the main session records approvals," \
    "in the main checkout." >&2
  exit 1
fi
# Quality gates: only the main session changes secret-scan exceptions and the git hooks; the whole package is checked
# for secrets once more, in case a commit got past the gates.
if git -C "$wt" diff --name-only "$MAIN_BRANCH"...HEAD | grep -qE '^\.claude/(secrets-allowed\.tsv$|githooks/)'; then
  echo "The package changes .claude/secrets-allowed.tsv or .claude/githooks/; only the main session records those." >&2
  exit 1
fi
if ! secret_out="$(cd "$wt" && "$wt/.claude/scripts/secret-scan.sh" --range "$MAIN_BRANCH...HEAD" 2>&1)"; then
  echo "$secret_out" >&2
  echo "Secrets in the package; not merged." >&2
  exit 1
fi
if declare -f stack_lock_packages >/dev/null; then
  if ! deps_out="$(cd "$wt" && DEPS_APPROVED_FILE="$MAIN_TREE/.claude/deps-approved.tsv" \
      "$wt/.claude/scripts/deps.sh" check --offline "$MAIN_BRANCH" 2>&1)"; then
    echo "$deps_out" >&2
    echo "New dependencies without approval or lock file missing; not merged (deps.sh check, approve)." >&2
    exit 1
  fi
fi

# Rebase if the main branch has moved on, then build.
before="$(git -C "$wt" rev-parse HEAD)"
if ! git -C "$wt" merge-base --is-ancestor "$MAIN_BRANCH" HEAD; then
  if ! git -C "$wt" rebase "$MAIN_BRANCH" >/dev/null 2>&1; then
    echo "Rebase conflict in:" >&2
    git -C "$wt" diff --name-only --diff-filter=U >&2
    git -C "$wt" rebase --abort
    exit 3
  fi
  echo "rebased: $br onto $(git -C "$wt" rev-parse --short "$MAIN_BRANCH")"
  if [ $compile -eq 1 ]; then
    mkdir -p "$wt/.agent"
    if ! (cd "$wt" && source "$wt/.claude/scripts/lib.sh" && need stack_compile && stack_compile) >"$wt/.agent/merge-compile.log" 2>&1; then
      echo "Build after the rebase failed (log: $wt/.agent/merge-compile.log); branch reset." >&2
      git -C "$wt" reset --hard "$before" >/dev/null
      exit 1
    fi
  fi
fi

git -C "$MAIN_TREE" merge --ff-only "$br" >/dev/null || { echo "Fast-forward of $MAIN_BRANCH to $br refused." >&2; exit 2; }
echo "merged: $br -> $MAIN_BRANCH (now $(git -C "$MAIN_TREE" rev-parse --short HEAD))"
echo "Worktree stays: $wt (remove it after the final build with --remove)"
