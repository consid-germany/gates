---
name: delegate
description: Load before every handoff of implementation work in gates to subagents, especially with several work packages in parallel worktrees. Covers work package size, model choice and escalation, briefs, the labeled review, merge, checking in the real app, and the final build.
---

# Handing work to subagents

Who does what is in `CLAUDE.md` ("Delegation"). This skill is the process around it; what an agent does in its role
is in `.claude/agents/`, the rules for code and tests are in `.claude/rules/`. Briefs point there instead of
repeating them.

One file, a few lines: do it yourself, no subagent.

## Flow of a round
1. Plan the work packages (below); for a feature, the `feature` skill writes the plan.
2. Per work package: brief → `implementer` in the worktree (starts the mutation run in the background and reports
   immediately) → `reviewer` while the mutation run is still going → review findings and remaining mutants in one
   round by the same implementer, with a follow-up run → merge.
3. After every merged work package that changes what the user sees: check in the real app before the next wave
   builds on it.
4. After the last wave: one review across all work packages, the final build, a last check in the real app, then
   remove the worktrees.

If an agent reports a flaky test or one wobbles in the final build, it takes priority over everything else
(`.claude/rules/testing.md`): no new work package, no merge and no final build until the cause is fixed. The main
session makes the fix itself, or a dedicated work package that runs before all others.

## Work packages and model
Split first, then escalate. A work package covers roughly one module and a handful of files; the signatures other
work packages build on are frozen in the plan. "A whole feature" and "many files" are reasons to split, not to
escalate.

An `implementer` gets `model: "opus"` only if one of these applies; write it into the agent's description as
`[opus: <reason>]` (e.g. `[opus: concurrency] P2 sync backend`):
- the foundation work package of a round: a cross-module API or the core of a new ADR that later work packages
  build on;
- concurrency, processes, file system watching or other areas the project lists as sensitive:
  the API contract (`openapi.yaml`, including 204 for "not found"), authentication and the authorizers in the CDK
  construct, the DynamoDB schema, the release configuration and how the GitHub Action decides open or closed;
- a Sonnet implementer stopped at a design gap that a better brief cannot close;
- a Sonnet attempt failed review twice.

A `spiker` gets Opus only for the spike that a round's foundation ADR rests on.

Better to improve the brief than to escalate: a "stop and report" usually means the plan was incomplete. The final
report of a round gives the number of Sonnet and Opus runs.

## Slots
Every agent that builds or tests gets its own slot: a number the project translates into its own resources (ports,
database, display, working directory). `verify.sh --slot N` sets `AGENT_SLOT=N`; what the slot means in the stack is
in `.claude/stack.conf`.

| Slot | Used by |
|---|---|
| 0 | main session (`verify.sh` without `--slot`, `full-build.sh`) |
| 1 | `run-app.sh` (check in the real app) |
| 10–19, 20–29, 30–39 | one running implementer each (the first slot for `verify.sh`, the rest for parallel mutation runs); at most three implementers at once |
| 40 and up | reviewers allowed to confirm a bug |

## Explorer brief
Numbered questions, what the answer is needed for (plan, brief, debugging) and how thorough.

## Spiker brief
For the behavior of a third-party tool (`spiker`):
- Numbered questions, the plan section the answers feed, and a timebox.
- The tool with its version and where it is or how to get it (the hosts the user has allowed).
- The working folder (`<scratchpad>/<spike>`) and what is already prepared there.
- For a server: the startup message our code will send, and the cases to record for the fakes
  (`docs/testing.md`, "Fakes of third-party servers").
- Afterwards the main session checks the fake contracts against the cited lines of the recordings.

## Implementer brief
Sonnet works well with a precise brief and guesses without one. Every implementer brief names:
1. Goal and acceptance criteria (observable behavior). Designed content gets measurable targets and a mandatory look
   at the result, not "make it nice".
2. Files and types to be touched; anything outside needs a "stop and report". Check a new module dependency against
   `docs/architecture.md` beforehand. A new third-party package is in the brief with name and version and has been
   brought in on the main branch beforehand: manifest entry, `deps.sh lock`, `deps.sh check` read, user asked,
   `deps.sh approve`, committed. Otherwise the worktree cannot build it (lock file only, no network).
