---
paths:
  - "api/src/**/*.rs"
  - "ui/src/**"
  - "action/src/**/*.ts"
  - "cdk/src/**/*.ts"
---

# Safety: users' files, commands and secrets

The rules in brief. A feature justifies a deviation in its ADR. Whatever does not fit the project is deleted here,
not silently ignored.

- **Files**: never silently overwrite or lose a file. Moving and renaming never replace; a name typed by the user
  that is already taken is rejected, a generated name is created exclusively and retried. Replacing a target the app
  chose asks first and writes via a temp file with an atomic rename.
- **Destructive actions** (delete, remove, reset, discard, quit, force) ask first, name what will be lost and that it
  is permanent, and default to Cancel. Reversible actions do not ask.
- **Running what a project configures**: anything that would run without an explicit click (on open, on file change,
  on save) runs only after the project passes a trust check. Reading or displaying is not running.
- **Commands**: values from the user or the project never become shell code. Background calls get argument lists, are
  never interactive, have a timeout or cancel, and never block the UI or request thread; displayed commands quote
  every value.
- **Secrets**: never commit them, not even in tests or example configurations (placeholders, environment variables,
  ignored files; the secret scan before every commit checks this). Never log secrets, stdin, HTTP bodies, headers or
  query strings, and never show or log remote URLs (they can contain credentials). Show secret values masked by
  default. Storing a secret is opt-in per value and goes through the one place in the code meant for it.
- **Network**: fetching from remotes, registries or the web is an explicit action; nothing is loaded in the background
  or on open, except for cases decided in an ADR. Local servers bind `127.0.0.1` with a token in the path.
- **Untrusted input** (archives, documents, HTML, XML, markup in user files) is parsed with limits on what is actually
  read, XML without DTDs and external entities. Escape every value written into HTML, CSS or an attribute, including
  those that look harmless. Tests with hostile input in every value the code writes (quotes and markup, remote URLs in
  every spelling, deep nesting, oversized and lying archives).
