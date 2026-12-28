///|
/// Realistic unit files modelled on widely shipped distro units
/// (docker, nginx, sshd, postgresql template, fstrim timer, docker
/// socket, a hardened service). They must parse and validate with
/// zero diagnostics: false positives here are bugs.

///|
fn assert_clean(name : String, text : String) -> (UnitFile, String) {
  let u = parse(name, text).unwrap()
  let diags = u.validate()
  let mut msg = ""
  for d in diags {
    msg += "[" + d.severity + "] " + d.section + "." + d.key + ": " +
      d.message + "; "
  }
  (u, msg)
}

///|
test "sample: docker.service" {
  let (u, diag_msg1) = assert_clean(
    "docker.service",
    "[Unit]\nDescription=Docker Application Container Engine\nDocumentation=https://docs.docker.com\nAfter=network-online.target nss-lookup.target docker.socket firewalld.service containerd.service time-set.target\nWants=network-online.target containerd.service\nRequires=docker.socket\nStartLimitBurst=3\nStartLimitIntervalSec=60\n\n[Service]\nType=notify\nExecStart=/usr/bin/dockerd -H fd:// --containerd=/run/containerd/containerd.sock\nExecReload=/bin/kill -s HUP $MAINPID\nTimeoutStartSec=0\nRestartSec=2\nRestart=always\nLimitNPROC=infinity\nLimitCORE=infinity\nTasksMax=infinity\nDelegate=yes\nKillMode=process\n\n[Install]\nWantedBy=multi-user.target\n",
  )
  assert_eq(diag_msg1, "")
  assert_eq(u.restart(), Some("always"))
  assert_eq(u.wanted_by(), ["multi-user.target"])
}

///|
test "sample: nginx.service" {
  let (u, diag_msg2) = assert_clean(
    "nginx.service",
    "[Unit]\nDescription=A high performance web server and a reverse proxy server\nDocumentation=man:nginx(8)\nAfter=network-online.target remote-fs.target nss-lookup.target\nWants=network-online.target\n\n[Service]\nType=forking\nPIDFile=/run/nginx.pid\nExecStartPre=/usr/sbin/nginx -t -q -g 'daemon on; master_process on;'\nExecStart=/usr/sbin/nginx -g 'daemon on; master_process on;'\nExecReload=/usr/sbin/nginx -g 'daemon on; master_process on;' -s reload\nExecStop=/bin/kill -s QUIT $MAINPID\nTimeoutStopSec=5\nKillMode=mixed\nPrivateTmp=true\n\n[Install]\nWantedBy=multi-user.target\n",
  )
  assert_eq(diag_msg2, "")
  assert_eq(u.get("Service", "Type"), Some("forking"))
}

///|
test "sample: ssh.service" {
  let (u, diag_msg3) = assert_clean(
    "ssh.service",
    "[Unit]\nDescription=OpenBSD Secure Shell server\nDocumentation=man:sshd(8) man:sshd_config(5)\nAfter=network.target auditd.service\nConditionPathExists=!/etc/ssh/sshd_not_to_be_run\n\n[Service]\nEnvironmentFile=-/etc/default/ssh\nExecStartPre=/usr/sbin/sshd -t\nExecStart=/usr/sbin/sshd -D $SSHD_OPTS\nExecReload=/usr/sbin/sshd -t\nExecReload=/bin/kill -HUP $MAINPID\nKillMode=process\nRestart=on-failure\nRestartPreventExitStatus=255\nType=notify\nRuntimeDirectory=sshd\nRuntimeDirectoryMode=0755\n\n[Install]\nWantedBy=multi-user.target\nAlias=sshd.service\n",
  )
  assert_eq(diag_msg3, "")
  assert_eq(u.get_bool("Service", "PrivateTmp"), None)
}

