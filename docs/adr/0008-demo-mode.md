# 0008. A demo mode that cannot be misused

- Status: accepted (documented retroactively)
- Date: 2026-12-16

## Context
gates has a public demo deployment (linked in the README). Anyone can reach it, so it must not become a place to
store arbitrary text or to remove the demo gates.

## Decision
- The CDK prop `demoMode` sets the environment variable `DEMO_MODE` on the API function. With it, the API wraps its
  storage in a read-only decorator (`api/src/storage/demo.rs`):
  - creating and deleting gates is refused;
  - toggling a state, changing the display order and deleting comments work as usual;
  - a new comment is stored with a random quote instead of the submitted text.
- Without `demoMode` the API behaves normally. The default is off.

## Consequences
- The demo shows the real UI and API with real behavior for everything except free text and the set of gates.
- The decorator sits on the `Storage` trait, so the use cases need no demo-specific code.
- See the feature page [demo mode](../features/demo-mode.md).
