# Gate check in GitHub Actions

- Status: shipped
- Components: action, api, cdk
- ADRs: [0003](../adr/0003-components-and-boundaries.md), [0004](../adr/0004-serverless-on-aws.md), [0007](../adr/0007-public-contracts-and-backward-compatibility.md)

## Purpose
A workflow step that asks gates whether a deployment may proceed and stops the workflow when the gate is closed.

## Behavior
- The action requests a GitHub OIDC token with the audience `consid-germany/gates` and calls
  `GET {gitHubApiBaseUrl}/gates/{group}/{service}/{environment}/state`.
- 200 and `open`: notice "is open", output `gateState=open`.
- 200 and `closed`: the step fails, or with `failOnClosedGate: false` only a notice; output `gateState=closed`.
- 204: the gate does not exist; the step fails.
- Any other status or a network error: the step fails (fail closed).
- The workflow needs `permissions: id-token: write`. The GitHub API side of the CDK construct accepts only tokens whose
  `sub` matches one of `gitHubApi.allowedSubPatterns`.

## Interfaces
- Action: inputs `gitHubApiBaseUrl`, `group`, `service`, `environment`, `failOnClosedGate` (default `true`); output
  `gateState` (`action.yaml`, `action/src/main.ts`).
- CDK: prop `gitHubApi.allowedSubPatterns`, optional `domain.gitHubApiSubdomain`.

## Compatibility
Inputs, output, the meaning of 204 and fail-closed behavior are public contracts. Path parameters are not URL-encoded
today; changing that must keep existing gate names working.

## Tests
Unit tests in `action/src/*.test.ts` (Vitest); the authorizer is covered in `cdk/test`.
