///|
/// Merge a drop-in override over a base unit, expand specifiers,
/// and parse Environment= assignments.
fn main {
  let base = @moonbit-systemd.parse(
    "wg-quick@wg0.service",
    "[Unit]\nDescription=WireGuard tunnel\nAfter=network.target\n\n" +
    "[Service]\nType=oneshot\nExecStart=/usr/bin/wg-quick up %i\n" +
    "Environment=IFACE=%i MODE=\"fast lane\"\n\n" +
    "[Install]\nWantedBy=multi-user.target\n",
  ).unwrap()
  // A drop-in in wg-quick@.service.d/override.conf: empty ExecStart=
  // resets the list before the replacement is added (systemd semantics),
  // and scalar RestartSec is last-wins.
  let dropin = @moonbit-systemd.parse(
    "override.conf",
    "[Service]\nExecStart=\nExecStart=/usr/bin/wg-quick up %i --verbose\n" +
    "RestartSec=10s\n",
  ).unwrap()
  let merged = @moonbit-systemd.merge(base, dropin)
  println("unit: " + merged.expand_specifiers("%n"))
  println("instance: " + merged.expand_specifiers("%i"))
  println("exec: " + merged.expand_specifiers(merged.exec_start().unwrap()))
  for (k, v) in merged.environment() {
    println("env " + k + "=" + merged.expand_specifiers(v))
  }
  println(
    "restart delay: " +
    @moonbit-systemd.format_timespan(
      @moonbit-systemd.parse_timespan(
        merged.get("Service", "RestartSec").unwrap(),
      ).unwrap(),
    ),
  )
  println("valid: " + merged.is_valid().to_string())
}
