///|
/// Synchronous file adapter for the UI thread.
///
/// The async adapter is the preferred path for large scans and network work,
/// but MoUI updates run synchronously. These functions keep the shell usable
/// for normal workspaces; every write still checks the disk revision before
/// replacing a file. They do not provide the atomic temp+rename guarantee of
/// `write_text_atomic` — that remains the async path used by tests and future
/// worker wiring.

///|
fn sync_io_reason(error : @xfs.IOError) -> String {
  match error {
    @xfs.IOError(message) => message
  }
}

///|
pub fn file_exists_sync(root : String, rel : String) -> Bool {
  let abs = absolute_path(root, rel) catch { _ => return false }
  @xfs.path_exists(abs)
}

///|
pub fn list_directory_sync(
  root : String,
  rel : String,
  config : @domain.WorkspaceConfig,
  show_hidden : Bool,
) -> Array[DirectoryEntry] raise FsError {
  let abs = absolute_path(root, rel)
  let names = @xfs.read_dir(abs) catch {
    err =>
      raise FsError::IoFailed(
        operation="list",
        path=rel,
        reason=sync_io_reason(err),
      )
  }
  let entries : Array[DirectoryEntry] = []
  for name in names {
    let child_rel = if rel == "" { name.to_string() } else { rel + "/" + name }
    if @domain.is_internal_path(child_rel) {
      continue
    }
    let child_abs = abs + "/" + name
    let is_dir = @xfs.is_dir(child_abs) catch { _ => false }
    if is_dir {
      if !@domain.should_descend(child_rel, config, show_hidden) {
        continue
      }
      entries.push({
        path: child_rel,
        name: name.to_string(),
        is_dir: true,
        kind: @domain.Directory,
      })
    } else {
      if !@domain.should_include_file(child_rel, config, show_hidden) {
        continue
      }
      entries.push({
        path: child_rel,
        name: name.to_string(),
        is_dir: false,
        kind: @domain.classify_path(child_rel),
      })
    }
  }
  entries
}

///|
pub fn load_text_file_sync(
  root : String,
  rel : String,
) -> LoadedFile raise FsError {
  let abs = absolute_path(root, rel)
  let bytes = @xfs.read_file_to_bytes(abs) catch {
    err =>
      raise FsError::IoFailed(
        operation="read",
        path=rel,
        reason=sync_io_reason(err),
      )
  }
  let decoded = decode_text(bytes)
  {
    path: rel,
    text: decoded.text,
    encoding: decoded.encoding,
    line_ending: decoded.line_ending,
    revision: @domain.content_revision(decoded.text),
    size: bytes.length().to_int64(),
    had_lone_cr: decoded.had_lone_cr,
  }
}

///|
pub fn write_text_sync(
  root : String,
  rel : String,
  text : String,
  encoding : TextEncoding,
  line_ending : LineEnding,
  expected : @domain.Revision,
) -> SaveResult raise FsError {
  let abs = absolute_path(root, rel)
  let parent = absolute_parent(abs)
  create_directory_sync(
    root,
    if rel == "" {
      ""
    } else {
      @domain.parent_rel(rel) catch {
        _ => ""
      }
    },
  )
  ignore(parent)
  let local_revision = @domain.content_revision(text)
  let actual : @domain.Revision? = if @xfs.path_exists(abs) {
    let existing = load_text_file_sync(root, rel)
    Some(existing.revision)
  } else {
    None
  }
  match decide_write(expected, actual, local_revision) {
    Conflict =>
      raise FsError::Conflict(
        path=rel,
        reason="the file changed on disk after it was opened",
      )
    Unchanged =>
      return {
        revision: local_revision,
        wrote: false,
        size: text.length().to_int64(),
      }
    Proceed => ()
  }
  let bytes = encode_text(text, encoding, line_ending)
  @xfs.write_bytes_to_file(abs, bytes) catch {
    err =>
      raise FsError::IoFailed(
        operation="write",
        path=rel,
        reason=sync_io_reason(err),
      )
  }
  { revision: local_revision, wrote: true, size: bytes.length().to_int64(), }
}

