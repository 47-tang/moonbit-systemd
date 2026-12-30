# Changelog

## Unreleased

- Added `examples/dropin`: drop-in merge over a template instance,
  specifier expansion (`%n`/`%i`), quoted `Environment=` parsing and
  time-span formatting. The repository now ships 3 runnable examples
  (`basic`, `validate`, `dropin`) plus the demo `cmd/main`.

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
- 77 tests (boundary audit, 60k-iteration seeded fuzz, realistic
  distro unit samples), 6 benchmarks, 2 runnable examples plus a
  demo `cmd/main`.
- Hardening from the pre-release audit: BOM tolerance, systemd
  boolean spellings (`y/n/t/f`), template specifiers (`%p`, `%i`),
  quoted `Environment=` values, overflow-safe time spans and ports
  (port 0 = dynamic allocation), empty-assignment resets no longer
  fail validation, multiple `ExecStart=` rejected outside
  `Type=oneshot`, broader known-key coverage to avoid false
  positives on real units, and join-based continuation/render
  (long continuation chains ~47x faster).
