#!/usr/bin/env bash
# PreToolUse hook (Agent|Task): blocks the built-in agents Explore and Plan. They run on the main session's model
# (expensive) and do not know the project rules; research is done with `explorer`, planning in the main session.
# Any other agent type, missing fields or invalid JSON pass silently (exit 0).
input="$(cat)" || exit 0
if command -v jq >/dev/null 2>&1; then
  type="$(printf '%s' "$input" | jq -r '.tool_input.subagent_type // empty' 2>/dev/null || true)"
else
  type="$(printf '%s' "$input" | python3 -I -c 'import json,sys; print((json.load(sys.stdin).get("tool_input") or {}).get("subagent_type") or "")' 2>/dev/null || true)"
fi
case "$type" in
  Explore | Plan)
    echo '{"hookSpecificOutput":{"hookEventName":"PreToolUse","permissionDecision":"deny","permissionDecisionReason":"The built-in agents Explore and Plan are blocked in this project. Research: agent `explorer` (Sonnet). Planning: in the main session (skills feature and delegate)."}}'
    ;;
esac
exit 0
