///|
/// moonbit-systemd: a parser, validator and generator for systemd
/// unit files (`.service`, `.timer`, `.socket`, and friends).
///
/// Scope boundary: this library handles the unit *file format* and
/// static validation. It deliberately does NOT evaluate `OnCalendar=`
/// calendar expressions (that is a scheduling problem, covered by
/// dedicated calendar libraries) and never talks to a running systemd.

///|
/// One `Key=Value` assignment inside a section. `line` is the
/// 1-based source line, or 0 for programmatically built units.
#derive(Eq, Debug)
pub(all) struct Entry {
  section : String
  key : String
  value : String
  line : Int32
}

///|
/// A parsed unit file. `kind` is the unit type without the dot
/// ("service", "timer", "socket", ...), or "" when unknown.
/// Entries keep source order; duplicate sections are merged by
/// keeping every entry, exactly like systemd does.
#derive(Debug)
pub(all) struct UnitFile {
  kind : String
  name : String
  entries : Array[Entry]
}

///|
/// A validation finding. `severity` is "error" or "warning".
#derive(Eq, Debug)
pub(all) struct Diagnostic {
  severity : String
  section : String
  key : String
  line : Int32
  message : String
}

// ---------- small string helpers ----------

///|
fn trim(s : String) -> String {
  let chars = s.to_array()
  let mut lo = 0
  let mut hi = chars.length()
  while lo < hi &&
    (chars[lo] == ' ' || chars[lo] == '\t' || chars[lo] == '\r') {
    lo += 1
  }
  while hi > lo &&
    (chars[hi - 1] == ' ' || chars[hi - 1] == '\t' || chars[hi - 1] == '\r') {
    hi -= 1
  }
  let out : Array[Char] = []
  let mut i = lo
  while i < hi {
    out.push(chars[i])
    i += 1
  }
  String::from_array(out)
}

///|
fn starts_with(s : String, prefix : String) -> Bool {
  let a = s.to_array()
  let b = prefix.to_array()
  if a.length() < b.length() {
    return false
  }
  let mut i = 0
  while i < b.length() {
    if a[i] != b[i] {
      return false
    }
    i += 1
  }
  true
}

///|
fn ends_with(s : String, suffix : String) -> Bool {
  let a = s.to_array()
  let b = suffix.to_array()
  if a.length() < b.length() {
    return false
  }
  let mut i = 0
  while i < b.length() {
    if a[a.length() - b.length() + i] != b[i] {
      return false
    }
    i += 1
  }
  true
}

///|
fn split_ws(s : String) -> Array[String] {
  let words : Array[String] = []
  let mut current : Array[Char] = []
  for c in s.to_array() {
    if c == ' ' || c == '\t' || c == '\n' || c == '\r' {
      if current.length() > 0 {
        words.push(String::from_array(current))
        current = []
      }
    } else {
      current.push(c)
    }
  }
  if current.length() > 0 {
    words.push(String::from_array(current))
  }
  words
}

///|
fn split_lines(s : String) -> Array[String] {
  let lines : Array[String] = []
  let mut current : Array[Char] = []
  for c in s.to_array() {
    if c == '\n' {
      lines.push(String::from_array(current))
      current = []
    } else {
      current.push(c)
    }
  }
  lines.push(String::from_array(current))
  lines
}

///|
fn contains_str(xs : Array[String], x : String) -> Bool {
  for v in xs {
    if v == x {
      return true
    }
  }
  false
}

///|
fn parse_uint(s : String) -> Int64? {
  let chars = s.to_array()
  if chars.length() == 0 {
    return None
  }
  let mut value : Int64 = 0
  for c in chars {
    if c < '0' || c > '9' {
      return None
    }
    let digit = (c.to_int() - '0'.to_int()).to_int64()
    if value > (9223372036854775807L - digit) / 10 {
      return None
    }
    value = value * 10 + digit
  }
  Some(value)
}

// ---------- parsing ----------

///|
/// Infer the unit kind from a file name: "sshd.service" -> "service".
/// Returns "" when there is no known suffix.
pub fn kind_of(name : String) -> String {
  let kinds = [
    "service", "timer", "socket", "target", "mount", "automount", "path",
    "slice", "scope", "device", "swap", "nspawn",
  ]
  for k in kinds {
    if ends_with(name, "." + k) {
      return k
    }
  }
  ""
}

