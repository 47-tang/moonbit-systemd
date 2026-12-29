# moonbit-systemd

[![CI](https://github.com/47-tang/moonbit-systemd/actions/workflows/ci.yml/badge.svg)](https://github.com/47-tang/moonbit-systemd/actions/workflows/ci.yml) [![mooncakes](https://img.shields.io/badge/mooncakes-47--tang%2Fmoonbit--systemd-orange)](https://mooncakes.io/docs/47-tang/moonbit-systemd)

A systemd unit file parser, validator and generator for MoonBit.

Parse `.service`, `.timer`, `.socket` (and other) unit files into a
structured model, validate them statically, merge drop-in overrides,
expand specifiers, and serialize back to text — without talking to a
running systemd.

## Why

MoonBit's ecosystem has generic INI parsers, an `OnCalendar=` calendar
evaluator, and socket rollout auditing tools, but no general-purpose
systemd unit file parser/validator. Generic INI parsers don't know
systemd semantics: list settings accumulate across assignments, an
empty assignment resets a list, scalar settings are last-wins, and
keys like `Restart=` or `ListenStream=` have value domains worth
checking. This library fills that gap.

## Scope boundary

- ✅ Unit file syntax: sections, `Key=Value`, comments, line
  continuation, duplicate sections/keys preserved in order
- ✅ systemd accumulation semantics for list settings, empty-assignment
  reset, scalar last-wins
- ✅ Static validation: unknown sections/keys, required settings per
  unit kind, enum/boolean/time-span/port/absolute-path value checks
- ✅ Drop-in merge, specifier expansion (`%n`, `%N`, `%p`, `%i`, `%%`,
  including template instances like `wg-quick@wg0.service`),
  `Environment=` parsing (single/double quotes, escapes),
  generation/serialization with parse→render→parse round-trip
- ✅ systemd.time time spans: `parse_timespan("1h 30min")`,
  `format_timespan`
- ❌ **No `OnCalendar=` evaluation** — calendar scheduling is a
  separate problem covered by dedicated libraries; this library only
  checks the setting is present and non-empty
- ❌ No `systemctl`, no D-Bus, no host side effects

## Install

```bash
moon add 47-tang/moonbit-systemd
```


## Usage

```moonbit
let unit = @moonbit-systemd.parse("demo.service", text).unwrap()
unit.description()          // Some("Demo App")
unit.after()                // ["network.target", "postgresql.service"]
unit.exec_start()           // Some("/opt/demo/bin/app --port 8080")
unit.environment()          // [("PORT", "8080")]
unit.is_valid()             // true
unit.validate()             // [] diagnostics with severity/line/message
unit.render()               // back to unit file text

// Generate a unit programmatically
let timer = @moonbit-systemd.new_unit("backup.timer")
  .add("Unit", "Description", "Daily backup")
  .add("Timer", "OnCalendar", "daily")
  .add("Install", "WantedBy", "timers.target")

// Merge a drop-in override over a base unit
let merged = @moonbit-systemd.merge(base, dropin)

// Time spans
@moonbit-systemd.parse_timespan("1h 30min")  // Ok(5400000) milliseconds
@moonbit-systemd.format_timespan(5400000)    // "1h 30min"
```

## Examples

```bash
moon run examples/basic     # parse + structured access
moon run examples/validate  # diagnostics + programmatic generation
moon run examples/dropin    # drop-in merge + specifiers + Environment
moon run cmd/main           # parse, validate, re-render a service
```

`examples/basic` prints:

```
kind: service
description: Demo App
after: network.target, postgresql.service
exec: /opt/demo/bin/app --port 8080
restart delay: 5s
valid: true
```

`examples/dropin` merges a drop-in override (empty `ExecStart=` resets
the list, systemd-style) over a template instance and prints:

```
unit: wg-quick@wg0.service
instance: wg0
exec: /usr/bin/wg-quick up wg0 --verbose
env IFACE=wg0
env MODE=fast lane
restart delay: 10s
valid: true
```

## API overview

| Function | Description |
|---|---|
| `parse(name, text)` | Parse unit text; kind inferred from file name |
| `kind_of(name)` | `"sshd.service"` → `"service"` |
| `UnitFile::get / get_all / get_list / get_bool` | Scalar, raw, list (accumulating), boolean access |
| `UnitFile::sections / keys` | Structure introspection |
| `UnitFile::description / after / requires / wants / exec_start / restart / wanted_by / environment` | Convenience accessors |
| `UnitFile::validate / is_valid` | Static validation diagnostics |
| `new_unit(name)`, `UnitFile::add` | Programmatic generation |
| `merge(base, dropin)` | Drop-in override merging |
| `UnitFile::render` | Serialize to unit file text |
| `UnitFile::expand_specifiers` | `%n`, `%N`, `%p`, `%i`/`%I`, `%%` expansion |
| `parse_timespan / format_timespan` | systemd.time time spans (ms) |

## Development

```bash
moon check
moon build
moon test              # 77 tests
moon bench --release   # 6 benchmarks
```

Test coverage includes an exhaustive boundary audit (empty files,
BOM/CRLF, continuation edges, empty-assignment resets, specifier
escapes, time-span/port overflow), 60,000 iterations of seeded fuzz
(random unit-like text, mutations of a realistic unit, random time
spans — no crashes, line-numbered errors, render round-trip), and
realistic distro unit samples (docker, nginx, sshd, postgresql
template, timers, socket, hardened service) that must validate with
zero diagnostics.

Benchmarks (wasm, release, this machine): typical service parse
~0.19 ms; 5,000-entry unit parse ~33 ms, validate ~6.2 ms, render
~1.2 ms; 1,000-line continuation chain ~3.2 ms; time-span parse
~3.2 µs.

## License

MIT
