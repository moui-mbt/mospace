///|
async fn exists_abs(abs : String) -> Bool raise @filesystem.FsError {
  @afs.exists(abs) catch {
    err =>
      raise @filesystem.FsError::IoFailed(
        operation="exists",
        path=abs,
        reason=err.to_string(),
      )
  }
}

///|
async fn ensure_dir_abs(abs : String) -> Unit raise @filesystem.FsError {
  if exists_abs(abs) {
    return
  }
  @afs.mkdir(abs, recursive=true) catch {
    err =>
      raise @filesystem.FsError::IoFailed(
        operation="mkdir",
        path=abs,
        reason=err.to_string(),
      )
  }
}

///|
async fn write_internal_atomic(
  abs : String,
  content : String,
) -> Unit raise @filesystem.FsError {
  let parent = @filesystem.absolute_parent(abs)
  ensure_dir_abs(parent)
  let temp = @filesystem.temp_sibling(abs, now_nonce())
  @afs.write_file(temp, @utf8.encode(content), create_mode=CreateNew, sync=Full) catch {
    err => {
      @afs.remove(temp) catch {
        _ => ()
      }
      raise @filesystem.FsError::IoFailed(
        operation="write",
        path=abs,
        reason=err.to_string(),
      )
    }
  }
  @afs.rename(temp, abs, replace=true) catch {
    err => {
      @afs.remove(temp) catch {
        _ => ()
      }
      raise @filesystem.FsError::IoFailed(
        operation="rename",
        path=abs,
        reason=err.to_string(),
      )
    }
  }
}

///|
let recovery_nonce : Ref[Int64] = Ref(0)

///|
fn now_nonce() -> Int64 {
  let value = recovery_nonce.val
  recovery_nonce.val = value + 1
  value
}

///|
/// Persist a draft before acknowledging an autosave. The record contains the
/// editor text, encoding, line ending and the disk revision it was based on.
pub async fn save_draft(
  root : String,
  record : DraftRecord,
) -> Unit raise @filesystem.FsError {
  let dir = @filesystem.absolute_path(root, draft_directory(root))
  ensure_dir_abs(dir)
  let target = dir + "/" + draft_file_name(record.path)
  write_internal_atomic(target, draft_to_json(record))
}

///|
pub async fn discard_draft(
  root : String,
  path : String,
) -> Unit raise @filesystem.FsError {
  let dir = @filesystem.absolute_path(root, draft_directory(root))
  let target = dir + "/" + draft_file_name(path)
  if exists_abs(target) {
    @afs.remove(target) catch {
      err =>
        raise @filesystem.FsError::IoFailed(
          operation="delete-draft",
          path=target,
          reason=err.to_string(),
        )
    }
  }
}

///|
/// List all readable drafts. Corrupt drafts are skipped, not deleted, so a
/// future version can attempt recovery instead of losing user text.
pub async fn list_drafts(
  root : String,
) -> Array[DraftRecord] raise @filesystem.FsError {
  let dir = @filesystem.absolute_path(root, draft_directory(root))
  if !exists_abs(dir) {
    return []
  }
  let names = @afs.readdir(dir, include_hidden=true, sort=true) catch {
    err =>
      raise @filesystem.FsError::IoFailed(
        operation="list-drafts",
        path=dir,
        reason=err.to_string(),
      )
  }
  let records : Array[DraftRecord] = []
  for name in names {
    if !name.has_suffix(".json") {
      continue
    }
    let text = @afs.read_file(dir + "/" + name) catch { _ => continue }
    let decoded = @utf8.decode_lossy(text.binary(), ignore_bom=false)
    match parse_draft(decoded) {
      Some(record) => records.push(record)
      None => ()
    }
  }
  records
}

///|
pub async fn begin_operation(
  root : String,
  record : OperationRecord,
) -> Unit raise @filesystem.FsError {
  let dir = @filesystem.absolute_path(root, operation_directory(root))
  ensure_dir_abs(dir)
  write_internal_atomic(
    dir + "/" + record.id + ".json",
    operation_to_json(record),
  )
}

///|
pub async fn load_operation(
  root : String,
  id : String,
) -> OperationRecord? raise @filesystem.FsError {
  let dir = @filesystem.absolute_path(root, operation_directory(root))
  let target = dir + "/" + id + ".json"
  if !exists_abs(target) {
    return None
  }
  let text = @afs.read_file(target) catch { _ => return None }
  let decoded = @utf8.decode_lossy(text.binary(), ignore_bom=false)
  parse_operation(decoded)
}

///|
pub async fn list_pending_operations(
  root : String,
) -> Array[OperationRecord] raise @filesystem.FsError {
  let dir = @filesystem.absolute_path(root, operation_directory(root))
  if !exists_abs(dir) {
    return []
  }
  let names = @afs.readdir(dir, include_hidden=true, sort=true) catch {
    _ => return []
  }
  let records : Array[OperationRecord] = []
  for name in names {
    if !name.has_suffix(".json") {
      continue
    }
    let text = @afs.read_file(dir + "/" + name) catch { _ => continue }
    let decoded = @utf8.decode_lossy(text.binary(), ignore_bom=false)
    match parse_operation(decoded) {
      Some(record) => if record.state is Pending { records.push(record) }
      None => ()
    }
  }
  records
}

///|
pub async fn finish_operation(
  root : String,
  record : OperationRecord,
) -> Unit raise @filesystem.FsError {
  let dir = @filesystem.absolute_path(root, operation_directory(root))
  ensure_dir_abs(dir)
  write_internal_atomic(
    dir + "/" + record.id + ".json",
    operation_to_json(record),
  )
}

///|
pub fn new_operation(
  id : String,
  kind : String,
  steps : Array[OperationStep],
  created_at_ms : Int64,
) -> OperationRecord {
  { id, kind, steps, state: Pending, created_at_ms, error: "", }
}
