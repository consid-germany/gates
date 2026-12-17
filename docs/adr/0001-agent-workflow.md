# 0001. Development with role agents, work packages in worktrees and mutation runs

- Status: accepted
- Date: 2026-12-16

## Context
gates is developed by a small team, more and more with the help of Claude Code agents. Decisions and features have so
far been visible only in the code and in commit messages: there were no ADRs and no feature descriptions, and almost
no pull request had a review. Without a fixed workflow, agents also guess at gaps in the task, write tests that cannot
fail, rely on fakes that behave differently from the real tool, and overwrite each other's work when working in
parallel. A review that only reads finds some of this, but not reliably.

The workflow comes from an agent kit (installed with `--stack rust`, then extended for the npm components in
`.claude/stack.conf`). It applies to humans and agents alike; a human contributor without an agent follows the same
documentation rules, and CI checks them.

## Decision
- **Language**: code, comments, commit messages and all documentation are in English, because the repository is
  public and its users read English. The kit's German templates were translated once when the workflow was introduced.
- **Documentation is part of the change**: an important decision gets an ADR in `docs/adr/`, a new or changed feature
  a page in `docs/features/` (template `docs/features/template.md`), and every document a row in `docs/index.md`. The
  pull request template asks for both; CI checks the index.
- **Roles**: `explorer` researches read-only, `spiker` measures third-party tools, `implementer` implements from a
  brief, `reviewer` checks every work package before the merge. Implementing agents run on Sonnet, the review on Opus;
  Opus implements only following the checklist in the `delegate` skill.
- **Work packages**: work is cut into work packages of about one module and a few files, with frozen signatures. Each
  work package runs in its own git worktree with its own slot; at most three at a time.
- **Review before merge**: findings are Blocker, Should or Nit. The same implementer fixes Blockers and Shoulds; the
  main session decides on Nits. Merging is done by script, only with expected files and after a fresh build.
- **Red before green and mutation runs**: every test fails before its code exists; after the last commit a run mutates
  the changed lines and lists what survives. It runs in parallel with the review, not before it; after the fixes at
  most two follow-up runs mutate only what is new and what was left over, and the mutants themselves run in parallel.
- **Third-party packages**: only with the user's approval, a separate decision in
  [0002](0002-third-party-packages.md).
- **Quality gates before every commit**: a Git hook checks secrets, format, linter, docs index, architecture (tables
  against the code, direction, cycles, module diagram), diagram sources, file sizes and new packages, for humans and
  agents alike; agents cannot bypass it. All tests, the mutation run and the review follow before the merge, and the
  final build checks everything again; CI calls only the final build.
- **Fixed commands**: agents and skills call only the scripts in `.claude/scripts/`; what they do in the stack is
  defined in the profile `.claude/stack.conf`.
- **Documentation as memory**: decisions as ADRs, features as pages, everything findable through `docs/index.md` with
  grep. Rules for agents are short and live in `.claude/rules/`; the incidents behind them in
  `docs/process-lessons.md`.

## Consequences
- More runs per work package (verify per behavior, mutation run, review), in exchange for fewer bugs hidden under green
  tests and less rework.
- The main session plans, distributes work, reads diffs and runs the final build; it writes little code itself.
- Rules grow from incidents: a new incident gets a line in the rule file the affected agent reads, and its story in
  `docs/process-lessons.md`.
- Implementation: `CLAUDE.md`, `.claude/agents/`, `.claude/skills/`, `.claude/rules/`, `.claude/scripts/`,
  `docs/testing.md`.
