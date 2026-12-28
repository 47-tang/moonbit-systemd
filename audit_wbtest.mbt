///|
/// Exhaustive boundary audit: parser edges, reset semantics,
/// specifiers, time-span overflow, validation false positives on
/// realistic units. Each test pins systemd behaviour; failures here
/// were real bugs found in the 2026-12-28 audit.

///|
test "audit: empty file and whitespace only" {
  let u = parse("x.service", "").unwrap()
  assert_eq(u.entries.length(), 0)
  let u2 = parse("x.service", "  \n\t\n# only a comment\n; another\n").unwrap()
  assert_eq(u2.entries.length(), 0)
}

///|
test "audit: BOM and CRLF tolerated" {
  let u = parse("x.service", "\u{FEFF}[Unit]\r\nDescription=Hi\r\n").unwrap()
  assert_eq(u.description(), Some("Hi"))
}

///|
test "audit: continuation at EOF and comment continuation" {
  let u = parse(
    "x.service",
    "[Service]\nExecStart=/bin/echo a \\\n  b \\\n",
  ).unwrap()
  assert_eq(u.exec_start(), Some("/bin/echo a b"))
  // systemd joins continuation lines before comment handling, so a
  // comment ending in a backslash swallows the next line.
  assert_true(
    parse("x.service", "# comment \\\n[Unit]\nDescription=x\n") is Err(_),
  )
}

///|
test "audit: value with leading/trailing spaces and tabs around key" {
  let u = parse("x.service", "[Unit]\n  Description  =   spaced value  \n").unwrap()
  assert_eq(u.description(), Some("spaced value"))
}

///|
test "audit: section header with inner spaces is normalised" {
  let u = parse("x.service", "[ Unit ]\nDescription=x\n").unwrap()
  assert_eq(u.description(), Some("x"))
}

///|
test "audit: malformed inputs carry line numbers" {
  for text in [
    "[Unit\nDescription=x\n",
    "[]\nDescription=x\n",
    "[Unit]\nNoEqualsHere\n",
    "[Unit]\n=novalue\n",
    "Description=x\n",
    "[Unit]\nBad Key=1\n",
  ] {
    match parse("x.service", text) {
      Ok(_) => fail("expected parse error for: " + text)
      Err(msg) => assert_true(msg.contains("line "))
    }
  }
}

///|
test "audit: boolean spellings systemd accepts" {
  for v in ["yes", "y", "true", "t", "on", "1"] {
    assert_eq(parse_bool(v), Some(true))
  }
  for v in ["no", "n", "false", "f", "off", "0"] {
    assert_eq(parse_bool(v), Some(false))
  }
  assert_eq(parse_bool("maybe"), None)
  assert_eq(parse_bool(""), None)
}

///|
test "audit: empty assignment resets do not fail validation" {
  // Drop-in style resets merged over a base unit.
  let base = parse(
    "x.service",
    "[Unit]\nDescription=x\n[Service]\nType=simple\nExecStart=/bin/a\nRestart=always\nPrivateTmp=true\n",
  ).unwrap()
  let dropin = parse(
    "x.service",
    "[Service]\nExecStart=\nExecStart=/bin/b\nRestart=\nPrivateTmp=\n",
  ).unwrap()
  let merged = merge(base, dropin)
  assert_eq(merged.exec_start(), Some("/bin/b"))
  assert_true(merged.is_valid())
  for d in merged.validate() {
    assert_true(d.severity != "error")
  }
}

///|
test "audit: timer trigger reset leaves no trigger" {
  let u = parse(
    "x.timer",
    "[Unit]\nDescription=x\n[Timer]\nOnCalendar=daily\nOnCalendar=\n",
  ).unwrap()
  assert_true(!u.is_valid())
}

///|
test "audit: socket listen reset leaves no listen" {
  let u = parse(
    "x.socket",
    "[Unit]\nDescription=x\n[Socket]\nListenStream=8080\nListenStream=\n",
  ).unwrap()
  assert_true(!u.is_valid())
}

///|
test "audit: port 0 is dynamic allocation, huge port rejected" {
  let ok = parse(
    "x.socket",
    "[Unit]\nDescription=x\n[Socket]\nListenStream=0\n",
  ).unwrap()
  assert_true(ok.is_valid())
  let bad = parse(
    "x.socket",
    "[Unit]\nDescription=x\n[Socket]\nListenStream=99999999999999999999\n",
  ).unwrap()
  assert_true(!bad.is_valid())
  let edge = parse(
    "x.socket",
    "[Unit]\nDescription=x\n[Socket]\nListenStream=65535\nListenDatagram=65536\n",
  ).unwrap()
  assert_true(!edge.is_valid())
}

