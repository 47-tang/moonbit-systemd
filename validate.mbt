///|
/// Static validation for parsed units: unknown keys, required
/// settings per unit kind, and value-format checks (enums, booleans,
/// time spans, ports, absolute paths).

///|
fn known_keys(section : String) -> Array[String] {
  match section {
    "Unit" =>
      [
        "Description", "Documentation", "After", "Before", "Requires",
        "Wants", "Requisite", "BindsTo", "PartOf", "Conflicts", "OnFailure",
        "OnSuccess", "PropagatesTo", "RequiresMountsFor", "DefaultDependencies",
        "IgnoreOnIsolate", "StopWhenUnneeded", "RefuseManualStart",
        "RefuseManualStop", "AllowIsolate", "ConditionPathExists",
        "ConditionPathIsDirectory", "ConditionArchitecture", "ConditionOSRelease",
        "ConditionVirtualization", "ConditionHost", "ConditionUser",
        "AssertPathExists", "StartLimitIntervalSec", "StartLimitBurst",
        "StartLimitAction", "FailureAction", "SuccessAction", "JobTimeoutSec",
        "CollectMode", "SourcePath", "PropagatesReloadTo",
        "ReloadPropagatesTo", "JoinsNamespaceOf", "OnFailureJobMode",
        "OnSuccessJobMode", "FailureActionExitStatus",
        "SuccessActionExitStatus", "StartLimitInterval", "JobRunningTimeoutSec",
        "JobTimeoutAction", "JobTimeoutRebootArgument", "StopPropagatedFrom",
        "PropagatesStopTo", "Upholds", "WantedBy", "RequiredBy",
      ]
    "Service" =>
      [
        "Type", "ExecStart", "ExecStartPre", "ExecStartPost", "ExecReload",
        "ExecStop", "ExecStopPost", "ExecCondition", "Restart", "RestartSec",
        "RestartSteps", "RestartMaxDelaySec", "TimeoutStartSec",
        "TimeoutStopSec", "TimeoutSec", "TimeoutAbortSec", "RuntimeMaxSec",
        "WatchdogSec", "User", "Group", "DynamicUser", "WorkingDirectory",
        "RootDirectory", "Environment", "EnvironmentFile", "PassEnvironment",
        "UnsetEnvironment", "StandardInput", "StandardOutput", "StandardError",
        "SyslogIdentifier", "PIDFile", "BusName", "RemainAfterExit",
        "GuessMainPID", "NotifyAccess", "KillMode", "KillSignal",
        "SendSIGKILL", "SuccessExitStatus", "RestartPreventExitStatus",
        "RestartForceExitStatus", "LimitNOFILE", "LimitNPROC", "MemoryMax",
        "MemoryHigh", "CPUQuota", "TasksMax", "PrivateTmp", "PrivateDevices",
        "ProtectSystem", "ProtectHome", "NoNewPrivileges", "CapabilityBoundingSet",
        "AmbientCapabilities", "ReadWritePaths", "ReadOnlyPaths",
        "InaccessiblePaths", "StateDirectory", "CacheDirectory", "LogsDirectory",
        "ConfigurationDirectory", "RuntimeDirectory", "UMask", "Nice",
        "OOMScoreAdjust", "Delegate", "Slice", "Sockets", "FileDescriptorStoreMax",
        "USBFunctionDescriptors", "USBFunctionStrings", "PermissionsStartOnly",
        "RootDirectoryStartOnly", "NonBlocking", "OpenFile",
        "LimitCORE", "LimitAS", "LimitRSS", "LimitDATA", "LimitSTACK",
        "LimitFSIZE", "LimitCPU", "LimitNICE", "LimitRTPRIO", "LimitRTTIME",
        "LimitSIGPENDING", "LimitMSGQUEUE", "LimitLOCKS", "LimitMEMLOCK",
        "StartLimitInterval", "StartLimitIntervalSec", "StartLimitBurst",
        "ProtectKernelTunables", "ProtectKernelModules",
        "ProtectKernelLogs", "ProtectControlGroups", "ProtectClock",
        "ProtectHostname", "ProtectProc", "ProcSubset", "PrivateUsers",
        "PrivateNetwork", "PrivateMounts", "RemoveIPC", "SupplementaryGroups",
        "RestrictAddressFamilies", "RestrictNamespaces",
        "RestrictRealtime", "RestrictSUIDSGID", "SystemCallFilter",
        "SystemCallArchitectures", "SystemCallErrorNumber",
        "LockPersonality", "MemoryDenyWriteExecute", "DeviceAllow",
        "DevicePolicy", "BindPaths", "BindReadOnlyPaths", "MountAPIVFS",
        "TemporaryFileSystem", "RootImage", "RootHash", "ExtensionDirectories",
        "IOSchedulingClass", "IOSchedulingPriority", "CPUSchedulingPolicy",
        "CPUSchedulingPriority", "CPUAffinity", "NUMAPolicy", "NUMAMask",
        "IOWeight", "CPUWeight", "MemorySwapMax", "MemoryZSwapMax",
        "AllowedCPUs", "AllowedMemoryNodes", "EnvironmentFile",
        "ExecSearchPath", "KeyringMode", "ProtectSystem", "UMask",
        "LogLevelMax", "LogRateLimitIntervalSec", "LogRateLimitBurst",
        "LogFilterPatterns", "LogExtraFields", "LogNamespace",
        "StandardInputText", "StandardInputData", "TTYPath", "TTYReset",
        "TTYVHangup", "TTYVTDisallocate", "IgnoreSIGPIPE", "SendSIGHUP",
        "FinalKillSignal", "WatchdogSignal", "RestartKillSignal",
        "RuntimeDirectoryPreserve", "RuntimeDirectoryMode",
        "StateDirectoryMode", "CacheDirectoryMode", "LogsDirectoryMode",
        "ConfigurationDirectoryMode", "LoadCredential",
        "LoadCredentialEncrypted", "SetCredential", "ImportCredential",
        "BindLogSockets", "NetworkNamespacePath", "IPIngressFilterPath",
        "IPEgressFilterPath", "IPAccounting", "IPAddressAllow",
        "IPAddressDeny", "SocketBindAllow", "SocketBindDeny",
        "SmackProcessLabel", "SELinuxContext", "AppArmorProfile",
        "Personality", "SyslogFacility", "SyslogLevel", "SyslogLevelPrefix",
        "MessageQueueMaxMessages", "PAMName", "Slice", "DelegateControllers",
        "DisableControllers", "ManagedOOMSwap", "ManagedOOMMemoryPressure",
        "ManagedOOMPreference", "OOMPolicy", "SurviveFinalKillSignal",
      ]
    "Timer" =>
      [
        "OnActiveSec", "OnBootSec", "OnStartupSec", "OnUnitActiveSec",
        "OnUnitInactiveSec", "OnCalendar", "AccuracySec", "RandomizedDelaySec",
        "FixedRandomDelay", "OnClockChange", "OnTimezoneChange", "Unit",
        "Persistent", "WakeSystem", "RemainAfterElapse",
        "RandomizedOffsetSec", "DeferReactivation",
      ]
    "Socket" =>
      [
        "ListenStream", "ListenDatagram", "ListenSequentialPacket",
        "ListenFIFO", "ListenSpecial", "ListenNetlink", "ListenMessageQueue",
        "ListenUSBFunction", "SocketProtocol", "BindIPv6Only", "Backlog",
        "BindToDevice", "SocketUser", "SocketGroup", "SocketMode",
        "DirectoryMode", "Accept", "Writable", "MaxConnections",
        "MaxConnectionsPerSource", "KeepAlive", "KeepAliveTimeSec",
        "KeepAliveIntervalSec", "KeepAliveProbes", "NoDelay", "Priority",
        "DeferAcceptSec", "ReceiveBuffer", "SendBuffer", "IPTOS", "IPTTL",
        "Mark", "ReusePort", "SmackLabel", "SMACKLabelIPIn", "SMACKLabelIPOut",
        "SELinuxContextFromNet", "PipeSize", "MessageQueueMaxMessages",
        "MessageQueueMessageSize", "FreeBind", "Transparent", "Broadcast",
        "PassCredentials", "PassSecurity", "TCPCongestion", "ExecStartPre",
        "ExecStartPost", "ExecStopPre", "ExecStopPost", "TimeoutSec", "Service",
        "RemoveOnStop", "Symlinks", "FileDescriptorName", "TriggerLimitIntervalSec",
        "TriggerLimitBurst", "PollLimitIntervalSec", "PollLimitBurst",
        "SocketMode", "DirectoryMode", "Accept", "MaxConnections",
        "KeepAlive", "ListenStream", "ListenDatagram",
      ]
    "Install" =>
      ["WantedBy", "RequiredBy", "Also", "Alias", "DefaultInstance"]
    "Path" =>
      [
        "PathExists", "PathExistsGlob", "PathChanged", "PathModified",
        "DirectoryNotEmpty", "Unit", "MakeDirectory", "DirectoryMode",
        "TriggerLimitIntervalSec", "TriggerLimitBurst",
      ]
    "Mount" =>
      [
        "What", "Where", "Type", "Options", "SloppyOptions", "LazyUnmount",
        "ReadWriteOnly", "ForceUnmount", "DirectoryMode", "TimeoutSec",
      ]
    "Automount" => ["Where", "DirectoryMode", "TimeoutIdleSec"]
    "Slice" =>
      [
        "CPUAccounting", "MemoryAccounting", "TasksAccounting", "IOAccounting",
        "CPUQuota", "MemoryMax", "MemoryHigh", "TasksMax", "Delegate",
      ]
    "Swap" => ["What", "Priority", "Options", "TimeoutSec"]
    "Scope" =>
      [
        "CPUAccounting", "MemoryAccounting", "TasksAccounting",
        "IOAccounting", "CPUQuota", "MemoryMax", "MemoryHigh", "TasksMax",
        "Delegate", "SendSIGHUP", "TimeoutStopSec", "KillMode",
        "KillSignal", "RuntimeMaxSec", "OOMPolicy", "ManagedOOMSwap",
        "ManagedOOMMemoryPressure", "ManagedOOMPreference",
      ]
    _ => []
  }
}

