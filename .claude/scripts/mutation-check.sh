#!/usr/bin/env bash
# Mutation run over a change (rule: .claude/rules/testing.md, second point). Mutates the production code, one mutant
# after another, runs the tests and lists what survived.
#
#   mutation-check.sh [--whole] [--detach] <base> [file...]
#       Change mode (default): only mutants on lines added or changed since <base>.
#       --whole: all lines of the given files (existing behaviour, gap tests; run before and after).
#       Without files: all production files changed since <base> (MAIN_GLOBS of the profile).
#       --detach: start in the background; then --wait.
#   mutation-check.sh [--detach] --since-last
#       Follow-up run after fixes: only lines changed since the last change-mode run, plus the lines on which it left
#       mutants (at their current line number). Base as in the last run.
#       Limit: a weakened test does not reveal mutants on unchanged lines; the review checks that.
#   mutation-check.sh --wait [seconds]
#       Waits at most this long (default 100) for the background run. Exit 5 = still running.
#   mutation-check.sh --accept <path>:<line>[:<pattern>] <reason...>
#       Accepts the remaining mutants of this line (with <pattern>: only those whose description contains it) as
#       equivalent or endless. Valid as long as the text of the line stays the same. Only with a reason.
#   mutation-check.sh --summary
#       Prints the summary of the last run again; exit as for that run.
#
# Result in .agent/mutation/: output.txt (the tool's output), left.txt (remaining mutants as
# "path:line: description [STATUS]"), accepted.tsv (acceptances), summary.txt; last-run and last-left.txt for
# --since-last (commit and base of the last change-mode run that had a result, and its remaining mutants).
# Parallelism: MUTATION_JOBS (lib.sh) applies to stack_mutate; the profile passes it on to its tool.
# Refuses with uncommitted changes to tracked files: what is committed gets measured.
# Exit: 0 nothing left, 1 mutants left, 2 usage error or refusal, 4 profile cannot mutate, 5 running.

source "$(dirname "$0")/lib.sh"
MDIR="$OUT/mutation"
mkdir -p "$MDIR"
ACCEPTED="$MDIR/accepted.tsv"
touch "$ACCEPTED"

line_text() { sed -n "${2}p" "$ROOT/$1" 2>/dev/null; }

case "${1:-}" in
  --wait)
    limit="${2:-100}"
    waited=0
    while [ -f "$MDIR/pid" ] && kill -0 "$(cat "$MDIR/pid")" 2>/dev/null; do
      if [ "$waited" -ge "$limit" ]; then echo "mutation-check: still running (waited ${waited} s)"; exit 5; fi
      sleep 5; waited=$((waited + 5))
    done
    [ -f "$MDIR/summary.txt" ] || { echo "No run found." >&2; exit 2; }
    cat "$MDIR/summary.txt"
    exit "$(cat "$MDIR/exit" 2>/dev/null || echo 1)"
    ;;
  --summary)
    cat "$MDIR/summary.txt" 2>/dev/null || { echo "No run found." >&2; exit 2; }
    exit "$(cat "$MDIR/exit" 2>/dev/null || echo 1)"
    ;;
  --accept)
    spec="${2:-}"; shift 2 2>/dev/null || true
    reason="$*"
    path="${spec%%:*}"; rest="${spec#*:}"; line="${rest%%:*}"; pattern=""
    [ "$rest" != "$line" ] && pattern="${rest#*:}"
    if [ -z "$path" ] || ! [[ "$line" =~ ^[0-9]+$ ]] || [ -z "$reason" ]; then
      echo "Usage: --accept <path>:<line>[:<pattern>] <reason>" >&2; exit 2
    fi
    if ! grep -q "^$path:$line: " "$MDIR/left.txt" 2>/dev/null; then
      echo "The last run left nothing on $path:$line." >&2; exit 2
    fi
    n=$(grep "^$path:$line: " "$MDIR/left.txt" | grep -cF -- "${pattern}")
    if [ -z "$pattern" ] && [ "$n" -gt 1 ]; then
      echo "$n mutants on $path:$line; give a pattern from the description so that one reason does not cover all of them:" >&2
      grep "^$path:$line: " "$MDIR/left.txt" >&2
      exit 2
    fi
    printf '%s\t%s\t%s\t%s\t%s\n' "$path" "$line" "${pattern:-*}" "$(line_text "$path" "$line")" "$reason" >>"$ACCEPTED"
    echo "accepted: $path:$line${pattern:+ ($pattern)} – $reason"
    exit 0
    ;;
esac

whole=0 detach=0 since=0
while [ $# -gt 0 ]; do
  case "$1" in
    --whole) whole=1; shift ;;
    --detach) detach=1; shift ;;
    --since-last) since=1; shift ;;
    -h|--help) sed -n '2,26p' "$0"; exit 0 ;;
    -*) echo "Unknown option: $1" >&2; exit 2 ;;
    *) break ;;
  esac
