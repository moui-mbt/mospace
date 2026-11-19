///|
/// Errors raised when a workspace-relative path cannot be normalized.
///
/// Workspace paths are always forward-slash separated, relative to the
/// workspace root, and never escape that root. The UI may display platform
/// paths, but every identity, link and index key uses this canonical form.
pub suberror PathError {
  PathError(message~ : String)
}

///|
/// Return whether `path` is an absolute path on any supported desktop
/// platform. Both POSIX roots and Windows drive/UNC prefixes are rejected as
/// workspace-relative input.
pub fn is_absolute_path(path : String) -> Bool {
  if path.has_prefix("/") || path.has_prefix("\\") {
    return true
  }
  let chars = path.to_array()
  if chars.length() >= 2 && chars[1] == ':' {
    let c = chars[0]
    if (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z') {
      return true
    }
  }
  path.has_prefix("//") || path.has_prefix("\\\\")
}

///|
fn path_push_segment(
  segments : Array[String],
  segment : String,
) -> Unit raise PathError {
  if segment == "" || segment == "." {
    return
  }
  if segment == ".." {
    if segments.is_empty() {
      raise PathError::PathError(
        message="path escapes the workspace root: " + segment,
      )
    }
    ignore(segments.pop())
  } else {
    segments.push(segment)
  }
}

///|
/// Normalize a workspace-relative path.
///
/// Rules (frozen by tests):
/// - backslashes are treated as separators so Windows and POSIX input agree;
/// - duplicate separators and `.` segments are removed;
/// - `..` removes one preceding segment and may not escape the root;
/// - absolute paths are rejected;
/// - the root itself is the empty string;
/// - case is preserved. Case-insensitive collision handling belongs to the
///   resource index, not to path normalization.
pub fn normalize_rel(path : String) -> String raise PathError {
  if is_absolute_path(path) {
    raise PathError::PathError(message="expected a relative path: " + path)
  }
  let segments : Array[String] = []
  let current = StringBuilder()
  for ch in path {
    if ch == '/' || ch == '\\' {
      path_push_segment(segments, current.to_string())
      current.reset()
    } else if ch == '\u{0}' {
      raise PathError::PathError(message="path contains a NUL character")
    } else {
      current.write_char(ch)
    }
  }
  path_push_segment(segments, current.to_string())
  segments.join("/")
}

///|
/// Join a normalized base directory with a relative child and normalize the
/// result. An absolute child is rejected.
pub fn join_rel(base : String, child : String) -> String raise PathError {
  if is_absolute_path(child) {
    raise PathError::PathError(message="cannot join an absolute path: " + child)
  }
  let left = normalize_rel(base)
  if left == "" {
    normalize_rel(child)
  } else {
    normalize_rel(left + "/" + child)
  }
}

///|
/// Parent of a normalized path. The parent of a top-level entry is the root
/// (empty string).
pub fn parent_rel(path : String) -> String raise PathError {
  let normalized = normalize_rel(path)
  let chars = normalized.to_array()
  let mut slash = -1
  for i, ch in chars {
    if ch == '/' {
      slash = i
    }
  }
  if slash < 0 {
    ""
  } else {
    String::from_array(chars[:slash])
  }
}

///|
/// Final path segment. The root has no file name.
pub fn file_name(path : String) -> String raise PathError {
  let normalized = normalize_rel(path)
  let chars = normalized.to_array()
  let mut slash = -1
  for i, ch in chars {
    if ch == '/' {
      slash = i
    }
  }
  String::from_array(chars[slash + 1:])
}

///|
/// File name without its final extension. Dotfiles keep their leading dot:
/// `.gitignore` has the stem `.gitignore` and no extension.
pub fn file_stem(path : String) -> String raise PathError {
  let name = file_name(path)
  let chars = name.to_array()
  let mut dot = -1
  for i, ch in chars {
    if ch == '.' {
      dot = i
    }
  }
  if dot <= 0 {
    name
  } else {
    String::from_array(chars[:dot])
  }
}

///|
/// Extension without the dot, or the empty string when there is none.
/// Dotfiles such as `.gitignore` have no extension.
pub fn file_extension(path : String) -> String raise PathError {
  let name = file_name(path)
  let chars = name.to_array()
  let mut dot = -1
  for i, ch in chars {
    if ch == '.' {
      dot = i
    }
  }
  if dot <= 0 {
    ""
  } else {
    String::from_array(chars[dot + 1:])
  }
}

