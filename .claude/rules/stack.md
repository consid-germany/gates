---
paths:
  - "**/*.rs"
---

# Rules for the stack (Rust in `api/`)

Only rules tied to the language, framework or tools go here. Each rule is one line; the story behind it is in
`docs/process-lessons.md`. More files of this kind (`.claude/rules/<area>.md` with their own `paths:`) are created
when an area needs its own rules, not before.

- `unwrap()`/`expect()` only in tests and where an invariant guarantees it (with a comment); otherwise `?` and custom error types.
- `cargo clippy -D warnings` is part of the final build; an `#[allow(...)]` needs a comment with a reason.
- Complexity limits (`clippy.toml`, `[lints.clippy]` in `api/Cargo.toml`) are not configured yet; new code keeps
  functions short and shallow, exceptions only at the spot with `#[expect(clippy::<lint>, reason = "...")]`.
- Unit tests in the module (`#[cfg(test)] mod tests`), integration tests in `tests/`; `unsafe` only with a `// SAFETY:` comment.
- `api/` is a single crate (no workspace); versions live in `api/Cargo.toml`, the generated models in `api/openapi/`
  come from `openapi.yaml` and are not edited by hand.
