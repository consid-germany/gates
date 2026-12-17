#!/usr/bin/env bash
# PreToolUse hook (Bash): rejects commands that add, update or install packages (pattern DEP_INSTALL_PATTERN in the
# stack profile), such as `cargo add` or `npm install`. New dependencies enter the project only after the user
# approves them, via `.claude/scripts/deps.sh lock` (CLAUDE.md, "Dependencies").
# Missing fields, invalid JSON or a profile without a pattern pass silently (exit 0).
input="$(cat)" || exit 0
if command -v jq >/dev/null 2>&1; then
  cmd="$(printf '%s' "$input" | jq -r '.tool_input.command // empty' 2>/dev/null || true)"
else
  cmd="$(printf '%s' "$input" | python3 -I -c 'import json,sys; print((json.load(sys.stdin).get("tool_input") or {}).get("command") or "")' 2>/dev/null || true)"
fi
[ -n "$cmd" ] || exit 0
conf="${CLAUDE_PROJECT_DIR:-.}/.claude/stack.conf"
[ -f "$conf" ] || exit 0
pattern="$(ROOT="${CLAUDE_PROJECT_DIR:-.}" bash -c 'source "$1" >/dev/null 2>&1; printf "%s" "${DEP_INSTALL_PATTERN:-}"' _ "$conf")"
[ -n "$pattern" ] || exit 0
if printf '%s' "$cmd" | grep -Eq -- "$pattern"; then
  echo '{"hookSpecificOutput":{"hookEventName":"PreToolUse","permissionDecision":"deny","permissionDecisionReason":"This command adds or updates packages. New dependencies only after the user explicitly approves them: entry in the manifest, then .claude/scripts/deps.sh lock and deps.sh check (CLAUDE.md, \"Dependencies\"). As a subagent: stop and report which package you need and why."}}'
fi
exit 0
