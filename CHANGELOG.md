# Changelog

## 0.1.0 — 2026-12-28

Initial release.

- Parser for systemd unit files (`.service`, `.timer`, `.socket`,
  `.mount`, `.path`, `.slice`, `.swap`, ...): sections, comments,
  line continuation, duplicate sections/keys preserved in order,
  line-numbered parse errors.
- systemd accumulation semantics: list settings accumulate, empty
  assignment resets, scalar settings last-wins.
- Structured accessors (`get`, `get_all`, `get_list`, `get_bool`,
  plus `description`/`after`/`exec_start`/`environment`/… helpers).
- Static validation: unknown sections/keys (with `X-` extension
  allowance), required settings per unit kind, enum/boolean/
  time-span/port/absolute-path value checks.
- Drop-in merge, specifier expansion (`%n`, `%N`, `%%`, `%i`),
  programmatic generation and serialization.
- systemd.time time span parsing/formatting (`1h 30min`, `infinity`).
- Explicit non-goal: `OnCalendar=` evaluation.
- 47 tests, 2 runnable examples plus a demo `cmd/main`.
