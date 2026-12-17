#!/usr/bin/env bash
# Lists the exceptions added since <base>, for the final report of a round (skill delegate):
#   - lint exceptions: added lines in the code (CODE_GLOBS) that match the profile's SUPPRESS_PATTERN
#     (such as switching off a linter rule at the spot), as "file:line: text";
#   - accepted mutants: the entries from .agent/mutation/accepted.tsv of every given tree (default: this one), as
#     "path:line: reason". The file lives only in the tree and is not tracked: read it before removing the worktrees.
# Usage: .claude/scripts/new-exceptions.sh <base> [worktree...]
# Exit: 0 (also with findings; a report, not a gate), 2 usage error.
source "$(dirname "$0")/lib.sh"
cd "$ROOT" || exit 2
base="${1:-}"; [ -n "$base" ] || { echo "Usage: new-exceptions.sh <base> [worktree...]" >&2; exit 2; }
git rev-parse --verify -q "$base^{commit}" >/dev/null || { echo "Unknown commit: $base" >&2; exit 2; }
shift
trees=("$@"); [ ${#trees[@]} -gt 0 ] || trees=("$ROOT")

echo "Lint exceptions since $base:"
if [ -z "${SUPPRESS_PATTERN:-}" ]; then
  echo "  (the profile names no SUPPRESS_PATTERN)"
else
  specs=(); for g in "${CODE_GLOBS[@]}"; do specs+=(":(glob)$g"); done
  git diff -U0 --no-color "$base" -- "${specs[@]}" | python3 -I -c '
import re, sys
pat = re.compile(sys.argv[1])
path, line, hits = None, 0, 0
for raw in sys.stdin:
    raw = raw.rstrip("\n")
    if raw.startswith("+++ "):
        path = raw[6:] if raw.startswith("+++ b/") else None
        continue
    m = re.match(r"@@ -\S+ \+(\d+)", raw)
    if m:
        line = int(m.group(1)); continue
    if raw.startswith("+") and path:
        if pat.search(raw[1:]):
            print(f"  {path}:{line}: {raw[1:].strip()}"); hits += 1
        line += 1
if not hits:
    print("  none")
' "$SUPPRESS_PATTERN"
fi

echo "Accepted mutants:"
n=0
for t in "${trees[@]}"; do
  f="$t/.agent/mutation/accepted.tsv"
  [ -s "$f" ] || continue
  while IFS=$'\t' read -r path line _pattern _text reason; do
    [ -n "$path" ] || continue
    echo "  $path:$line: $reason${t:+  [$(basename "$t")]}"; n=$((n + 1))
  done <"$f"
done
[ $n -eq 0 ] && echo "  none"
exit 0
