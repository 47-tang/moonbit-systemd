# Contributing

Thanks for your interest in moonbit-systemd.

## Development

```bash
moon check   # must be warning-free
moon build
moon test    # all tests must pass
moon run examples/basic
moon run examples/validate
```

## Guidelines

- Keep the scope boundary: unit file format + static validation.
  `OnCalendar=` evaluation and talking to a running systemd are
  explicit non-goals.
- New validation rules should cite the relevant systemd man page
  (`systemd.unit(5)`, `systemd.service(5)`, `systemd.timer(5)`,
  `systemd.socket(5)`, `systemd.time(7)`) in the commit message or PR.
- Every behavior change needs a test in `systemd_wbtest.mbt`.
- Unknown-key tables live in `validate.mbt` (`known_keys`); when
  systemd adds settings, extend the table rather than special-casing.
