# Comments on gates

- Status: shipped
- Components: api, ui
- ADRs: [0003](../adr/0003-components-and-boundaries.md), [0008](../adr/0008-demo-mode.md)

## Purpose
Comments explain why a gate is in its state, for example why production is closed today.

## Behavior
- A comment has an id, a message and a creation time. Empty messages are rejected; there is no length limit yet.
- Comments have no author; the API does not know who wrote them.
- Adding or deleting a comment updates the gate's `lastUpdated`.
- In demo mode the message is replaced by a random quote.

## Interfaces
- API: `POST /api/gates/{group}/{service}/{environment}/comments`,
  `DELETE …/comments/{comment_id}` (`openapi.yaml`; use cases `add_comment`, `delete_comment`).
- UI: comment list and input on each gate.

## Compatibility
The comment schema in `openapi.yaml` is a public contract; adding an author must be an optional field.

## Tests
Unit tests in `api/src/use_cases/add_comment` and `delete_comment`, conformance and UI end-to-end tests in CI.
