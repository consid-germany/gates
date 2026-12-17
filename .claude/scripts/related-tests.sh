#!/usr/bin/env bash
# Prints the test targets for the given files, one per line, in the form verify.sh understands. How files map to
# tests is decided by the stack profile (stack_related). Without files: the files changed against the main branch.
#
# Usage: .claude/scripts/related-tests.sh [file...]

source "$(dirname "$0")/lib.sh"
need stack_related
cd "$ROOT" || exit 2
if [ $# -eq 0 ]; then
  files=()
  while IFS= read -r f; do files+=("$f"); done < <(changed_files)
  [ ${#files[@]} -eq 0 ] && exit 0
  set -- "${files[@]}"
fi
stack_related "$@"