///|
pub fn file_extension_lower(path : String) -> String raise PathError {
  file_extension(path).to_lower()
}

///|
/// Markdown note extensions recognized by the product.
pub fn is_markdown_path(path : String) -> Bool {
  let ext = file_extension(path) catch { _ => "" }
  ext.to_lower() == "md" || ext.to_lower() == "markdown"
}

///|
/// Compute `target` relative to the directory `from_dir`.
///
/// Both inputs are workspace-relative and normalized first. The result is
/// suitable for a Markdown link written inside a file living in `from_dir`.
pub fn relative_from(
  from_dir : String,
  target : String,
) -> String raise PathError {
  let from = normalize_rel(from_dir)
  let to = normalize_rel(target)
  let from_parts = split_path(from)
  let to_parts = split_path(to)
  let mut common = 0
  while common < from_parts.length() &&
        common < to_parts.length() &&
        from_parts[common] == to_parts[common] {
    common = common + 1
  }
  let parts : Array[String] = []
  for i in common..<from_parts.length() {
    ignore(i)
    parts.push("..")
  }
  for i in common..<to_parts.length() {
    parts.push(to_parts[i])
  }
  parts.join("/")
}

///|
/// Percent-decode a Markdown link destination. Invalid escapes are kept
/// literally rather than failing the whole link.
pub fn percent_decode(input : String) -> String {
  if !input.contains("%") {
    return input
  }
  let bytes : Array[Byte] = []
  let chars = input.to_array()
  let mut i = 0
  while i < chars.length() {
    let ch = chars[i]
    if ch == '%' && i + 2 < chars.length() {
      match (hex_value(chars[i + 1]), hex_value(chars[i + 2])) {
        (Some(hi), Some(lo)) => {
          bytes.push((hi * 16 + lo).to_byte())
          i = i + 3
          continue
        }
        _ => ()
      }
    }
    let encoded = @utf8.encode(ch.to_string())
    for b in encoded {
      bytes.push(b)
    }
    i = i + 1
  }
  @utf8.decode(Bytes::from_array(bytes)) catch {
    _ => input
  }
}

///|
fn split_path(path : String) -> Array[String] {
  let parts : Array[String] = []
  if path == "" {
    return parts
  }
  let current = StringBuilder()
  for ch in path {
    if ch == '/' || ch == '\\' {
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
fn hex_value(ch : Char) -> Int32? {
  if ch >= '0' && ch <= '9' {
    Some(ch.to_int() - '0'.to_int())
  } else if ch >= 'a' && ch <= 'f' {
    Some(ch.to_int() - 'a'.to_int() + 10)
  } else if ch >= 'A' && ch <= 'F' {
    Some(ch.to_int() - 'A'.to_int() + 10)
  } else {
    None
  }
}

///|
/// Minimal percent-encoding for link destinations. Non-ASCII characters stay
/// readable because every supported platform handles UTF-8 file names.
pub fn percent_encode_path(input : String) -> String {
  let out = StringBuilder()
  for ch in input {
    if ch == ' ' {
      out.write_string("%20")
    } else if ch == '%' {
      out.write_string("%25")
    } else if ch == '#' {
      out.write_string("%23")
    } else if ch == '[' {
      out.write_string("%5B")
    } else if ch == ']' {
      out.write_string("%5D")
    } else if ch == '(' {
      out.write_string("%28")
    } else if ch == ')' {
      out.write_string("%29")
    } else {
      out.write_char(ch)
    }
  }
  out.to_string()
}

///|
/// A case-folded key used only to detect ambiguous case-insensitive
/// collisions between resources. It is never written to a link.
pub fn path_case_key(path : String) -> String {
  path.to_lower()
}

///|
/// Deterministic lexicographic comparison over UTF-16 code units. The core
/// string comparison is not used for user-visible ordering because its
/// ordering is not the byte-wise/alphabetical order a file manager expects.
pub fn compare_text(a : String, b : String) -> Int32 {
  let ac = a.to_array()
  let bc = b.to_array()
  let limit = ac.length().min(bc.length())
  for i in 0..<limit {
    if ac[i] < bc[i] {
      return -1
    }
    if ac[i] > bc[i] {
      return 1
    }
  }
  if ac.length() < bc.length() {
    -1
  } else if ac.length() > bc.length() {
    1
  } else {
    0
  }
}
