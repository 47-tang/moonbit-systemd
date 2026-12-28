# moonbit-systemd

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
- ✅ Drop-in merge, specifier expansion (`%n`, `%N`, `%%`),
  `Environment=` parsing, generation/serialization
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

(Until the first mooncakes.io release is published, use it as a local
path dependency in `moon.mod`.)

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
moon run cmd/main           # parse, validate, re-render a service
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
| `UnitFile::expand_specifiers` | `%n`, `%N`, `%%`, `%i` expansion |
| `parse_timespan / format_timespan` | systemd.time time spans (ms) |

## Development

```bash
moon check
moon build
moon test   # 47 tests
```

## License

MIT
