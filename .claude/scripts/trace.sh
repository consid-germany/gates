#!/usr/bin/env bash
# Timing trace of a run, for following it up by hand: where the time went (agents, scripts and their steps, in which
# tree, with which result). Off as long as nobody starts it; for humans, not for agents.
# While it runs, it records:
#   - every script from .claude/scripts/ that loads lib.sh, with arguments, duration, exit and tree (main tree or
#     worktree); nested scripts and the steps of verify, full-build, pre-commit and mutation-check below it;
#   - every subagent from start to end, with type, description and model (hooks SubagentStart/SubagentStop and
#     Pre-/PostToolUse on Agent);
#   - marks you set yourself.
# The report calls whatever lies in between "without script or agent": the main session thinks, writes, reads or
# waits for the user.
# Usage:
#   trace.sh start [name]   start a trace (applies at once to all trees and running sessions)
#   trace.sh mark <text>    set a mark, such as "review starts"
#   trace.sh status         whether one is running, and how many events it has
#   trace.sh stop           stop, print and write the report
#   trace.sh report [name]  report of a trace (default: the running or latest one); writes report.txt and
#                           timeline.html into its folder
#   trace.sh hook           internal: Claude hook, reads the hook JSON from stdin, never prints anything
# Storage: .agent/trace/<name>/ in the main tree (events.tsv, report.txt, timeline.html).
# Exit: 0 ok, 1 no trace, 2 usage error or already running.

set -uo pipefail
source "$(dirname "$0")/trace-lib.sh"

if [ "${1:-}" = hook ]; then
  # Fast and silent: without a running trace read nothing and do nothing; never block.
  ev="$(cd "${CLAUDE_PROJECT_DIR:-.}" 2>/dev/null && trace_events_file)"
  [ -n "$ev" ] || exit 0
  main="$(cd "${CLAUDE_PROJECT_DIR:-.}" && trace_main)"
  python3 -I -c '
import json, sys, time, os
ev, main = sys.argv[1], sys.argv[2]
try:
    d = json.load(sys.stdin)
except Exception:
    sys.exit(0)
def clean(v, n=300):
    v = " ".join(str(v or "").split())
    return v if len(v) <= n else v[:n] + "…"
cwd, main = os.path.realpath(d.get("cwd") or main), os.path.realpath(main)
tree = os.path.relpath(cwd, main) if (cwd + "/").startswith(main + "/") else cwd
e, row = d.get("hook_event_name"), None
inp = d.get("tool_input") or {}
if e == "PreToolUse" and d.get("tool_name") in ("Agent", "Task"):
    detail = inp.get("description", "") + (" | " + inp["model"] if inp.get("model") else "")
    row = ["agent-call", "begin", d.get("tool_use_id"), d.get("agent_id"), tree, inp.get("subagent_type") or "general-purpose", detail, ""]
elif e == "PostToolUse" and d.get("tool_name") in ("Agent", "Task"):
    r = d.get("tool_response") if isinstance(d.get("tool_response"), dict) else {}
    detail = "agentId=%s status=%s model=%s tokens=%s" % (r.get("agentId", ""), r.get("status", ""), r.get("resolvedModel", ""), r.get("totalTokens", ""))
    row = ["agent-call", "end", d.get("tool_use_id"), "", tree, "", detail, ""]
elif e == "SubagentStart":
    row = ["agent", "begin", d.get("agent_id"), "", tree, d.get("agent_type"), "", ""]
elif e == "SubagentStop":
    row = ["agent", "end", d.get("agent_id"), "", tree, "", "", ""]
if row and row[2]:
    line = "%.3f\t" % time.time() + "\t".join(clean(x) for x in row) + "\n"
    with open(ev, "a", encoding="utf-8") as f:
        f.write(line)
' "$ev" "$main" 2>/dev/null
  exit 0
fi

