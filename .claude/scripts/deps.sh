#!/usr/bin/env bash
# Third-party packages: make new dependencies visible, check them against registry data and allow them only with the
# user's approval (rule: CLAUDE.md, "Dependencies"). Protects against invented package names that someone registered
# later, against typosquatting packages and against freshly published, hijacked versions.
#
#   deps.sh check [--offline] [<base>]
#       Compares the lock files with <base> (default: branch point from the main branch) and lists new packages and
#       new versions. Online it asks the registry for each entry: since when the package and the version exist,
#       repository, number of dependent packages. Red means: not in the registry, package younger than
#       DEP_MIN_PACKAGE_DAYS (default 90), version younger than DEP_MIN_VERSION_DAYS (default 14), registry unreachable.
#       New direct dependencies also need an approval in .claude/deps-approved.tsv.
#       --offline: without the registry, only the approvals (for merge-package.sh).
#   deps.sh lock
#       Resolves new entries in the manifest and downloads them without running package code (stack_lock), then check.
#       Main session only, after the user approved the dependency in the plan.
#   deps.sh update <package> [<version>]
#       Raises one existing package on purpose (stack_update; without a version to the newest matching one), without
#       running package code, then check. For example to fix a vulnerability. Main session only, after the user's yes.
#   deps.sh approve <package> <reason...>
#       Records the user's approval. Main session only, only after their explicit yes in chat.
#   deps.sh accept <package> <version> <reason...>
#       Deliberately accepts a version that is red only because of its age or a missing repository (in
#       .claude/deps-accepted.tsv), such as a young version that fixes a vulnerability. A package that does not exist
#       stays red. Like approve, main session only, after the user's yes.
#   deps.sh audit
#       Known vulnerabilities in the locked versions (stack_audit); part of the final build.
#
# Last line: "deps: OK ...", "deps: REVIEW ..." or "audit: ...".
# Exit: 0 ok, 1 needs review (red, not approved, lock file missing) or vulnerabilities, 2 usage error,
# 3 tool for audit missing, 4 profile cannot do it.

usage() { awk 'NR > 1 && /^#/ { sub(/^# ?/, ""); print; next } NR > 1 { exit }' "$0"; }
case "${1:-}" in -h|--help) usage; exit 0 ;; "") usage >&2; exit 2 ;; esac

source "$(dirname "$0")/lib.sh"
# Approvals come from the main checkout (merge-package.sh sets DEPS_APPROVED_FILE), otherwise from this tree.
APPROVED="${DEPS_APPROVED_FILE:-$ROOT/.claude/deps-approved.tsv}"
ACCEPTED="$ROOT/.claude/deps-accepted.tsv"
MIN_PKG="${DEP_MIN_PACKAGE_DAYS:-90}"
MIN_VER="${DEP_MIN_VERSION_DAYS:-14}"
cd "$ROOT" || exit 2

days_since() {
  python3 -I -c 'import sys, datetime as d; print((d.date.today() - d.date.fromisoformat(sys.argv[1][:10])).days)' "$1" \
    2>/dev/null || echo "?"
}
approved() { [ -f "$APPROVED" ] && cut -f1 "$APPROVED" | grep -qxF -- "$1"; }
# Reason the user gave for accepting this version, otherwise nothing.
accepted_reason() { [ -f "$ACCEPTED" ] && awk -F'\t' -v n="$1" -v v="$2" '$1 == n && $2 == v { print $4; exit }' "$ACCEPTED"; }