///|
test "audit: timespan overflow and negatives rejected" {
  assert_true(parse_timespan("999999999999y") is Err(_))
  assert_true(parse_timespan("99999999999999999999") is Err(_))
  assert_true(parse_timespan("-5min") is Err(_))
  assert_true(parse_timespan("5x") is Err(_))
  assert_true(parse_timespan("") is Err(_))
  assert_true(parse_timespan("1.5.2h") is Err(_))
  assert_eq(parse_timespan("0"), Ok(0L))
  assert_eq(parse_timespan("1h30min"), Ok(5400000L))
  assert_eq(parse_timespan("2w 3d"), Ok(1468800000L))
  assert_eq(parse_timespan("1500us"), Ok(1L))
  assert_eq(parse_timespan("0.5s"), Ok(500L))
}

///|
test "audit: specifiers for templated units" {
  let u = parse("wg-quick@wg0.service", "[Unit]\nDescription=x\n").unwrap()
  assert_eq(u.expand_specifiers("%n"), "wg-quick@wg0.service")
  assert_eq(u.expand_specifiers("%N"), "wg-quick@wg0")
  assert_eq(u.expand_specifiers("%i"), "wg0")
  assert_eq(u.expand_specifiers("%p"), "wg-quick")
  assert_eq(u.expand_specifiers("100%%"), "100%")
  assert_eq(u.expand_specifiers("%z"), "%z")
  assert_eq(u.expand_specifiers("trailing %"), "trailing %")
  let plain = parse("sshd.service", "[Unit]\nDescription=x\n").unwrap()
  assert_eq(plain.expand_specifiers("%i"), "")
  assert_eq(plain.expand_specifiers("%p"), "sshd")
}

///|
test "audit: environment single quotes and escapes" {
  let u = parse(
    "x.service",
    "[Service]\nEnvironment='A=hello world' B=\"say \\\"hi\\\"\" C=plain\nExecStart=/bin/a\n",
  ).unwrap()
  let env = u.environment()
  assert_eq(env.length(), 3)
  assert_eq(env[0], ("A", "hello world"))
  assert_eq(env[1], ("B", "say \"hi\""))
  assert_eq(env[2], ("C", "plain"))
}

///|
test "audit: multiple ExecStart only allowed for oneshot" {
  let bad = parse(
    "x.service",
    "[Unit]\nDescription=x\n[Service]\nType=simple\nExecStart=/bin/a\nExecStart=/bin/b\n",
  ).unwrap()
  assert_true(!bad.is_valid())
  let ok = parse(
    "x.service",
    "[Unit]\nDescription=x\n[Service]\nType=oneshot\nExecStart=/bin/a\nExecStart=/bin/b\n",
  ).unwrap()
  assert_true(ok.is_valid())
}

///|
test "audit: render round trip preserves entries" {
  let text =
    "[Unit]\nDescription=x\nAfter=a.target\n[Service]\nExecStart=/bin/a --flag=v\nEnvironment=A=1\n[Unit]\nWants=b.target\n[Install]\nWantedBy=multi-user.target\n"
  let u = parse("x.service", text).unwrap()
  let u2 = parse("x.service", u.render()).unwrap()
  assert_eq(u2.entries.length(), u.entries.length())
  assert_eq(u2.description(), u.description())
  assert_eq(u2.after(), u.after())
  assert_eq(u2.exec_start(), u.exec_start())
  assert_eq(u2.render(), u.render())
}

///|
test "audit: drop-in merge conflicts resolve systemd-style" {
  let base = parse(
    "x.service",
    "[Unit]\nDescription=base\nAfter=a.target\n[Service]\nExecStart=/bin/a\nRestart=no\n",
  ).unwrap()
  let dropin = parse(
    "x.service",
    "[Unit]\nAfter=\nAfter=b.target\n[Service]\nRestart=always\n",
  ).unwrap()
  let m = merge(base, dropin)
  assert_eq(m.after(), ["b.target"])
  assert_eq(m.restart(), Some("always"))
  assert_eq(m.description(), Some("base"))
}

///|
test "audit: unknown section and Condition/Assert keys" {
  let u = parse(
    "x.service",
    "[Unit]\nDescription=x\nConditionPathIsMountPoint=/data\nAssertFileIsExecutable=/bin/a\nConditionACPower=true\n[Service]\nExecStart=/bin/a\nProtectKernelTunables=true\nRestrictAddressFamilies=AF_INET\nSystemCallFilter=@system-service\nLimitCORE=infinity\nSupplementaryGroups=wheel\n",
  ).unwrap()
  assert_eq(u.validate().length(), 0)
}

///|
test "audit: very long line and many entries" {
  let mut text = "[Unit]\nDescription="
  let mut i = 0
  while i < 10000 {
    text += "x"
    i += 1
  }
  text += "\n[Service]\nExecStart=/bin/a\n"
  let mut j = 0
  while j < 2000 {
    text += "Environment=K" + j.to_string() + "=v\n"
    j += 1
  }
  let u = parse("x.service", text).unwrap()
  assert_eq(u.environment().length(), 2000)
  assert_true(u.is_valid())
}