main="$(trace_main)" || { echo "not a git tree" >&2; exit 2; }
home="$main/.agent/trace"
active="$home/active"

report() { # report <folder>
  python3 -I - "$1" <<'PY'
import html, os, sys, time
from collections import OrderedDict
d = sys.argv[1]
rows = []
for line in open(os.path.join(d, "events.tsv"), encoding="utf-8", errors="replace"):
    p = line.rstrip("\n").split("\t")
    if len(p) < 9:
        continue
    try:
        p[0] = float(p[0])
    except ValueError:
        continue
    rows.append(p)
rows.sort(key=lambda r: r[0])
if not rows:
    print("No events."); sys.exit(0)
t_start, t_end = rows[0][0], rows[-1][0]
act = os.path.join(os.path.dirname(d), "active")
if os.path.exists(act) and open(act, encoding="utf-8").read().strip() == os.path.basename(d):
    t_end = max(t_end, time.time())  # still running: until now

def short_model(m):
    # claude-sonnet-5-5 -> sonnet; unknown names stay as they are.
    for fam in ("opus", "sonnet", "haiku", "fable"):
        if fam in m:
            return fam
    return m

spans, marks, order = {}, [], []
calls = {}  # agentId -> (description, type) from the Agent call
current = {}  # (kind, id) -> key of the latest run with this id
runs = {}  # (kind, id) -> number of runs with this id
for ts, art, phase, i, parent, tree, name, detail, rc in rows:
    if phase == "mark":
        marks.append((ts, tree, name)); continue
    if phase == "begin":
        # A resumed subagent starts again with the same agentId: its own run, the first one stays.
        n = runs.get((art, i), 0)
        runs[(art, i)] = n + 1
        key = current[(art, i)] = (art, i, n)
        spans[key] = dict(art=art, id=i, parent=parent, tree=tree, name=name, detail=detail, start=ts, end=None, rc="")
        order.append(key)
    elif phase == "end" and (art, i) in current and spans[current[(art, i)]]["end"] is None:
        key = current[(art, i)]
        spans[key]["end"] = ts; spans[key]["rc"] = rc
        if art == "agent-call":
            kv = dict(x.split("=", 1) for x in detail.split() if "=" in x)
            spans[key]["result"] = kv
            # The model is in the call only if it was set explicitly; otherwise from the response.
            if kv.get("model") and " | " not in spans[key]["detail"]:
                spans[key]["detail"] += " | " + short_model(kv["model"])
            if kv.get("agentId"):
                calls[kv["agentId"]] = spans[key]
# Agent calls with a real subagent start show the subagent; the others stay as a call.
shown = []
for key in order:
    s = spans[key]
    if s["art"] == "agent-call" and s.get("result", {}).get("agentId") and ("agent", s["result"]["agentId"]) in runs:
        continue
    if s["art"] == "agent":
        c = calls.get(s["id"])
        if c:
            s["detail"] = c["detail"]
    shown.append(s)

by_id = {s["id"]: s for s in shown}
def depth(s):
    n, p, seen = 0, s["parent"], set()
    while p and p in by_id and p not in seen:
        seen.add(p); n += 1; p = by_id[p]["parent"]
    return n
# Order: top-level spans by start, each with its steps and sub-scripts directly below, so that parallel runs in
# different trees do not interleave.
kids = {}
for s in shown:
    if s["parent"] in by_id:
        kids.setdefault(s["parent"], []).append(s)
def ordered(level):
    for s in sorted(level, key=lambda s: s["start"]):
        yield s
        yield from ordered(kids.get(s["id"], []))
items = list(ordered([s for s in shown if s["parent"] not in by_id]))
def label(s):
    if s["art"] in ("agent", "agent-call"):
        return "Agent %s%s" % (s["name"], ": " + s["detail"] if s["detail"] else "")
    if s["art"] == "step":
        return "· " + s["name"]
    return (s["name"] + " " + s["detail"]).strip()
def owner(s):
    if s["art"] == "step":
        p = by_id.get(s["parent"])
        return "%s › %s" % (p["name"] if p else "?", s["name"])
    if s["art"] in ("agent", "agent-call"):
        return "Agent " + s["name"]
    return s["name"]
def dur(s):
    return (s["end"] if s["end"] is not None else t_end) - s["start"]
def fmt(sec):
    if sec < 60:
        return "%.1f s" % sec
    sec = int(round(sec)); h, r = divmod(sec, 3600); m, s = divmod(r, 60)
    return "%d:%02d:%02d" % (h, m, s) if h else "%d:%02d" % (m, s)

# Time without script or agent: gaps in the union of all top-level spans.
iv = sorted((s["start"], s["end"] if s["end"] is not None else t_end) for s in shown if s["art"] != "step")
covered, cur = 0.0, None
for a, b in iv:
    if cur is None or a > cur[1]:
        if cur: covered += cur[1] - cur[0]
        cur = [a, b]
    else:
        cur[1] = max(cur[1], b)
if cur: covered += cur[1] - cur[0]
total = t_end - t_start
agents = sum(dur(s) for s in shown if s["art"] in ("agent", "agent-call"))
scripts = sum(dur(s) for s in shown if s["art"] == "script" and not by_id.get(s["parent"]))

out = []
name = os.path.basename(d)
out.append("Trace %s: start %s, duration %s, %d events" % (name, time.strftime("%Y-%m-%d %H:%M:%S", time.localtime(t_start)), fmt(total), len(rows)))
out.append("Agents in total %s, scripts (top level) in total %s, counted in parallel; without script or agent: %s" % (fmt(agents), fmt(scripts), fmt(total - covered)))
out.append("")
out.append("Timeline (relative start, duration, tree, what, exit)")
tw = max([len(s["tree"]) for s in shown] + [4])
lines, mi = [], 0
for s in items:
    if depth(s) == 0:
        while mi < len(marks) and marks[mi][0] <= s["start"]:
            lines.append((1, marks[mi])); mi += 1
    lines.append((0, s))
lines += [(1, m) for m in marks[mi:]]
for kind, x in lines:
    ts = x[0] if kind == 1 else x["start"]
    if kind == 1:
        out.append("  +%-7s %8s  %-*s  ▸ %s" % (fmt(ts - t_start), "", tw, x[1], x[2]))
        continue
    s = x
    rc = "" if s["rc"] in ("", "0") else "  [exit %s]" % s["rc"]
    if s["end"] is None:
        rc = "  [no end]"
    out.append("  +%-7s %8s  %-*s  %s%s%s" % (fmt(s["start"] - t_start), fmt(dur(s)), tw, s["tree"], "  " * depth(s), label(s), rc))
out.append("")
out.append("Totals")
agg = OrderedDict()
for s in sorted(shown, key=lambda s: -dur(s)):
    a = agg.setdefault(owner(s), [0, 0.0, 0.0, 0])
    a[0] += 1; a[1] += dur(s); a[2] = max(a[2], dur(s))
    a[3] += 1 if s["rc"] not in ("", "0") else 0
ow = max(len(k) for k in agg)
out.append("  %-*s  %6s  %8s  %8s  %6s" % (ow, "what", "count", "total", "max", "failed"))
for k, (n, sm, mx, f) in sorted(agg.items(), key=lambda kv: -kv[1][1]):
    out.append("  %-*s  %6d  %8s  %8s  %6s" % (ow, k, n, fmt(sm), fmt(mx), f or ""))
text = "\n".join(out) + "\n"
open(os.path.join(d, "report.txt"), "w", encoding="utf-8").write(text)
print(text, end="")

# HTML timeline: one row per span, bars by start and duration, marks as vertical lines.
E = html.escape
W, L, RH = 1000, 0, 18
span = max(total, 1.0)
H = 30 + RH * len(items)
def x(ts):
    return (ts - t_start) / span * W
svg = []
step = next((v for v in (5, 10, 30, 60, 120, 300, 600, 900, 1800, 3600, 7200) if span / v <= 10), 14400)
t = 0
while t <= span:
    svg.append('<line x1="%.1f" y1="20" x2="%.1f" y2="%d" class="grid"/><text x="%.1f" y="14" class="tick">%s</text>' % (x(t_start + t), x(t_start + t), H, x(t_start + t) + 2, fmt(t)))
    t += step
for n, s in enumerate(items):
    y = 26 + n * RH
    end = s["end"] if s["end"] is not None else t_end
    w = max(x(end) - x(s["start"]), 1.5)
    cls = s["art"].replace("-", "") + (" fail" if s["rc"] not in ("", "0") else "") + (" open" if s["end"] is None else "")
    tip = "%s\n%s · %s · +%s%s" % (label(s), s["tree"], fmt(dur(s)), fmt(s["start"] - t_start), "" if s["rc"] in ("", "0") else " · exit " + s["rc"])
    svg.append('<g><title>%s</title><rect x="%.1f" y="%d" width="%.1f" height="%d" rx="2" class="%s"/></g>' % (E(tip), x(s["start"]), y, w, RH - 5, cls))
for ts, tree, text_ in marks:
    svg.append('<g><title>%s</title><line x1="%.1f" y1="20" x2="%.1f" y2="%d" class="mark"/></g>' % (E(text_), x(ts), x(ts), H))
labels = "".join('<div class="lbl" style="padding-left:%dpx" title="%s"><span class="tree">%s</span> %s</div>' % (8 + 12 * depth(s), E(label(s)), E(s["tree"]), E(label(s))) for s in items)
summary = "".join("<tr><td>%s</td><td>%d</td><td>%s</td><td>%s</td><td>%s</td></tr>" % (E(k), n, fmt(sm), fmt(mx), f or "") for k, (n, sm, mx, f) in sorted(agg.items(), key=lambda kv: -kv[1][1]))
markrows = "".join("<li>+%s %s</li>" % (fmt(ts - t_start), E(m)) for ts, _, m in marks)
page = """<!doctype html><html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>Timing trace %(name)s</title><style>
:root{--bg:#fff;--fg:#1d1d1f;--muted:#6e6e73;--line:#e5e5ea;--agent:#5b6cf0;--agentcall:#9aa5f5;--script:#2f9e74;--step:#8fd3b6;--fail:#d9483b;--mark:#e0a100}
@media (prefers-color-scheme:dark){:root{--bg:#161618;--fg:#f2f2f4;--muted:#9a9aa0;--line:#2c2c30;--agent:#7d8bff;--agentcall:#4b5390;--script:#3fbf8f;--step:#2c6b55;--fail:#ff6b5e;--mark:#ffc533}}
body{margin:0;padding:16px;background:var(--bg);color:var(--fg);font:14px/1.4 -apple-system,system-ui,sans-serif}
h1{font-size:18px;margin:0 0 4px}.sub{color:var(--muted);margin:0 0 16px}
.wrap{display:grid;grid-template-columns:minmax(160px,34%%) 1fr;border:1px solid var(--line);border-radius:6px;overflow:auto}
.labels{padding-top:26px;font-size:12px}.lbl{height:%(rh)dpx;white-space:nowrap;overflow:hidden;text-overflow:ellipsis}
.tree{color:var(--muted)}svg{width:100%%;min-width:500px;display:block}
.grid{stroke:var(--line)}.tick{fill:var(--muted);font-size:10px}
.agent{fill:var(--agent)}.agentcall{fill:var(--agentcall)}.script{fill:var(--script)}.step{fill:var(--step)}
.fail{fill:var(--fail)}.open{opacity:.5}.mark{stroke:var(--mark);stroke-width:2}
table{border-collapse:collapse;margin-top:16px;font-size:13px}td,th{padding:3px 10px;border-bottom:1px solid var(--line);text-align:left}
td:nth-child(n+2){text-align:right;font-variant-numeric:tabular-nums}.legend span{display:inline-block;margin-right:12px}
.legend i{display:inline-block;width:10px;height:10px;border-radius:2px;margin-right:4px;vertical-align:-1px}
</style></head><body>
<h1>Timing trace %(name)s</h1><p class="sub">%(sub)s</p>
<p class="legend"><span><i style="background:var(--agent)"></i>Agent</span><span><i style="background:var(--script)"></i>Script</span><span><i style="background:var(--step)"></i>Step</span><span><i style="background:var(--fail)"></i>Exit ≠ 0</span><span><i style="background:var(--mark)"></i>Mark</span></p>
<div class="wrap"><div class="labels">%(labels)s</div>
<svg viewBox="0 0 %(w)d %(h)d" preserveAspectRatio="none" style="height:%(h)dpx">%(svg)s</svg></div>
<ul>%(marks)s</ul>
<table><tr><th>what</th><th>count</th><th>total</th><th>max</th><th>failed</th></tr>%(summary)s</table>
</body></html>
""" % dict(name=E(name), sub=E(out[0] + ". " + out[1]), labels=labels, w=W, h=H, svg="".join(svg), rh=RH, marks=markrows, summary=summary)
open(os.path.join(d, "timeline.html"), "w", encoding="utf-8").write(page)
print("Report: %s, timeline: %s" % (os.path.join(d, "report.txt"), os.path.join(d, "timeline.html")))
PY
}

