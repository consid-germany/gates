# 0006. Releases with semantic-release on main, one version for all components

- Status: accepted (documented retroactively)
- Date: 2026-12-16

## Context
gates ships four artifacts that belong together: the Lambda binary, the static UI, the GitHub Action and the CDK
package on npm. Users refer to the action by tag (`consid-germany/gates@vX.Y.Z`) and to the construct by npm version.

## Decision
- Every push to `main` runs semantic-release. It derives the next version from Conventional Commits (`feat` → minor,
  `fix` → patch, `!` → major), writes `CHANGELOG.md`, sets the same version in `openapi.yaml`, `api/Cargo.toml` and the
  `package.json` files, builds with `build.sh`, commits the result as `chore(release): X.Y.Z [skip ci]`, tags `vX.Y.Z`,
  creates the GitHub release and publishes the npm package.
- The release workflow pushes this commit to `main` itself. Branch rules on `main` must therefore allow the release
  workflow to push.
- Changes that should not release (workflow, documentation, the agent workflow) use `docs:` or `chore:`.
- Tags are never moved or deleted. Exception, kept for good: versions 1.1.0 and 1.2.0 were faulty releases. They are
  deprecated on npm, where their numbers cannot be reused, and their tags point to the commit of v1.0.0 so that
  semantic-release continues above 1.2.0. Do not change these two tags.
- A failed release is fixed forward with a new commit, not by rewriting `main`.

## Consequences
- Versions are consistent across all artifacts and follow the commit history without manual steps.
- A wrong commit type releases or does not release by accident; review of the commit message matters.
- Protecting `main` against force pushes and protecting `v*` tags against changes is compatible with this workflow;
  requiring pull requests on `main` needs a bypass for the release workflow (for example a GitHub App).
