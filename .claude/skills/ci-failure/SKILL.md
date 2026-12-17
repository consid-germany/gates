---
name: ci-failure
description: When the gates CI build failed and the user has put the test reports into tmp/ (e.g. "macOS build is broken, results in tmp/"). Finds the failing tests per platform, reproduces the platform condition locally, fixes the cause, and records new portability lessons.
---

# Fixing a CI failure from the reports in tmp/

Local is one platform, CI runs on others. A test that is green here and red there almost always depends on something
the platform does differently. Find that; do not just make the test green.

## 1. Find the failures
- The user unpacks the CI artifacts into `tmp/` (ignored by git). Several folders mean several platforms.
- Find the failing tests in the stack's report format (JUnit XML: `grep -rl '<failure\|<error ' tmp/`) and read only
  their messages and stack traces.
- Note per platform which tests failed and whether the same test is green on the other platform.

## 2. Classify each failure
- **Test assumption**: the test expects one platform's behavior (paths, encodings, events, timings).
- **Product bug**: the app also behaves wrongly on this platform.
- **Timing**: a limit or wait too tight for a slower runner.
- **Flake**: sometimes fails everywhere; find the race, do not retry it away. A flake comes before any other failure
  (`.claude/rules/testing.md`, "Flaky tests first").
Check `docs/testing.md`, "Portability" first: most failures are one of its cases.

## 3. Reproduce before fixing
Recreate the platform condition here and see the test fail the same way: few cores, a symlinked temp folder, a small
stack, a slow runner (measure under load), other encodings, the other operating system's behavior in the code. If it
cannot be reproduced, say so in the report and why the fix still hits the cause.

## 4. Fix the cause
- Fix product bugs in the product, with a test that fails without the fix under the reproduced condition.
- Fix test assumptions in the test (resolve real paths, pin the encoding, a growth assertion instead of a wall-clock
  limit, a platform assumption with a reason). Never just raise a limit or add a retry.
- The main session makes small fixes; larger ones go to an `implementer` (`delegate` skill). A change to production
  code gets a reviewer look at its diff. Then the affected tests and, for production code, the final build
  (`.claude/scripts/full-build.sh`).
- One commit per cause. `tmp/` stays as it is.

## 5. Record the lesson
A new kind of cause gets a line in `docs/testing.md`, "Portability" (what differs, how to write the test, how to
reproduce it), in the same change.

## 6. Report
Per platform: the failing tests, the cause, the fix commit, how it was reproduced (or why not), and what only the
next CI run can confirm.
