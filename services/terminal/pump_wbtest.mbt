///|
/// The pump is the only owner of shell children: the panel queues commands and
/// drains events, and nothing else. This test owns both ends of that bridge, so
/// a regression in either side shows up without a window: spawn a shell, write
/// a command, and require the transcript to carry the answer back.
async test "the pump spawns a shell and streams its output back" {
  @async.with_task_group(group => {
    group.spawn_bg(allow_failure=true, async fn() { run_pump() })
    let session = spawn(
      shell="/bin/sh",
      cwd=@env.current_dir().unwrap_or("/"),
      cols=40,
      rows=12,
    )
    assert_true(session != 0)
    let transcript = Transcript::new()
    let mut started = false
    let mut wrote = false
    let mut attempts = 0
    while attempts < 250 {
      @async.sleep(20)
      attempts = attempts + 1
      for event in poll_events(64) {
        match event {
          Started(id~, pid~) => {
            ignore(pid)
            if id == session {
              started = true
            }
          }
          Output(id~, sequence~, data~) =>
            if id == session {
              transcript.feed(data)
              // Same contract as the panel: only acknowledgement releases the
              // reader's debt window, so the pump keeps producing.
              ignore(ack(id~, sequence~))
            }
          Exited(id~, code~) => {
            ignore(code)
            ignore(id)
          }
          Failed(id~, message~) => {
            ignore(id)
            ignore(message)
          }
        }
      }
      // The shell exists from the moment `Started` arrives; writing earlier
      // would race the PTY rather than prove anything.
      if started && !wrote {
        wrote = true
        ignore(write_text(id=session, text="echo pump-ok\n"))
      }
      let mut seen = ""
      for line in transcript.rows() {
        seen = seen + line + "\n"
      }
      if seen.contains("pump-ok") {
        break
      }
    }
    assert_true(started)
    let mut seen = ""
    for line in transcript.rows() {
      seen = seen + line + "\n"
    }
    assert_true(seen.contains("pump-ok"))
    ignore(close_session(id=session))
    group.return_immediately(())
  })
}
