#!/usr/bin/env bash
# Status line for Claude Code: "<model> (<effort>) | 5h N% · week N% | context N%". Reads the statusLine JSON from
# stdin; missing fields are left out. Needs jq.
input="$(cat)"
command -v jq >/dev/null 2>&1 || { echo "statusline: jq missing"; exit 0; }
j() { printf '%s' "$input" | jq -r "$1 // empty" 2>/dev/null; }
model="$(j .model.display_name)"; effort="$(j .effort.level)"
five="$(j .rate_limits.five_hour.used_percentage)"; week="$(j .rate_limits.seven_day.used_percentage)"
ctx="$(j .context_window.used_percentage)"
pct() { [ -n "$1" ] && LC_NUMERIC=C printf '%s %.0f%%' "$2" "$1"; }
out="$model${effort:+ ($effort)}"
limits="$(pct "$five" 5h)${five:+${week:+ · }}$(pct "$week" week)"
[ -n "$limits" ] && out="$out | $limits"
[ -n "$ctx" ] && out="$out | $(pct "$ctx" context)"
echo "$out"