///|
/// Parse unit file text. `name` is the unit file name (used for the
/// kind and specifier expansion); pass "" when unknown.
///
/// Syntax follows systemd.unit(5): `[Section]` headers, `Key=Value`
/// assignments, `#`/`;` comments, backslash line continuation.
/// Duplicate sections and repeated keys are preserved in order.
pub fn parse(name : String, text : String) -> Result[UnitFile, String] {
  let text = if starts_with(text, "\u{FEFF}") {
    let chars = text.to_array()
    let kept : Array[Char] = []
    let mut k = 1
    while k < chars.length() {
      kept.push(chars[k])
      k += 1
    }
    String::from_array(kept)
  } else {
    text
  }
  let entries : Array[Entry] = []
  let mut section = ""
  let raw_lines = split_lines(text)
  let mut i = 0
  while i < raw_lines.length() {
    let start_line = i + 1
    let mut line = trim(raw_lines[i])
    // Line continuation: a trailing backslash joins the next line.
    // Collect parts and join once; repeated concatenation is O(n^2)
    // on long continuation chains.
    if ends_with(line, "\\") && i + 1 < raw_lines.length() {
      let parts : Array[String] = []
      while ends_with(line, "\\") && i + 1 < raw_lines.length() {
        let chars = line.to_array()
        let kept : Array[Char] = []
        let mut j = 0
        while j < chars.length() - 1 {
          kept.push(chars[j])
          j += 1
        }
        parts.push(trim(String::from_array(kept)))
        i += 1
        line = trim(raw_lines[i])
      }
      parts.push(line)
      line = parts.join(" ")
    }
    i += 1
    if line.length() == 0 {
      continue
    }
    let first = line.to_array()[0]
    if first == '#' || first == ';' {
      continue
    }
    if first == '[' {
      if !ends_with(line, "]") || line.length() < 3 {
        return Err(
          "line " + start_line.to_string() + ": malformed section header",
        )
      }
      let chars = line.to_array()
      let inner : Array[Char] = []
      let mut j = 1
      while j < chars.length() - 1 {
        inner.push(chars[j])
        j += 1
      }
      section = trim(String::from_array(inner))
      if section.length() == 0 {
        return Err("line " + start_line.to_string() + ": empty section name")
      }
      continue
    }
    // Key=Value
    let chars = line.to_array()
    let mut eq = -1
    let mut j = 0
    while j < chars.length() {
      if chars[j] == '=' {
        eq = j
        j = chars.length()
      } else {
        j += 1
      }
    }
    if eq <= 0 {
      return Err(
        "line " +
        start_line.to_string() +
        ": expected Key=Value, got \"" +
        line +
        "\"",
      )
    }
    if section.length() == 0 {
      return Err(
        "line " + start_line.to_string() + ": assignment outside any section",
      )
    }
    let key_chars : Array[Char] = []
    let mut a = 0
    while a < eq {
      key_chars.push(chars[a])
      a += 1
    }
    let val_chars : Array[Char] = []
    let mut b = eq + 1
    while b < chars.length() {
      val_chars.push(chars[b])
      b += 1
    }
    let key = trim(String::from_array(key_chars))
    if key.length() == 0 || split_ws(key).length() != 1 {
      return Err("line " + start_line.to_string() + ": invalid key \"" + key + "\"")
    }
    entries.push({
      section,
      key,
      value: trim(String::from_array(val_chars)),
      line: start_line,
    })
  }
  Ok({ kind: kind_of(name), name, entries })
}

// ---------- structured access ----------

///|
/// Section names in first-appearance order.
pub fn UnitFile::sections(self : UnitFile) -> Array[String] {
  let out : Array[String] = []
  for e in self.entries {
    if !contains_str(out, e.section) {
      out.push(e.section)
    }
  }
  out
}

///|
/// Keys present in a section, in first-appearance order.
pub fn UnitFile::keys(self : UnitFile, section : String) -> Array[String] {
  let out : Array[String] = []
  for e in self.entries {
    if e.section == section && !contains_str(out, e.key) {
      out.push(e.key)
    }
  }
  out
}

///|
/// Scalar lookup: the last assignment wins, as in systemd.
pub fn UnitFile::get(self : UnitFile, section : String, key : String) -> String? {
  let mut found : String? = None
  for e in self.entries {
    if e.section == section && e.key == key {
      found = Some(e.value)
    }
  }
  found
}

///|
/// Every raw value assigned to a key, in order.
pub fn UnitFile::get_all(
  self : UnitFile,
  section : String,
  key : String,
) -> Array[String] {
  let out : Array[String] = []
  for e in self.entries {
    if e.section == section && e.key == key {
      out.push(e.value)
    }
  }
  out
}

