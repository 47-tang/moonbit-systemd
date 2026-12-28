///|
/// Validate a broken timer and generate a fixed unit programmatically.
fn main {
  let broken = @moonbit-systemd.parse(
    "backup.timer",
    "[Unit]\nDescription=Backup\n[Timer]\nPersistent=maybe\nBogus=1\n",
  ).unwrap()
  println("diagnostics for broken timer:")
  for d in broken.validate() {
    println(
      "  [" + d.severity + "] " + d.section + "." + d.key + ": " + d.message,
    )
  }
  let fixed = @moonbit-systemd.new_unit("backup.timer")
    .add("Unit", "Description", "Daily backup")
    .add("Timer", "OnCalendar", "daily")
    .add("Timer", "Persistent", "true")
    .add("Install", "WantedBy", "timers.target")
  println("\ngenerated unit (valid: " + fixed.is_valid().to_string() + "):")
  println(fixed.render())
}
