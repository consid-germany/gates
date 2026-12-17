---
paths:
  - "**/*.rs"
  - "**/*.ts"
  - "**/*.svelte"
  - "**/Cargo.toml"
  - "**/package.json"
  - "api/Cargo.lock"
  - "openapi.yaml"
---

# Architecture and modules

The module table, the families and the foundation modules are in `docs/architecture.md`; that is the one place that
lists them.

- One module per capability (one crate in the workspace). A new module is registered in the build and gets a row in
  `docs/architecture.md`.
- Dependencies point in one direction: the app depends on modules, never the other way round; module dependencies do
  not form a cycle.
- A module may depend on a module of its own family or on a foundation module. Unrelated feature modules do not depend
  on each other; the app wires them together.
- If two modules need the same piece of a third, that piece is extracted into a small module instead of depending on
  the whole feature module.
- Every module dependency is commented in the build file and has its row with a reason in `docs/architecture.md`.
  The `check-architecture.sh` gate compares the tables with the code and checks direction and cycles;
  `check-architecture.sh --write` generates the module diagram, never by hand.
- Other diagrams in `docs/` name their sources (`<!-- sources: ... -->` directly above) and change with them.
- A module's public API is small; implementation details stay private. State is passed in through the API; modules
  do not reach into each other.
- Versions of all dependencies live in one place (Cargo.toml ([workspace.dependencies])), never scattered across
  module builds.
- Production files stay under 600 lines; a growing file is split by responsibility.
- Functions stay simple: nesting depth at most 4, cognitive complexity at most 15, at most 100 lines (excluding
  tests). The stack's linter checks this as an error (`.claude/rules/stack.md`). An exception sits at the spot with a
  reason, never as a file-wide or project-wide switch; splitting the function is almost always better.
