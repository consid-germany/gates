# 0003. Four components around one API contract

- Status: accepted (documented retroactively)
- Date: 2026-12-16

## Context
gates has existed since April 2024. Its split into components was never written down; it is visible only in the
directory layout and in `CONTRIBUTING.md`. This ADR records the structure as it is, so that later changes can refer to
it.

## Decision
- gates consists of four components, each in its own directory with its own toolchain, CI workflow and tests:
  - `api/`: the HTTP API (Rust, axum on AWS Lambda, DynamoDB). It owns all data and all rules about gates.
  - `ui/`: a static web UI (SvelteKit) that talks to the API through `/api`. It holds no state of its own.
  - `action/`: a GitHub Action that reads the state of one gate and stops the workflow when the gate is closed. It
    uses only `GET /api/gates/{group}/{service}/{environment}/state` through the GitHub API endpoint.
  - `cdk/`: an AWS CDK construct (jsii, npm package `@consid-germany/gates`) that deploys API, UI and table into the
    user's own AWS account and wires them together.
- `openapi.yaml` at the root is the single source of the API contract. The Rust models in `api/openapi/` and the
  TypeScript types in `ui/src/lib/generated/` are generated from it and never edited by hand.
- Inside `api/`, every endpoint is a use case: route (HTTP mapping) → use case (rules) → `Storage` trait (persistence).
  Clock, ID generation and the business-hours switch are injected, so use cases are tested without AWS.
- Components depend on each other only as listed in [architecture.md](../architecture.md): api and ui on the
  contract at build time, cdk on the built api and ui. The action and the UI reach the API over HTTP only.

## Consequences
- A change that touches the contract starts in `openapi.yaml`, then regenerates api models and ui types; CI lints the
  contract (`openapi.yaml` workflow) and runs conformance tests against the API.
- A new endpoint is a new use case module with its own route, use case and tests.
- `check-architecture.sh` compares the module tables in `docs/architecture.md` with the build links found in the code
  (`stack_module_deps` in `.claude/stack.conf`).