///|
/// List lookup with systemd accumulation semantics: whitespace
/// separated values from every assignment accumulate, and an empty
/// assignment (`Key=`) resets the list.
pub fn UnitFile::get_list(
  self : UnitFile,
  section : String,
  key : String,
) -> Array[String] {
  let mut out : Array[String] = []
  for e in self.entries {
    if e.section == section && e.key == key {
      if e.value.length() == 0 {
        out = []
      } else {
        for w in split_ws(e.value) {
          out.push(w)
        }
      }
    }
  }
  out
}

///|
/// Boolean lookup accepting systemd's yes/no/true/false/on/off/1/0.
pub fn UnitFile::get_bool(
  self : UnitFile,
  section : String,
  key : String,
) -> Bool? {
  match self.get(section, key) {
    None => None
    Some(v) => parse_bool(v)
  }
}

///|
pub fn parse_bool(v : String) -> Bool? {
  match v {
    "yes" | "y" | "true" | "t" | "on" | "1" => Some(true)
    "no" | "n" | "false" | "f" | "off" | "0" => Some(false)
    _ => None
  }
}

// Convenience accessors for the most common settings.

///|
pub fn UnitFile::description(self : UnitFile) -> String? {
  self.get("Unit", "Description")
}

///|
pub fn UnitFile::after(self : UnitFile) -> Array[String] {
  self.get_list("Unit", "After")
}

///|
pub fn UnitFile::requires(self : UnitFile) -> Array[String] {
  self.get_list("Unit", "Requires")
}

///|
pub fn UnitFile::wants(self : UnitFile) -> Array[String] {
  self.get_list("Unit", "Wants")
}

///|
pub fn UnitFile::exec_start(self : UnitFile) -> String? {
  self.get("Service", "ExecStart")
}

///|
pub fn UnitFile::restart(self : UnitFile) -> String? {
  self.get("Service", "Restart")
}

///|
pub fn UnitFile::wanted_by(self : UnitFile) -> Array[String] {
  self.get_list("Install", "WantedBy")
}

///|
/// Environment assignments as (name, value) pairs. Handles simple
/// double-quoted values; an empty `Environment=` resets the list.
pub fn UnitFile::environment(self : UnitFile) -> Array[(String, String)] {
  let mut out : Array[(String, String)] = []
  for raw in self.get_all("Service", "Environment") {
    if raw.length() == 0 {
      out = []
      continue
    }
    for token0 in split_env_tokens(raw) {
      // Both Environment="A=hello world" and Environment=A='hello
      // world' occur in the wild; unwrap a fully quoted token first.
      let token = unquote(token0)
      let chars = token.to_array()
      let mut eq = -1
      let mut j = 0
      while j < chars.length() {
        if chars[j] == '=' {
          eq = j
          j = chars.length()
        } else {
          j += 1
        }
      }
      if eq > 0 {
        let k : Array[Char] = []
        let mut a = 0
        while a < eq {
          k.push(chars[a])
          a += 1
        }
        let v : Array[Char] = []
        let mut b = eq + 1
        while b < chars.length() {
          v.push(chars[b])
          b += 1
        }
        out.push((String::from_array(k), unquote(String::from_array(v))))
      }
    }
  }
  out
}

///|
fn split_env_tokens(s : String) -> Array[String] {
  let out : Array[String] = []
  let mut current : Array[Char] = []
  let mut quote : Char = '\u{0}'
  let chars = s.to_array()
  let mut i = 0
  while i < chars.length() {
    let c = chars[i]
    if quote == '"' && c == '\\' && i + 1 < chars.length() {
      current.push(c)
      current.push(chars[i + 1])
      i += 2
      continue
    }
    if quote == '\u{0}' && (c == '"' || c == '\'') {
      quote = c
      current.push(c)
    } else if quote != '\u{0}' && c == quote {
      quote = '\u{0}'
      current.push(c)
    } else if (c == ' ' || c == '\t') && quote == '\u{0}' {
      if current.length() > 0 {
        out.push(String::from_array(current))
        current = []
      }
    } else {
      current.push(c)
    }
    i += 1
  }
  if current.length() > 0 {
    out.push(String::from_array(current))
  }
  out
}

