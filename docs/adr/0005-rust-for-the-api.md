# 0005. Rust for the API

- Status: accepted (documented retroactively)
- Date: 2026-12-16

## Context
The API runs as a Lambda function that is called rarely and must answer quickly after a cold start. It decides
whether deployments may proceed, so errors should surface at build time rather than in production.

## Decision
- The API is written in Rust (edition 2021) with axum, adapted to Lambda with `lambda_http`, and built with Cargo
  Lambda for ARM64 (`cargo lambda build --arm64 --release`).
- Strict checks are part of the build: `cargo fmt`, Clippy with `pedantic` and `nursery` and `-D warnings`, and a
  minimum line coverage of 85 % in CI.
- Optional behavior is selected with cargo features: `local` (local DynamoDB) and `date_time_switch` (business hours,
  see [the feature page](../features/business-hours.md)). CI tests with `--all-features`; the release build
  (`build.sh`) uses no features.

## Consequences
- Small, fast binaries and few runtime errors; in exchange a slower build and a smaller pool of contributors than for
  TypeScript.
- Because CI tests with all features while the release has none, tests can cover code that is not shipped. A feature
  that is switched off in the release must say so on its feature page.
