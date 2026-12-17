# 0002. Third-party packages only with the user's approval

- Status: accepted
- Date: 2026-12-16

## Context
Agents add dependencies when they need a function, and they pick names that sound plausible. If such a name does not
exist in the registry, anyone can register it; attackers do exactly that with names that language models often invent
("slopsquatting"), and with typo variants of well-known packages. On top of that come hijacked accounts that publish a
new version of a real package. Build scripts and install hooks run the code on the first build, that is before any
review, on the user's machine.

## Decision
- A new package from a registry is the user's decision, not an implementation detail. The plan names it with its exact
  name, version and purpose; the approval is a separate question to the user.
- Only what the lock file contains is built, tested and mutated, and without network access. A new package in the
  manifest makes the build fail instead of downloading it. A hook blocks commands that add, update or install packages
  for all sessions and agents.
- Packages are fetched only with `deps.sh lock` (new packages) or `deps.sh update` (raise a version). Both download
  without running package code and show, for each new package and new version, how long it has existed, the repository
  and the number of dependent packages. Red means: not in the registry, package younger than 90 days, version younger
  than 14 days, no repository.
- Only a package with its own tests, run by its CI, and good coverage is included. We do not test third-party
  libraries ourselves: at most one small unit test for the behavior our code relies on, otherwise the product's
  integration tests; mutation runs only over our own code.
- New direct dependencies are recorded in `.claude/deps-approved.tsv` after the user says yes; a version that is red
  only because of its age or a missing repository and is needed anyway (for example a young security fix) is recorded
  with a reason in `.claude/deps-accepted.tsv`. Only the main session changes either list.
- `merge-package.sh` refuses new direct packages without approval and any change to the lists; the final build checks
  the locked versions against known vulnerabilities.
- **Dependabot**: gates keeps Dependabot for all ecosystems (cargo, npm, GitHub Actions). A Dependabot update of an
  existing package counts as approved when CI is green and a human has reviewed the pull request; it does not go
  through `deps.sh`. The rules above apply to new packages and to version changes that agents make.

## Consequences
- A new package costs a question to the user, a young security fix a deliberate exception. Agents more often fall back
  on existing packages or their own code; that is intended. A useful but poorly tested package is dropped rather than
  us catching up on its tests: once we ship it, its code is ours; if we had to secure it ourselves, we could and should
  just write it ourselves.
- Building works only with a complete, versioned lock file and a filled local package cache.
- Age is the criterion, not popularity: downloads and stars can be faked, a freshly registered name or a fresh version
  cannot. This does not catch an old, popular package that is compromised and stays unnoticed for a long time; only
  checking against known vulnerabilities helps there.
- Implementation: `CLAUDE.md` ("Dependencies"), `.claude/scripts/deps.sh`, `.claude/scripts/deps-hook.sh`,
  `.claude/scripts/merge-package.sh`, `.claude/scripts/full-build.sh`, the functions `stack_lock`, `stack_update`,
  `stack_lock_packages`, `stack_direct_deps`, `stack_pkg_info` and `stack_audit` in `.claude/stack.conf`; implementer,
  reviewer and the `feature` and `delegate` skills.

## Evaluation (later)
After a few rounds: how many questions to the user came up, how many packages were red and why, how often was an
exception needed? Are the thresholds of 90 and 14 days well chosen?
