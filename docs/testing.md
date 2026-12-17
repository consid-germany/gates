# Tests

How gates is tested. The rules in short form are in `.claude/rules/testing.md`; this page covers the how and the
why.

## The right test level
A behavior is tested once, at the lowest level that can see it.

| Level | For | Example |
|---|---|---|
| Unit | Decisions: texts, validity, mapping input to actions, sizes, what is read or written | a pure function, a type without I/O |
| Integration | Interaction with a real file system, processes, database, network | a repository against a test database |
| High (UI, end-to-end) | only what this level needs: integration tests in tests/ for how crates work together, real processes or the file system | a click that calls the extracted logic |

- **Logic out of the edges**: UI components, handlers and I/O adapters are thin. Decisions live next to them in pure
  functions or simple types. What the logic needs from a view is a host interface without UI, so a unit test can pass
  in a fake.
- **Times are parameters**: delays, debouncing, grace periods and timeouts are constructor parameters with the real
  value as the default. Background work offers a barrier that tests can wait on.
- **One wiring test per connection**: the high level checks that the call happens; the unit test checks the cases of
  the logic.

## Red before green
- Write the test, run it, see it red at its assertion, then write the code. A compiler error or a stub's exception is
  not red: against a stub every test fails because nothing exists, not because exactly this guard is missing.
- Guards, filters, wiring and race fixes get their test when the code around them works and only this guard is
  missing.
- A fix starts with a test that fails on the unfixed code, even when a review asks for the fix.
- The report quotes the red: for each new test, the failing assertion from the `verify.sh` summary.
- A red is never committed: test and code land in one commit. The report and the mutation run show the red.

## The mutation run
`.claude/scripts/mutation-check.sh` mutates the production code one mutant at a time (invert a condition, remove a
call, replace a return value) and runs the tests. If a mutant survives, no test really checks that line.

- **Change mode** (default) after the last commit: only mutants on the lines changed since the base.
- **Follow-up run** (`--since-last`) after fixes: only the lines that changed since the last run, and those on which it
  left mutants over. A weakened test does not make mutants on unchanged lines visible; the review watches for that.
- **Whole files** (`--whole`) for existing behavior: before and after the new test; the target mutants go from
  "survived" or "uncovered" to "killed". That is the red of a test that could not be red first.
- **What is left over**: kill it with a sharper input, remove it as dead code, or accept it as equivalent
  (`--accept path:line[:pattern] reason`), with the input it cannot distinguish. "No test reaches it" is a gap. A
  timeout counts as killed only if the mutation visibly makes a loop endless.
- **Acceptances** hold as long as the text of the line stays the same; the reviewer checks them first, because a wrong
  acceptance hides a gap.
- **Limit the cost**: one full run after the last commit, in parallel with the review, then at most two follow-up runs
  over what is new. The mutants run in parallel (`MUTATION_JOBS`, default one third of the cores). Whatever is left
  after that is a known gap in the report.
- **In the background**: `--detach`, then `--wait` (returns after at most 100 s; exit 5 means: still running).

## Third-party libraries
A library we include is tested by its own people; we test our code, not theirs.
- **At most one small unit test** per behavior our code relies on that is not obvious (an edge case, an error value,
  an order). It documents the assumption and fires when a new version breaks it. Existing third-party behavior cannot
  be red first; the test needs neither red nor a mutation run.
- **Otherwise the integration**: whether the product works correctly with the library is checked by the product's
  integration tests, not by our own test suites for the library.
- **No mutations in third-party code**: mutation runs and gap scans run only over our own code. Copied (vendored) or
  generated third-party code is not mutated and does not get backfilled tests.
- **Hence only well-tested libraries**: if we do not test third-party libraries, we have to be able to rely on their
  tests. Once we ship, the code of every library and framework in it is ours: bugs in it are bugs in our product. If
  we had to secure it ourselves, we could and should just write it ourselves. A package without visible tests of its
  own (test folder, CI that runs them) or with low coverage is not included; that is part of the check before approval
  (`CLAUDE.md`, "Dependencies").

## Fakes of third-party servers
A fake that behaves differently from the real tool hides bugs that neither a red test nor a mutant finds: fake and
code are wrong in the same way. Therefore:
- The `spiker` records the real traffic with `.claude/scripts/record-stdio.py`, with the start message our code will
  send, one recording per case and error case.
- Recordings live with the tests (e.g. `tests/fixtures/<tool>/`) with one README line per file (version, command, what
  happened, how it ended) and a contract (messages, order, count, what never arrives) that quotes the lines of the
  recording.
- The fake replays the recording. A case without a recording gets a recording, not a guess.
- Recordings contain no paths with user names (placeholders) and no secrets.

## Running a selection
`.claude/scripts/verify.sh` formats, builds, runs the targets and prints a short summary; the last line is
`verify: OK`, `FAILED` or `INCOMPLETE`. `--changed` adds the tests for all changed files (`related-tests.sh`).
`--slot N` sets the agent's resources. The full output is in `.agent/verify/verify.log`.

## Portability
One row per kind of cause that led to failures on another platform or a slower runner: what differs, how to write the
test, how to reproduce it. The `ci-failure` skill adds to this list.

| Cause | Test rule | Reproduce |
|---|---|---|
| Temp folder is a symlink (macOS) | Resolve paths before comparing | Test against a symlinked temp folder |
| Fewer cores on CI | No assumptions about parallelism; wait for signals | Limit the core count |
| Slow runner | No wall-clock limits in the success case; check growth instead of duration | Measure under load |
| Different default encoding | Always specify the encoding explicitly | Switch the locale |
