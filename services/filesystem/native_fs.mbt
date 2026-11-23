///|
/// A text file after strict decoding. `revision` is computed from the
/// normalized editor text and identifies the disk state the editor loaded.
#derive(Eq, Debug, ToJson)
pub(all) struct LoadedFile {
  path : String
  text : String
  encoding : TextEncoding
  line_ending : LineEnding
  revision : @domain.Revision
  size : Int64
  had_lone_cr : Bool
  /// True when only a bounded prefix was read. Such a file opens read-only,
  /// because saving the preview would overwrite the rest of the document.
  truncated : Bool
}

///|
#derive(Eq, Debug, ToJson)
pub(all) struct SaveResult {
  revision : @domain.Revision
  wrote : Bool
  size : Int64
}

///|
#derive(Eq, Debug, ToJson)
pub(all) struct DirectoryEntry {
  path : String
  name : String
  is_dir : Bool
  kind : @domain.ResourceKind
}

///|
let temp_nonce : Ref[Int64] = Ref(0)

///|
fn next_temp_nonce() -> Int64 {
  let current = temp_nonce.val
  temp_nonce.val = current + 1
  current
}

///|
async fn read_bytes_abs(abs : String) -> Bytes raise FsError {
  let size = @afs.file_size(abs) catch {
    err => raise io_error("stat", abs, err)
  }
  if size > 2_147_483_647L {
    raise FsError::IoFailed(
      operation="read",
      path=abs,
      reason="file is larger than the supported single-read limit",
    )
  }
  let file = @afs.open(abs, mode=ReadOnly) catch {
    err => raise io_error("open", abs, err)
  }
  defer file.close()
  file.read_exactly(size.to_int()) catch {
    err => raise io_error("read", abs, err)
  }
}

///|
fn io_error(operation : String, path : String, error : Error) -> FsError {
  FsError::IoFailed(operation~, path~, reason=error.to_string())
}

///|
/// Create a directory tree if needed. `mkdir(recursive=true)` still raises
/// when the final directory already exists on some platforms, so existence is
/// checked first and a non-directory target is always an error.
async fn ensure_directory_abs(abs : String) -> Unit raise FsError {
  let exists = @afs.exists(abs) catch {
    err => raise io_error("stat", abs, err)
  }
  if exists {
    let kind = @afs.kind(abs, follow_symlink=true) catch {
      err => raise io_error("stat", abs, err)
    }
    if kind is @afs.FileKind::Directory {
      return
    }
    raise FsError::IoFailed(
      operation="mkdir",
      path=abs,
      reason="a non-directory entry already exists at this path",
    )
  }
  @afs.mkdir(abs, recursive=true) catch {
    err => raise io_error("mkdir", abs, err)
  }
}

///|
pub async fn file_exists(root : String, rel : String) -> Bool {
  let abs = absolute_path(root, rel) catch { _ => return false }
  @afs.exists(abs)
}

///|
pub async fn load_text_file(
  root : String,
  rel : String,
) -> LoadedFile raise FsError {
  let abs = absolute_path(root, rel)
  let exists = @afs.exists(abs) catch {
    _ =>
      raise FsError::IoFailed(
        operation="exists",
        path=rel,
        reason="stat failed",
      )
  }
  if !exists {
    raise FsError::IoFailed(
      operation="read",
      path=rel,
      reason="file does not exist",
    )
  }
  let bytes = read_bytes_abs(abs)
  let decoded = decode_text(bytes)
  let revision = @domain.content_revision(decoded.text)
  {
    path: rel,
    text: decoded.text,
    encoding: decoded.encoding,
    line_ending: decoded.line_ending,
    revision,
    size: bytes.length().to_int64(),
    had_lone_cr: decoded.had_lone_cr,
    truncated: false,
  }
}

///|
pub async fn read_binary(root : String, rel : String) -> Bytes raise FsError {
  let abs = absolute_path(root, rel)
  read_bytes_abs(abs)
}