done
if [ $since -eq 1 ]; then
  { [ $whole -eq 0 ] && [ $# -eq 0 ]; } || { echo "--since-last takes neither --whole nor a base or files." >&2; exit 2; }
  [ -f "$MDIR/last-run" ] || { echo "No earlier change-mode run: first mutation-check.sh <base>." >&2; exit 2; }
  read -r last base <"$MDIR/last-run"
  git -C "$ROOT" rev-parse --verify -q "$last^{commit}" >/dev/null \
    || { echo "Commit of the last run is missing (${last:0:12}): run mutation-check.sh $base again first." >&2; exit 2; }
else
  base="${1:-}"; [ $# -gt 0 ] && shift
fi
[ -n "$base" ] || { echo "Usage: mutation-check.sh [--whole] [--detach] <base> [file...] | --since-last" >&2; exit 2; }
git -C "$ROOT" rev-parse --verify -q "$base^{commit}" >/dev/null || { echo "Unknown commit: $base" >&2; exit 2; }
need stack_mutate; need stack_mutants_left

if [ -n "$(git -C "$ROOT" status --porcelain --untracked-files=no)" ]; then
  echo "Uncommitted changes: commit first, what is committed gets measured." >&2
  exit 2
fi
# The commit at the start is what gets measured; fixes added during the run are measured only by --since-last. The
# background run inherits it from the caller.
head="${_MUTATION_HEAD:-$(git -C "$ROOT" rev-parse HEAD)}"
export _MUTATION_HEAD="$head"

if [ $detach -eq 1 ]; then
  if [ -f "$MDIR/pid" ] && kill -0 "$(cat "$MDIR/pid")" 2>/dev/null; then
    echo "A run is already active (PID $(cat "$MDIR/pid")); --wait." >&2; exit 2
  fi
  args=(); [ $whole -eq 1 ] && args+=(--whole)
  rm -f "$MDIR/summary.txt" "$MDIR/exit"
  if [ $since -eq 1 ]; then
    nohup "$0" --since-last >"$MDIR/detached.log" 2>&1 &
  else
    nohup "$0" ${args[@]+"${args[@]}"} "$base" "$@" >"$MDIR/detached.log" 2>&1 &
  fi
  echo $! >"$MDIR/pid"
  echo "mutation-check: running in the background (PID $!); continue with --wait"
  exit 0
fi

cd "$ROOT" || exit 2
# Files: the given ones, otherwise the production files changed since base.
files=("$@")
if [ ${#files[@]} -eq 0 ]; then
  specs=(); for g in "${MAIN_GLOBS[@]}"; do specs+=(":(glob)$g"); done
  while IFS= read -r f; do [ -f "$f" ] && files+=("$f"); done < <(git diff --name-only "$base" -- "${specs[@]}")
fi
if [ ${#files[@]} -eq 0 ]; then
  echo "mutation-check: no production files changed since $base" | tee "$MDIR/summary.txt"
  echo 0 >"$MDIR/exit"; exit 0
fi

rm -rf "$MDIR/run"; mkdir -p "$MDIR/run"
diff="-"
if [ $since -eq 1 ]; then
  # Follow-up run: a diff that names only the lines changed since the last run and the lines of its remaining
  # mutants, shifted to their current number.
  diff="$MDIR/diff.patch"
  python3 -I - "$ROOT" "$last" "$MDIR/last-left.txt" "${files[@]}" >"$diff" <<'PY'
import re, subprocess, sys
root, last, left_file, *files = sys.argv[1:]
left = {}
try:
    for row in open(left_file, encoding="utf-8", errors="replace"):
        m = re.match(r"^(.+?):(\d+): ", row)
        if m:
            left.setdefault(m.group(1), set()).add(int(m.group(2)))
except FileNotFoundError:
    pass
for path in files:
    out = subprocess.run(["git", "-C", root, "diff", "-U0", last, "HEAD", "--", path],
                         capture_output=True, text=True).stdout
    hunks = [(int(a), int(c) if b else 1, int(d), int(f) if e else 1)
             for a, b, c, d, e, f in re.findall(r"^@@ -(\d+)(,(\d+))? \+(\d+)(,(\d+))? @@", out, re.M)]
    lines = set()
    for _, _, ns, nc in hunks:
        lines.update(range(ns, ns + nc))
    for old in left.get(path, ()):
        shift, gone = 0, False
        for os_, oc, ns, nc in hunks:
            if oc and os_ <= old < os_ + oc:
                gone = True  # changed or deleted: already among the changed lines
            elif old >= (os_ + oc if oc else os_ + 1):
                shift += nc - oc
        if not gone:
            lines.add(old + shift)
    try:
        text = open(f"{root}/{path}", encoding="utf-8", errors="replace").read().splitlines()
    except FileNotFoundError:
        continue
    lines = sorted(n for n in lines if 1 <= n <= len(text))
    if lines:
        print(f"--- a/{path}\n+++ b/{path}")
        for n in lines:
            print(f"@@ -{n},0 +{n},1 @@\n+{text[n - 1]}")
PY
  if [ ! -s "$diff" ]; then
    echo "mutation-check: follow-up run since ${last:0:12}: nothing changed and nothing left" | tee "$MDIR/summary.txt"
    echo 0 >"$MDIR/exit"; rm -f "$MDIR/pid"; exit 0
  fi
elif [ $whole -eq 0 ]; then
  diff="$MDIR/diff.patch"
  git diff -U0 "$base" -- "${files[@]}" >"$diff"
fi

t0=$(date +%s)
traced Mutants stack_mutate "$MDIR/run" "$diff" "${files[@]}" >"$MDIR/output.txt" 2>&1
tool_status=$?

# Remaining mutants, in change mode only on changed lines, without accepted ones.
stack_mutants_left "$MDIR/run" | sort -u >"$MDIR/raw-left.txt"
python3 -I - "$MDIR/raw-left.txt" "$diff" "$ACCEPTED" "$ROOT" >"$MDIR/left.txt" 2>"$MDIR/accepted-now.txt" <<'PY'
import re, sys
raw, diff, accepted, root = sys.argv[1:5]
changed = None
if diff != "-":
    changed, cur = set(), None
    for line in open(diff, encoding="utf-8", errors="replace"):
        if line.startswith("+++ b/"):
            cur = line[6:].strip()
        m = re.match(r"@@ -\d+(?:,\d+)? \+(\d+)(?:,(\d+))? @@", line)
        if m and cur:
            start, count = int(m.group(1)), int(m.group(2) or 1)
            changed.update((cur, n) for n in range(start, start + count))
entries = []
for row in open(accepted, encoding="utf-8"):
    parts = row.rstrip("\n").split("\t")
    if len(parts) == 5:
        entries.append(parts)
def text(path, n):
    try:
        return open(f"{root}/{path}", encoding="utf-8", errors="replace").read().splitlines()[n - 1]
    except Exception:
        return None
for line in open(raw, encoding="utf-8", errors="replace"):
    line = line.rstrip("\n")
    m = re.match(r"^(.+?):(\d+): (.*)$", line)
    if not m:
        continue
    path, n, desc = m.group(1), int(m.group(2)), m.group(3)
    if changed is not None and (path, n) not in changed:
        continue
    hit = next((e for e in entries if e[0] == path and int(e[1]) == n and (e[2] == "*" or e[2] in desc)
                and e[3] == text(path, n)), None)
    if hit:
        print(f"{line}  -> accepted: {hit[4]}", file=sys.stderr)
    else:
        print(line)
PY

raw=$(grep -c . "$MDIR/raw-left.txt" || true)
left=$(grep -c . "$MDIR/left.txt" || true)
acc=$(grep -c . "$MDIR/accepted-now.txt" || true)
mode="change since ${base:0:12}"; [ $whole -eq 1 ] && mode="whole files"
[ $since -eq 1 ] && mode="follow-up run since ${last:0:12} (base ${base:0:12})"
{
  echo "mutation-check: $mode, ${#files[@]} file(s), $(( $(date +%s) - t0 )) s"
  if [ "$tool_status" -ne 0 ] && [ "$raw" -eq 0 ]; then
    echo "The tool exited with $tool_status without reporting mutants (baseline red? tool missing?): check .agent/mutation/output.txt."
  fi
  [ "$acc" -gt 0 ] && { echo "accepted ($acc):"; sed 's/^/  /' "$MDIR/accepted-now.txt"; }
  if [ "$left" -gt 0 ]; then
    echo "left ($left):"; sed 's/^/  /' "$MDIR/left.txt"
    echo "mutation-check: $left left, $acc accepted"
  elif [ "$tool_status" -ne 0 ] && [ "$raw" -eq 0 ]; then
    echo "mutation-check: no result (tool exit $tool_status)"
  else
    echo "mutation-check: nothing left, $acc accepted"
  fi
} | tee "$MDIR/summary.txt"

code=0
[ "$left" -gt 0 ] && code=1
[ "$tool_status" -ne 0 ] && [ "$raw" -eq 0 ] && code=1
echo $code >"$MDIR/exit"
# Remember for --since-last: only change-mode runs that had a result.
if [ $whole -eq 0 ] && ! { [ "$tool_status" -ne 0 ] && [ "$raw" -eq 0 ]; }; then
  echo "$head $(git -C "$ROOT" rev-parse "$base")" >"$MDIR/last-run"
  cp "$MDIR/left.txt" "$MDIR/last-left.txt"
fi
rm -f "$MDIR/pid"
exit $code
