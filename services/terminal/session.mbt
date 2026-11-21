///|
/// Read PTY output in chunks this large; a typical shell burst fits in one.
/// Chunk size is also the unit the acknowledgement window counts in, so the
/// UI never has to reason about a partial chunk.
const READ_CHUNK_BYTES : Int32 = 16_384

///|
/// Stop reading once this many emitted bytes are unacknowledged. The kernel
/// PTY buffer then fills and the child blocks, so `cat` of a huge file cannot
/// flood the transcript faster than the panel renders it.
const HIGH_WATERMARK_BYTES : Int32 = 262_144

///|
/// How long a blocked reader sleeps before re-checking the window. `Ack`
/// drains the debt; a short poll bounds the wake-up latency without a lost
/// wake-up race between the ack handler and the wait itself.
const DRAIN_POLL_MILLIS : Int32 = 20

///|
/// Commands the UI sends to the terminal pump. The pump is the only owner of
/// the PTY child, so all process work happens off the update path. Every
/// command carries the session id it belongs to: a command left over from a
/// previous shell can never be replayed into a fresh one.
pub(all) enum Command {
  Spawn(
    id~ : Int32,
    shell~ : String,
    cwd~ : String,
    cols~ : Int32,
    rows~ : Int32,
  )
  Write(id~ : Int32, bytes~ : Bytes)
  Resize(id~ : Int32, cols~ : Int32, rows~ : Int32)
  Ack(id~ : Int32, sequence~ : Int32)
  Close(id~ : Int32)
}

///|
/// Events the pump reports back. Output stays raw bytes: the UI owns UTF-8 and
/// escape-sequence decoding (`Transcript`), so a chunk boundary can never
/// corrupt the text it renders. `sequence` identifies the chunk inside one
/// session; acknowledging a sequence also acknowledges every earlier chunk.
pub(all) enum Event {
  Started(id~ : Int32, pid~ : Int32)
  Output(id~ : Int32, sequence~ : Int32, data~ : Bytes)
  Exited(id~ : Int32, code~ : Int32)
  Failed(id~ : Int32, message~ : String)
}

///|
/// Outstanding output for the live session, in sequence order. Recording a
/// chunk before it becomes visible is what makes a cumulative acknowledgement
/// meaningful: the reader cannot run ahead of what the panel has rendered.
priv struct OutputWindow {
  mut unacked : Int32
  mut next_sequence : Int32
  mut chunks : Array[Int32]
}

///|
fn OutputWindow::new() -> OutputWindow {
  { unacked: 0, next_sequence: 1, chunks: [], }
}

///|
fn OutputWindow::record(self : OutputWindow, bytes : Int32) -> Int32 {
  let sequence = self.next_sequence
  self.next_sequence = sequence + 1
  self.chunks.push(bytes)
  self.unacked = self.unacked + bytes
  sequence
}

///|
/// Release `sequence` and every earlier outstanding chunk. Returns whether the
/// bounded window has capacity again. Duplicate or invented future sequences
/// release nothing, so a lost acknowledgement cannot free data the panel has
/// not demonstrated it received.
fn OutputWindow::acknowledge_through(
  self : OutputWindow,
  sequence : Int32,
) -> Bool {
  let first_sequence = self.next_sequence - self.chunks.length()
  let acknowledged = sequence - first_sequence + 1
  if acknowledged <= 0 || acknowledged > self.chunks.length() {
    return false
  }
  for index in 0..<acknowledged {
    self.unacked = self.unacked - self.chunks[index]
  }
  let kept : Array[Int32] = []
  for index in acknowledged..<self.chunks.length() {
    kept.push(self.chunks[index])
  }
  self.chunks = kept
  self.unacked < HIGH_WATERMARK_BYTES
}

///|
/// The terminal service's shared state: one command queue in, one event queue
/// out, the live session's output window, and the id that owns it.
priv struct Hub {
  commands : @aqueue.Queue[Command]
  events : @aqueue.Queue[Event]
  mut output : OutputWindow
  /// 0 while no session is live. A session only publishes itself here once its
  /// child is actually running, so a failed spawn cannot claim the window.
  mut session : Int32
  mut next_id : Int32
}

///|
let hub_state : Ref[Hub?] = Ref(None)

