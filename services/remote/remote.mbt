///|
/// A remote folder browser over `ssh`. The worker owns the process: this
/// package only knows how to build the remote command, run it through the
/// system `ssh` client, and parse what comes back.
///
/// The remote side is assumed to be a POSIX shell, which is what `ssh` runs
/// unless the account is configured otherwise. Every path is single-quoted
/// before it reaches that shell, so spaces and shell metacharacters in a file
/// name stay literal.
pub suberror RemoteError {
  NotConfigured
  SshFailed(String)
}

///|
pub impl Show for RemoteError with fn output(self, logger) {
  let message = match self {
    NotConfigured =>
      "远程主机未填写，请先在设置页填写主机地址。"
    SshFailed(detail) => "ssh 失败：" + detail
  }
  logger.write_string(message)
}

///|
pub extend RemoteError with Show::{output, to_string}

///|
/// One entry in a remote directory.
pub(all) struct Entry {
  name : String
  path : String
  is_dir : Bool
}

///|
pub fn Entry::new(name~ : String, path~ : String, is_dir~ : Bool) -> Entry {
  { name, path, is_dir, }
}

///|
/// One directory listing. `parent` is "" at the filesystem root, which is how
/// the browser knows the "up" action has nowhere to go.
pub(all) struct Listing {
  path : String
  parent : String
  entries : Array[Entry]
}

///|
/// Connection defaults for one remote folder. The host and path come from the
/// remote sheet; port, key and timeout come from the settings page.
pub(all) struct Target {
  host : String
  port : Int32
  identity : String
  timeout_seconds : Int32
}

///|
pub fn Target::new(
  host~ : String,
  port~ : Int32,
  identity~ : String,
  timeout_seconds~ : Int32,
) -> Target {
  { host, port, identity, timeout_seconds, }
}

///|
pub fn Target::is_configured(self : Target) -> Bool {
  self.host.trim() != ""
}

///|
/// Quote one path for the remote POSIX shell. A single quote is closed,
/// escaped and reopened, so the text is passed through literally instead of
/// being parsed as shell syntax.
pub fn shell_quote(text : String) -> String {
  "'" + text.replace_all(old="'", new="'\\''") + "'"
}

///|
fn remote_join(base : String, name : String) -> String {
  if base == "" || base == "/" {
    "/" + name
  } else {
    base + "/" + name
  }
}

///|
/// The parent of a remote path, or "" when there is nowhere to go up to.
pub fn parent_path(path : String) -> String {
  let mut trimmed = path
  while trimmed.length() > 1 && trimmed.has_suffix("/") {
    trimmed = trimmed[:trimmed.length() - 1].to_owned()
  }
  if trimmed == "" || trimmed == "/" || trimmed == "." || trimmed == ".." {
    return ""
  }
  let absolute = trimmed.has_prefix("/")
  let parts : Array[String] = []
  for part in trimmed.split("/") {
    let owned = part.to_owned()
    if owned != "" {
      parts.push(owned)
    }
  }
  if parts.length() == 0 {
    return ""
  }
  let kept : Array[String] = []
  for index in 0..<(parts.length() - 1) {
    kept.push(parts[index])
  }
  let builder = StringBuilder::StringBuilder(capacity=32)
  if absolute {
    builder.write_char('/')
  }
  let mut first = true
  for part in kept {
    if !first {
      builder.write_char('/')
    }
    builder.write_string(part)
    first = false
  }
  let parent = builder.to_string()
  if absolute && parent == "" {
    "/"
  } else {
    parent
  }
}

///|
/// Parse `ls -1ap` output. A trailing "/" marks a directory; "." and ".." are
/// dropped because the browser navigates with its own up action.
fn parse_listing(path : String, stdout : String) -> Array[Entry] {
  let entries : Array[Entry] = []
  for line in stdout.split("\n") {
    let name = line.trim_end(chars="\r").to_owned()
    if name == "" {
      continue
    }
    let is_dir = name.has_suffix("/")
    let trimmed = if is_dir {
      name[:name.length() - 1].to_owned()
    } else {
      name
    }
    // `ls -ap` prints the self and parent entries as "./" and "../"; drop them
    // after stripping the slash, not before, or the tree shows phantom folders.
    if trimmed == "" || trimmed == "." || trimmed == ".." {
      continue
    }
    entries.push(
      Entry::new(name=trimmed, path=remote_join(path, trimmed), is_dir~),
    )
  }
  entries
}