///|
pub fn create_directory_sync(root : String, rel : String) -> Unit raise FsError {
  let abs = absolute_path(root, rel)
  if @xfs.path_exists(abs) {
    return
  }
  let parent = @domain.parent_rel(rel) catch { _ => "" }
  if parent != "" {
    create_directory_sync(root, parent)
  }
  @xfs.create_dir(abs) catch {
    err =>
      raise FsError::IoFailed(
        operation="mkdir",
        path=rel,
        reason=sync_io_reason(err),
      )
  }
}

///|
pub fn move_to_trash_sync(
  root : String,
  rel : String,
  stamp : String,
) -> String raise FsError {
  let target = trash_path(root, rel, stamp)
  let bytes = read_binary_sync(root, rel)
  create_directory_sync(root, @domain.parent_rel(target) catch { _ => "" })
  let abs_target = absolute_path(root, target)
  @xfs.write_bytes_to_file(abs_target, bytes) catch {
    err =>
      raise FsError::IoFailed(
        operation="trash-write",
        path=target,
        reason=sync_io_reason(err),
      )
  }
  delete_file_sync(root, rel)
  target
}

///|
pub fn read_binary_sync(root : String, rel : String) -> Bytes raise FsError {
  let abs = absolute_path(root, rel)
  @xfs.read_file_to_bytes(abs) catch {
    err =>
      raise FsError::IoFailed(
        operation="read",
        path=rel,
        reason=sync_io_reason(err),
      )
  }
}

///|
pub fn delete_file_sync(root : String, rel : String) -> Unit raise FsError {
  let abs = absolute_path(root, rel)
  @xfs.remove_file(abs) catch {
    err =>
      raise FsError::IoFailed(
        operation="delete",
        path=rel,
        reason=sync_io_reason(err),
      )
  }
}

///|
#borrow(from, to)
extern "C" fn mospace_rename(from : Bytes, to : Bytes) -> Int32 = "mospace_rename"

///|
fn fs_c_string(value : String) -> Bytes {
  @utf8.encode(value) + Bytes::make(1, b'\x00')
}

///|
/// Atomic synchronous save: write a sibling temp file, then rename over the
/// destination. The disk revision check is identical to the async path.
pub fn write_text_atomic_sync(
  root : String,
  rel : String,
  text : String,
  encoding : TextEncoding,
  line_ending : LineEnding,
  expected : @domain.Revision,
) -> SaveResult raise FsError {
  let abs = absolute_path(root, rel)
  let parent_rel = @domain.parent_rel(rel) catch { _ => "" }
  create_directory_sync(root, parent_rel)
  let local_revision = @domain.content_revision(text)
  let actual : @domain.Revision? = if @xfs.path_exists(abs) {
    let existing = load_text_file_sync(root, rel)
    Some(existing.revision)
  } else {
    None
  }
  match decide_write(expected, actual, local_revision) {
    Conflict =>
      raise FsError::Conflict(
        path=rel,
        reason="the file changed on disk after it was opened",
      )
    Unchanged =>
      return {
        revision: local_revision,
        wrote: false,
        size: text.length().to_int64(),
      }
    Proceed => ()
  }
  let temp = temp_sibling(abs, next_temp_nonce())
  let bytes = encode_text(text, encoding, line_ending)
  @xfs.write_bytes_to_file(temp, bytes) catch {
    err =>
      raise FsError::IoFailed(
        operation="write-temp",
        path=rel,
        reason=sync_io_reason(err),
      )
  }
  let status = mospace_rename(fs_c_string(temp), fs_c_string(abs))
  if status != 0 {
    @xfs.remove_file(temp) catch {
      _ => ()
    }
    raise FsError::IoFailed(
      operation="atomic-rename",
      path=rel,
      reason="rename returned " + status.to_string(),
    )
  }
  { revision: local_revision, wrote: true, size: bytes.length().to_int64(), }
}

///|
pub fn rename_path_sync(
  root : String,
  from : String,
  to : String,
) -> Unit raise FsError {
  let from_abs = absolute_path(root, from)
  let to_abs = absolute_path(root, to)
  if @xfs.path_exists(to_abs) {
    raise FsError::TargetExists(path=to)
  }
  create_directory_sync(root, @domain.parent_rel(to) catch { _ => "" })
  if mospace_rename(fs_c_string(from_abs), fs_c_string(to_abs)) != 0 {
    raise FsError::IoFailed(
      operation="rename",
      path=from,
      reason="target platform rename failed",
    )
  }
}