///|
fn hub() -> Hub {
  match hub_state.val {
    Some(current) => current
    None => {
      let created : Hub = {
        commands: @aqueue.Queue::Queue(kind=Unbounded),
        events: @aqueue.Queue::Queue(kind=Unbounded),
        output: OutputWindow::new(),
        session: 0,
        next_id: 1,
      }
      hub_state.val = Some(created)
      created
    }
  }
}

///|
/// Ask the pump to start a shell in `cwd`. Returns the session id the UI must
/// pass back with every later write, resize, ack and close. 0 means the pump
/// is not running, or a session is already live; the UI closes first.
pub fn spawn(
  shell~ : String,
  cwd~ : String,
  cols~ : Int32,
  rows~ : Int32,
) -> Int32 {
  let state = hub()
  if state.session != 0 {
    return 0
  }
  let id = state.next_id
  state.next_id = id + 1
  let queued = state.commands.try_put(Spawn(id~, shell~, cwd~, cols~, rows~)) catch {
    _ => false
  }
  if queued {
    id
  } else {
    0
  }
}

///|
pub fn write(id~ : Int32, bytes~ : Bytes) -> Bool {
  hub().commands.try_put(Write(id~, bytes~)) catch {
    _ => false
  }
}

///|
/// Encode UTF-8 text at the boundary so the app never carries byte handling:
/// the panel's input is a string, the PTY wants the bytes it would receive
/// from a keyboard.
pub fn write_text(id~ : Int32, text~ : String) -> Bool {
  write(id~, bytes=@utf8.encode(text))
}

///|
pub fn resize(id~ : Int32, cols~ : Int32, rows~ : Int32) -> Bool {
  hub().commands.try_put(Resize(id~, cols~, rows~)) catch {
    _ => false
  }
}

///|
/// Acknowledge every output chunk through `sequence`.
pub fn ack(id~ : Int32, sequence~ : Int32) -> Bool {
  hub().commands.try_put(Ack(id~, sequence~)) catch {
    _ => false
  }
}

///|
pub fn close_session(id~ : Int32) -> Bool {
  hub().commands.try_put(Close(id~)) catch {
    _ => false
  }
}

///|
/// Drain up to `max` events. Output bytes leave the debt window only through
/// `ack`, which is what keeps a blocked read loop honest about what the panel
/// has actually rendered.
pub fn poll_events(max : Int32) -> Array[Event] {
  let state = hub()
  let events : Array[Event] = []
  while events.length() < max {
    let next = state.events.try_get() catch { _ => None }
    match next {
      Some(event) => events.push(event)
      None => break
    }
  }
  events
}

///|
/// The shell the settings page leaves empty: the user's login shell on POSIX,
/// the system command interpreter on Windows.
pub fn default_shell() -> String {
  match @env.get_env_var("SHELL") {
    Some(shell) if shell != "" => shell
    _ =>
      match @env.get_env_var("COMSPEC") {
        Some(shell) if shell != "" => shell
        _ => "/bin/sh"
      }
  }
}

///|
/// Split a shell command line ("/bin/bash -l") into a program plus arguments.
/// The settings page lets the user type arguments, and the PTY spawn takes an
/// argv, so the split happens here instead of through a shell. Double quotes
/// group a path containing spaces; every other character is literal, because
/// the program is never re-parsed by a shell.
pub fn shell_argv(shell : String) -> Array[String] {
  let args : Array[String] = []
  let current = StringBuilder::StringBuilder(size_hint=shell.length())
  let mut quoted = false
  let mut started = false
  for character in shell {
    if character == '"' {
      quoted = !quoted
      started = true
    } else if character == ' ' && !quoted {
      if started {
        args.push(current.to_string())
        current.reset()
        started = false
      }
    } else {
      current.write_char(character)
      started = true
    }
  }
  if started {
    args.push(current.to_string())
  }
  args
}

///|
/// Shells whose login flag is `-l`. An interactive PTY already reads rc
/// files, but a login shell also gets the profile PATH that tools installed
/// per-user expect on macOS; Windows command interpreters take no such flag.
fn takes_login_flag(program : String) -> Bool {
  let names = [
    "bash", "zsh", "fish", "sh", "dash", "ash", "ksh", "mksh", "oksh", "yash",
  ]
  let path = program.replace_all(old="\\", new="/")
  let parts = path.split("/").to_array()
  let name = if parts.is_empty() {
    path
  } else {
    parts[parts.length() - 1].to_owned()
  }
  names.contains(name)
}