latest() { # the running trace, otherwise the most recently changed one
  if [ -f "$active" ]; then head -n 1 "$active"; return; fi
  ls -1t "$home" 2>/dev/null | while IFS= read -r n; do [ -f "$home/$n/events.tsv" ] && { echo "$n"; break; }; done
}

case "${1:-}" in
  start)
    [ -f "$active" ] && { echo "Already running: $(head -n 1 "$active") (trace.sh stop)" >&2; exit 2; }
    name="${2:-$(date +%Y%m%d-%H%M%S)}"
    case "$name" in *[!A-Za-z0-9._-]*|.*) echo "Name only from letters, digits, . _ -: $name" >&2; exit 2 ;; esac
    [ -e "$home/$name" ] && { echo "Already exists: $home/$name" >&2; exit 2; }
    mkdir -p "$home/$name"
    trace_event "$home/$name/events.tsv" mark mark m0 "" . "Start" "" ""
    echo "$name" >"$active"
    echo "Trace running: $name (trace.sh mark <text>, trace.sh stop)"
    ;;
  mark)
    shift; [ $# -gt 0 ] || { echo "Usage: trace.sh mark <text>" >&2; exit 2; }
    ev="$(trace_events_file)"; [ -n "$ev" ] || { echo "No trace running." >&2; exit 1; }
    trace_event "$ev" mark mark "m$$" "" . "$*" "" ""
    ;;
  status)
    ev="$(trace_events_file)"; [ -n "$ev" ] || { echo "No trace running."; exit 1; }
    echo "Trace running: $(head -n 1 "$active"), $(wc -l <"$ev" | tr -d ' ') events"
    ;;
  stop)
    ev="$(trace_events_file)"; [ -n "$ev" ] || { echo "No trace running." >&2; exit 1; }
    name="$(head -n 1 "$active")"
    trace_event "$ev" mark mark m1 "" . "End" "" ""
    rm -f "$active"
    report "$home/$name"
    ;;
  report)
    name="${2:-$(latest)}"
    [ -n "$name" ] && [ -f "$home/$name/events.tsv" ] || { echo "No trace${2:+: $2}." >&2; exit 1; }
    report "$home/$name"
    ;;
  *) sed -n '2,20p' "$0" >&2; exit 2 ;;
esac
