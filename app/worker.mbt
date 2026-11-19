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
  Ai(
    config~ : @ai.ProviderConfig,
    messages~ : Array[@ai.ChatMessage],
    request_id~ : UInt64,
    emit~ : (Msg) -> Unit,
  )
}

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