check() {
  local offline=0 base=""
  while [ $# -gt 0 ]; do
    case "$1" in
      --offline) offline=1; shift ;;
      -*) echo "Unknown option: $1" >&2; exit 2 ;;
      *) base="$1"; shift ;;
    esac
  done
  need stack_lock_packages
  [ ${#LOCK_FILES[@]} -gt 0 ] || { echo "Not configured in the stack profile: LOCK_FILES" >&2; exit 4; }
  [ -n "$base" ] || base="$(git merge-base HEAD "$MAIN_BRANCH" 2>/dev/null || git rev-parse HEAD)"
  git rev-parse --verify -q "$base^{commit}" >/dev/null || { echo "Unknown commit: $base" >&2; exit 2; }

  local tmp; tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' RETURN
  local lf missing=0
  : >"$tmp/old"; : >"$tmp/new"
  for lf in "${LOCK_FILES[@]}"; do
    if [ ! -f "$lf" ]; then
      echo "Lock file missing: $lf (first deps.sh lock, then commit)"; missing=1; continue
    fi
    if git check-ignore -q "$lf"; then
      echo "Lock file is ignored by git: $lf (remove it from .gitignore and put it under version control)"; missing=1
    elif ! git ls-files --error-unmatch "$lf" >/dev/null 2>&1; then
      echo "Note: $lf is not committed yet"
    fi
    git show "$base:$lf" >"$tmp/old-file" 2>/dev/null && stack_lock_packages "$tmp/old-file" >>"$tmp/old"
    stack_lock_packages "$lf" >>"$tmp/new"
  done
  if declare -f stack_direct_deps >/dev/null; then stack_direct_deps >"$tmp/direct" 2>/dev/null; else : >"$tmp/direct"; fi

  # Entries: kind, name, version, previous versions, direct (1/0).
  python3 -I - "$tmp/old" "$tmp/new" "$tmp/direct" >"$tmp/items" <<'PY'
import sys
def load(p):
    d = {}
    for row in open(p, encoding="utf-8"):
        parts = row.rstrip("\n").split("\t")
        if len(parts) >= 2 and parts[0]:
            d.setdefault(parts[0], set()).add(parts[1])
    return d
old, new = load(sys.argv[1]), load(sys.argv[2])
direct = {l.strip() for l in open(sys.argv[3], encoding="utf-8") if l.strip()}
no_direct_info = not direct
for name in sorted(new):
    is_direct = "1" if (no_direct_info or name in direct) else "0"
    if name not in old:
        for v in sorted(new[name]):
            print(f"NEW\t{name}\t{v}\t-\t{is_direct}")
    else:
        for v in sorted(new[name] - old[name]):
            print(f"VERSION\t{name}\t{v}\t{','.join(sorted(old[name]))}\t{is_direct}")
PY

  local n_new=0 n_ver=0 red=0 unapproved=0 kind name ver prev direct info rc note verdict reg_red why
  while IFS=$'\t' read -r kind name ver prev direct; do
    [ "$kind" = NEW ] && n_new=$((n_new + 1)) || n_ver=$((n_ver + 1))
    note="" verdict="ok" reg_red=0
    if [ "$kind" = NEW ] && [ "$direct" = 1 ]; then
      if approved "$name"; then note="direct, approved"; else note="direct, NOT approved"; verdict="RED"; unapproved=$((unapproved + 1)); fi
    elif [ "$kind" = NEW ]; then
      note="transitive"
    else
      note="previously $prev"
    fi
    if [ $offline -eq 1 ]; then
      info="registry not queried"
    elif ! declare -f stack_pkg_info >/dev/null; then
      info="profile does not query a registry"; reg_red=1
    else
      info="$(stack_pkg_info "$name" "$ver" 2>/dev/null)"; rc=$?
      sleep 1  # at most one request per second, as the registries require
      if [ $rc -eq 1 ]; then
        info="does not exist in the registry"; reg_red=1
      elif [ $rc -ne 0 ]; then
        info="registry unreachable"; reg_red=1
      else
        local pkg_since ver_since repo deps pd vd
        # Keys printed by stack_pkg_info in the profile; the older German names (paket, abhaengige) are still read.
        pkg_since="$(printf '%s\n' "$info" | sed -n -E 's/^(package|paket)=//p')"
        ver_since="$(printf '%s\n' "$info" | sed -n 's/^version=//p')"
        repo="$(printf '%s\n' "$info" | sed -n 's/^repo=//p')"
        deps="$(printf '%s\n' "$info" | sed -n -E 's/^(dependents|abhaengige)=//p')"
        pd="$(days_since "$pkg_since")"; vd="$(days_since "$ver_since")"
        info="package since ${pkg_since:-?} (${pd} d), version since ${ver_since:-?} (${vd} d), ${deps:-?} dependents, repository ${repo:-none}"
        if ! [[ "$pd" =~ ^[0-9]+$ ]] || [ "$pd" -lt "$MIN_PKG" ]; then reg_red=2; info="$info; package younger than $MIN_PKG days"; fi
        if ! [[ "$vd" =~ ^[0-9]+$ ]] || [ "$vd" -lt "$MIN_VER" ]; then reg_red=2; info="$info; version younger than $MIN_VER days"; fi
        [ -n "$repo" ] || { reg_red=2; info="$info; no repository given"; }
        # 2 = only age or repository: may be accepted with deps.sh accept.
        if [ $reg_red -eq 2 ] && why="$(accepted_reason "$name" "$ver")" && [ -n "$why" ]; then
          reg_red=0; info="$info; accepted: $why"
        fi
      fi
    fi
    if [ $reg_red -ne 0 ]; then
      verdict="RED"; [ "$note" != "direct, NOT approved" ] && red=$((red + 1))
    fi
    printf '%-8s%s %s (%s): %s -> %s\n' "$kind" "$name" "$ver" "$note" "$info" "$verdict"
  done <"$tmp/items"

  if [ $missing -eq 1 ] || [ $red -gt 0 ] || [ $unapproved -gt 0 ]; then
    local extra=""; [ $missing -eq 1 ] && extra=", lock file missing"
    echo "deps: REVIEW ($n_new new, $n_ver versions; $red red, $unapproved not approved$extra)"
    return 1
  fi
  if [ $((n_new + n_ver)) -eq 0 ]; then echo "deps: OK (nothing new since $(git rev-parse --short "$base"))"
  else echo "deps: OK ($n_new new, $n_ver versions)"; fi
  return 0
}

case "${1:-}" in
  check) shift; check "$@"; exit $? ;;
  lock)
    need stack_lock
    stack_lock || { echo "deps: resolving failed" >&2; exit 1; }
    check; exit $? ;;
  update)
    shift; pkg="${1:-}"; ver="${2:-}"
    [ -n "$pkg" ] || { echo "Usage: deps.sh update <package> [<version>]" >&2; exit 2; }
    need stack_update
    stack_update "$pkg" "$ver" || { echo "deps: update failed" >&2; exit 1; }
    check; exit $? ;;
  accept)
    shift; pkg="${1:-}"; ver="${2:-}"; shift 2 2>/dev/null || true; reason="$*"
    [ -n "$pkg" ] && [ -n "$ver" ] && [ -n "$reason" ] || { echo "Usage: deps.sh accept <package> <version> <reason...>" >&2; exit 2; }
    [ -n "$(accepted_reason "$pkg" "$ver")" ] && { echo "already accepted: $pkg $ver"; exit 0; }
    [ -f "$ACCEPTED" ] || printf '# Red versions the user deliberately accepted: package, version, date, reason (deps.sh accept)\n' >"$ACCEPTED"
    printf '%s\t%s\t%s\t%s\n' "$pkg" "$ver" "$(date +%Y-%m-%d)" "$reason" >>"$ACCEPTED"
    echo "accepted: $pkg $ver – $reason (in .claude/deps-accepted.tsv; commit it with the lock file)"
    exit 0 ;;
  approve)
    shift; pkg="${1:-}"; [ $# -gt 0 ] && shift; reason="$*"
    [ -n "$pkg" ] && [ -n "$reason" ] || { echo "Usage: deps.sh approve <package> <reason...>" >&2; exit 2; }
    approved "$pkg" && { echo "already approved: $pkg"; exit 0; }
    [ -f "$APPROVED" ] || printf '# Direct dependencies approved by the user: package, date, reason (deps.sh approve)\n' >"$APPROVED"
    printf '%s\t%s\t%s\n' "$pkg" "$(date +%Y-%m-%d)" "$reason" >>"$APPROVED"
    echo "approved: $pkg – $reason (in .claude/deps-approved.tsv; commit it with the manifest)"
    exit 0 ;;
  audit)
    need stack_audit
    stack_audit; rc=$?
    case $rc in
      0) echo "audit: no known vulnerabilities" ;;
      3) echo "audit: tool missing (see above)" ;;
      *) echo "audit: vulnerabilities found"; rc=1 ;;
    esac
    exit $rc ;;
  *) echo "Unknown: $1 (check, lock, update, approve, accept, audit)" >&2; exit 2 ;;
esac
