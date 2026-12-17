# CDK construct `Gates`

- Status: shipped
- Components: cdk, api, ui
- ADRs: [0004](../adr/0004-serverless-on-aws.md), [0006](../adr/0006-releases-with-semantic-release.md), [0007](../adr/0007-public-contracts-and-backward-compatibility.md)

## Purpose
One construct that deploys a complete gates installation into the user's AWS account.

## Behavior
- Creates the DynamoDB table, the API Lambda with its HTTP API, the CloudFront distribution with the UI bucket, the
  origin secret with daily rotation, and optionally the GitHub HTTP API with its JWT authorizer, a custom domain and a
  WAF with IP allow list.
- Without `ipAllowList` there is no WAF in front of CloudFront.
- With `demoMode` the API runs in demo mode ([0008](../adr/0008-demo-mode.md)).

## Interfaces
- npm package `@consid-germany/gates`, class `Gates` with `GatesProps`: `appName`, `domain` (`domainName`,
  `zoneDomainName`, `gitHubApiSubdomain`), `ipAllowList`, `gitHubApi` (`allowedSubPatterns`), `globalStackName`,
  `frontendAssetsBucketName`, `demoMode` (`cdk/src/gates.ts`).
- Quick start in the README, section "Quick Start - AWS Deployment".

## Compatibility
All props and their defaults are public contracts. New props are optional; changing a default or a resource that holds
data (the table) needs a major release.

## Tests
Snapshot and unit tests in `cdk/test` (Vitest); integration tests with `npm run integ-test` against a real account.