///|
fn is_timespan_key(key : String) -> Bool {
  contains_str(
    [
      "RestartSec", "RestartMaxDelaySec", "TimeoutStartSec", "TimeoutStopSec",
      "TimeoutSec", "TimeoutAbortSec", "RuntimeMaxSec", "WatchdogSec",
      "OnActiveSec", "OnBootSec", "OnStartupSec", "OnUnitActiveSec",
      "OnUnitInactiveSec", "AccuracySec", "RandomizedDelaySec",
      "StartLimitIntervalSec", "JobTimeoutSec", "KeepAliveTimeSec",
      "KeepAliveIntervalSec", "DeferAcceptSec", "TimeoutIdleSec",
      "TriggerLimitIntervalSec", "PollLimitIntervalSec",
    ],
    key,
  )
}

///|
fn is_bool_key(key : String) -> Bool {
  contains_str(
    [
      "DefaultDependencies", "IgnoreOnIsolate", "StopWhenUnneeded",
      "RefuseManualStart", "RefuseManualStop", "AllowIsolate", "DynamicUser",
      "RemainAfterExit", "GuessMainPID", "SendSIGKILL", "PrivateTmp",
      "PrivateDevices", "NoNewPrivileges", "Persistent", "WakeSystem",
      "RemainAfterElapse", "FixedRandomDelay", "OnClockChange",
      "OnTimezoneChange", "Accept", "Writable", "KeepAlive", "NoDelay",
      "ReusePort", "FreeBind", "Transparent", "Broadcast", "PassCredentials",
      "PassSecurity", "RemoveOnStop", "MakeDirectory", "LazyUnmount",
      "ReadWriteOnly", "ForceUnmount", "SloppyOptions", "PermissionsStartOnly",
      "RootDirectoryStartOnly", "NonBlocking", "CPUAccounting",
      "MemoryAccounting", "TasksAccounting", "IOAccounting",
    ],
    key,
  )
}

