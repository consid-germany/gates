# 0004. Serverless on AWS, deployed by the user with CDK

- Status: accepted (documented retroactively)
- Date: 2026-12-16

## Context
gates is a small control service: few requests, short bursts during deployments, long idle times. It should run in
the account of the team that uses it, without a server to patch, and be set up with little effort.

## Decision
- The API runs as an AWS Lambda function (ARM64) behind API Gateway HTTP APIs; gates are stored in one DynamoDB table.
- The UI is a static site in S3, delivered through CloudFront; CloudFront also routes `/api/*` to the API.
- Two entry points to the API:
  - the user path through CloudFront, where API Gateway accepts only requests carrying a secret header that CloudFront
    adds (`x-verify-origin`, rotated daily by a Lambda);
  - the pipeline path through a separate GitHub HTTP API with a JWT authorizer for GitHub OIDC tokens (issuer,
    audience `consid-germany/gates`, allowed `sub` patterns), limited to reading a gate state.
- Optionally, a WAF web ACL with an IP allow list (`ipAllowList`) protects the user path. Without it the user path has
  no access protection of its own; see the open point below.
- Everything is packaged as the CDK construct `@consid-germany/gates`; the user deploys it into their own account.
  There is no hosted gates service.

## Consequences
- No servers, costs scale with use, data stays in the user's account.
- Local development needs DynamoDB Local and `cargo lambda watch`; CI runs end-to-end and conformance tests that way.
- Open point: the user path has no user authentication. The architecture diagram (`docs/infrastructure.drawio.png`)
  shows the WAF with IP allow list as part of the user path, the construct makes it optional. Making the protection a
  deliberate choice without breaking existing deployments is a separate decision (see
  [0007](0007-public-contracts-and-backward-compatibility.md) for how such changes are introduced).
