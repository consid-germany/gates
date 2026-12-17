# Documentation index for gates

Entry point for agents: grep this file for the words of your task (Grep tool, case-insensitive, patterns like
`word|other`) instead of reading all of it, and open only the documents whose rows match. The rows are short on
purpose; the details are in the documents.

Keep it current: every new ADR, feature page or idea gets a row in its table, and a changed document gets a new row
when the summary or keywords no longer fit (`check-docs-index.sh` checks this, as does a hook after every change under
`docs/`).
- Summary: a phrase of at most 120 characters: what was decided or what the feature is.
- Keywords: 4–12 search terms: the terms a task would mention, plus identifiers to grep for (modules, types, files,
  settings, commands). No `|` in cells.
- Relation (ADRs only): `amends N` if the ADR changes part of ADR N (and `amended by N` in the row of N), `see N` for
  close relatives. Always read an amended ADR together with the ADRs that amend it.

## Overview
| Document | Summary | Keywords |
|---|---|---|
| [architecture.md](architecture.md) | Modules, dependency rules, build, CI and releases | modules, dependencies, build, CI, release, foundation |
| [testing.md](testing.md) | Test levels, red before green, mutation runs, fakes of third-party servers, portability | test level, `verify.sh`, mutation, `mutation-check.sh`, third-party library, fake, recording, portability |
| [process-lessons.md](process-lessons.md) | The incidents behind the rules of the agent workflow in `.claude/` | agents, skills, delegate, briefs, lessons, incidents, rules |
| [features/template.md](features/template.md) | Template for feature pages: purpose, behavior, interfaces, compatibility, tests | feature page, template, new feature, documentation |

## ADRs
| ADR | Summary | Keywords | Relation |
|---|---|---|---|
| [0001](adr/0001-agent-workflow.md) | Development with role agents, work packages in worktrees, review before merge and mutation runs | agents, explorer, implementer, reviewer, spiker, worktree, review, mutation | |
| [0002](adr/0002-third-party-packages.md) | Third-party packages only with user approval, builds only from the lock file, checks against the registry | dependency, package, library, test coverage, lock file, registry, deps.sh, approval, vulnerability, slopsquatting | |
| [0003](adr/0003-components-and-boundaries.md) | Four components (api, ui, action, cdk) around one API contract, use cases behind a Storage trait | components, api, ui, action, cdk, openapi.yaml, use case, Storage, generated code | see 0007 |
| [0004](adr/0004-serverless-on-aws.md) | Lambda, API Gateway, DynamoDB, S3 and CloudFront, deployed by the user with CDK; optional WAF allow list | AWS, Lambda, DynamoDB, CloudFront, API Gateway, WAF, ipAllowList, OIDC, authorizer, x-verify-origin | |
| [0005](adr/0005-rust-for-the-api.md) | API in Rust with axum and Cargo Lambda, strict Clippy, cargo features local and date_time_switch | Rust, axum, lambda_http, cargo lambda, clippy, coverage, feature flag, date_time_switch | |
| [0006](adr/0006-releases-with-semantic-release.md) | semantic-release on main, one version for all artifacts, tags never moved (1.1.0/1.2.0 workaround) | release, semantic-release, Conventional Commits, CHANGELOG, tag, npm, version, build.sh, v1.1.0, v1.2.0 | |
| [0007](adr/0007-public-contracts-and-backward-compatibility.md) | API, action inputs and CDK props stay backward compatible; breaking changes only as major with deprecation | backward compatibility, breaking change, contract, openapi.yaml, 204, action.yaml, GatesProps, deprecation, major | see 0003 |
| [0008](adr/0008-demo-mode.md) | Demo mode refuses creating and deleting gates and replaces comment text with quotes | demo, demoMode, DEMO_MODE, ReadOnlyStorage, quotes, comments | |

## Features
| Feature | Summary | Keywords |
|---|---|---|
| [gates-and-states](features/gates-and-states.md) | Gates per group, service and environment with state open or closed, display order; 204 for not found | gate, state, open, closed, display order, group, service, environment, 204, list_gates |
| [comments](features/comments.md) | Comments on gates explain their state; no author, no length limit yet | comment, add_comment, delete_comment, message, author |
| [github-action](features/github-action.md) | Action checks a gate with an OIDC token and fails the workflow when closed or missing | action, GitHub Actions, OIDC, failOnClosedGate, gateState, allowedSubPatterns, fail closed |
| [cdk-construct](features/cdk-construct.md) | CDK construct Gates deploys table, API, UI, GitHub API, optional domain and WAF | CDK, Gates, GatesProps, ipAllowList, domain, gitHubApi, demoMode, npm, jsii |
| [demo-mode](features/demo-mode.md) | Read-only demo: no creating or deleting gates, comment text replaced by quotes | demo, demoMode, DEMO_MODE, ReadOnlyStorage, quotes |
| [business-hours](features/business-hours.md) | Close gates outside business hours; built behind a cargo feature, off in releases, hours fixed in UTC | business hours, date_time_switch, BusinessWeek, UTC, config, issue 9 |

## Ideas
| Idea | Summary | Keywords |
|---|---|---|
