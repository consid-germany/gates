#!/usr/bin/env bash
# PreToolUse hook (Bash): rejects commands that bypass the quality gates before the commit: `git commit --no-verify`
# or `-n`, and any setting of core.hooksPath (git config or git -c). The gates run as a git hook
# (.claude/scripts/pre-commit.sh); a red gate is fixed, not skipped.
# Missing fields or invalid JSON pass silently (exit 0).
input="$(cat)" || exit 0
printf '%s' "$input" | python3 -I -c '
import json, re, sys
try:
    cmd = (json.load(sys.stdin).get("tool_input") or {}).get("command") or ""
except Exception:
    sys.exit(0)
# Quoted content (commit messages) does not count.
s = re.sub(r"\x27[^\x27]*\x27|\"(?:\\.|[^\"\\])*\"", "\"\"", cmd)
why = None
if re.search(r"(?i)core\.hookspath", s):
    why = "sets core.hooksPath"
else:
    for seg in re.split(r"[;&|\n()]+", s):
        toks = seg.split()
        if "git" not in toks:
            continue
        rest = toks[toks.index("git") + 1:]
        if "commit" not in rest:
            continue
        for t in rest[rest.index("commit") + 1:]:
            if re.fullmatch(r"--no-v(?:e(?:r(?:i(?:f(?:y)?)?)?)?)?", t) or re.fullmatch(r"-[A-Za-z]*n[A-Za-z]*", t):
                why = "skips the gates (--no-verify)"
if why:
    reason = ("This command " + why + ". The quality gates before the commit (secrets, format, linter, docs index, "
              "file sizes, packages) are never bypassed: .claude/scripts/pre-commit.sh shows which gate is red; "
              "fix it and commit normally. A secret-scan finding in test data is a question for the user.")
    print(json.dumps({"hookSpecificOutput": {"hookEventName": "PreToolUse", "permissionDecision": "deny",
                                             "permissionDecisionReason": reason}}, ensure_ascii=False))
'
exit 0
