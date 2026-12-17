#!/usr/bin/env bash
# Checks docs/index.md: every Markdown file under docs/ (except the index and the ADR template) is linked there, and
# every table row stays within the limits of its header: summary at most 120 characters, at most 12 keywords, no `|`
# in a cell.
# Usage: .claude/scripts/check-docs-index.sh     Exit: 0 ok, 1 findings.
set -uo pipefail
cd "$(git rev-parse --show-toplevel)" || exit 2
[ -f docs/index.md ] || { echo "Missing: docs/index.md" >&2; exit 1; }

python3 -I - <<'PY'
import pathlib, re, sys
MAX_CHARS, MAX_TERMS = 120, 12
index = pathlib.Path("docs/index.md").read_text(encoding="utf-8")
bad = False
for doc in sorted(pathlib.Path("docs").rglob("*.md")):
    rel = doc.relative_to("docs").as_posix()
    if rel not in ("index.md", "adr/template.md") and f"({rel})" not in index:
        print(f"Not in the index: {rel}", file=sys.stderr)
        bad = True
columns = None
for number, line in enumerate(index.splitlines(), 1):
    if not line.startswith("|"):
        continue
    where = f"docs/index.md:{number}"
    if "\\|" in line:
        print(f"{where}: contains \\| (write A/B instead)", file=sys.stderr)
        bad = True
        continue
    cells = [c.strip() for c in line.split("|")[1:-1]]
    if not line.startswith("| ["):
        if not line.startswith("|-") and not line.startswith("| -"):
            columns = len(cells)
        continue
    if len(cells) != columns:
        print(f"{where}: {len(cells)} cells, table has {columns} (a | inside a cell?)", file=sys.stderr)
        bad = True
        continue
    if len(cells) < 3:
        continue
    summary, keywords = cells[1], cells[2]
    if len(summary) > MAX_CHARS:
        print(f"{where}: summary {len(summary)} characters (max {MAX_CHARS})", file=sys.stderr)
        bad = True
    terms = [t for t in re.split(r",(?=(?:[^`]*`[^`]*`)*[^`]*$)", keywords) if t.strip()]
    if len(terms) > MAX_TERMS:
        print(f"{where}: {len(terms)} keywords (max {MAX_TERMS})", file=sys.stderr)
        bad = True
if not bad:
    print("docs/index.md lists all documents, all rows within the limits.")
sys.exit(1 if bad else 0)
PY
