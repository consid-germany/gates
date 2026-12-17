## What and why

<!-- What changes, and why. Link the issue if there is one. -->

## Documentation

- [ ] Feature page in `docs/features/` added or updated (or no feature behavior changes)
- [ ] ADR in `docs/adr/` added or amended for an important decision (or none was made)
- [ ] New documents have a row in `docs/index.md`

If no documented behavior changes, add the label `no-docs`; otherwise CI asks for a change under `docs/`.

## Compatibility

- [ ] Backward compatible for existing users ([ADR 0007](../docs/adr/0007-public-contracts-and-backward-compatibility.md)):
      API (`openapi.yaml`, including 204 for "not found"), action inputs and outputs, CDK construct props
- [ ] Or: breaking change, marked with `!` in the commit, with deprecation period and migration notes

## Checks

- [ ] Tests added or updated on the lowest fitting level
- [ ] Commit messages follow Conventional Commits (`feat`/`fix` release, `docs`/`chore` do not)
