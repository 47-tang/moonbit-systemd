///|
fn sample_service() -> String {
  (
  #|# demo service
  #|[Unit]
  #|Description=Demo App
  #|After=network.target
  #|After=postgresql.service
  #|Wants=network-online.target
  #|
  #|[Service]
  #|Type=simple
  #|User=demo
  #|WorkingDirectory=/opt/demo
  #|Environment=PORT=8080 MODE="prod mode"
  #|ExecStart=/opt/demo/bin/app --port 8080
  #|Restart=on-failure
  #|RestartSec=5s
  #|PrivateTmp=true
  #|
  #|[Install]
  #|WantedBy=multi-user.target
  #|
  )
}

///|
test "parse basic service" {
  let u = parse("demo.service", sample_service()).unwrap()
  assert_eq(u.kind, "service")
  assert_eq(u.description(), Some("Demo App"))
  assert_eq(u.exec_start(), Some("/opt/demo/bin/app --port 8080"))
  assert_eq(u.restart(), Some("on-failure"))
  assert_eq(u.wanted_by(), ["multi-user.target"])
}

///|
test "sections and keys order" {
  let u = parse("demo.service", sample_service()).unwrap()
  assert_eq(u.sections(), ["Unit", "Service", "Install"])
  assert_true(u.keys("Service").contains("ExecStart"))
}

///|
test "list accumulation across assignments" {
  let u = parse("demo.service", sample_service()).unwrap()
  assert_eq(u.after(), ["network.target", "postgresql.service"])
}

///|
test "list reset with empty assignment" {
  let text = "[Unit]\nAfter=a.target b.target\nAfter=\nAfter=c.target\n"
  let u = parse("x.service", text).unwrap()
  assert_eq(u.after(), ["c.target"])
}

///|
test "scalar last wins" {
  let text = "[Service]\nRestart=always\nRestart=no\n"
  let u = parse("x.service", text).unwrap()
  assert_eq(u.restart(), Some("no"))
  assert_eq(u.get_all("Service", "Restart"), ["always", "no"])
}

///|
test "comments and blank lines" {
  let text = "; semi\n# hash\n\n[Unit]\nDescription=X ; not a comment\n"
  let u = parse("x.service", text).unwrap()
  assert_eq(u.description(), Some("X ; not a comment"))
}

///|
test "line continuation" {
  let text = "[Service]\nExecStart=/bin/app \\\n  --flag value\n"
  let u = parse("x.service", text).unwrap()
  assert_eq(u.exec_start(), Some("/bin/app --flag value"))
}

///|
test "duplicate sections merge" {
  let text = "[Unit]\nDescription=A\n[Service]\nExecStart=/bin/a\n[Unit]\nAfter=x.target\n"
  let u = parse("x.service", text).unwrap()
  assert_eq(u.sections(), ["Unit", "Service"])
  assert_eq(u.after(), ["x.target"])
}

///|
test "value may contain equals" {
  let text = "[Service]\nEnvironment=A=B=C\n"
  let u = parse("x.service", text).unwrap()
  assert_eq(u.environment(), [("A", "B=C")])
}

///|
test "environment quoted values" {
  let u = parse("demo.service", sample_service()).unwrap()
  assert_eq(u.environment(), [("PORT", "8080"), ("MODE", "prod mode")])
}

///|
test "environment reset" {
  let text = "[Service]\nEnvironment=A=1\nEnvironment=\nEnvironment=B=2\n"
  let u = parse("x.service", text).unwrap()
  assert_eq(u.environment(), [("B", "2")])
}

///|
test "parse error: no equals" {
  match parse("x.service", "[Unit]\nDescription\n") {
    Err(msg) => assert_true(msg.contains("line 2"))
    Ok(_) => fail("expected error")
  }
}

///|
test "parse error: outside section" {
  match parse("x.service", "Description=X\n") {
    Err(_) => ()
    Ok(_) => fail("expected error")
  }
}

///|
test "parse error: malformed section" {
  match parse("x.service", "[Unit\nDescription=X\n") {
    Err(_) => ()
    Ok(_) => fail("expected error")
  }
}