3. Signatures and behavior of new or changed API, including threads and concurrency. A design that rests on the
   behavior of a third-party tool names that behavior as measured (a `spiker` run), not as read or assumed.
4. Tests, with the level per behavior (`docs/testing.md`, "The right test level"). Name the existing tests of the
   neighboring behavior to extend. Agents leave out what the brief does not name, so name: for every new guard,
   piece of wiring and race, the input where it alone decides the result; for a fix, the test that fails on the main
   branch; the hostile inputs for third-party content; for fakes of third-party tools, the real behavior they must
   reproduce.
5. The tests to run. `verify.sh --changed` already finds the tests of the changed files itself (`related-tests.sh`);
   name only what that search cannot see: behavior tested through another type, users in other modules, wiring tests
   for API changes.
6. Docs to update: feature page, ADR, `docs/index.md`.
7. Docs to read (this saves the agent the index), with sections where useful; for large files, the ranges that
   matter. Not the rule files: they load themselves.
8. Base, slots and working folder: the main branch commit for `worktree-check.sh start`, the agent's slots, and a
   subfolder the brief itself names (`<scratchpad>/<package>`), so parallel agents never share one.
9. The interplay the plan defined, repeated in the brief of every work package that offers or uses a hook.

Take the base commit from `git rev-parse main` right before sending and paste the output (never a hash typed out or
extended by hand).

## Reviewer brief
- What to review: `git diff main...<branch>` in the work package's worktree (path and branch from the implementer's
  report) or a commit range.
- The implementer's brief or the plan section, and its report (test commands, red lines, accepted mutants). The
  reviewer reads the mutation result itself in the worktree's `.agent/mutation/` if it is already there; nobody waits
  for the run.
- A slot of its own, if it may confirm a suspected bug with a test.
- Not the main session's conclusions: give it code and docs to judge.

## Review loop
The reviewer labels every finding as Blocker, Should or Nit (definitions in `.claude/agents/reviewer.md`).
- Blockers and Shoulds go back via SendMessage to the same implementer (it keeps its context), together with the
  instruction to handle the remaining mutants in the same round. The message states the order, so the mutation run
  stays off the critical path: (1) fix the findings and commit while the run keeps going, (2) then wait for its result
  (`--wait`), (3) then the remaining mutants, (4) last a follow-up run (`mutation-check.sh --since-last`) over both.
  It requires the red test first for every fix: failing on the unfixed code for a bug, failing without the guard for
  a test that could not fail. Without Blockers and Shoulds only the mutation instruction goes back, and only if the
  run left something over (`mutation-check.sh --summary` in the worktree).
- A re-review only if a Blocker was fixed; the main session reads fixed Shoulds itself in the diff.
- Nits: the main session fixes the ones worth a line itself or drops them; the final report names what was dropped.
  Nits never start another implementer round.
- Squash review fixes without interaction: `GIT_SEQUENCE_EDITOR=: git rebase -i --autosquash <base>`.
- The main session checks acceptances from the correction round in the diff of the fixes (`accepted.tsv` in the
  worktree), unless a re-review is running anyway.
- If the follow-up run leaves something over, the implementer handles it in one pass and runs `--since-last` once
  more. After that, no further runs: what remains goes into the final report as a list (line, why no test reaches
  it) as a known gap. Then merge. Per work package that is one full run, in parallel with the review, and at most two
  follow-up runs over what is new.
- A requirement that changes during the work comes with the next review message, unless the work package cannot be
  checked without it: every extra round costs a verify run and a mutation run.

Before the main session decides on a behavior change (a "bug" found by an agent or audit) or proposes a fix in a
review message, it checks the declared contract, the interface, every caller and the call order. If a review names a
heuristic fix, say which exact rule should be built. A test proposed by an audit or brief can be empty; require that
it fails on broken code.

After the last wave and before the final build, a reviewer reads the whole diff of the round for what no work
package review could see: problems across work package boundaries (one work package cancels another's effect,
fixtures of two work packages contradict each other).