///|
/// The argv a session spawns. A known POSIX shell with no option of its own
/// gets `-l`, matching what the user sees in their own terminal; a command
/// line that already carries options is used exactly as typed.
fn session_argv(shell : String) -> Array[String] {
  let argv = shell_argv(shell)
  if argv.is_empty() {
    return argv
  }
  let mut has_option = false
  for index in 1..<argv.length() {
    if argv[index].has_prefix("-") {
      has_option = true
    }
  }
  if !has_option && takes_login_flag(argv[0]) {
    argv.push("-l")
  }
  argv
}

///|
/// The pump: one session at a time, which is what the single panel offers.
/// The loop below owns the command queue; a running session's inner loop reads
/// the same queue, so this loop only advances when no child is live.
pub async fn run_pump() -> Unit {
  let state = hub()
  for ;; {
    let command = state.commands.get() catch { _ => return }
    match command {
      Spawn(id~, shell~, cwd~, cols~, rows~) =>
        run_session(state, id, shell, cwd, cols, rows)
      _ => ()
    }
  }
}

///|
async fn run_session(
  state : Hub,
  id : Int32,
  shell : String,
  cwd : String,
  cols : Int32,
  rows : Int32,
) -> Unit {
  let argv = session_argv(shell)
  if argv.is_empty() {
    push(
      state,
      Failed(id~, message="终端 Shell 未设置，请在设置页填写。"),
    )
    return
  }
  @async.with_task_group(group => {
    let args : Array[StringView] = []
    for index in 1..<argv.length() {
      args.push(argv[index].clamped_view())
    }
    let envs : Map[String, String] = Map([])
    envs["TERM"] = "xterm-256color"
    envs["COLORTERM"] = "truecolor"
    let pty = @pty.spawn(
      group,
      cols~,
      rows~,
      argv[0].clamped_view(),
      args[:],
      extra_env=envs,
      cwd=cwd.clamped_view(),
    ) catch {
      error => {
        push(
          state,
          Failed(
            id~,
            message="无法启动 " + shell + "：" + @debug.render(Repr(error)),
          ),
        )
        group.return_immediately(())
        return
      }
    }
    // Publish the session only after the child exists: a spawn failure must
    // not leave the panel pointed at an id that never produced output.
    state.session = id
    state.output = OutputWindow::new()
    push(state, Started(id~, pid=pty.pid()))
    group.spawn_bg(allow_failure=true, async fn() {
      for ;; {
        // A newer session owns the window; stop reading instead of mixing two
        // shells' output into one transcript.
        if state.session != id {
          break
        }
        let chunk = pty.read_some(max_len=READ_CHUNK_BYTES) catch { _ => None }
        let data = match chunk {
          Some(bytes) if bytes.length() > 0 => bytes
          _ => break
        }
        if state.session != id {
          break
        }
        let sequence = state.output.record(data.length())
        push(state, Output(id~, sequence~, data~))
        while state.output.unacked >= HIGH_WATERMARK_BYTES &&
              state.session == id {
          @async.sleep(DRAIN_POLL_MILLIS)
        }
      }
      let code = pty.wait() catch { _ => -1 }
      push(state, Exited(id~, code~))
      group.return_immediately(())
    })
    for ;; {
      let command = state.commands.get() catch { _ => break }
      match command {
        Write(id~, bytes~) =>
          if id == state.session {
            pty.write(bytes) catch {
              _ => ()
            }
          }
        Resize(id~, cols~, rows~) =>
          if id == state.session {
            pty.resize(rows~, cols~) catch {
              _ => ()
            }
          }
        Ack(id~, sequence~) =>
          if id == state.session {
            ignore(state.output.acknowledge_through(sequence))
          }
        Close(id~) => if id == state.session { group.return_immediately(()) }
        Spawn(..) => ()
      }
    }
  })
  if state.session == id {
    state.session = 0
  }
}

///|
fn push(state : Hub, event : Event) -> Unit {
  ignore(state.events.try_put(event) catch { _ => false })
}
