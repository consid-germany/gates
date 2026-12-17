#!/usr/bin/env bash
# Looks for secrets (keys, tokens, passwords, private keys) in what is being or has been committed, without any
# third-party tool. Never shows findings with the value, only file, line and kind.
# Usage:
#   secret-scan.sh [--staged]
#       Added lines and file names in the index (default; the git hook before every commit).
#   secret-scan.sh --range <from>...<to>
#       Added lines of a range (merge-package.sh checks a whole package this way).
#   secret-scan.sh --all
#       All tracked files (final build; once after installing into an existing project).
#   secret-scan.sh allow <path-pattern> <reason...>
#       Excludes files from the scan (such as test data with fake keys), in .claude/secrets-allowed.tsv. Main session
#       only, after the user's explicit yes. Patterns as in the shell (`tests/fixtures/*.pem`).
# It looks for known key formats (cloud, code hosting, chat, payment, AI services), private keys, credentials in
# URLs, assignments of a fixed value to names like password, secret, token or api_key, and for files that almost
# always contain secrets (.env, key and keystore files).
# Exit: 0 nothing found, 1 finding, 2 usage error.

usage() { awk 'NR > 1 && /^#/ { sub(/^# ?/, ""); print; next } NR > 1 { exit }' "$0"; }
case "${1:-}" in -h|--help) usage; exit 0 ;; esac
ROOT="$(git rev-parse --show-toplevel 2>/dev/null)" || { echo "not a git tree" >&2; exit 2; }
cd "$ROOT" || exit 2
ALLOWED="$ROOT/.claude/secrets-allowed.tsv"

mode="${1:---staged}"
case "$mode" in
  allow)
    shift; pat="${1:-}"; shift 2>/dev/null || true; reason="$*"
    [ -n "$pat" ] && [ -n "$reason" ] || { echo "Usage: secret-scan.sh allow <path-pattern> <reason...>" >&2; exit 2; }
    mkdir -p "$ROOT/.claude"
    [ -f "$ALLOWED" ] || printf '# Secret-scan exceptions approved by the user: path pattern, date, reason (secret-scan.sh allow)\n' >"$ALLOWED"
    cut -f1 "$ALLOWED" | grep -qxF -- "$pat" && { echo "already excluded: $pat"; exit 0; }
    printf '%s\t%s\t%s\n' "$pat" "$(date +%Y-%m-%d)" "$reason" >>"$ALLOWED"
    echo "excluded: $pat – $reason (in .claude/secrets-allowed.tsv; commit it along)"
    exit 0 ;;
  --staged) src() { git diff --cached -U0 --no-color --no-ext-diff --diff-filter=ACMR; } ;;
  --range)
    [ -n "${2:-}" ] || { echo "Usage: secret-scan.sh --range <from>...<to>" >&2; exit 2; }
    range="$2"; src() { git diff -U0 --no-color --no-ext-diff --diff-filter=ACMR "$range"; } ;;
  --all) src() { git ls-files -z; } ;;
  *) echo "Unknown: $mode (--staged, --range, --all, allow)" >&2; exit 2 ;;
esac

src | python3 -I -c '
import fnmatch, os, re, sys
mode, allowed_file = sys.argv[1], sys.argv[2]
allowed = []
if os.path.isfile(allowed_file):
    for row in open(allowed_file, encoding="utf-8", errors="replace"):
        if row.strip() and not row.startswith("#"):
            allowed.append(row.split("\t", 1)[0].strip())