///|
fn unquote(s : String) -> String {
  let chars = s.to_array()
  if chars.length() >= 2 &&
    (chars[0] == '"' || chars[0] == '\'') &&
    chars[chars.length() - 1] == chars[0] {
    let inner : Array[Char] = []
    let mut i = 1
    while i < chars.length() - 1 {
      if chars[0] == '"' && chars[i] == '\\' && i + 1 < chars.length() - 1 {
        inner.push(chars[i + 1])
        i += 2
      } else {
        inner.push(chars[i])
        i += 1
      }
    }
    String::from_array(inner)
  } else {
    s
  }
}

// ---------- building / merging / rendering ----------

///|
/// An empty unit of the given kind, for programmatic generation.
pub fn new_unit(name : String) -> UnitFile {
  { kind: kind_of(name), name, entries: [] }
}

///|
/// Append an assignment (list keys accumulate; scalar keys shadow).
pub fn UnitFile::add(
  self : UnitFile,
  section : String,
  key : String,
  value : String,
) -> UnitFile {
  let entries = self.entries.copy()
  entries.push({ section, key, value, line: 0 })
  { kind: self.kind, name: self.name, entries }
}

///|
/// Merge a drop-in dropin over a base unit, systemd-style:
/// entries concatenate, so scalar last-wins and list accumulation
/// (including empty-assignment resets) fall out of the accessors.
pub fn merge(base : UnitFile, dropin : UnitFile) -> UnitFile {
  let entries = base.entries.copy()
  for e in dropin.entries {
    entries.push(e)
  }
  { kind: base.kind, name: base.name, entries }
}

///|
/// Serialize back to unit file text, grouped by section in
/// first-appearance order, entries in original order.
pub fn UnitFile::render(self : UnitFile) -> String {
  let parts : Array[String] = []
  let mut first_section = true
  for section in self.sections() {
    if !first_section {
      parts.push("\n")
    }
    first_section = false
    parts.push("[" + section + "]\n")
    for e in self.entries {
      if e.section == section {
        parts.push(e.key + "=" + e.value + "\n")
      }
    }
  }
  parts.join("")
}

///|
/// Expand the common systemd specifiers in a value: %n (full unit
/// name), %N (name without suffix), %p (prefix before "@", or the
/// name without suffix), %i/%I (template instance, "" for plain
/// units), %% (literal percent). Unknown specifiers are left
/// untouched, as is a trailing lone "%".
pub fn UnitFile::expand_specifiers(self : UnitFile, value : String) -> String {
  // Basename, in case a path was passed as the unit name.
  let mut name = self.name
  let name_chars = name.to_array()
  let mut slash = -1
  let mut s_i = 0
  while s_i < name_chars.length() {
    if name_chars[s_i] == '/' {
      slash = s_i
    }
    s_i += 1
  }
  if slash >= 0 {
    let kept : Array[Char] = []
    let mut k = slash + 1
    while k < name_chars.length() {
      kept.push(name_chars[k])
      k += 1
    }
    name = String::from_array(kept)
  }
  let mut base = name
  if self.kind.length() > 0 && ends_with(base, "." + self.kind) {
    let chars = base.to_array()
    let kept : Array[Char] = []
    let mut i = 0
    while i < chars.length() - self.kind.length() - 1 {
      kept.push(chars[i])
      i += 1
    }
    base = String::from_array(kept)
  }
  // Template units look like prefix@instance.suffix.
  let mut prefix = base
  let mut instance = ""
  let base_chars = base.to_array()
  let mut at = -1
  let mut a_i = 0
  while a_i < base_chars.length() {
    if base_chars[a_i] == '@' {
      at = a_i
      a_i = base_chars.length()
    } else {
      a_i += 1
    }
  }
  if at >= 0 {
    let pre : Array[Char] = []
    let mut i = 0
    while i < at {
      pre.push(base_chars[i])
      i += 1
    }
    prefix = String::from_array(pre)
    let inst : Array[Char] = []
    let mut j = at + 1
    while j < base_chars.length() {
      inst.push(base_chars[j])
      j += 1
    }
    instance = String::from_array(inst)
  }
  let chars = value.to_array()
  let out : Array[Char] = []
  let mut i = 0
  while i < chars.length() {
    if chars[i] == '%' && i + 1 < chars.length() {
      let spec = chars[i + 1]
      let replacement : String? = match spec {
        'n' => Some(name)
        'N' => Some(base)
        'p' | 'P' => Some(prefix)
        'i' | 'I' => Some(instance)
        '%' => Some("%")
        _ => None
      }
      match replacement {
        Some(r) => {
          for c in r.to_array() {
            out.push(c)
          }
          i += 2
          continue
        }
        None => ()
      }
    }
    out.push(chars[i])
    i += 1
  }
  String::from_array(out)
}