///|
test "kind inference" {
  assert_eq(kind_of("a.service"), "service")
  assert_eq(kind_of("a.timer"), "timer")
  assert_eq(kind_of("a.socket"), "socket")
  assert_eq(kind_of("a.txt"), "")
  assert_eq(kind_of("noext"), "")
}

///|
test "get_bool variants" {
  let text = "[Service]\nPrivateTmp=yes\nDynamicUser=off\nNoNewPrivileges=1\n"
  let u = parse("x.service", text).unwrap()
  assert_eq(u.get_bool("Service", "PrivateTmp"), Some(true))
  assert_eq(u.get_bool("Service", "DynamicUser"), Some(false))
  assert_eq(u.get_bool("Service", "NoNewPrivileges"), Some(true))
  assert_eq(u.get_bool("Service", "Missing"), None)
}

///|
test "timespan basics" {
  assert_eq(parse_timespan("90").unwrap(), 90000)
  assert_eq(parse_timespan("5s").unwrap(), 5000)
  assert_eq(parse_timespan("1h 30min").unwrap(), 5400000)
  assert_eq(parse_timespan("2d").unwrap(), 172800000)
  assert_eq(parse_timespan("500ms").unwrap(), 500)
  assert_eq(parse_timespan("1w").unwrap(), 604800000)
  assert_eq(parse_timespan("infinity").unwrap(), -1)
  assert_eq(parse_timespan("0").unwrap(), 0)
}

///|
test "timespan fractional and combined" {
  assert_eq(parse_timespan("1.5h").unwrap(), 5400000)
  assert_eq(parse_timespan("1min 30s").unwrap(), 90000)
  assert_eq(parse_timespan("2h30min").unwrap(), 9000000)
}

///|
test "timespan errors" {
  assert_true(match parse_timespan("") { Err(_) => true; Ok(_) => false })
  assert_true(match parse_timespan("abc") { Err(_) => true; Ok(_) => false })
  assert_true(match parse_timespan("5x") { Err(_) => true; Ok(_) => false })
  assert_true(match parse_timespan("-5s") { Err(_) => true; Ok(_) => false })
}

///|
test "format timespan" {
  assert_eq(format_timespan(5400000), "1h 30min")
  assert_eq(format_timespan(0), "0")
  assert_eq(format_timespan(-1), "infinity")
  assert_eq(format_timespan(90000), "1min 30s")
  assert_eq(format_timespan(500), "500ms")
}

///|
test "timespan round trip" {
  for ms in [1000, 65000, 3600000, 90061000] {
    assert_eq(parse_timespan(format_timespan(ms.to_int64())).unwrap(), ms.to_int64())
  }
}

///|
test "render round trip" {
  let u = parse("demo.service", sample_service()).unwrap()
  let u2 = parse("demo.service", u.render()).unwrap()
  assert_eq(u2.description(), u.description())
  assert_eq(u2.after(), u.after())
  assert_eq(u2.exec_start(), u.exec_start())
  assert_eq(u2.sections(), u.sections())
}

///|
test "build programmatically" {
  let u = new_unit("backup.timer")
    .add("Unit", "Description", "Daily backup")
    .add("Timer", "OnCalendar", "daily")
    .add("Timer", "Persistent", "true")
    .add("Install", "WantedBy", "timers.target")
  assert_eq(u.kind, "timer")
  assert_true(u.is_valid())
  assert_true(u.render().contains("[Timer]"))
}

///|
test "merge drop-in overrides scalar, accumulates list" {
  let base = parse(
    "demo.service",
    "[Unit]\nDescription=A\nAfter=a.target\n[Service]\nExecStart=/bin/a\nRestart=always\n",
  ).unwrap()
  let dropin = parse(
    "override.conf",
    "[Unit]\nAfter=b.target\n[Service]\nRestart=on-failure\n",
  ).unwrap()
  let merged = merge(base, dropin)
  assert_eq(merged.restart(), Some("on-failure"))
  assert_eq(merged.after(), ["a.target", "b.target"])
}

///|
test "merge drop-in list reset" {
  let base = parse("demo.service", "[Unit]\nAfter=a.target b.target\n").unwrap()
  let dropin = parse("o.conf", "[Unit]\nAfter=\nAfter=c.target\n").unwrap()
  assert_eq(merge(base, dropin).after(), ["c.target"])
}

