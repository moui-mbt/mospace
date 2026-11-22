///|
/// The pump is the only owner of shell children: the panel queues commands and
/// drains events, and nothing else. This test owns both ends of that bridge, so
/// a regression in either side shows up without a window: spawn a shell, write
/// a command, and require the transcript to carry the answer back.
let pump_test_lock : @async.Mutex = @async.Mutex::Mutex()

///|
/// The pump and its event queue are process-wide, so two async tests polling
/// concurrently would consume each other's Output events. Serialize them.
async test "the pump spawns a shell and streams its output back" {
  pump_test_lock.acquire()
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
  pump_test_lock.release()
}

///|
/// Each terminal pane owns its shell. Two sessions must run concurrently with
/// separate command routing and separate output: writing to one must never
/// reach the other, and each transcript must see only its own echo.
async test "two live sessions stream independently" {
  pump_test_lock.acquire()
  @async.with_task_group(group => {
    group.spawn_bg(allow_failure=true, async fn() { run_pump() })
    let cwd = @env.current_dir().unwrap_or("/")
    let first = spawn(shell="/bin/sh", cwd~, cols=40, rows=12)
    let second = spawn(shell="/bin/sh", cwd~, cols=40, rows=12)
    assert_true(first != 0)
    assert_true(second != 0)
    assert_true(first != second)
    let first_out = Transcript::new()
    let second_out = Transcript::new()
    let mut first_wrote = false
    let mut second_wrote = false
    let mut attempts = 0
    while attempts < 300 {
      @async.sleep(20)
      attempts = attempts + 1
      for event in poll_events(128) {
        match event {
          Started(id~, pid~) => {
            ignore(id)
            ignore(pid)
          }
          Output(id~, sequence~, data~) => {
            if id == first {
              first_out.feed(data)
            }
            if id == second {
              second_out.feed(data)
            }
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
      if !first_wrote && attempts > 3 {
        first_wrote = true
        ignore(write_text(id=first, text="echo only-first\n"))
      }
      if !second_wrote && attempts > 3 {
        second_wrote = true
        ignore(write_text(id=second, text="echo only-second\n"))
      }
      let mut first_seen = ""
      for line in first_out.rows() {
        first_seen = first_seen + line + "\n"
      }
      let mut second_seen = ""
      for line in second_out.rows() {
        second_seen = second_seen + line + "\n"
      }
      if first_seen.contains("only-first") &&
        second_seen.contains("only-second") {
        break
      }
    }
    let mut first_seen = ""
    for line in first_out.rows() {
      first_seen = first_seen + line + "\n"
    }
    let mut second_seen = ""
    for line in second_out.rows() {
      second_seen = second_seen + line + "\n"
    }
    assert_true(first_wrote)
    assert_true(second_wrote)
    assert_true(first_seen.contains("only-first"))
    assert_true(second_seen.contains("only-second"))
    assert_false(first_seen.contains("only-second"))
    assert_false(second_seen.contains("only-first"))
    ignore(close_session(id=first))
    ignore(close_session(id=second))
    group.return_immediately(())
  })
  pump_test_lock.release()
}
