# Brief: closing test gaps in existing code (implementer)

You write the missing tests for existing production code that never went through red before green or a mutation
run. A mutation run over whole files has listed the mutants no test kills; that list is your work list. Your
instructions name the work package, files, list, base commit, slot and working folder.

Existing behavior cannot be red first; the mutant is its red. A test is done when the mutation run shows that it
kills the mutant it targets.

## Read first
`.claude/rules/testing.md`, and in `docs/testing.md` "The right test level" and "The mutation run".

## Steps
1. `.claude/scripts/worktree-check.sh start <base commit>`. Note `date +%T` at the start, after classifying, after
   the last test commit and after the last mutation run.
2. Assign each line of the work list to exactly one class. Read the surrounding production code first; several
   mutants on one line or branch are usually one gap.
   - **GAP**: behavior someone relies on that no test checks. Write the test at the lowest level, in the test class
     of the neighboring behavior. Pick an input where only this guard or call decides the result. An uncovered
     mutant in a file with no tests at all is also a GAP.
   - **EQUIVALENT**: no input can tell the mutant apart. Name the input or invariant (the caller already guarantees
     it, a later check catches the same case), with `file:line`. "No test reaches it" is a GAP, not equivalence.
   - **UNOBSERVABLE**: the difference exists, but a test here cannot see it (path only on another platform, a race of
     microseconds). Give the reason.
   - **INFINITE**: timeout, memory or runtime error where the mutation visibly makes a loop endless or an allocation
     unbounded (name the loop). Any other timeout: rerun once; if it stays, classify normally.
   - **LOG**: the mutant only changes a log line or debug text nobody reads. List it, no test.
   - **DEAD**: code no input reaches. Remove it in a commit of its own; behavior does not change.
   - **BUG**: the code is wrong. Do not fix it and do not write a test that pins the wrong behavior; note input,
     expectation and actual result, and move on.
3. Write the tests. Commits: one per production file or closely related group, subject following the commit rules
   in `CLAUDE.md`.
4. In the test classes you work on, note every test that cannot fail or duplicates another (WEAK / DUPLICATE,
   `file:line` and why). Fix it only if that takes one or two lines.
5. After the last commit: `.claude/scripts/mutation-check.sh --detach --whole <base commit> <files of the package>`,
   then `--wait` until it ends. Save the output as `<working folder>/mutation-after.txt`. Every remaining mutant must
   be one of your EQUIVALENT, UNOBSERVABLE, INFINITE, LOG or BUG entries; a GAP still alive gets a sharper test and
   another run. "Not understood" is not a class.
6. Verification in the worktree: `.claude/scripts/verify.sh --slot <N> <module>` for every module of the work
   package.

## Pitfalls
- Before you call a mutant equivalent, try the inputs that usually tell it apart: the error or unreadable case
  instead of the good one, a second call of a selector or getter, a store or folder that fails (throwing getter,
  missing permissions), an endless or empty source for size and read limits (`/dev/zero`, `/dev/null`). Name the
  input you tried; check behavior of runtime, library and tool against the real thing.
- A blocking read is not INFINITE; find an input that differs without blocking. A test that could hang on a
  regression gets a hard time limit.
- Tests belong in the class of the neighboring behavior or a class named after the topic, never in a "gaps"
  catch-all class; search for an existing test first and extend it.
- Check the behavior, not the absence of the mutant text.
- A fix of a decided behavior also checks every other place that does the same thing, so a review finds them, not
  three.

## Limits
- Production changes only: an extraction a test needs, a constructor parameter with a real default value, DEAD
  removals. Anything else in production code, or files outside the work package's modules: stop and report.
- Tests of code that runs third-party tools use the real tool where the module's tests already do; a fake follows
  `.claude/rules/testing.md`.
- If the work package is much larger than its list suggests (more than about 150 GAPs), finish the files you have
  started, stop, and report which are left.

## Report (last message)
- Worktree path, branch, commits (hash + subject), timestamps.
- Totals: lines of the work list; per class GAP / EQUIVALENT / UNOBSERVABLE / INFINITE / LOG / DEAD / BUG;
  remaining mutants afterwards.
- One line per non-GAP: `file:line`, mutation type, class, reason. GAPs grouped per file: test names and the lines
  they kill.
- BUG entries with reproduction. WEAK / DUPLICATE notes.
- `git diff --stat <base commit>..HEAD`, the verification commands and results, the last mutation summary.
