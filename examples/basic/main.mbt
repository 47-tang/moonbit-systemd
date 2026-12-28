///|
/// Parse a service unit and read structured values.
fn main {
  let text =
    #|[Unit]
    #|Description=Demo App
    #|After=network.target postgresql.service
    #|
    #|[Service]
    #|User=demo
    #|Environment=PORT=8080
    #|ExecStart=/opt/demo/bin/app --port 8080
    #|Restart=on-failure
    #|RestartSec=5s
    #|
    #|[Install]
    #|WantedBy=multi-user.target
  let unit = @moonbit-systemd.parse("demo.service", text).unwrap()
  println("kind: " + unit.kind)
  println("description: " + unit.description().unwrap())
  println("after: " + unit.after().join(", "))
  println("exec: " + unit.exec_start().unwrap())
  println(
    "restart delay: " +
    @moonbit-systemd.format_timespan(
      @moonbit-systemd.parse_timespan(unit.get("Service", "RestartSec").unwrap()).unwrap(),
    ),
  )
  println("valid: " + unit.is_valid().to_string())
}
