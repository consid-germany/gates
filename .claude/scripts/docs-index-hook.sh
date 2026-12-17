#!/usr/bin/env bash
# PostToolUse hook (Edit|Write): after a file under docs/ changed, checks docs/index.md with check-docs-index.sh of
# the same git tree (a worktree is its own tree). Exit 2 returns the message to Claude; other files, missing fields
# or invalid JSON are ignored (exit 0).
input="$(cat)" || exit 0
if command -v jq >/dev/null 2>&1; then
  path="$(printf '%s' "$input" | jq -r '.tool_input.file_path // ""' 2>/dev/null)" || exit 0
else
  path="$(printf '%s' "$input" | python3 -I -c 'import json,sys; print((json.load(sys.stdin).get("tool_input") or {}).get("file_path") or "")' 2>/dev/null)" || exit 0
fi
[ -n "$path" ] || exit 0
dir="$(cd "$(dirname "$path")" 2>/dev/null && pwd -P)" || exit 0
top="$(git -C "$dir" rev-parse --show-toplevel 2>/dev/null)" || exit 0
top="$(cd "$top" && pwd -P)"
case "$dir/" in "$top/docs/"*) ;; *) exit 0 ;; esac
check="$top/.claude/scripts/check-docs-index.sh"
[ -x "$check" ] || exit 0
if ! out="$("$check" 2>&1)"; then
  printf 'docs/index.md no longer matches docs/:\n%s\n' "$out" >&2
  exit 2
fi
exit 0
