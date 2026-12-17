#!/usr/bin/env bash
# Keeps the documentation's diagrams tied to their code. A diagram is a code block in mermaid, plantuml, dot, graphviz
# or d2 in a Markdown file under docs/ (or an image preceded by a sources comment). Directly before it, within the
# three lines above the block, it names its sources:
#   <!-- sources: src/store/**, src/ipc.rs -->
# Patterns as in git (`**` across folders). The older German marker `<!-- quellen: ... -->` is still accepted.
# The module diagram in docs/architecture.md needs no sources; it is generated and checked by check-architecture.sh.
# Usage:
#   check-diagrams.sh                    every diagram has sources, and every pattern matches at least one file
#   check-diagrams.sh --range <a>...<b>  diagrams whose sources changed in the range but whose page did not:
#                                        the review checks whether the diagram is still correct
# Exit: 0 ok, 1 findings, 2 usage error.
set -uo pipefail
cd "$(git rev-parse --show-toplevel)" || exit 2
range=""
case "${1:-}" in
  "") ;;
  --range) range="${2:-}"; [ -n "$range" ] || { echo "Usage: check-diagrams.sh --range <a>...<b>" >&2; exit 2; } ;;
  *) echo "Unknown: $1 (--range)" >&2; exit 2 ;;
esac
changed=""
[ -n "$range" ] && { changed="$(git diff --name-only "$range" --)" || exit 2; }

git ls-files -z --cached --others --exclude-standard -- 'docs/*.md' | python3 -I -c '
import re, subprocess, sys
rng, changed = sys.argv[1], set(filter(None, sys.argv[2].splitlines()))
LANGS = ("mermaid", "plantuml", "puml", "dot", "graphviz", "d2")
SOURCES = re.compile(r"<!--\s*(?:sources|quellen):\s*(.*?)\s*-->")
def files(patterns):
    cmd = ["git", "ls-files", "--cached", "--others", "--exclude-standard", "--"]
    out = subprocess.run(cmd + [":(glob)" + p for p in patterns], capture_output=True, text=True).stdout
    return set(out.splitlines())
bad = []
for path in sorted(set(filter(None, sys.stdin.read().split("\0")))):
    lines = open(path, encoding="utf-8", errors="replace").read().splitlines()
    fence = None
    for i, line in enumerate(lines):
        if fence:
            if line.strip().startswith(fence):
                fence = None
            continue
        m = re.match(r"^\s*(```+|~~~+)\s*([A-Za-z0-9_-]*)", line)
        image = re.search(r"!\[[^\]]*\]\([^)]+\)", line)
        if m:
            fence = m.group(1)
            if m.group(2).lower() not in LANGS:
                continue
        elif not image:
            continue
        before = lines[max(0, i - 3):i]
        if any("<!-- module-diagram" in b or "<!-- modul-diagramm" in b for b in before):
            continue
        q = next((SOURCES.search(b) for b in reversed(before) if SOURCES.search(b)), None)
        where = f"{path}:{i + 1}"
        if not q:
            if m and not rng:
                bad.append(f"{where}: diagram without <!-- sources: ... --> before it")
            continue
        pats = [p.strip() for p in q.group(1).split(",") if p.strip()]
        if not rng:
            for p in pats:
                if not files([p]):
                    bad.append(f"{where}: source matches no file: {p}")
        elif path not in changed:
            hit = sorted(changed & files(pats))
            if hit:
                more = f" and {len(hit) - 3} more" if len(hit) > 3 else ""
                shown = ", ".join(hit[:3])
                bad.append(f"{where}: check diagram, sources changed: {shown}{more}")
for b in bad:
    print(b)
if bad:
    sys.exit(1)
print("diagrams: OK")
' "$range" "$changed"
