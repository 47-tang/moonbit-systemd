///|
/// Deterministic seeded fuzz: random unit-like text and mutations of
/// a realistic unit must never crash the parser/validator/renderer,
/// parse errors must carry a line number, and anything that parses
/// must survive a render -> reparse round trip with the same entry
/// count.

///|
struct FuzzRng {
  mut state : Int64
}

///|
fn FuzzRng::next(self : FuzzRng) -> Int64 {
  // SplitMix64
  self.state = self.state + 0x9E3779B97F4A7C15L
  let mut z = self.state
  z = (z ^ (z >> 30)) * 0xBF58476D1CE4E5B9L
  z = (z ^ (z >> 27)) * 0x94D049BB133111EBL
  z ^ (z >> 31)
}

///|
fn FuzzRng::below(self : FuzzRng, n : Int32) -> Int32 {
  let v = self.next() % n.to_int64()
  (if v < 0L { -v } else { v }).to_int()
}

///|
fn fuzz_check(text : String) -> Bool {
  match parse("fuzz.service", text) {
    Err(msg) => msg.contains("line ")
    Ok(u) => {
      let _ = u.validate()
      let _ = u.is_valid()
      let _ = u.environment()
      let _ = u.expand_specifiers("%n %N %p %i %% %z")
      match parse("fuzz.service", u.render()) {
        Err(_) => false
        Ok(u2) => u2.entries.length() == u.entries.length()
      }
    }
  }
}

///|
test "fuzz: random unit-like text never crashes" {
  let rng = { state: 0x12345678L }
  let alphabet = [
    "[", "]", "=", "#", ";", "\\", "\n", " ", "\t", "Unit", "Service",
    "Description", "ExecStart", "/bin/a", "Restart", "always", "%n", "%%",
    "\"", "'", "true", "8080", "1h30min", "x", "-", "@", ".target",
    "Environment", "A=1", "OnCalendar", "daily", "\r",
  ]
  let mut iter = 0
  while iter < 20000 {
    let mut text = ""
    let pieces = rng.below(40)
    let mut i = 0
    while i < pieces {
      text += alphabet[rng.below(alphabet.length())]
      i += 1
    }
    assert_true(fuzz_check(text))
    iter += 1
  }
}

///|
test "fuzz: mutations of a realistic unit never crash" {
  let rng = { state: 0x87654321L }
  let base =
    "[Unit]\nDescription=Demo\nAfter=network.target\n\n[Service]\nType=simple\nEnvironment=PORT=8080 MODE=\"prod mode\"\nExecStart=/opt/demo/bin/app --port 8080\nRestart=on-failure\nRestartSec=5s\nPrivateTmp=true\n\n[Install]\nWantedBy=multi-user.target\n"
  let chars = base.to_array()
  let inserts = ['[', ']', '=', '#', '\\', '\n', '"', '\'', '%', ' ', 'x']
  let mut iter = 0
  while iter < 20000 {
    let mutated = chars.copy()
    let edits = 1 + rng.below(4)
    let mut e = 0
    let mut text_chars = mutated
    while e < edits {
      let pos = rng.below(text_chars.length())
      let op = rng.below(3)
      if op == 0 {
        text_chars[pos] = inserts[rng.below(inserts.length())]
      } else if op == 1 && text_chars.length() > 1 {
        let kept : Array[Char] = []
        let mut i = 0
        while i < text_chars.length() {
          if i != pos {
            kept.push(text_chars[i])
          }
          i += 1
        }
        text_chars = kept
      } else {
        let kept : Array[Char] = []
        let mut i = 0
        while i < text_chars.length() {
          if i == pos {
            kept.push(inserts[rng.below(inserts.length())])
          }
          kept.push(text_chars[i])
          i += 1
        }
        text_chars = kept
      }
      e += 1
    }
    assert_true(fuzz_check(String::from_array(text_chars)))
    iter += 1
  }
}

///|
test "fuzz: random time spans never crash and round trip" {
  let rng = { state: 0x0BAD5EEDL }
  let units = ["us", "ms", "s", "min", "h", "d", "w", "M", "y", "x", ""]
  let mut iter = 0
  while iter < 20000 {
    let mut text = ""
    let parts = 1 + rng.below(3)
    let mut i = 0
    while i < parts {
      if i > 0 {
        text += " "
      }
      text += rng.below(100000).to_string()
      if rng.below(4) == 0 {
        text += "." + rng.below(1000).to_string()
      }
      text += units[rng.below(units.length())]
      i += 1
    }
    match parse_timespan(text) {
      Err(_) => ()
      Ok(ms) => {
        if ms >= 0 {
          // format -> parse must give the same value back.
          assert_eq(parse_timespan(format_timespan(ms)), Ok(ms))
        }
      }
    }
    iter += 1
  }
}
