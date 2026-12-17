# Brief: applying audit findings (implementer)

You apply the findings of a read-only test audit for a work package of modules. Your instructions name the work
package, the findings file(s), which IDs to do or skip, the main session's decisions, the base commit, your slots and
your working folder.

## Goal
Faster, leaner tests with the same or better coverage: delete true duplicates, move logic tests to the lowest level
(extract small functions where the finding says so), replace fixed sleeps with waiting for a real signal, sharpen
weak assertions, add the missing tests that are named.

## Rules
- The worktree and commit rules of your agent definition apply; the Verification section below replaces your verify
  call.
- Read `docs/testing.md` ("The right test level") and `.claude/rules/testing.md`.
- Line numbers from the findings shift as you edit: grep for the test name.
- Before you delete a test as DUPLICATE, open the test that is supposed to cover it and confirm; move a missing
  assertion over first, or skip the entry and say why.
- DEMOTE keeps the behavior tested: the new test lands in the same commit as the removal of the old one, and a test
  of the wiring stays (it must fail if the view no longer calls the extracted logic).
- Production changes only as small as the finding says. Behavior does not change, except for bugs your instructions
  explicitly decide to fix. Anything larger, or a finding that turns out to be wrong: skip and report.
- Never weaken a test to get it green. A proposed gap test can be empty; it gets the mutation runs for existing
  behavior (`.claude/rules/testing.md`). A decided bug fix starts with its test failing on the unfixed code.

## Verification
- While working: `.claude/scripts/verify.sh --slot <n> <module|test>...`.
- At the end, only in your worktree, all tests of every module in your work package (the one exception to the
  implementer's "no full test run"). Read the whole output; skipped tests are not success.
- Test times before and after (baseline: the times file from your instructions).

## Report (last message)
- Commits (hash + subject).
- Per finding ID: done / skipped (why) / different approach (how). One line each.
- Test count and run time before → after per module.
- Exact verification commands and results.
- Docs that should change: name the document and the change; edit only if your instructions say so.