## Merge (per work package, after its review)
`.claude/scripts/merge-package.sh <worktree|branch|agent-id> --expect <paths of the package>`, one call per work
package. The script's header describes checks and exit codes. In short: it refuses on uncommitted or untracked files
in the worktree, stops on files outside `--expect`, rebases if the main branch has moved on, then builds and
fast-forwards the main branch. The worktree stays.
- Exit 1, a check failed (unexpected files, build failure after the rebase): the fix goes to the implementer, who
  first reruns `worktree-check.sh start`.
- Exit 3, rebase conflict, already aborted: run `git -C <worktree> rebase main` yourself, resolve (for lists and
  imports keep both sides, remove exact duplicates), `--continue`, build there, then run the script again. After
  conflicts in shared code, build every commit of the branch, not just the tip. Read files no compiler checks (CSS,
  Markdown, configuration) in the diff after resolving.

## Check in the real app (acceptance for visible changes)
A round that changes what the user sees is only done once the main session has run the real app, after every such
merged work package and once at the end:
- `.claude/scripts/run-app.sh` (output and log in the working folder), look at the screenshot or output, `--stop <pid>`
  afterwards.
- Never during the final build or any other build in the main checkout.
- Play through the feature with real data where the environment allows, plus a real outside input if it reads
  third-party files.
- The report says what was checked and what was not (other platform, missing services).

## Final build
When the review across all work packages has no more Blockers and no agent is building in the main checkout any
more, the main session starts `.claude/scripts/full-build.sh` in the background. Never while an implementer is still
working in the main checkout or a mutation run is going.

The main session fixes failures in the final build itself instead of starting a new implementer round: rerun failing
tests with `verify.sh <Test>`, fix the cause (never by weakening the test), fold the fix into the matching commit
(`fixup!` + autosquash). A fix to production code gets a short reviewer look at that diff; then the final build
again. Back to the implementer only if the failure turns out to be a design problem.

When the main session fixes something itself:
- Red before green applies to it too. After the commit, `mutation-check.sh <base> <file>` replaces the manual
  counter-test.
- Restore a manual counter-test (break the code, see the test go red) from a copy of the file, never with
  `git checkout -- <file>`: as long as the fix is not committed, that throws it away too.
- Never pipe `verify.sh` into `tail` in a command chain that commits: the pipe swallows the exit code.
- Remove debug output in the same change that introduced it, and check with `git diff`.

Before removing the worktrees: `.claude/scripts/new-exceptions.sh <base> <worktree...>`. The final report names each
new exception individually with its reason (disabled linter rules, accepted mutants), not just counts; the
acceptances live only in the worktrees and are gone afterwards.

Only once the final build is green: `merge-package.sh --remove <worktree>` for each work package. An agent whose
worktree is gone can no longer be resumed via SendMessage; removing too early turns a small fix into a new agent
with a new brief.

## Parallel work packages
- At most three worktree agents at once. Count every running implementer, including one currently doing review
  fixes.
- Work packages are pairwise disjoint in files, except that each work package adds its own rows to `docs/index.md`
  and `docs/architecture.md` (otherwise the docs check stays red between merges). A rebase conflict only in the
  generated module diagram is resolved in the work package's worktree with `check-architecture.sh --write`. README and
  cross-cutting rewrites go into a final work package.
- New declarations that two parallel work packages need (callbacks, interface members) are declared by exactly one
  owner; the other uses them as frozen names. Declared in both, they merge without a text conflict into a double
  declaration.
- Freeze shared constructor signatures beforehand and name an owner for shared test fixtures (fakes, harnesses).
- If several work packages add entries to the same list (registrations, menus, doc tables), the brief gives each
  work package its anchor ("directly after the X rows"), so the insertions do not touch.
- A file that several work packages grow and that is close to the size limit is split before the wave.
- Worktrees (`isolation: "worktree"`) start at the session's first commit, not at the current main branch;
  `worktree-check.sh start` brings them onto the main branch.
- Every agent gets its own slots and its own working folder, and terminates only processes it started.
