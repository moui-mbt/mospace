///|
/// One file preserved in the workspace trash. `stamp` groups files deleted in
/// one batch; `path` is the original workspace-relative path.
#derive(Eq, Debug, ToJson)
pub(all) struct TrashEntry {
  stamp : String
  path : String
}

///|
fn trash_root_rel() -> String {
  ".mospace/trash"
}

///|
fn join_trash_rel(stamp : String, path : String) -> String {
  trash_root_rel() + "/" + stamp + "/" + path
}

///|
fn collect_trash_files(
  abs : String,
  prefix : String,
  stamp : String,
  out : Array[TrashEntry],
) -> Unit raise FsError {
  let names = @xfs.read_dir(abs) catch {
    err =>
      raise FsError::IoFailed(
        operation="list-trash",
        path=prefix,
        reason=sync_io_reason(err),
      )
  }
  for name in names {
    let child_abs = abs + "/" + name
    let child_rel = if prefix == "" {
      name.to_string()
    } else {
      prefix + "/" + name
    }
    let is_dir = @xfs.is_dir(child_abs) catch { _ => false }
    if is_dir {
      collect_trash_files(child_abs, child_rel, stamp, out)
    } else {
      out.push({ stamp, path: child_rel, })
    }
  }
}

///|
/// All files currently held in `<root>/.mospace/trash`. Entries are ordered by
/// deletion batch (newest stamp first) and then by original path, so the panel
/// shows recent deletions first without needing timestamps from the platform.
pub fn list_trash_sync(root : String) -> Array[TrashEntry] raise FsError {
  let abs = absolute_path(root, trash_root_rel())
  if !@xfs.path_exists(abs) {
    return []
  }
  let stamps = @xfs.read_dir(abs) catch {
    err =>
      raise FsError::IoFailed(
        operation="list-trash-root",
        path=trash_root_rel(),
        reason=sync_io_reason(err),
      )
  }
  let entries : Array[TrashEntry] = []
  for stamp in stamps {
    let stamp_abs = abs + "/" + stamp
    let is_dir = @xfs.is_dir(stamp_abs) catch { _ => false }
    if is_dir {
      collect_trash_files(stamp_abs, "", stamp.to_string(), entries)
    }
  }
  entries.sort_by((a, b) => {
    let by_stamp = @domain.compare_text(b.stamp, a.stamp)
    if by_stamp != 0 {
      by_stamp
    } else {
      @domain.compare_text(a.path, b.path)
    }
  })
  entries
}

///|
fn delete_trash_tree(abs : String, rel : String) -> Int32 raise FsError {
  let names = @xfs.read_dir(abs) catch {
    err =>
      raise FsError::IoFailed(
        operation="empty-trash-list",
        path=rel,
        reason=sync_io_reason(err),
      )
  }
  let mut removed = 0
  for name in names {
    let child_abs = abs + "/" + name
    let child_rel = if rel == "" { name.to_string() } else { rel + "/" + name }
    let is_dir = @xfs.is_dir(child_abs) catch { _ => false }
    if is_dir {
      removed = removed + delete_trash_tree(child_abs, child_rel)
    } else {
      @xfs.remove_file(child_abs) catch {
        err =>
          raise FsError::IoFailed(
            operation="empty-trash-delete",
            path=child_rel,
            reason=sync_io_reason(err),
          )
      }
      removed = removed + 1
    }
  }
  @xfs.remove_dir(abs) catch {
    _ => ()
  }
  removed
}

///|
/// Permanently delete every file in the workspace trash. Returns the number of
/// files removed. The trash is derived state, so emptying it never touches the
/// authoritative workspace files.
pub fn empty_trash_sync(root : String) -> Int32 raise FsError {
  let abs = absolute_path(root, trash_root_rel())
  if !@xfs.path_exists(abs) {
    return 0
  }
  delete_trash_tree(abs, "")
}

///|
/// Restore one trashed file to its original location. A live file at the same
/// path is never overwritten: the restored copy gets `-1`, `-2`, … like an
/// external import. Returns the restored workspace-relative path.
pub fn restore_trash_entry_sync(
  root : String,
  entry : TrashEntry,
) -> String raise FsError {
  let stamp = entry.stamp.trim().to_owned()
  let original = @domain.normalize_rel(entry.path) catch {
    _ => raise FsError::OutsideWorkspace(path=entry.path)
  }
  if stamp == "" || original == "" {
    raise FsError::IoFailed(
      operation="restore-trash",
      path=entry.path,
      reason="trash entry is missing its batch stamp or original path",
    )
  }
  let source_rel = join_trash_rel(stamp, original)
  let source_abs = absolute_path(root, source_rel)
  if !@xfs.path_exists(source_abs) {
    raise FsError::IoFailed(
      operation="restore-trash",
      path=source_rel,
      reason="the trashed file no longer exists",
    )
  }
  let bytes = @xfs.read_file_to_bytes(source_abs) catch {
    err =>
      raise FsError::IoFailed(
        operation="restore-trash-read",
        path=source_rel,
        reason=sync_io_reason(err),
      )
  }
  let folder = @domain.parent_rel(original) catch { _ => "" }
  let name = @domain.file_name(original) catch { _ => original }
  let target = unique_import_path(root, folder, name)
  create_directory_sync(root, folder)
  let target_abs = absolute_path(root, target)
  let temp = temp_sibling(target_abs, next_temp_nonce())
  @xfs.write_bytes_to_file(temp, bytes) catch {
    err =>
      raise FsError::IoFailed(
        operation="restore-trash-write",
        path=target,
        reason=sync_io_reason(err),
      )
  }
  let status = mospace_rename(fs_c_string(temp), fs_c_string(target_abs))
  if status != 0 {
    @xfs.remove_file(temp) catch {
      _ => ()
    }
    raise FsError::IoFailed(
      operation="restore-trash-rename",
      path=target,
      reason="rename returned " + status.to_string(),
    )
  }
  delete_file_sync(root, source_rel)
  target
}

///|
/// Human-readable one-line summary for status messages.
pub fn TrashEntry::summary(self : TrashEntry) -> String {
  self.path + "（批次 " + self.stamp + "）"
}
