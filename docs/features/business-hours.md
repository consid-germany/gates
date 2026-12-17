# Business hours

- Status: shipped, off by default (not in the release build)
- Components: api
- ADRs: [0005](../adr/0005-rust-for-the-api.md)

## Purpose
Treat gates as closed outside business hours, so nothing is deployed when nobody is around (issue #9).

## Behavior
- Compiled only with the cargo feature `date_time_switch`. `build.sh` builds without it, so released versions never
  close gates by time. CI tests with `--all-features`, so the tests cover the switched-on variant.
- The hours are fixed in code (`BusinessWeek::default` in `api/src/types.rs`) and in UTC, without daylight saving
  time.
- `GET /api/config` returns these hours; the UI does not use it yet.

## Interfaces
- Cargo feature `date_time_switch`, `api/src/date_time_switch.rs`.
- API: `GET /api/config`.

## Compatibility
Turning it on in the release build would change behavior for existing users; it must stay off by default and become
configurable (CDK prop with time zone) before it is shipped switched on. Removing `/api/config` is a breaking change.

## Open decision
Ship it configurable and off by default, or remove it. Until decided, the feature stays as it is.

## Tests
Unit tests in `api/src/date_time_switch.rs`, run only with `--all-features`.
