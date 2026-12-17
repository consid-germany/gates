---
name: test-audit
description: When the tests of gates should be reviewed, cleaned up or sped up across several modules (duplicates, tests at too high a level, gaps, slow or weak tests). Runs read-only audits per module group, triages the findings, applies them in worktree work packages, and measures the gain.
---

# Reviewing and improving the tests

Also load the `delegate` skill: briefs, slots, review, parallel work packages and merge follow it. The standard is
`docs/testing.md`, "The right test level".

## 1. Measure
- `.claude/scripts/full-build.sh` with the build cache disabled, then the test times per test class or file in
  `<scratchpad>/test-times.txt` as the baseline for every agent (how the stack provides them is in
  `.claude/stack.conf`).

## 2. Audit (read-only, parallel)
- Split by module into groups of about 8,000–10,000 test lines; split a large module by package and give each half
  the other half's packages to grep for overlaps.
- One `reviewer` (Opus) per group with `audit-brief.md` (name the path, do not paste it; as an audit brief it
  replaces the reviewer's checklist and output format), the times file, a scope, an ID prefix, the findings file to
  write, and what matters most there. They build nothing, so all groups can run at once.
- Each agent saves its report under `<scratchpad>/findings/<PREFIX>.md`; if one is missing, ask the same agent for
  it.

## 3. Triage (main session)
- Per group: IDs to do and to skip, overlaps between groups (one owner each), the order (shared fakes and fixtures
  first), and an explicit decision for every behavior change or bug, checked as in `delegate`, "Review loop".
- Build changes that need to be measured (test splitting, parallelism) stay with the main session, after the merges.

## 4. Apply (worktree work packages, at most three at once)
- One `implementer` (Sonnet) per module group with `apply-brief.md`, the findings files, the decisions, the base
  commit, its slots and a working folder. Work packages are disjoint by module.
- Every finished work package gets a `reviewer` pass over `git diff main...<branch>`, with the findings file and the
  named production and behavior changes. Fixes go back to the same implementer.
- Merge as in the `delegate` skill (`merge-package.sh`).

## 5. Wrap-up and measurement
- `full-build.sh` twice without cache (time and flakes), then the test times again for the new state.
- Add new patterns (fixtures, signals, parameters) to `docs/testing.md`. Lessons and open items go where the
  `feature` skill says in "Round notes".

## Backfilling gaps (existing code without mutation runs)
For code from before red before green was introduced, the audit above finds too little; a mutation run over whole
files lists the gaps.
- Scan in worktrees on the main branch, module by module with `mutation-check.sh --whole <base> <production files>`,
  at most two trees at once. Kill hanging workers after 10 minutes and treat their mutants as possibly infinite.
  Watch memory and disk: a scan over the whole project can take hours and use many GB.
- Work packages of about 400 remaining mutants, by module and folder; each gets `backfill-brief.md` (name the path),
  the file list, its slice of the scan output as a work list, the base commit, a slot and a working folder. Two at
  once, in different modules.
- Review: one `reviewer` per work package with brief, report and the detailed output of the after run. It first
  checks the EQUIVALENT / UNOBSERVABLE / INFINITE / LOG claims, then spot-checks the GAP tests against the kill lines.
- BUG entries go to the main session; it decides each one as in `delegate`, "Review loop".
