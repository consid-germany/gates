# 0007. Public contracts stay backward compatible

- Status: accepted
- Date: 2026-12-16

## Context
gates runs in production for its users, who update the CDK construct and the action on their own schedule. A change
that breaks a contract stops their pipelines or their deployments, often without a clear error. Some current behavior
is unusual but relied upon: for example, the API answers "not found" with `204 No Content`, and the action treats 204
as "gate not found".

## Decision
- These are public contracts:
  - the HTTP API as described in `openapi.yaml`: paths, methods, request and response bodies, status codes
    (including 204 for "not found");
  - the action's inputs and outputs in `action.yaml` and its behavior on open, closed and missing gates;
  - the exported types and props of the CDK construct (`GatesProps`, `Domain`, `GitHubApi`) and the resources it
    creates in a way users can observe (names, outputs, the data in the DynamoDB table).
- A change to a contract is backward compatible by default: new fields, endpoints, inputs and props are optional and
  keep today's behavior when absent. New behavior that users should adopt is announced first (for example with a
  CDK synth warning or a log notice), not enforced.
- A breaking change needs a major release (`!` in the commit), a deprecation period in which old and new behavior both
  work, and an entry in `CHANGELOG.md` with migration steps.
- A pull request that touches a contract says so in its description; the pull request template asks for it.

## Consequences
- Some cleanups wait for a major release, for example switching "not found" from 204 to 404.
- Contract changes take two steps (add, then remove after the deprecation period) instead of one.
- Reviewers check contract changes against this ADR; the conformance tests against `openapi.yaml` catch part of it.