// ---------- time spans (systemd.time) ----------

///|
/// Parse a systemd time span ("1h 30min", "2d", "500ms", "90" =
/// seconds, "infinity") into milliseconds. Returns -1 for infinity.
pub fn parse_timespan(s : String) -> Result[Int64, String] {
  let t = trim(s)
  if t == "infinity" {
    return Ok(-1)
  }
  if t.length() == 0 {
    return Err("empty time span")
  }
  // Bare number means seconds.
  match parse_uint(t) {
    Some(v) =>
      if v > 9223372036854775807L / 1000 {
        return Err("time span too large \"" + s + "\"")
      } else {
        return Ok(v * 1000)
      }
    None => ()
  }
  let chars = t.to_array()
  let mut total : Int64 = 0
  let mut i = 0
  let mut any = false
  while i < chars.length() {
    while i < chars.length() && (chars[i] == ' ' || chars[i] == '\t') {
      i += 1
    }
    if i >= chars.length() {
      break
    }
    let mut num : Int64 = 0
    let mut digits = 0
    while i < chars.length() && chars[i] >= '0' && chars[i] <= '9' {
      let digit = (chars[i].to_int() - '0'.to_int()).to_int64()
      if num > (9223372036854775807L - digit) / 10 {
        return Err("time span too large \"" + s + "\"")
      }
      num = num * 10 + digit
      digits += 1
      i += 1
    }
    if digits == 0 {
      return Err("invalid time span \"" + s + "\"")
    }
    // Optional fractional part, e.g. 1.5h
    let mut frac_ms : Int64 = 0
    let mut has_frac = false
    if i < chars.length() && chars[i] == '.' {
      has_frac = true
      i += 1
      let mut scale : Int64 = 100
      let mut frac_digits = 0
      while i < chars.length() && chars[i] >= '0' && chars[i] <= '9' {
        if scale >= 1 {
          frac_ms += (chars[i].to_int() - '0'.to_int()).to_int64() * scale
          scale = scale / 10
        }
        frac_digits += 1
        i += 1
      }
      if frac_digits == 0 {
        return Err("invalid time span \"" + s + "\"")
      }
    }
    while i < chars.length() && (chars[i] == ' ' || chars[i] == '\t') {
      i += 1
    }
    let unit_chars : Array[Char] = []
    while i < chars.length() &&
      ((chars[i] >= 'a' && chars[i] <= 'z') ||
        (chars[i] >= 'A' && chars[i] <= 'Z')) {
      unit_chars.push(chars[i])
      i += 1
    }
    let unit = String::from_array(unit_chars)
    let factor : Int64 = match unit {
      "us" | "usec" => 0
      "ms" | "msec" => 1
      "s" | "sec" | "second" | "seconds" => 1000
      "min" | "minute" | "minutes" => 60000
      "h" | "hr" | "hour" | "hours" => 3600000
      "d" | "day" | "days" => 86400000
      "w" | "week" | "weeks" => 604800000
      "M" | "month" | "months" => 2592000000
      "y" | "year" | "years" => 31536000000
      "" => 1000
      _ => return Err("unknown time unit \"" + unit + "\" in \"" + s + "\"")
    }
    let addend = if unit == "us" || unit == "usec" {
      // Sub-millisecond precision is truncated.
      num / 1000
    } else {
      if factor > 0 && num > 9223372036854775807L / factor {
        return Err("time span too large \"" + s + "\"")
      }
      let mut a = num * factor
      if has_frac {
        a += frac_ms * factor / 1000
      }
      a
    }
    if total > 9223372036854775807L - addend {
      return Err("time span too large \"" + s + "\"")
    }
    total += addend
    any = true
  }
  if !any {
    return Err("invalid time span \"" + s + "\"")
  }
  Ok(total)
}

///|
/// Format milliseconds as a compact systemd time span, e.g. 5400000
/// -> "1h 30min". -1 formats as "infinity".
pub fn format_timespan(ms : Int64) -> String {
  if ms < 0 {
    return "infinity"
  }
  if ms == 0 {
    return "0"
  }
  let units : Array[(Int64, String)] = [
    (604800000, "w"), (86400000, "d"), (3600000, "h"), (60000, "min"),
    (1000, "s"), (1, "ms"),
  ]
  let mut rest = ms
  let mut out = ""
  for (factor, label) in units {
    if rest >= factor {
      let n = rest / factor
      rest = rest % factor
      if out.length() > 0 {
        out += " "
      }
      out += n.to_string() + label
    }
  }
  out
}
