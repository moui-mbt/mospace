///|
/// Workspace-level policy stored in `.mospace/workspace.json`.
///
/// Content files are never rewritten just because policy changes. Unknown
/// JSON fields are preserved by the settings layer; this struct is the
/// validated subset the scanner understands.
#derive(Eq, Debug, ToJson)
pub(all) struct WorkspaceConfig {
  version : Int32
  ignore : Array[String]
  follow_symlinks : Bool
  max_text_bytes : Int64
}

///|
pub fn WorkspaceConfig::default() -> WorkspaceConfig {
  {
    version: 1,
    ignore: [
      ".git", ".hg", ".svn", ".mospace", "node_modules", "_build", "target", "dist",
      "build", ".mooncakes", ".venv", "venv", "__pycache__", ".DS_Store",
    ],
    follow_symlinks: false,
    max_text_bytes: 20_971_520,
  }
}

///|
pub fn WorkspaceConfig::is_ignored(
  self : WorkspaceConfig,
  path : String,
) -> Bool {
  for pattern in self.ignore {
    if glob_match(pattern, path) {
      return true
    }
  }
  false
}

///|
/// Glob matching used for workspace ignores.
///
/// Supported syntax: `*` matches any run of characters except `/`, `**`
/// matches any run including `/`, `?` matches one character except `/`.
/// A bare directory name such as `node_modules` matches that name at any
/// depth. Trailing `/` is ignored.
pub fn glob_match(pattern : String, path : String) -> Bool {
  let pat = strip_trailing_slash(pattern)
  let target = strip_trailing_slash(path)
  if pat == "" {
    return target == ""
  }
  if !pat.contains("/") {
    // Gitignore-style: a pattern without a slash applies to every path
    // segment, so `*.tmp` and `node_modules` match at any depth.
    let segments = split_slashes(target)
    for segment in segments {
      if glob_match_at(pat, 0, segment, 0) {
        return true
      }
    }
    return false
  }
  glob_match_at(pat, 0, target, 0)
}

///|
fn strip_trailing_slash(value : String) -> String {
  let chars = value.to_array()
  if chars.length() > 0 && chars[chars.length() - 1] == '/' {
    String::from_array(chars[:chars.length() - 1])
  } else {
    value
  }
}

///|
fn split_slashes(value : String) -> Array[String] {
  let parts : Array[String] = []
  let current = StringBuilder()
  for ch in value {
    if ch == '/' {
      parts.push(current.to_string())
      current.reset()
    } else {
      current.write_char(ch)
    }
  }
  parts.push(current.to_string())
  parts
}

///|
fn glob_match_at(
  pattern : String,
  pi : Int32,
  text : String,
  ti : Int32,
) -> Bool {
  let p = pattern.to_array()
  let t = text.to_array()
  let mut pi = pi
  let mut ti = ti
  while pi < p.length() {
    let ch = p[pi]
    if ch == '*' {
      let double = pi + 1 < p.length() && p[pi + 1] == '*'
      let mut next = pi + 2
      if double && next < p.length() && p[next] == '/' {
        next = next + 1
      }
      // Try every split point, but a single `*` may not cross a slash.
      let mut k = ti
      while k <= t.length() {
        if glob_match_at(pattern, next, text, k) {
          return true
        }
        if k < t.length() && !double && t[k] == '/' {
          return false
        }
        k = k + 1
      }
      return false
    } else if ch == '?' {
      if ti >= t.length() || t[ti] == '/' {
        return false
      }
      pi = pi + 1
      ti = ti + 1
    } else {
      if ti >= t.length() || t[ti] != ch {
        return false
      }
      pi = pi + 1
      ti = ti + 1
    }
  }
  ti == t.length()
}

///|
/// Directories that should not be traversed unless the user explicitly adds
/// them back. Kept separate from file matching so a symlink loop or a huge
/// dependency tree never reaches the scanner.
pub fn should_skip_directory(name : String) -> Bool {
  name == ".git" ||
  name == ".hg" ||
  name == ".svn" ||
  name == ".mospace" ||
  name == "node_modules" ||
  name == "_build" ||
  name == "target" ||
  name == ".mooncakes" ||
  name == ".venv" ||
  name == "venv" ||
  name == "__pycache__"
}

///|
/// Hidden entries are reported by the scanner but not traversed by default.
/// The UI can opt in with `show_hidden`.
pub fn is_hidden_name(name : String) -> Bool {
  name.has_prefix(".") && name != "." && name != ".."
}

///|
/// Decide whether a workspace-relative directory should be descended into.
pub fn should_descend(
  path : String,
  config : WorkspaceConfig,
  show_hidden : Bool,
) -> Bool {
  if path == "" {
    return true
  }
  let name = file_name(path) catch { _ => path }
  if should_skip_directory(name) {
    return false
  }
  if is_hidden_name(name) && !show_hidden {
    return false
  }
  !config.is_ignored(path)
}

///|
/// Decide whether a file is visible to search and the tree.
pub fn should_include_file(
  path : String,
  config : WorkspaceConfig,
  show_hidden : Bool,
) -> Bool {
  let name = file_name(path) catch { _ => path }
  if is_hidden_name(name) && !show_hidden {
    return false
  }
  !config.is_ignored(path)
}

///|
/// The `.mospace` directory is application state, not user content. It is
/// always skipped by scans even when a custom ignore list omits it.
pub fn is_internal_path(path : String) -> Bool {
  path == ".mospace" ||
  path.has_prefix(".mospace/") ||
  path.contains("/.mospace/")
}
