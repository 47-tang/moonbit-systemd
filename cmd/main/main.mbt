///|
/// Demo entry point: parse, validate and re-render a sample unit.
fn main {
  let text =
    #|[Unit]
    #|Description=WireGuard tunnel
    #|After=network-online.target
    #|
    #|[Service]
    #|Type=oneshot
    #|RemainAfterExit=true
    #|ExecStart=/usr/bin/wg-quick up wg0
    #|ExecStop=/usr/bin/wg-quick down wg0
    #|
    #|[Install]
    #|WantedBy=multi-user.target
  let unit = @moonbit-systemd.parse("wg-quick@wg0.service", text).unwrap()
  println(unit.description().unwrap() + " (" + unit.kind + ")")
  println("valid: " + unit.is_valid().to_string())
  println(unit.render())
}
