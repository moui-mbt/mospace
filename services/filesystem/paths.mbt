///|
/// Join the absolute workspace root with a canonical relative path. The
/// relative path is validated first, so callers cannot read or write outside
/// the workspace by constructing `../` input.
pub fn absolute_path(root : String, rel : String) -> String raise FsError {
  let normalized = @domain.normalize_rel(rel) catch {
    _ => raise FsError::OutsideWorkspace(path=rel)
  }
  let mut base = root
  while base.length() > 1 && base.has_suffix("/") {
    base = base[:base.length() - 1].to_owned()
  }
  while base.length() > 1 && base.has_suffix("\\") {
    base = base[:base.length() - 1].to_owned()
  }
  if normalized == "" {
    base
  } else {
    base + "/" + normalized
  }
}

///|
/// Parent directory of an absolute path, without touching the file system.
pub fn absolute_parent(path : String) -> String {
  let chars = path.to_array()
  let mut slash = -1
  for i, ch in chars {
    if ch == '/' || ch == '\\' {
      slash = i
    }
  }
  if slash <= 0 {
    path
  } else {
    String::from_array(chars[:slash])
  }
}

///|
/// A sibling temporary name in the same directory, required for an atomic
/// replace on one volume.
pub fn temp_sibling(path : String, nonce : Int64) -> String {
  absolute_parent(path) +
  "/." +
  basename_any(path) +
  ".mospace-tmp-" +
  nonce.to_string()
}

///|
fn basename_any(path : String) -> String {
  let chars = path.to_array()
  let mut slash = -1
  for i, ch in chars {
    if ch == '/' || ch == '\\' {
      slash = i
    }
  }
  String::from_array(chars[slash + 1:])
}

///|
/// The result of checking a save against the last observed disk revision.
#derive(Eq, Debug, ToJson)
pub(all) enum WriteDecision {
  Proceed
  Unchanged
  Conflict
}

///|
/// Decide whether a save may replace the file.
///
/// `expected` is the disk revision the editor loaded. `actual` is the current
/// disk revision (`None` when the file is missing) and `local` is the revision
/// of the text the user is trying to save.
pub fn decide_write(
  expected : @domain.Revision,
  actual : @domain.Revision?,
  local_rev : @domain.Revision,
) -> WriteDecision {
  match actual {
    None => if expected.is_zero() { Proceed } else { Conflict }
    Some(rev) =>
      if rev == local_rev {
        Unchanged
      } else if rev == expected {
        Proceed
      } else {
        Conflict
      }
  }
}

///|
/// Return the workspace-relative path for an absolute path that lives under
/// `root`, or `None` for outside paths. The comparison is exact; callers that
/// need case-insensitive collision detection use `path_case_key`.
pub fn relative_to_root(root : String, absolute : String) -> String? {
  let mut base = root
  while base.length() > 1 && (base.has_suffix("/") || base.has_suffix("\\")) {
    base = base[:base.length() - 1].to_owned()
  }
  if absolute == base {
    return Some("")
  }
  let prefix_slash = base + "/"
  let prefix_backslash = base + "\\"
  let rest = if absolute.has_prefix(prefix_slash) {
    absolute[prefix_slash.length():].to_owned()
  } else if absolute.has_prefix(prefix_backslash) {
    absolute[prefix_backslash.length():].to_owned()
  } else {
    return None
  }
  Some(@domain.normalize_rel(rest)) catch {
    _ => None
  }
}
