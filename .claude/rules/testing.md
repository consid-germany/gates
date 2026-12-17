---
paths:
  - "**/*.rs"
  - "**/*.ts"
  - "**/*.svelte"
---

# Tests and testability

Details, examples and reasons: `docs/testing.md`; the stories behind them: `docs/process-lessons.md`.

- **Red before green**: every test fails at its assertion before its code exists; a compiler error or a stub's
  exception is not red. Guards, filters, wiring and race fixes come last, one at a time, each red when only it is
  missing; the test for a fix first fails on the unfixed code. A test that is green right away gets a sharper input,
  never a weaker assertion. Existing behavior (moved code, gap tests) instead gets a mutation run before and after
  (`mutation-check.sh --whole <base> <file>`: the new test kills the mutants on the lines it targets).
- **Mutation run over every change**: `.claude/scripts/mutation-check.sh --detach <base>` after the last commit, in
  parallel with the review; after fixes only `--since-last` (what changed since the last run and what was left over).
  Every surviving or uncovered mutant is killed with a sharper input or a test, removed as dead code, or reported as
  equivalent, with the input it cannot distinguish (the caller already guarantees it; the platform does so on every
  system). "No test reaches it" is a gap, not an equivalence. A timeout is not a kill, unless the mutation visibly
  makes a loop endless or an allocation unbounded; this is stated per timeout. Equivalences and such timeouts are
  recorded with `mutation-check.sh --accept <path>:<line> <reason>`.
- **Lowest level first**: unit tests before integration, UI or end-to-end tests. A high-level test only for what that
  level needs (integration tests in tests/ for how crates work together, real processes or the file system). Logic in
  UI, handlers or I/O edges is extracted (a pure function, a simple type, a host interface with a fake), not tested
  through the interface. One test per view-to-logic connection stays, and it fails if the call is missing.
- **Search before adding**: grep the checked message and the function; extend the existing test. Test shared code
  once. Same test with different input: one parameterized test, no copies.
- **Flaky tests first**: a test that was red once and green once on unchanged code is flaky; a green second run is the
  finding, not a success. It takes priority over all other work: report it, and before the next work package, merge
  or final build fix the cause (race, time, order, shared state, environment), with a test that reliably triggers it.
  Never retry, skip or raise limits without a cause.
- **Wait for a signal** (barrier, latch, log line, sentinel value or a loop with a deadline), never a fixed sleep; a
  negative check without a signal keeps a short sleep with a comment explaining why. Delays and debounce times are
  constructor parameters with the real default value.
- **A test name promises only what it checks**: "without saving" and "resets" each need their own assertion.
- **What the user sees is checked against what is shown**, not only against the data behind it.
- **Fakes** of third-party output keep its invariants (empty parts, gaps, order): build them with the real producer
  where there is one. A fake of a third-party tool or driver behaves like the real one in the cases the test relies
  on: checked once against the real one and named in a comment. A fake of a third-party server replays recorded real
  traffic (`.claude/scripts/record-stdio.py`); a case without a recording gets a recording, not a guess.
- **We do not test third-party libraries**: at most one small unit test secures the behavior our code relies on (it
  fires on a version change); otherwise the product's integration covers them. Such a test needs no red and no
  mutation run. Mutation runs and gap scans mutate only our own code, never third-party code, not even copied or
  generated code.
- **Untrusted input** gets hostile tests (`.claude/rules/safety.md`).
- **A manual counter-test** (break the code, see the test go red) remains only for what the mutation run cannot
  mutate; it runs under `timeout 600`. A run ended by the limit is a hang, not a red.
- **Deleting a test**: first open the test that keeps covering it. Test files stay under about 800 lines; split them
  by topic.
- **Portability**: tests that touch files, processes, times, recursion or encodings follow `docs/testing.md`,
  "Portability".
