#!/usr/bin/env bash
# Lists production files (MAIN_GLOBS of the profile) over MAX_LINES lines, largest first.
# Usage: .claude/scripts/check-file-sizes.sh [--fail]     With --fail: exit 1 if a file is too large.
source "$(dirname "$0")/lib.sh"
cd "$ROOT" || exit 2
specs=(); for g in "${MAIN_GLOBS[@]}"; do specs+=(":(glob)$g"); done
found=0
while IFS= read -r line; do
  echo "too large: $line"; found=1
done < <(git ls-files -co --exclude-standard -- "${specs[@]}" | while IFS= read -r f; do
  [ -f "$f" ] && n=$(wc -l <"$f") && [ "$n" -gt "$MAX_LINES" ] && echo "$n $f"
done | sort -rn | awk '{print $2 " (" $1 " lines)"}')
[ $found -eq 0 ] && echo "No production file over $MAX_LINES lines."
[ "${1:-}" = "--fail" ] && [ $found -eq 1 ] && exit 1
exit 0