///|
test "specifier expansion" {
  let u = parse("demo.service", "[Unit]\nDescription=X\n").unwrap()
  assert_eq(u.expand_specifiers("%n"), "demo.service")
  assert_eq(u.expand_specifiers("%N"), "demo")
  assert_eq(u.expand_specifiers("100%%"), "100%")
  assert_eq(u.expand_specifiers("/run/%N.pid"), "/run/demo.pid")
  assert_eq(u.expand_specifiers("%z"), "%z")
}

///|
test "validate clean service" {
  let u = parse("demo.service", sample_service()).unwrap()
  assert_eq(u.validate().length(), 0)
  assert_true(u.is_valid())
}

///|
test "validate unknown key warning" {
  let text = "[Unit]\nDescription=X\nBogusKey=1\n[Service]\nExecStart=/bin/a\n"
  let u = parse("x.service", text).unwrap()
  let diags = u.validate()
  assert_eq(diags.length(), 1)
  assert_eq(diags[0].severity, "warning")
  assert_true(u.is_valid())
}

///|
test "validate X- extension keys allowed" {
  let text = "[Unit]\nDescription=X\nX-Custom=1\n[Service]\nExecStart=/bin/a\n"
  let u = parse("x.service", text).unwrap()
  assert_eq(u.validate().length(), 0)
}

///|
test "validate invalid Restart" {
  let text = "[Unit]\nDescription=X\n[Service]\nExecStart=/bin/a\nRestart=sometimes\n"
  let u = parse("x.service", text).unwrap()
  assert_false(u.is_valid())
}

///|
test "validate invalid Type" {
  let text = "[Unit]\nDescription=X\n[Service]\nType=banana\nExecStart=/bin/a\n"
  let u = parse("x.service", text).unwrap()
  assert_false(u.is_valid())
}

///|
test "validate dbus requires BusName" {
  let text = "[Unit]\nDescription=X\n[Service]\nType=dbus\nExecStart=/bin/a\n"
  let u = parse("x.service", text).unwrap()
  assert_false(u.is_valid())
  let ok = parse(
    "x.service",
    "[Unit]\nDescription=X\n[Service]\nType=dbus\nBusName=org.example.A\nExecStart=/bin/a\n",
  ).unwrap()
  assert_true(ok.is_valid())
}

///|
test "validate service requires ExecStart" {
  let u = parse("x.service", "[Unit]\nDescription=X\n[Service]\nUser=a\n").unwrap()
  assert_false(u.is_valid())
}

///|
test "validate timer requires trigger" {
  let u = parse("x.timer", "[Unit]\nDescription=X\n[Timer]\nPersistent=true\n").unwrap()
  assert_false(u.is_valid())
  let ok = parse(
    "x.timer",
    "[Unit]\nDescription=X\n[Timer]\nOnBootSec=5min\n",
  ).unwrap()
  assert_true(ok.is_valid())
}

///|
test "validate socket requires Listen" {
  let u = parse("x.socket", "[Unit]\nDescription=X\n[Socket]\nAccept=true\n").unwrap()
  assert_false(u.is_valid())
  let ok = parse(
    "x.socket",
    "[Unit]\nDescription=X\n[Socket]\nListenStream=8080\n",
  ).unwrap()
  assert_true(ok.is_valid())
}

///|
test "validate socket port range" {
  let u = parse(
    "x.socket",
    "[Unit]\nDescription=X\n[Socket]\nListenStream=99999\n",
  ).unwrap()
  assert_false(u.is_valid())
  let path = parse(
    "x.socket",
    "[Unit]\nDescription=X\n[Socket]\nListenStream=/run/app.sock\n",
  ).unwrap()
  assert_true(path.is_valid())
}

///|
test "validate bad timespan value" {
  let text = "[Unit]\nDescription=X\n[Service]\nExecStart=/bin/a\nRestartSec=soon\n"
  let u = parse("x.service", text).unwrap()
  assert_false(u.is_valid())
}

