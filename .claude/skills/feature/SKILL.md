---
name: feature
description: When the user describes a new feature or a larger change in gates that should be planned (often vague, "grill me", "plan the next integration"). Plans in plan mode by asking questions until the specification is closed, suggests extras, writes a plan of Sonnet-sized work packages, and then builds it with the delegate skill.
---

# Planning and building a feature

The user usually has a rough idea and wants to be asked about the details rather than have them guessed. Ask; do not
decide what is theirs to decide. Decide yourself what follows from the code, the ADRs or an obvious default, and say
so.

## 1. Plan mode
Switch to plan mode (`EnterPlanMode`) if the session is not already in it. Until the user approves, nothing changes
except the plan file.

## 2. Orient
- Grep `docs/index.md` for the feature's words and read only the ADRs and feature pages of the matching rows; for
  UI, the project's conventions; for files, commands or secrets, `.claude/rules/safety.md`.
- Broad research goes to `explorer`, with numbered questions, what the answer is needed for and how thorough; read
  the few files that matter yourself. How a third-party tool that the design rests on behaves is settled by `spiker`
  before the plan commits to it (`delegate`, "Spiker brief").
- Look for what can be reused: a similar view, a similar flow the feature should follow (if the user names one, read
  it).

## 3. Suggest
If the user asks for ideas or the request is open, offer a short list of concrete extras, one line each, marked as
optional. Extras for later go to `docs/ideas/`.

## 4. Ask until nothing is open
AskUserQuestion in rounds of up to four questions, each with 2–4 concrete options, the recommended one first.
Questions stand on their own (they say what they are about). Go through whatever applies:
- behavior and edge cases: empty, huge, invalid, unsaved, concurrent, missing tools, how errors are shown;
- location and defaults: where it lives, what is selected or expanded first, labels;
- entry points: menus, commands, context menus, API endpoints;
- keyboard shortcuts and interaction, where they exist;
- persistence: none, per session, per project, global, settings;
- platforms and environments;
- naming, and what is explicitly out of scope.
Stop when the answers leave no design question open. A follow-up round is fine; asking what the code already answers
is not.

## 5. Plan file
Write the plan into the plan file that plan mode names:
- **Context**: the request in the user's words, the problem it solves.
- **Decisions**: every answer from the rounds, as specification; what is out of scope and where it goes.
- **Work packages**: cut as in the `delegate` skill ("Work packages and model"); per work package the model, files,
  test levels and docs (feature page, ADR, index).
- **Interplay**: frozen signatures are not enough; define how the work packages behave together, otherwise the
  review finds it round after round. For every hook between work packages: which frame of reference each value is in
  (whole document or visible part, source or rendering, local or global); which actions come from the user and which
  from the app itself, and who is told about which; who owns which inputs and the focus when two work packages reach
  into the same view; the lifecycle (who stops background work on close, what survives a reload). The hooks needed
  are part of the frozen signatures from the start.
- **Order**: what runs in parallel in worktrees, what waits.
- **Checks**: targeted tests per work package, the checks in the real app and the final build as in the `delegate`
  skill, and what cannot be checked in the environment.
- **Third-party packages**: each new one with exact name, registry, version, purpose, why it cannot be done without,
  and how it is tested itself (tests and CI in the repository, coverage, where published; an `explorer` looks this
  up). Do not propose a package with no visible tests or with low coverage. Before the plan is approved: manifest
  entry on a trial branch, `deps.sh lock`; its output (age, repository, dependent packages, transitive ones
  included) goes into the plan, with anything red stated explicitly. Approval is a separate question to the user,
  never part of a "looks good".
- **Network**: a feature that downloads something names every host the environment must allow, redirect targets
  included, and asks the user once before the round starts. The check against the real service runs right after the
  core work package, before other work packages build on its assumptions. A feature built around a third-party
  server records its traffic for the cases the tests reproduce (`spiker`); the plan names the work package that
  commits the recordings.
Then `ExitPlanMode`.

## 6. Round notes
After approval: a project note in memory for the round: path of the plan file, the decisions, and a progress line
that is updated after every work package, so a later session can pick up. A session that resumes a round first
checks `git log` for which work packages have landed (the note can lag behind), and does not ask again what the note
or plan file has already decided. When the round is done:
- lessons for agents go where the agent who needs them reads them, not into memory: a rule for code or tests as one
  line in `.claude/rules/`, the story behind it once in `docs/process-lessons.md`, a process step in
  `.claude/skills/`, role behavior in `.claude/agents/`; never copy a lesson into several files;
- anything open or unchecked goes into the memory note `open-follow-ups`;
- delete the round notes and their `MEMORY.md` line. ADRs, feature pages, the plan file and git hold the rest.

## 7. Build
Load the `delegate` skill and run the round as its "Flow of a round" says. Then report what was built, the commits,
the number of Sonnet and Opus runs, dropped Nits and what was not checked.
