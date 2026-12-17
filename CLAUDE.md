# gates

Deployment gates: toggles in the state `open` or `closed` that let deployment pipelines proceed or stop, with an HTTP API, a web UI, a GitHub Action and an AWS CDK construct to run it all in your own AWS account.

## Orientation
- Find documentation by running the Grep tool on `docs/index.md` (case-insensitive, patterns like `word|other`) for
  the words of your task, unless your brief already names the documents. Do not read the whole index; open only the
  documents whose rows match, never all of `docs/`.
- Layout: `api/` (Rust API on AWS Lambda) · `ui/` (SvelteKit web UI) · `action/` (GitHub Action) · `cdk/` (AWS CDK construct, npm package `@consid-germany/gates`) · `openapi.yaml` (API contract) · `build.sh` (release artifacts) · `docs/` (architecture, ADRs, features, ideas) · `.claude/` (agents, skills, rules, scripts).
  Module and dependency rules: `docs/architecture.md`.

## Commands
Agents and skills call only these commands; what they do in the stack is defined in `.claude/stack.conf`.
- Test loop: `.claude/scripts/verify.sh [--slot N] <target...|--changed>` (formats, builds, tests a selection,
  short summary, last line `verify: OK|FAILED|INCOMPLETE`)
- Final build: `.claude/scripts/full-build.sh` (build everything, all tests, linter, docs index, architecture,
  diagrams, file sizes, secrets); main session only, after the last review; CI calls only this script
- Mutation run over a change: `.claude/scripts/mutation-check.sh <base> [files...]` (usage in the script's header)
- Tests for changed files: `.claude/scripts/related-tests.sh <files...>`
- New exceptions (disabled lints, accepted mutants) for the final report:
  `.claude/scripts/new-exceptions.sh <base> [worktree...]`
- Start the real app: `.claude/scripts/run-app.sh [--slot N]` / `--stop <pid>`
- Check the docs index: `.claude/scripts/check-docs-index.sh`
- Check architecture and diagrams: `.claude/scripts/check-architecture.sh [--write]` (module tables against the code,
  direction, cycles; `--write` generates the module diagram), `.claude/scripts/check-diagrams.sh` (diagram sources)
- Quality gates before every commit: `.claude/scripts/pre-commit.sh` (runs as a Git hook: secrets, format, linter,
  docs index, architecture, diagrams, file sizes, packages; run it by hand to check beforehand); secrets only:
  `.claude/scripts/secret-scan.sh`
- Third-party packages: `.claude/scripts/deps.sh check` (new packages with registry data); `lock`, `update`,
  `approve`, `accept` and `audit` are for the main session only

## Rules for everyone
- Code, comments, commit messages and docs in English. Rust edition 2021 in `api/`; TypeScript on Node 24 in `ui/`, `action/` and `cdk/`. Versions live in `api/Cargo.toml` and in each component's `package.json` with its `package-lock.json`.
- Red before green: every test fails at its assertion before its code exists (`.claude/rules/testing.md`).
- Lowest test level first: extract logic from UI, handlers and I/O edges and test it there; extend the existing test
  instead of adding a duplicate.
- Never claim something was checked that you did not run (UI, real app, other platform).
- Important decisions get an ADR (`docs/adr/template.md`), new features a page in `docs/features/`, ideas that were
  investigated but are still open a page in `docs/ideas/`; every new document gets a row in `docs/index.md`. A fix
  that replaces a mechanism updates the ADR and the feature page of the old one.
- Files over ~400 lines: find the spot with Grep, then read only that range. Production files do not grow beyond
  600 lines; split them by responsibility first.
- Downloads with `curl -L` and a checksum.
- Dependencies: a new third-party package enters the project only with the user's explicit approval, with its exact
  name from the official registry; agents do not invent or add packages. Only what the lock file contains is built,
  without network access. A hook blocks package commands (add, update, install). Packages are fetched only with
  `deps.sh lock` (downloads without running package code and shows age and origin); they are built only after the
  user says yes to that output, recorded with `deps.sh approve`. Raise a specific version (for example against a
  vulnerability) only with `deps.sh update`; if it is red only because of its age, `deps.sh accept` records the
  user's yes with a reason. Only packages with their own tests, run by their CI, and good coverage; we do not test
  third-party libraries ourselves (`.claude/rules/testing.md`).
- Public contracts stay backward compatible: the API in `openapi.yaml` (including 204 for "not found"), the action's inputs and outputs, and the props of the CDK construct. Breaking changes only as a major release with a deprecation period ([ADR 0007](docs/adr/0007-public-contracts-and-backward-compatibility.md)).
- Commits: small, one logical step. [Conventional Commits](https://www.conventionalcommits.org/) as in `CONTRIBUTING.md`: types `feat`, `fix`, `docs`, `chore`; scopes `api`, `ui`, `action`, `cdk`, `docs`, `deps`, `release`; `!` marks a breaking change. semantic-release derives the version from these messages, so `feat`/`fix` trigger a release; workflow and documentation changes use `docs:` or `chore:`.
- The quality gates run as a Git hook before every commit. A red gate is fixed, never bypassed (a hook blocks
  `--no-verify` and `core.hooksPath`). Secrets never go into the repository, not even in tests; a finding in test data
  is a question for the user, exempted only by the main session with `secret-scan.sh allow`.
- Git: commit finished steps without asking; never push. The user pushes.

## Delegation
- `explorer` (Sonnet) researches read-only, `spiker` (Sonnet) measures how third-party tools behave, `implementer`
  (Sonnet) implements from a brief and writes the tests, `reviewer` (Opus) checks every work package before the merge
  and every production code fix made by the main session. Subagents do not start further agents. The built-in
  `Explore` and `Plan` agents are blocked by a hook: search with `explorer`, plan in the main session.
- Before every handoff to subagents, load the `delegate` skill (work package size, model choice, briefs, review,
  worktrees, checking in the real app).
- Workflows: `feature` plans a feature by asking questions, `ci-failure` handles CI failure reports in `tmp/`,
  `test-audit` checks and improves the tests.

Roles live in `.claude/agents/`, topic rules in `.claude/rules/`, workflows in `.claude/skills/`.
