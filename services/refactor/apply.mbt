///|
priv struct PreparedFile {
  new_path : String
  old_text : String
  new_text : String
  revision : @domain.Revision
  encoding : @filesystem.TextEncoding
  line_ending : @filesystem.LineEnding
}

///|
fn rename_steps(plan : RenamePlan) -> Array[@recovery.OperationStep] {
  let steps : Array[@recovery.OperationStep] = [
    { from: plan.from_path, to: plan.to_path, phase: "file", },
  ]
  for file in plan.files {
    steps.push({
      from: file.path,
      to: file.path,
      phase: "references:" + file.path + ":" + file.edits.length().to_string(),
    })
  }
  steps
}

///|
/// Execute a rename/move plan.
///
/// Preflight reads and validates every affected document before any file is
/// touched. If a later write fails, already-written documents and the file
/// move are rolled back using the preflight snapshots; the journal records the
/// failure either way.
pub async fn apply_rename(
  root : String,
  index : @index.SearchIndex,
  plan : RenamePlan,
  operation_id : String,
  now_ms : Int64,
) -> Unit raise RenameError {
  if plan.from_path == plan.to_path {
    return
  }
  let prepared : Array[PreparedFile] = []
  for file in plan.files {
    let record = match index.get(file.path) {
      Some(record) => record
      None =>
        raise RenameError::RenameFailed(
          stage="preflight",
          message="indexed document is missing: " + file.path,
        )
    }
    let loaded = @filesystem.load_text_file(root, file.path) catch {
      err =>
        raise RenameError::RenameFailed(
          stage="preflight",
          message="cannot read " + file.path + ": " + error_text(err),
        )
    }
    if loaded.revision != record.revision {
      raise RenameError::RenameFailed(
        stage="preflight",
        message="file changed since indexing: " + file.path,
      )
    }
    let new_text = apply_edits(loaded.text, file.edits) catch {
      err =>
        raise RenameError::RenameFailed(
          stage="preflight",
          message="invalid reference edit in " +
            file.path +
            ": " +
            error_text(err),
        )
    }
    let new_path = if file.path == plan.from_path {
      plan.to_path
    } else {
      file.path
    }
    prepared.push({
      new_path,
      old_text: loaded.text,
      new_text,
      revision: loaded.revision,
      encoding: loaded.encoding,
      line_ending: loaded.line_ending,
    })
  }
  // Refuse to proceed when the destination already exists.
  let destination_exists = @filesystem.file_exists(root, plan.to_path) catch {
    _ => true
  }
  if destination_exists {
    raise RenameError::RenameFailed(
      stage="preflight",
      message="destination already exists: " + plan.to_path,
    )
  }
  let journal = @recovery.new_operation(
    operation_id,
    "rename",
    rename_steps(plan),
    now_ms,
  )
  @recovery.begin_operation(root, journal) catch {
    err =>
      raise RenameError::RenameFailed(stage="journal", message=error_text(err))
  }
  @filesystem.rename_path(root, plan.from_path, plan.to_path) catch {
    err => {
      let failed = {
        ..journal,
        state: @recovery.Failed,
        error: error_text(err),
      }
      @recovery.finish_operation(root, failed) catch {
        _ => ()
      }
      raise RenameError::RenameFailed(
        stage="rename-file",
        message=error_text(err),
      )
    }
  }
  let written : Array[PreparedFile] = []
  for file in prepared {
    let result = @filesystem.write_text_atomic(
      root,
      file.new_path,
      file.new_text,
      file.encoding,
      file.line_ending,
      file.revision,
    ) catch {
      err => {
        rollback(root, written, plan)
        let failed = {
          ..journal,
          state: @recovery.Failed,
          error: "write " + file.new_path + ": " + error_text(err),
        }
        @recovery.finish_operation(root, failed) catch {
          _ => ()
        }
        raise RenameError::RenameFailed(
          stage="write-references",
          message="write failed for " + file.new_path + ": " + error_text(err),
        )
      }
    }
    ignore(result)
    written.push(file)
  }
  let completed = { ..journal, state: @recovery.Completed, }
  @recovery.finish_operation(root, completed) catch {
    err =>
      raise RenameError::RenameFailed(
        stage="journal-complete",
        message=error_text(err),
      )
  }
}

///|
fn error_text(error : Error) -> String {
  match error {
    @filesystem.FsError::IoFailed(operation~, path~, reason~) =>
      operation + " " + path + ": " + reason
    @filesystem.FsError::Conflict(path~, reason~) =>
      "conflict " + path + ": " + reason
    @filesystem.FsError::TargetExists(path~) => "target exists: " + path
    @filesystem.FsError::OutsideWorkspace(path~) => "outside workspace: " + path
    @filesystem.FsError::InvalidUtf8(message~) => message
    _ => error.to_string()
  }
}

///|
async fn write_quiet(
  root : String,
  path : String,
  text : String,
  encoding : @filesystem.TextEncoding,
  line_ending : @filesystem.LineEnding,
  expected : @domain.Revision,
) -> Unit noraise {
  let _ = @filesystem.write_text_atomic(
    root, path, text, encoding, line_ending, expected,
  ) catch {
    _ => return
  }
  ()
}

///|
async fn rename_quiet(
  root : String,
  from : String,
  to : String,
) -> Unit noraise {
  let _ = @filesystem.rename_path(root, from, to) catch { _ => return }
  ()
}

///|
/// Best-effort rollback. Every failure is swallowed because the journal still
/// describes the original operation; the caller reports the original error.
async fn rollback(
  root : String,
  written : Array[PreparedFile],
  plan : RenamePlan,
) -> Unit noraise {
  for i in 0..<written.length() {
    let file = written[written.length() - 1 - i]
    let expected = @domain.content_revision(file.new_text)
    write_quiet(
      root,
      file.new_path,
      file.old_text,
      file.encoding,
      file.line_ending,
      expected,
    )
  }
  if plan.from_path != plan.to_path {
    rename_quiet(root, plan.to_path, plan.from_path)
  }
}