///|
/// Atomically replace a text file after checking the disk revision.
///
/// The temporary file is created in the destination directory so the final
/// rename stays on one volume. `expected` is the revision the editor loaded;
/// a changed or deleted file raises `Conflict` instead of being overwritten.
pub async fn write_text_atomic(
  root : String,
  rel : String,
  text : String,
  encoding : TextEncoding,
  line_ending : LineEnding,
  expected : @domain.Revision,
) -> SaveResult raise FsError {
  let abs = absolute_path(root, rel)
  let parent = absolute_parent(abs)
  ensure_directory_abs(parent)
  let local_revision = @domain.content_revision(text)
  let exists_now = @afs.exists(abs) catch {
    err => raise io_error("stat-before-save", rel, err)
  }
  let actual : @domain.Revision? = if exists_now {
    let existing_bytes = read_bytes_abs(abs)
    let existing = decode_text(existing_bytes)
    Some(@domain.content_revision(existing.text))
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
  let temp = temp_sibling(abs, next_temp_nonce())
  @afs.write_file(temp, bytes, create_mode=CreateNew, sync=Full) catch {
    err => {
      @afs.remove(temp) catch {
        _ => ()
      }
      raise io_error("write", rel, err)
    }
  }
  @afs.rename(temp, abs, replace=true) catch {
    err => {
      @afs.remove(temp) catch {
        _ => ()
      }
      raise io_error("rename", rel, err)
    }
  }
  { revision: local_revision, wrote: true, size: bytes.length().to_int64(), }
}

///|
pub async fn write_binary_atomic(
  root : String,
  rel : String,
  bytes : Bytes,
) -> Unit raise FsError {
  let abs = absolute_path(root, rel)
  let parent = absolute_parent(abs)
  ensure_directory_abs(parent)
  let temp = temp_sibling(abs, next_temp_nonce())
  @afs.write_file(temp, bytes, create_mode=CreateNew, sync=Full) catch {
    err => {
      @afs.remove(temp) catch {
        _ => ()
      }
      raise io_error("write", rel, err)
    }
  }
  @afs.rename(temp, abs, replace=true) catch {
    err => {
      @afs.remove(temp) catch {
        _ => ()
      }
      raise io_error("rename", rel, err)
    }
  }
}

///|
pub async fn list_directory(
  root : String,
  rel : String,
  config : @domain.WorkspaceConfig,
  show_hidden : Bool,
) -> Array[DirectoryEntry] raise FsError {
  let abs = absolute_path(root, rel)
  let names = @afs.readdir(abs, include_hidden=true, sort=true) catch {
    err => raise io_error("list", rel, err)
  }
  let entries : Array[DirectoryEntry] = []
  for name in names {
    let child_rel = if rel == "" { name } else { rel + "/" + name }
    if @domain.is_internal_path(child_rel) {
      continue
    }
    let child_abs = abs + "/" + name
    let kind = @afs.kind(child_abs, follow_symlink=false) catch {
      _ => @afs.FileKind::Unknown
    }
    let is_dir = kind is @afs.FileKind::Directory
    let is_symlink = kind is @afs.FileKind::SymLink
    if is_dir {
      if !@domain.should_descend(child_rel, config, show_hidden) {
        continue
      }
      entries.push({
        path: child_rel,
        name,
        is_dir: true,
        kind: @domain.Directory,
      })
    } else {
      if is_symlink && !config.follow_symlinks {
        continue
      }
      if !@domain.should_include_file(child_rel, config, show_hidden) {
        continue
      }
      entries.push({
        path: child_rel,
        name,
        is_dir: false,
        kind: @domain.classify_path(child_rel),
      })
    }
  }
  entries
}

///|
pub async fn create_directory(
  root : String,
  rel : String,
) -> Unit raise FsError {
  let abs = absolute_path(root, rel)
  ensure_directory_abs(abs)
}

///|
/// Rename within the workspace. The caller is responsible for the reference
/// transaction; this primitive never overwrites an existing destination.
pub async fn rename_path(
  root : String,
  from : String,
  to : String,
) -> Unit raise FsError {
  let from_abs = absolute_path(root, from)
  let to_abs = absolute_path(root, to)
  let exists = @afs.exists(to_abs) catch { _ => false }
  if exists {
    raise FsError::TargetExists(path=to)
  }
  let parent = absolute_parent(to_abs)
  ensure_directory_abs(parent)
  @afs.rename(from_abs, to_abs, replace=false) catch {
    err => raise io_error("rename", from, err)
  }
}

///|
/// Move a file into the workspace trash. The trash path preserves the
/// original relative path under a timestamped operation directory.
pub fn trash_path(root : String, rel : String, stamp : String) -> String {
  ignore(root)
  ".mospace/trash/" + stamp + "/" + rel
}

///|
pub async fn move_to_trash(
  root : String,
  rel : String,
  stamp : String,
) -> String raise FsError {
  let target = trash_path(root, rel, stamp)
  rename_path(root, rel, target)
  target
}

///|
pub async fn delete_file(root : String, rel : String) -> Unit raise FsError {
  let abs = absolute_path(root, rel)
  @afs.remove(abs) catch {
    err => raise io_error("delete", rel, err)
  }
}