///|
fn diag(
  severity : String,
  section : String,
  key : String,
  line : Int32,
  message : String,
) -> Diagnostic {
  { severity, section, key, line, message }
}

///|
fn is_all_digits(s : String) -> Bool {
  let chars = s.to_array()
  if chars.length() == 0 {
    return false
  }
  for c in chars {
    if c < '0' || c > '9' {
      return false
    }
  }
  true
}

///|
/// Validate a unit. Returns every finding; an empty array means the
/// unit passed all checks. Unknown sections are reported once.
pub fn UnitFile::validate(self : UnitFile) -> Array[Diagnostic] {
  let out : Array[Diagnostic] = []
  let known_sections = [
    "Unit", "Service", "Timer", "Socket", "Install", "Path", "Mount",
    "Automount", "Slice", "Swap", "Scope",
  ]
  for section in self.sections() {
    if !contains_str(known_sections, section) && !starts_with(section, "X-") {
      out.push(
        diag("warning", section, "", 0, "unknown section [" + section + "]"),
      )
    }
  }
  for e in self.entries {
    let known = known_keys(e.section)
    if known.length() > 0 && !contains_str(known, e.key) &&
      !starts_with(e.key, "X-") && !starts_with(e.key, "Condition") &&
      !starts_with(e.key, "Assert") {
      out.push(
        diag(
          "warning",
          e.section,
          e.key,
          e.line,
          "unknown key " + e.key + " in [" + e.section + "]",
        ),
      )
      continue
    }
    if e.key == "Restart" && e.value.length() > 0 &&
      !contains_str(
        [
          "no", "on-success", "on-failure", "on-abnormal", "on-watchdog",
          "on-abort", "always",
        ],
        e.value,
      ) {
      out.push(
        diag("error", e.section, e.key, e.line, "invalid Restart= value \"" + e.value + "\""),
      )
    }
    if e.key == "Type" && e.section == "Service" && e.value.length() > 0 &&
      !contains_str(
        ["simple", "exec", "forking", "oneshot", "dbus", "notify", "notify-reload", "idle"],
        e.value,
      ) {
      out.push(
        diag("error", e.section, e.key, e.line, "invalid Type= value \"" + e.value + "\""),
      )
    }
    if e.key == "KillMode" && e.value.length() > 0 &&
      !contains_str(["control-group", "mixed", "process", "none"], e.value) {
      out.push(
        diag("error", e.section, e.key, e.line, "invalid KillMode= value \"" + e.value + "\""),
      )
    }
    if is_bool_key(e.key) && e.value.length() > 0 {
      match parse_bool(e.value) {
        None =>
          out.push(
            diag("error", e.section, e.key, e.line, e.key + "= expects a boolean, got \"" + e.value + "\""),
          )
        Some(_) => ()
      }
    }
    if is_timespan_key(e.key) && e.value.length() > 0 {
      match parse_timespan(e.value) {
        Err(msg) =>
          out.push(diag("error", e.section, e.key, e.line, e.key + "=: " + msg))
        Ok(_) => ()
      }
    }
    if (e.key == "ExecStart" || e.key == "ExecReload" || e.key == "ExecStop") &&
      e.value.length() > 0 {
      // First token, ignoring systemd command prefixes - + ! @ :
      let tokens = split_ws(e.value)
      if tokens.length() > 0 {
        let mut cmd = tokens[0]
        let chars = cmd.to_array()
        let mut skip = 0
        while skip < chars.length() &&
          (chars[skip] == '-' || chars[skip] == '+' || chars[skip] == '!' ||
            chars[skip] == '@' || chars[skip] == ':') {
          skip += 1
        }
        if skip > 0 {
          let kept : Array[Char] = []
          let mut i = skip
          while i < chars.length() {
            kept.push(chars[i])
            i += 1
          }
          cmd = String::from_array(kept)
        }
        if !starts_with(cmd, "/") {
          out.push(
            diag(
              "warning",
              e.section,
              e.key,
              e.line,
              e.key + "= command should be an absolute path, got \"" + cmd + "\"",
            ),
          )
        }
      }
    }
    if (e.key == "ListenStream" || e.key == "ListenDatagram") &&
      e.value.length() > 0 {
      match parse_uint(e.value) {
        Some(port) =>
          // Port 0 asks systemd for a dynamically allocated port.
          if port > 65535 {
            out.push(
              diag("error", e.section, e.key, e.line, e.key + "= port out of range: " + e.value),
            )
          }
        None =>
          // All-digit values that overflow are still port attempts;
          // path / address forms contain non-digits and are fine.
          if is_all_digits(e.value) {
            out.push(
              diag("error", e.section, e.key, e.line, e.key + "= port out of range: " + e.value),
            )
          }
      }
    }
    if e.key == "WantedBy" {
      for target in split_ws(e.value) {
        if !ends_with(target, ".target") {
          out.push(
            diag(
              "warning",
              e.section,
              e.key,
              e.line,
              "WantedBy= value \"" + target + "\" does not end in .target",
            ),
          )
        }
      }
    }
  }
  // Required settings per kind.
  if self.kind == "service" {
    match self.get("Service", "ExecStart") {
      None =>
        out.push(diag("error", "Service", "ExecStart", 0, "service has no ExecStart="))
      Some(v) =>
        if v.length() == 0 {
          out.push(diag("error", "Service", "ExecStart", 0, "ExecStart= is empty (reset) with no command"))
        }
    }
    if self.get("Service", "Type") == Some("dbus") &&
      self.get("Service", "BusName") == None {
      out.push(diag("error", "Service", "BusName", 0, "Type=dbus requires BusName="))
    }
  }
  if self.kind == "timer" {
    let triggers = [
      "OnActiveSec", "OnBootSec", "OnStartupSec", "OnUnitActiveSec",
      "OnUnitInactiveSec", "OnCalendar",
    ]
    let mut has_trigger = false
    for t in triggers {
      match self.get("Timer", t) {
        Some(v) => if v.length() > 0 {
          has_trigger = true
        }
        None => ()
      }
    }
    if !has_trigger {
      out.push(diag("error", "Timer", "", 0, "timer has no On* trigger setting"))
    }
  }
  if self.kind == "socket" {
    let listens = [
      "ListenStream", "ListenDatagram", "ListenSequentialPacket", "ListenFIFO",
      "ListenSpecial", "ListenNetlink", "ListenMessageQueue",
    ]
    let mut has_listen = false
    for t in listens {
      // Listen* accumulate; an empty assignment resets the list.
      if self.get_list("Socket", t).length() > 0 {
        has_listen = true
      }
    }
    if !has_listen {
      out.push(diag("error", "Socket", "", 0, "socket has no Listen* setting"))
    }
  }
  if self.kind == "mount" {
    if self.get("Mount", "What") == None {
      out.push(diag("error", "Mount", "What", 0, "mount has no What="))
    }
    if self.get("Mount", "Where") == None {
      out.push(diag("error", "Mount", "Where", 0, "mount has no Where="))
    }
  }
  if self.kind == "service" && self.get("Service", "Type") != Some("oneshot") {
    // Effective ExecStart list: entries after the last empty reset.
    let mut count = 0
    for v in self.get_all("Service", "ExecStart") {
      if v.length() == 0 {
        count = 0
      } else {
        count += 1
      }
    }
    if count > 1 {
      out.push(
        diag(
          "error",
          "Service",
          "ExecStart",
          0,
          "multiple ExecStart= settings are only allowed for Type=oneshot",
        ),
      )
    }
  }
  match self.description() {
    None =>
      out.push(diag("warning", "Unit", "Description", 0, "no Description= in [Unit]"))
    Some(v) =>
      if v.length() == 0 {
        out.push(diag("warning", "Unit", "Description", 0, "Description= is empty"))
      }
  }
  out
}

///|
/// True when validation produced no errors (warnings allowed).
pub fn UnitFile::is_valid(self : UnitFile) -> Bool {
  for d in self.validate() {
    if d.severity == "error" {
      return false
    }
  }
  true
}
