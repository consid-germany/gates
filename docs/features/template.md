# Feature name

- Status: planned | in development | shipped | shipped, off by default | deprecated
- Components: api | ui | action | cdk
- ADRs: [NNNN](../adr/NNNN-title.md)

## Purpose
What the feature does for the user, in one or two sentences.

## Behavior
The rules, as a reader would check them: inputs, outputs, states, defaults. Edge cases and error cases with what the
user sees.

## Interfaces
Where the feature shows up, with names to grep for:
- API: endpoints and schemas in `openapi.yaml`
- Action: inputs and outputs in `action.yaml`
- CDK: props of the construct
- UI: where the user starts it

## Compatibility
Which parts are public contracts ([ADR 0007](../adr/0007-public-contracts-and-backward-compatibility.md)) and what a
change to them would break.

## Tests
Where the behavior is tested and on which level (unit, integration, conformance, end-to-end).