///|
/// The argv for one remote command. Options keep ssh non-interactive: a
/// browser cannot answer a password prompt, so the system ssh config or an
/// agent must provide credentials.
pub fn ssh_argv(target : Target, command : String) -> Array[String] {
  let argv : Array[String] = ["ssh"]
  argv.push("-o")
  argv.push("BatchMode=yes")
  argv.push("-o")
  argv.push("ConnectTimeout=" + target.timeout_seconds.max(1).to_string())
  // Browsing a remote folder is one ssh per directory (the root at connect,
  // then one per expand and one per refresh), and every call without a
  // multiplexed session pays a full TCP + key-exchange handshake before `ls`
  // even starts. Reuse one session for 60s after the last command instead.
  // Windows OpenSSH has no control sockets, so the option is left out there.
  if !ssh_has_no_control_sockets() {
    argv.push("-o")
    argv.push("ControlMaster=auto")
    argv.push("-o")
    argv.push("ControlPath=~/.ssh/mospace-%r@%h-%p")
    argv.push("-o")
    argv.push("ControlPersist=60")
  }
  if target.port > 0 && target.port != 22 {
    argv.push("-p")
    argv.push(target.port.to_string())
  }
  if target.identity != "" {
    argv.push("-i")
    argv.push(target.identity)
  }
  argv.push(target.host)
  argv.push(command)
  argv
}

///|
/// Windows' OpenSSH build has no `ControlMaster`; passing it there is at best
/// noise and at worst a failed command. `OS=Windows_NT` is set by every Windows
/// release, so its presence is what turns multiplexing off.
fn ssh_has_no_control_sockets() -> Bool {
  match @env.get_env_var("OS") {
    Some(os) => os.to_lower().contains("windows")
    None => false
  }
}

///|
/// Run one remote command and return its standard output. A non-zero exit is
/// reported with the remote stderr so the browser can show why it failed.
async fn run_remote(
  target : Target,
  command : String,
  max_output_bytes~ : Int32 = 2_097_152,
) -> String raise RemoteError {
  guard target.is_configured() else { raise NotConfigured }
  let argv = ssh_argv(target, command)
  let output = @shell.Cmd(argv[0], argv[1:].to_owned()).output(
    timeout_ms=target.timeout_seconds.max(1) * 1_000,
    max_output_bytes~,
  ) catch {
    error => raise SshFailed("ssh 会话失败：" + error.to_string())
  }
  if output.exit_code() != 0 {
    let detail = output.stderr().trim().to_owned()
    raise SshFailed(
      if detail == "" {
        "退出码 " + output.exit_code().to_string()
      } else {
        detail
      },
    )
  }
  output.stdout()
}

///|
/// List `path` on the remote host. A directory that does not exist fails
/// loudly instead of showing an empty browser.
pub async fn list_dir(
  target~ : Target,
  path~ : String,
) -> Listing raise RemoteError {
  let quoted = shell_quote(if path == "" { "." } else { path })
  let stdout = run_remote(target, "ls -1ap -- " + quoted)
  let entries = parse_listing(path, stdout)
  { path, parent: parent_path(path), entries, }
}

///|
/// Read one remote text file for the editor.
pub async fn read_file(
  target~ : Target,
  path~ : String,
) -> String raise RemoteError {
  run_remote(target, "cat -- " + shell_quote(path))
}

///|
/// Run one remote command with a text stdin. `ssh` feeds it to the remote
/// shell, which is how a save avoids embedding the file body in a command
/// line and hitting the host's argv limit.
async fn run_remote_stdin(
  target : Target,
  command : String,
  text : String,
  max_output_bytes~ : Int32 = 2_097_152,
) -> String raise RemoteError {
  guard target.is_configured() else { raise NotConfigured }
  let argv = ssh_argv(target, command)
  let output = @shell.Cmd(
    argv[0],
    argv[1:].to_owned(),
    stdin=@shell.Stdin::Text(text),
  ).output(timeout_ms=target.timeout_seconds.max(1) * 1_000, max_output_bytes~) catch {
    error => raise SshFailed("ssh 会话失败：" + error.to_string())
  }
  if output.exit_code() != 0 {
    let detail = output.stderr().trim().to_owned()
    raise SshFailed(
      if detail == "" {
        "退出码 " + output.exit_code().to_string()
      } else {
        detail
      },
    )
  }
  output.stdout()
}

///|
/// The remote shell command for one atomic write. The body arrives on stdin;
/// the temporary file sits beside the target, so `mv` is a same-filesystem
/// rename and the target never holds a partial file.
fn write_command(path : String) -> String {
  let script = "tmp=$1.mosp-$$; trap 'rm -f \"$tmp\"' EXIT; cp -p \"$1\" \"$tmp\" 2>/dev/null || : > \"$tmp\"; cat > \"$tmp\" && mv \"$tmp\" \"$1\""
  "sh -c " + shell_quote(script) + " sh " + shell_quote(path)
}

///|
/// Write a text file on the remote host. The body travels on stdin and lands
/// in a sibling temporary first, so an interrupted ssh session cannot leave a
/// half-written file behind. `cp -p` keeps the original mode when the target
/// already exists; `: >` covers a new file.
pub async fn write_file(
  target~ : Target,
  path~ : String,
  text~ : String,
) -> Unit raise RemoteError {
  ignore(run_remote_stdin(target, write_command(path), text))
}