KINDS = [
    ("private key", r"-----BEGIN (?:[A-Z0-9]+ )*PRIVATE KEY(?: BLOCK)?-----"),
    ("AWS access key", r"\b(?:AKIA|ASIA|ABIA|ACCA)[0-9A-Z]{16}\b"),
    ("GitHub token", r"\b(?:gh[pousr]_[A-Za-z0-9]{36,}|github_pat_[A-Za-z0-9_]{50,})"),
    ("GitLab token", r"\bglpat-[A-Za-z0-9_-]{20,}"),
    ("Slack token", r"\bxox[abposr]-[A-Za-z0-9-]{10,}"),
    ("Slack webhook", r"hooks\.slack\.com/services/T[A-Za-z0-9_/]{20,}"),
    ("Stripe key", r"\b[sr]k_live_[A-Za-z0-9]{20,}"),
    ("Google API key", r"\bAIza[0-9A-Za-z_-]{35}"),
    ("AI service key", r"\bsk-(?:ant-|proj-)?[A-Za-z0-9_-]{32,}"),
    ("npm token", r"\bnpm_[A-Za-z0-9]{36}\b"),
    ("PyPI token", r"\bpypi-AgE[A-Za-z0-9_-]{50,}"),
    ("credentials in URL", r"\b[a-z][a-z0-9+.-]{1,20}://[^/\s:@\x27\"]{1,64}:[^/\s@\x27\"]{3,}@[^\s/]"),
    ("fixed value for a secret",
     r"(?i)\b[a-z0-9_.-]*(?:passw(?:or)?d|secret|token|api[_-]?key|access[_-]?key|private[_-]?key|client[_-]?secret)"
     r"[a-z0-9_.-]*[\"\x27]?\s*(?::=|=>|[:=])\s*[\"\x27][^\"\x27\s]{12,}[\"\x27]"),
]
KINDS = [(k, re.compile(p)) for k, p in KINDS]
# Placeholders that are not secrets (examples, templates, environment variables).
PLACEHOLDER = re.compile(r"(?i)(example|beispiel|dummy|placeholder|changeme|your[_-]|xxxx|\$\{|\{\{|<[a-z_-]+>|\*\*\*\*)")
FILES = re.compile(r"(?:^|/)(?:\.env(?:\.(?!example$|sample$|template$|dist$)[^/]+)?|id_(?:rsa|dsa|ecdsa|ed25519)|"
                   r"[^/]+\.(?:pem|key|p12|pfx|jks|keystore|ppk|kdbx))$")

def is_allowed(path):
    return any(fnmatch.fnmatch(path, p) for p in allowed)

found = []
def scan_line(path, no, text):
    for kind, rx in KINDS:
        m = rx.search(text)
        if m and not PLACEHOLDER.search(m.group(0)):
            found.append(f"{path}:{no}: {kind}")
            return

def scan_name(path):
    if FILES.search(path):
        found.append(f"{path}: file that usually contains secrets")

data = sys.stdin.buffer.read()
if mode == "--all":
    for raw in data.split(b"\0"):
        if not raw:
            continue
        path = raw.decode("utf-8", "replace")
        if is_allowed(path):
            continue
        scan_name(path)
        try:
            content = open(path, "rb").read()
        except OSError:
            continue
        if b"\0" in content[:8000]:
            continue
        for no, line in enumerate(content.decode("utf-8", "replace").splitlines(), 1):
            scan_line(path, no, line)
else:
    path, no, skip = None, 0, False
    for line in data.decode("utf-8", "replace").splitlines():
        if line.startswith("diff --git "):
            path, skip = None, False
        elif line.startswith("+++ "):
            path = line[6:] if line.startswith("+++ b/") else None
            skip = path is None or is_allowed(path)
            if path and not skip:
                scan_name(path)
        elif line.startswith("Binary files ") and " and b/" in line:
            p = line.rsplit(" and b/", 1)[1].rsplit(" differ", 1)[0]
            if not is_allowed(p):
                scan_name(p)
        elif line.startswith("@@"):
            m = re.search(r"\+(\d+)", line)
            no = int(m.group(1)) if m else 0
        elif line.startswith("+") and path and not skip:
            scan_line(path, no, line[1:])
            no += 1

for f in found:
    print(f)
sys.stdout.flush()
if found:
    print(f"secret-scan: {len(found)} finding(s). Remove the secret (also from earlier commits, if already committed) "
          "and load it from an environment variable or an ignored file. A fake in test data is excluded only by the "
          "main session after the user\x27s yes: secret-scan.sh allow <path-pattern> <reason>.", file=sys.stderr)
    sys.exit(1)
print("secret-scan: OK")
' "$mode" "$ALLOWED"
