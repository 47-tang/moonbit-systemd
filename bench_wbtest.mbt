///|
/// Performance benchmarks for large/pathological units. Run with
/// `moon bench --release`. Regression checks, not public API: each
/// case asserts the expected result once, then measures the same
/// call so a future slowdown shows up in the numbers.

///|
fn bench_big_unit(entries : Int32) -> String {
  let mut text = "[Unit]\nDescription=Big\nAfter=network.target\n\n[Service]\nExecStart=/bin/app\n"
  let mut i = 0
  while i < entries {
    text += "Environment=KEY" + i.to_string() + "=value" + i.to_string() + "\n"
    i += 1
  }
  text += "\n[Install]\nWantedBy=multi-user.target\n"
  text
}

///|
test "bench parse typical service" (it : @bench.T) {
  let text = bench_big_unit(20)
  assert_true(parse("big.service", text) is Ok(_))
  it.bench(fn() { it.keep(parse("big.service", text)) })
}

///|
test "bench parse 5000-entry unit" (it : @bench.T) {
  let text = bench_big_unit(5000)
  let u = parse("big.service", text).unwrap()
  assert_eq(u.environment().length(), 5000)
  it.bench(fn() { it.keep(parse("big.service", text)) })
}

///|
test "bench validate 5000-entry unit" (it : @bench.T) {
  let u = parse("big.service", bench_big_unit(5000)).unwrap()
  assert_true(u.is_valid())
  it.bench(fn() { it.keep(u.validate().length()) })
}

///|
test "bench render 5000-entry unit" (it : @bench.T) {
  let u = parse("big.service", bench_big_unit(5000)).unwrap()
  assert_true(u.render().length() > 100000)
  it.bench(fn() { it.keep(u.render().length()) })
}

///|
test "bench parse long continuation chain" (it : @bench.T) {
  let mut text = "[Service]\nExecStart=/bin/app"
  let mut i = 0
  while i < 1000 {
    text += " \\\n  --flag" + i.to_string()
    i += 1
  }
  text += "\n"
  assert_true(parse("x.service", text) is Ok(_))
  it.bench(fn() { it.keep(parse("x.service", text)) })
}

///|
test "bench timespan parse" (it : @bench.T) {
  assert_eq(parse_timespan("1w 2d 3h 4min 5s"), Ok(788645000L))
  it.bench(fn() { it.keep(parse_timespan("1w 2d 3h 4min 5s")) })
}
