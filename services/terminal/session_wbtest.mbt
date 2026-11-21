///|
/// The acknowledgement window is what bounds a runaway child: a chunk counts
/// as unacknowledged from the moment it is recorded, before the UI can see it.
test "a later acknowledgement retires every earlier chunk" {
  let window = OutputWindow::new()
  for index in 0..<16 {
    assert_eq(window.record(16_384), index + 1)
  }
  assert_eq(window.unacked, 262_144)
  // Acknowledging an early chunk frees capacity immediately; the reader may
  // emit another chunk whose later acknowledgement retires the gap too.
  assert_true(window.acknowledge_through(12))
  assert_eq(window.unacked, 65_536)
  assert_eq(window.record(16_384), 17)
  assert_true(window.acknowledge_through(17))
  assert_eq(window.unacked, 0)
  assert_eq(window.chunks.length(), 0)
  // Duplicate and invented future acknowledgements release nothing.
  assert_false(window.acknowledge_through(17))
  assert_eq(window.record(16_384), 18)
  assert_false(window.acknowledge_through(19))
  assert_eq(window.unacked, 16_384)
}

///|
test "a shell command line splits into argv without a shell" {
  assert_eq(shell_argv("/bin/bash -l"), ["/bin/bash", "-l"])
  // A quoted path with spaces stays one program.
  assert_eq(shell_argv("\"/Applications/My Term/bin/bash\" -l"), [
    "/Applications/My Term/bin/bash", "-l",
  ])
  assert_eq(shell_argv("  "), [])
  assert_eq(shell_argv("bash"), ["bash"])
}

///|
test "a known shell gets login semantics unless the user passed options" {
  assert_eq(session_argv("/bin/bash"), ["/bin/bash", "-l"])
  assert_eq(session_argv("/bin/zsh -i"), ["/bin/zsh", "-i"])
  // The system command interpreter takes no `-l`.
  assert_eq(session_argv("cmd.exe"), ["cmd.exe"])
}