///|
test "validate bad boolean value" {
  let text = "[Unit]\nDescription=X\n[Service]\nExecStart=/bin/a\nPrivateTmp=maybe\n"
  let u = parse("x.service", text).unwrap()
  assert_false(u.is_valid())
}

///|
test "validate relative ExecStart warning" {
  let text = "[Unit]\nDescription=X\n[Service]\nExecStart=relative/app\n"
  let u = parse("x.service", text).unwrap()
  let diags = u.validate()
  assert_eq(diags.length(), 1)
  assert_eq(diags[0].severity, "warning")
}

///|
test "validate ExecStart prefix chars" {
  let text = "[Unit]\nDescription=X\n[Service]\nExecStart=-/bin/a\n"
  let u = parse("x.service", text).unwrap()
  assert_eq(u.validate().length(), 0)
}

///|
test "validate WantedBy target suffix" {
  let text = "[Unit]\nDescription=X\n[Service]\nExecStart=/bin/a\n[Install]\nWantedBy=multi-user\n"
  let u = parse("x.service", text).unwrap()
  assert_eq(u.validate().length(), 1)
}

///|
test "validate missing description warning" {
  let u = parse("x.service", "[Service]\nExecStart=/bin/a\n").unwrap()
  let diags = u.validate()
  assert_eq(diags.length(), 1)
  assert_eq(diags[0].key, "Description")
}

///|
test "validate unknown section warning" {
  let text = "[Unit]\nDescription=X\n[Banana]\nFoo=bar\n[Service]\nExecStart=/bin/a\n"
  let u = parse("x.service", text).unwrap()
  assert_eq(u.validate().length(), 1)
}

///|
test "validate mount requires What and Where" {
  let u = parse("x.mount", "[Unit]\nDescription=X\n[Mount]\nWhat=/dev/sda1\n").unwrap()
  assert_false(u.is_valid())
}

///|
test "empty input parses to empty unit" {
  let u = parse("", "").unwrap()
  assert_eq(u.entries.length(), 0)
  assert_eq(u.render(), "")
}

///|
test "whitespace around equals" {
  let u = parse("x.service", "[Unit]\nDescription = spaced \n").unwrap()
  assert_eq(u.description(), Some("spaced"))
}

///|
test "CRLF line endings" {
  let u = parse("x.service", "[Unit]\r\nDescription=X\r\n").unwrap()
  assert_eq(u.description(), Some("X"))
}

///|
test "requires and wants accessors" {
  let text = "[Unit]\nRequires=a.service b.service\nWants=c.target\nWants=d.target\n"
  let u = parse("x.service", text).unwrap()
  assert_eq(u.requires(), ["a.service", "b.service"])
  assert_eq(u.wants(), ["c.target", "d.target"])
}

///|
test "missing section and key lookups" {
  let u = parse("x.service", "[Unit]\nDescription=X\n").unwrap()
  assert_eq(u.keys("Service"), [])
  assert_eq(u.get("Service", "ExecStart"), None)
  assert_eq(u.get_all("Unit", "Missing"), [])
  assert_eq(u.get_list("Unit", "After"), [])
}

///|
test "kind inference remaining kinds" {
  assert_eq(kind_of("multi-user.target"), "target")
  assert_eq(kind_of("data.mount"), "mount")
  assert_eq(kind_of("user.slice"), "slice")
  assert_eq(kind_of("dev-sda.device"), "device")
  assert_eq(kind_of("wg-quick@wg0.service"), "service")
  assert_eq(kind_of(".service"), "service")
}

///|
test "timespan month year and microseconds" {
  assert_eq(parse_timespan("1month").unwrap(), 2592000000)
  assert_eq(parse_timespan("1y").unwrap(), 31536000000)
  assert_eq(parse_timespan("1500us").unwrap(), 1)
  assert_eq(parse_timespan("999us").unwrap(), 0)
  assert_eq(format_timespan(604800000), "1w")
  assert_eq(format_timespan(90061000), "1d 1h 1min 1s")
}

///|
test "environment single-quoted value" {
  let text = "[Service]\nEnvironment=GREETING='hello world' EMPTY=\n"
  let u = parse("x.service", text).unwrap()
  assert_eq(u.environment(), [("GREETING", "hello world"), ("EMPTY", "")])
}
