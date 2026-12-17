# Brief: test audit (read-only)

First read `docs/testing.md`, especially "The right test level".

Test times of the last full build: the file from your instructions.

## Goal
Review the tests in your scope and produce a sorted, actionable list of findings. You change nothing and build
nothing. Read the tests; read production code where needed to judge coverage (grep and ranges for files over ~400
lines).

## What to look for
1. DUPLICATE: a test that checks the same behavior as another, with no added value. Check by reading both test
   bodies, not by the name. Name the one to delete and the one that keeps covering it, and any assertion of its own
   that must move over first. Also near-duplicates that should be one parameterized test, and shared code that every
   user tests again.
2. DEMOTE: a high-level test (UI, end-to-end, integration) that checks logic and could be a simple unit test, directly
   or after a small extraction. Say which function would be tested, how much production code changes, the time saved,
   and which single test keeps covering the wiring.
3. GAP: important behavior without tests: error paths, edge cases, parsing, concurrency, branches never taken. Name
   `file:line` in production code and the test to add. Logic bugs hide there, not in getters or wiring.
4. SLOW: avoidable slowness: fixed sleeps, long timeouts in the success case, non-configurable delays, expensive setup
   per test instead of per class, real processes where a fake would do, polling. Quote the line.
5. WEAK: tests that cannot fail or do not check what their name says. When you propose a test, say how it fails on
   broken code.
6. THIRD-PARTY: tests that check a third-party library instead of our code, beyond a small test of the behavior our
   code relies on (`docs/testing.md`, "Third-party libraries"). Name what stays and what the integration already
   covers. A gap in third-party code is not a finding.
7. OTHER: misplaced tests, dead helpers, copied helpers that belong in a fixture, tests of another module's code.

## Output (your last message, nothing else; the main session sees nothing more)
- One line: scope, test files read, number of findings.
- Sorted by value, most valuable first. Per entry:
  `ID | CATEGORY | file:line (test) | what | proposed action | production change? (none/small/medium) | effort S/M/L | confidence high/medium/low`
  IDs are `<prefix>-<n>` (prefix from your instructions).
- For DEMOTE, the estimated time saved.
- A final line "Not worth it:" with what you considered and rejected, in one or two sentences.
Be concrete enough that a Sonnet implementer can apply each entry without a new audit. Also save the report verbatim
to the findings file from your instructions (Bash heredoc with a quoted delimiter).
