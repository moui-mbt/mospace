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
/// How many PTY children the pump keeps at once. Every terminal pane owns one
/// session, so the limit matches what a comfortable workspace can show; asking
/// for one more is refused instead of silently starving an existing shell.
const MAX_SESSIONS : Int32 = 16

///|
/// The terminal service's shared state: one command queue in, one event queue
/// out, and one inbox plus output window per live session. Sessions run
/// concurrently, so two terminal panes never share a shell or a transcript.
priv struct Hub {
  commands : @aqueue.Queue[Command]
  events : @aqueue.Queue[Event]
  /// Per-session output debt windows, keyed by session id.
  outputs : Map[Int32, OutputWindow]
  /// Per-session command inboxes. The pump routes write/resize/ack/close to the
  /// queue of the session it names, so a command can never reach another shell.
  live : Map[Int32, @aqueue.Queue[Command]]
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
        outputs: Map([]),
        live: Map([]),
        next_id: 1,
      }
      hub_state.val = Some(created)
      created
    }
  }
}

///|
/// Ask the pump to start a shell in `cwd`. Every call gets a fresh session id;
/// terminal panes run their shells concurrently. Returns 0 when the pump is not
/// running, the command queue refuses work, or the session limit is reached.
pub fn spawn(
  shell~ : String,
  cwd~ : String,
  cols~ : Int32,
  rows~ : Int32,
) -> Int32 {
  let state = hub()
  if state.live.length() >= MAX_SESSIONS {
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
  let current = StringBuilder::StringBuilder(capacity=shell.length())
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
/// The pump: it owns the global command queue and starts one task per Spawn.
/// Write/resize/ack/close commands are routed to the inbox of the session they
/// name, so several shells can run side by side and a stale command can never
/// be replayed into a different child.
pub async fn run_pump() -> Unit {
  let state = hub()
  @async.with_task_group(group => {
    for ;; {
      let command = state.commands.get() catch { _ => return }
      match command {
        Spawn(id~, shell~, cwd~, cols~, rows~) => {
          let inbox : @aqueue.Queue[Command] = @aqueue.Queue::Queue(
            kind=Unbounded,
          )
          state.live[id] = inbox
          state.outputs[id] = OutputWindow::new()
          group.spawn_bg(allow_failure=true, async fn() {
            run_session(state, id, inbox, shell, cwd, cols, rows)
            state.live.remove(id)
            state.outputs.remove(id)
          })
        }
        _ => {
          let id = command_session_id(command)
          match state.live.get(id) {
            Some(inbox) => ignore(inbox.try_put(command) catch { _ => false })
            None => ()
          }
        }
      }
    }
  })
}

///|
fn command_session_id(command : Command) -> Int32 {
  match command {
    Spawn(id~, ..) => id
    Write(id~, ..) => id
    Resize(id~, ..) => id
    Ack(id~, ..) => id
    Close(id~) => id
  }
}

///|
async fn run_session(
  state : Hub,
  id : Int32,
  inbox : @aqueue.Queue[Command],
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
    // The window exists before the child is published, so a chunk always has a
    // debt slot to charge even if the UI has not seen `Started` yet.
    push(state, Started(id~, pid=pty.pid()))
    group.spawn_bg(allow_failure=true, async fn() {
      for ;; {
        let window = match state.outputs.get(id) {
          Some(window) => window
          None => break
        }
        let chunk = pty.read_some(max_len=READ_CHUNK_BYTES) catch { _ => None }
        let data = match chunk {
          Some(bytes) if bytes.length() > 0 => bytes
          _ => break
        }
        let sequence = window.record(data.length())
        push(state, Output(id~, sequence~, data~))
        while window.unacked >= HIGH_WATERMARK_BYTES {
          @async.sleep(DRAIN_POLL_MILLIS)
        }
      }
      let code = pty.wait() catch { _ => -1 }
      push(state, Exited(id~, code~))
      group.return_immediately(())
    })
    for ;; {
      // The inbox only ever receives commands for this session, so the id a
      // command carries is informational; the routing already guaranteed it.
      let command = inbox.get() catch { _ => break }
      match command {
        Write(id=_, bytes~) => pty.write(bytes) catch { _ => () }
        Resize(id=_, cols~, rows~) => pty.resize(rows~, cols~) catch { _ => () }
        Ack(id=_, sequence~) =>
          match state.outputs.get(id) {
            Some(window) => ignore(window.acknowledge_through(sequence))
            None => ()
          }
        Close(id=_) => group.return_immediately(())
        Spawn(..) => ()
      }
    }
  })
}

///|
fn push(state : Hub, event : Event) -> Unit {
  ignore(state.events.try_put(event) catch { _ => false })
}
