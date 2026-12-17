# Demo mode

- Status: shipped, off by default
- Components: api, cdk
- ADRs: [0008](../adr/0008-demo-mode.md)

## Purpose
Lets the public demo show the real product without letting visitors store text or change the set of gates.

## Behavior
- Creating and deleting gates is refused.
- Toggling states, changing the display order and deleting comments work.
- New comments are stored with a random quote instead of the submitted text.

## Interfaces
- CDK prop `demoMode: true` sets `DEMO_MODE` on the API function.
- Code: `api/src/storage/demo.rs` (`ReadOnlyStorage`), quotes in `api/src/storage/demo_quotes.txt`.

## Compatibility
The prop and the behavior with it switched off are public contracts.

## Tests
Unit tests in `api/src/storage/demo.rs`.
