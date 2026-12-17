# Gates and their states

- Status: shipped
- Components: api, ui
- ADRs: [0003](../adr/0003-components-and-boundaries.md), [0007](../adr/0007-public-contracts-and-backward-compatibility.md)

## Purpose
A gate is a switch for one service in one environment. Teams open it to let deployments through and close it to stop
them.

## Behavior
- A gate is identified by `group`, `service` and `environment`. Creating it with an existing key is an error.
- A gate has a state `open` or `closed`, a display order for the UI, a list of comments and a `lastUpdated` time that
  every change sets.
- "Not found" is answered with `204 No Content`, not 404.
- Listing returns all gates; the UI groups them by group and service and sorts by display order.

## Interfaces
- API: `GET/POST /api/gates`, `GET/DELETE /api/gates/{group}/{service}/{environment}`,
  `GET/PUT …/state`, `PUT …/display-order` (`openapi.yaml`; use cases in `api/src/use_cases/`).
- UI: the gate overview with the toggle per gate.

## Compatibility
Paths, schemas and status codes are public contracts; the action and existing scripts depend on them, especially on 204
for a missing gate.

## Tests
Unit tests per use case with a mocked `Storage` in `api/src/use_cases/*`, integration tests against DynamoDB Local,
conformance tests against `openapi.yaml` (Schemathesis) and UI end-to-end tests (Playwright) in CI.
