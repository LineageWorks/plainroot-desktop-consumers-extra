# Changelog

## Unreleased

- Keep Billiards runnable when its packaged prefix is relocated.

## 0.1.0

- Establish the first versioned Extra Consumers aggregate with Billiards Manager.
- Include Plainroot icon themes in the staged prefix. Billiards retains its
  configurable keyboard shortcuts and transactional reload.
- Billiards uses Toolkit Shortcut Config to load existing shortcuts.
- `just test` builds the Billiards tests when reusing a stage build, and
  `just build-tests` includes them in the default build.
