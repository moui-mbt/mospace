///|
/// A background job carries plain data plus a synchronous message callback.
/// The callback is safe to store; the worker performs the async I/O and emits
/// results back to the UI.
pub(all) enum Job {
  ListDir(root~ : String, path~ : String, emit~ : (Msg) -> Unit)
  LoadFile(root~ : String, path~ : String, emit~ : (Msg) -> Unit)
  SaveFile(
    root~ : String,
    path~ : String,
    text~ : String,
    revision~ : @domain.Revision,
    emit~ : (Msg) -> Unit,
  )
  Trash(root~ : String, path~ : String, stamp~ : String, emit~ : (Msg) -> Unit)
  ListTrash(root~ : String, emit~ : (Msg) -> Unit)
  RestoreTrash(
    root~ : String,
    entry~ : @filesystem.TrashEntry,
    emit~ : (Msg) -> Unit,
  )
  EmptyTrash(root~ : String, emit~ : (Msg) -> Unit)
  Rename(
    root~ : String,
    plan~ : @refactor.RenamePlan,
    index~ : @index.SearchIndex,
    operation_id~ : String,
    emit~ : (Msg) -> Unit,
  )
  NewNote(root~ : String, path~ : String, text~ : String, emit~ : (Msg) -> Unit)
  LoadWorkspaceConfig(root~ : String, emit~ : (Msg) -> Unit)
  SaveWorkspaceConfig(root~ : String, text~ : String, emit~ : (Msg) -> Unit)
  Ai(
    config~ : @ai.ProviderConfig,
    messages~ : Array[@ai.ChatMessage],
    request_id~ : UInt64,
    emit~ : (Msg) -> Unit,
  )
  /// Remote folder work runs here so the window never waits on ssh latency.
  RemoteList(target~ : @remote.Target, path~ : String, emit~ : (Msg) -> Unit)
  RemoteRead(target~ : @remote.Target, path~ : String, emit~ : (Msg) -> Unit)
  RemoteWrite(
    target~ : @remote.Target,
    store_path~ : String,
    path~ : String,
    text~ : String,
    expected_revision~ : @domain.Revision,
    force~ : Bool,
    emit~ : (Msg) -> Unit,
  )
  /// One tick of the terminal panel's poll loop. It is a queued job rather than
  /// a timer subscription because the host timer source is not usable on every
  /// backend: the X11 host has no GLib main loop, so `g_timeout_add` never fires
  /// there and the panel would never drain PTY output.
  TerminalTick(emit~ : (Msg) -> Unit)
}

///|
/// How many queue consumers the entry points run. One worker ran every job in
/// arrival order, so a single `ssh` call held the terminal's poll tick and every
/// pending edit behind it for as long as the host took to answer — the "connects,
/// then everything feels stuck" report. The jobs are independent, so a slow
/// network job now sits on its own worker while the rest keep draining.
pub const WORKER_COUNT : Int32 = 3

///|
/// How long one poll job waits before the panel drains the PTY queue again.
/// 20 polls per second is enough that shell output shows up as it is produced.
const TERMINAL_POLL_MILLIS : Int32 = 50