///|
test "sample: postgresql template instance" {
  let (u, diag_msg4) = assert_clean(
    "postgresql@16-main.service",
    "[Unit]\nDescription=PostgreSQL Cluster %I\nDocumentation=man:pg_wrapper(1)\nAfter=network.target\nRequiresMountsFor=/etc/postgresql/%I\nConditionPathExists=/etc/postgresql/%I/postgresql.conf\n\n[Service]\nType=notify\nUser=postgres\nExecStart=/usr/bin/pg_ctlcluster --skip-systemctl-redirect %i start\nExecReload=/usr/bin/pg_ctlcluster --skip-systemctl-redirect %i reload\nKillMode=mixed\nKillSignal=SIGINT\nTimeoutSec=0\n\n[Install]\nWantedBy=multi-user.target\n",
  )
  assert_eq(diag_msg4, "")
  assert_eq(u.expand_specifiers("%i"), "16-main")
  assert_eq(u.expand_specifiers("%p"), "postgresql")
}

///|
test "sample: fstrim.timer and logrotate.timer" {
  let (_, diag_msg5) = assert_clean(
    "fstrim.timer",
    "[Unit]\nDescription=Discard unused filesystem blocks once a week\nConditionVirtualization=!container\nDocumentation=man:fstrim\n\n[Timer]\nOnCalendar=weekly\nAccuracySec=1h\nPersistent=true\nRandomizedDelaySec=100min\n\n[Install]\nWantedBy=timers.target\n",
  )
  assert_eq(diag_msg5, "")
  let (_, diag_msg6) = assert_clean(
    "logrotate.timer",
    "[Unit]\nDescription=Daily rotation of log files\nDocumentation=man:logrotate(8) man:logrotate.conf(5)\n\n[Timer]\nOnCalendar=daily\nAccuracySec=12h\nPersistent=true\n\n[Install]\nWantedBy=timers.target\n",
  )
  assert_eq(diag_msg6, "")
}

///|
test "sample: docker.socket" {
  let (u, diag_msg7) = assert_clean(
    "docker.socket",
    "[Unit]\nDescription=Docker Socket for the API\n\n[Socket]\nListenStream=/run/docker.sock\nSocketMode=0660\nSocketUser=root\nSocketGroup=docker\n\n[Install]\nWantedBy=sockets.target\n",
  )
  assert_eq(diag_msg7, "")
  assert_eq(u.kind, "socket")
}

///|
test "sample: hardened service with sandbox options" {
  let (_, diag_msg8) = assert_clean(
    "hardened.service",
    "[Unit]\nDescription=Hardened demo\nAfter=network.target\n\n[Service]\nType=simple\nUser=demo\nGroup=demo\nSupplementaryGroups=wheel\nWorkingDirectory=/opt/demo\nEnvironment=PORT=8080\nExecStart=/opt/demo/bin/app\nRestart=on-failure\nRestartSec=5s\nNoNewPrivileges=true\nPrivateTmp=true\nPrivateDevices=true\nProtectSystem=strict\nProtectHome=true\nProtectKernelTunables=true\nProtectKernelModules=true\nProtectControlGroups=true\nRestrictAddressFamilies=AF_INET AF_INET6 AF_UNIX\nRestrictNamespaces=true\nSystemCallFilter=@system-service\nLockPersonality=true\nMemoryDenyWriteExecute=true\nCapabilityBoundingSet=\nAmbientCapabilities=\nReadWritePaths=/var/lib/demo\nStateDirectory=demo\nLimitNOFILE=65536\nMemoryMax=512M\nCPUQuota=50%\nTasksMax=128\n\n[Install]\nWantedBy=multi-user.target\n",
  )
  assert_eq(diag_msg8, "")
}

///|
test "sample: mount and swap units" {
  let (_, diag_msg9) = assert_clean(
    "data.mount",
    "[Unit]\nDescription=Data mount\nAfter=network.target\n\n[Mount]\nWhat=/dev/sdb1\nWhere=/data\nType=ext4\nOptions=defaults,noatime\nTimeoutSec=30s\n\n[Install]\nWantedBy=multi-user.target\n",
  )
  assert_eq(diag_msg9, "")
  let (_, diag_msg10) = assert_clean(
    "swapfile.swap",
    "[Unit]\nDescription=Swap file\n\n[Swap]\nWhat=/swapfile\nPriority=10\nTimeoutSec=30s\n\n[Install]\nWantedBy=multi-user.target\n",
  )
  assert_eq(diag_msg10, "")
}