///|
pub async fn run_job(job : Job) -> Unit {
  match job {
    ListDir(root~, path~, emit~) => {
      let result = Ok(
        @filesystem.list_directory_sync(
          root,
          path,
          @domain.WorkspaceConfig::default(),
          false,
        ),
      ) catch {
        err => Err(err.to_string())
      }
      emit(DirLoaded(path, result))
    }
    LoadFile(root~, path~, emit~) => {
      let result = Ok(@filesystem.load_text_file_sync(root, path)) catch {
        err => Err(err.to_string())
      }
      emit(FileLoaded(path, result))
    }
    SaveFile(root~, path~, text~, revision~, emit~) => {
      let result = Ok(
        @filesystem.write_text_atomic_sync(
          root,
          path,
          text,
          @filesystem.Utf8,
          @filesystem.Lf,
          revision,
        ),
      ) catch {
        err => Err(err.to_string())
      }
      emit(FileSaved(path, result))
    }
    Trash(root~, path~, stamp~, emit~) => {
      let result = try {
        ignore(@filesystem.move_to_trash_sync(root, path, stamp))
        Ok(path)
      } catch {
        err => Err(err.to_string())
      }
      emit(TrashDone(result))
    }
    ListTrash(root~, emit~) => {
      let result = Ok(@filesystem.list_trash_sync(root)) catch {
        err => Err(err.to_string())
      }
      emit(TrashListLoaded(result))
    }
    RestoreTrash(root~, entry~, emit~) => {
      let result = Ok(@filesystem.restore_trash_entry_sync(root, entry)) catch {
        err => Err(err.to_string())
      }
      emit(TrashRestoreDone(result))
    }
    EmptyTrash(root~, emit~) => {
      let result = Ok(@filesystem.empty_trash_sync(root)) catch {
        err => Err(err.to_string())
      }
      emit(TrashEmptyDone(result))
    }
    Rename(root~, plan~, index~, operation_id~, emit~) => {
      let result = try {
        @refactor.apply_rename(root, index, plan, operation_id, 0L)
        Ok(plan.to_path)
      } catch {
        err => Err(err.to_string())
      }
      emit(RenameApplied(result))
    }
    NewNote(root~, path~, text~, emit~) => {
      let result = Ok(
        @filesystem.write_text_atomic_sync(
          root,
          path,
          text,
          @filesystem.Utf8,
          @filesystem.Lf,
          @domain.Revision::zero(),
        ),
      ) catch {
        err => Err(err.to_string())
      }
      emit(NewNoteSaved(path, result))
    }
    LoadWorkspaceConfig(root~, emit~) => {
      let text : String? = Some(
        @filesystem.load_text_file_sync(root, ".mospace/workspace.json").text,
      ) catch {
        _ => None
      }
      emit(WorkspaceConfigLoaded(text))
    }
    SaveWorkspaceConfig(root~, text~, emit~) => {
      let result = Ok(
        @filesystem.write_text_atomic_sync(
          root,
          ".mospace/workspace.json",
          text,
          @filesystem.Utf8,
          @filesystem.Lf,
          @domain.Revision::zero(),
        ),
      ) catch {
        err => Err(err.to_string())
      }
      emit(
        WorkspaceConfigSaved(
          match result {
            Ok(_) => Ok(())
            Err(message) => Err(message)
          },
        ),
      )
    }
    TerminalTick(emit~) => {
      @async.sleep(TERMINAL_POLL_MILLIS)
      emit(TerminalPoll)
    }
    RemoteList(target~, path~, emit~) => {
      let result = Ok(@remote.list_dir(target~, path~)) catch {
        err => Err(err.to_string())
      }
      emit(RemoteListed(path, result))
    }
    RemoteRead(target~, path~, emit~) => {
      let result = Ok(@remote.read_file(target~, path~)) catch {
        err => Err(err.to_string())
      }
      emit(RemoteFileLoaded(path, result))
    }
    RemoteWrite(
      target~,
      store_path~,
      path~,
      text~,
      expected_revision~,
      force~,
      emit~,
    ) => {
      // A normal save re-reads the remote file first. When its content no
      // longer matches the revision the tab was loaded/saved from, the write
      // stops at the conflict prompt instead of clobbering an external edit.
      // `force` is the user's explicit "overwrite anyway" on the next save.
      let check : Result[Bool, String] = if force {
        Ok(false)
      } else {
        let current : Result[String, String] = Ok(
          @remote.read_file(target~, path~),
        ) catch {
          err => Err(err.to_string())
        }
        match current {
          Ok(remote_text) =>
            Ok(@domain.content_revision(remote_text) != expected_revision)
          Err(message) => Err(message)
        }
      }
      match check {
        Ok(conflict) =>
          if conflict {
            emit(RemoteSaveConflict(store_path))
          } else {
            let result : Result[Unit, String] = try {
              @remote.write_file(target~, path~, text~)
              Ok(())
            } catch {
              err => Err(err.to_string())
            }
            emit(RemoteSaved(store_path, result))
          }
        Err(message) => emit(RemoteSaved(store_path, Err(message)))
      }
    }
    Ai(config~, messages~, request_id~, emit~) => {
      let result = @ai.complete(config, messages, false, () => false)
      let mapped = match result {
        Ok(text) => Ok(text)
        Err(err) => Err(err.user_message())
      }
      emit(AiFinished(request_id, mapped))
    }
  }
}
