///|
pub(all) enum Msg {
  OpenFolderRequested
  FolderPicked(String)
  WorkspaceOpened(String)
  DirLoaded(String, Result[Array[@filesystem.DirectoryEntry], String])
  ToggleDir(String)
  SelectFile(String)
  /// One file-tree key press: the row that received it plus the raw event.
  TreeNavKey(String, @core.KeyboardEvent)
  FileLoaded(String, Result[@filesystem.LoadedFile, String])
  /// One frame of chunked document loading; carries no payload because the
  /// active loads already live in the model keyed by path.
  FileLoadTick
  DraftChanged(String, String)
  SaveRequested(String)
  FileSaved(String, Result[@filesystem.SaveResult, String])
  CloseTabRequested(String)
  CloseOtherTabsRequested(String)
  ToggleTabPinnedRequested(String)
  /// Reorder inside the source strip or move/split into another pane.
  TabDrag(Int32, String, @core.DragGesturePhase, @core.Point)
  /// Reopen the most recently closed tab (⌘⇧T).
  UndoCloseTabRequested
  Noop
  ContextMenuOpened(ContextTarget)
  /// File-tree actions that open the shared name/path prompt.
  NewFileInFolderRequested(String)
  NewFolderInFolderRequested(String)
  /// Rename or move one path; the prompt value is a name or a folder.
  RenamePathRequested(String)
  MovePathRequested(String)
  /// Reveal a path's containing folder in the workspace tree.
  RevealPathRequested(String)
  PromptChanged(String)
  PromptAccept
  PromptClose
  /// Disk result of a create action: whether it was a file, plus the path.
  PromptCreated(Bool, Result[String, String])
  TrashPathRequested(String)
  ClosePaneById(Int32)
  SplitRequested
  SplitPane(@workbench.SplitDirection)
  CloseSplitRequested
  ClosePaneRequested
  FocusPane(Int32)
  ToggleMaximizePane
  MaximizePane(Int32)
  ApplyLayoutPreset(@workbench.LayoutPreset)
  FocusPaneStep(Int32)
  EqualizePane(Int32)
  PaneDrag(Int32, @core.DragGesturePhase, @core.Point)
  ToggleSidebar
  ToggleInspector
  ToggleFocusMode
  SearchChanged(String)
  SearchOpenFirst
  SearchTag(String)
  PaletteOpen(PaletteMode)
  PaletteClose
  PaletteModeChanged(PaletteMode)
  PaletteQueryChanged(String)
  PaletteMove(Int32)
  PaletteActivateIndex(Int32)
  PaletteRunSelected
  OpenLocation(String, Int32)
  JumpToOffset(Int32)
  BackRequested
  ForwardRequested
  NextTabRequested
  PrevTabRequested
  /// Open the hidden-tab picker for a group, anchored below the strip's right
  /// edge. The point is in window coordinates, like `pane_bounds`.
  TabOverflowOpened(Int32, @core.Point)
  TabOverflowClosed
  SetInspectorTab(InspectorTab)
  SetSidebarTab(SidebarTab)
  SetFileViewMode(FileViewMode)
  PaneResize(ResizeTarget, @core.DragGesturePhase, Double, Double)
  ResetPaneSize(ResizeTarget)
  PaneHover(ResizeTarget, Bool)
  RowHover(String, Bool)
  GridFolderChanged(String)
  GridFolderUp
  ImportFileRequested
  ImportFilesRequested(Array[String], String)
  ImportPicked(String, String)
  FilesImported(String, @filesystem.ImportOutcome)
  CopyWikiLinkRequested
  AiQuestionChanged(String)
  AiAsk
  AiFinished(UInt64, Result[String, String])
  AiCancel
  AiInsertRequested
  ClipboardWriteRequested(String)
  ClipboardWritten(Result[Unit, String])
  NewNoteRequested
  NewNoteSaved(String, Result[@filesystem.SaveResult, String])
  /// Open another application window on the current workspace.
  NewWindowRequested
  /// Close the focused application window (⌘⇧W).
  CloseWindowRequested
  /// Sample the native key window while a multi-window host is active.
  WindowFocusTick
  RefreshRequested
  StatusMessage(String)
  /// One timer sample while a transient status toast is visible.
  NoticeTick
  /// The reader dismissed the toast before its deadline.
  ToastDismissed
  ActivateTab(String)
  ActivateTabInGroup(Int32, String)
  FocusGroup(Int32)
  CodeScrolled(Double)
  /// Caret moved in the editable code surface. Used only to keep the
  /// controlled scroll window following the caret.
  CodeCaretChanged(Int32)
  ToggleSourceMode
  ToggleReadMode
  ToggleCodeMode
  ProviderEndpointChanged(String)
  ProviderModelChanged(String)
  ProviderKeyChanged(String)
  SettingsOpen
  SettingsClose
  SettingsSectionSelected(SettingsSection)
  AppSettingsLoaded(String?)
  AppSettingsSaved
  SetNoteOpenMode(@domain.NoteOpenMode)
  SetLanguage(@domain.Language)
  SetThemeMode(@domain.ThemeMode)
  ThemeAccentChanged(String)
  ThemeAccentReset
  /// Sample the host light/dark appearance. The timer only runs while the
  /// preference is `SystemMode`; a probe that cannot reach the host is a
  /// quiet no-op so it never displaces real status feedback.
  SystemThemePoll
  SystemThemeLoaded(@core.ColorScheme)
  SystemThemeUnavailable
  ReadingWidthStep(Int32)
  TerminalShellChanged(String)
  TerminalFontStep(Int32)
  TerminalScrollbackStep(Int32)
  RemoteIdentityChanged(String)
  RemotePortStep(Int32)
  RemoteTimeoutStep(Int32)
  WorkspaceConfigLoaded(String?)
  WorkspaceConfigSaved(Result[Unit, String])
  WorkspaceConfigSaveRequested
  WorkspaceIgnoreChanged(String)
  WorkspaceFollowSymlinksChanged(Bool)
  TerminalToggle
  /// Open a new terminal pane beside the active one (and start its shell).
  NewTerminalRequested
  TerminalStartRequested(Int32)
  TerminalStopRequested(Int32)
  TerminalKey(Int32, @core.KeyboardEvent)
  TerminalTextInput(Int32, String)
  TerminalInterrupt(Int32)
  TerminalClear(Int32)
  TerminalPoll
  TerminalScrolled(Int32, Double)
  /// Wheel event over a pane's grid. Drag scrolling is disabled so a vertical
  /// drag selects rows instead of being claimed by the scroll container; the
  /// wheel drives the transcript offset here.
  TerminalWheel(Int32, Double)
  TerminalFollow(Int32)
  /// Mouse selection over a pane's character grid. Every phase comes from the
  /// same pointer stream, so the anchor and focus always share one coordinate
  /// space.
  TerminalSelected(Int32, @core.PointerPhase, Int32, Int32)
  TerminalCopy(Int32)
  /// Edit > Copy: copy whichever terminal pane owns the keyboard.
  TerminalCopyFocused
  /// Read the system clipboard and send its text to the pane's shell.
  TerminalPasteRequested(Int32)
  TerminalPasteFinished(Int32, Result[String, String])
  RemoteToggle
  RemoteHostChanged(String)
  RemoteConnectRequested
  RemoteListed(String, Result[@remote.Listing, String])
  RemoteOpenEntry(String)
  RemoteToggleDir(String)
  RemoteCollapseAll
  RemoteFileLoaded(String, Result[String, String])
  RemoteSaved(String, Result[Unit, String])
  RemoteSaveConflict(String)
  RenameChanged(String)
  RenameApplyRequested
  RenameApplied(Result[String, String])
  TrashRequested
  TrashDone(Result[String, String])
  TrashListLoaded(Result[Array[@filesystem.TrashEntry], String])
  TrashRestoreRequested(String, String)
  TrashRestoreDone(Result[String, String])
  TrashEmptyRequested
  TrashEmptyDone(Result[Int32, String])
  LinkAtOffsetClicked(String, Int32)
  LinkTargetClicked(String, String)
  LinkTargetClickedInGroup(Int32, String, String)
  LayoutLoaded(String?)
  LayoutSaved
  RecentLoaded(String, String?)
  RecentSaved
  CodeFindChanged(String)
  CodeFindNext
  CodeFindPrev
  CodeLineClicked(Int32)
  CodeCopySelectionRequested
  CodeExplainRequested
  NoteSelectionChanged(Int32, Int32)
  AiOrganizeRequested
  AiSuggestLinksRequested
  AiReplaceSelectionRequested
  NoteTransaction(String, @moui_richtext.MarkdownEditTransaction)
  NoteFindChanged(String)
  NoteFindNext
  NoteFindPrev
  NoteFindOpened
  NoteReplaceOpened
  NoteFindClosed
  NoteReplaceChanged(String)
  NoteFindOptionToggled(FindOption)
  NoteReplaceCurrent
  NoteReplaceAll
  FormatCommandRequested(@moui_richtext.MarkdownEditorCommand)
  UndoRequested
  RedoRequested
}

///|
/// Cancel handle for an effect task whose message arrives from the worker.
///
/// The runtime retires a task as soon as its `start` returns when `start` gives
/// back no cancel function, and a retired task's `emit` is a no-op. A task that
/// hands `emit` to a queued job must therefore return a handle: this one does
/// nothing, because such a task retires on its first and only message anyway.
fn job_cancel() -> () -> Unit {
  () => ()
}

///|
fn enqueue(model : AppModel, job : Job) -> Unit {
  let queued = model.queue.try_put(job) catch { _ => false }
  if !queued {
    model.set_status(
      trm(
        model, "后台任务队列不可用，请稍后重试。", "Background task queue is unavailable; try again later.",
      ),
      true,
    )
  }
}

///|
/// Move the code find highlight one matching line forward or backward, wrapping
/// at either end. The selected range can be a single line or a click-drag
/// range, so a line strictly beyond the range is used when the current
/// highlight is not itself a match.
fn code_find_step(
  model : AppModel,
  matches : Array[Int32],
  step : Int32,
) -> Unit {
  let count = matches.length()
  model.code_find_count = count
  if count == 0 {
    model.code_find_index = 0
    return
  }
  let mut selected = if step > 0 { matches[0] } else { matches[count - 1] }
  if step > 0 {
    let mut found = false
    for line in matches {
      if line > model.code_sel_end {
        selected = line
        found = true
        break
      }
    }
    if !found {
      selected = matches[0]
    }
  } else {
    let mut found = false
    for index in 0..<count {
      let line = matches[count - 1 - index]
      if line < model.code_sel_start {
        selected = line
        found = true
        break
      }
    }
    if !found {
      selected = matches[count - 1]
    }
  }
  model.code_sel_start = selected
  model.code_sel_end = selected
  let mut position = 1
  for index, line in matches {
    if line == selected {
      position = index + 1
      break
    }
  }
  model.code_find_index = position
  model.code_scroll = (selected - 4).max(0).to_double() * CODE_LINE_HEIGHT
  model.set_status(
    trm(model, "代码匹配 ", "Code match ") +
    position.to_string() +
    "/" +
    count.to_string() +
    trm(model, " 行", " lines"),
    false,
  )
}

///|
fn note_view(
  path : String,
  open_mode : @domain.NoteOpenMode,
) -> @workbench.DocumentView {
  let kind = @domain.classify_path(path)
  if kind is @domain.Markdown {
    // The settings page decides how a Markdown note first opens; a pinned or
    // already-reading tab keeps its own view (see EditorGroupState::open).
    if open_mode is @domain.ReadNote {
      @workbench.NoteRead
    } else {
      @workbench.NoteEdit
    }
  } else if kind is @domain.Code {
    @workbench.CodeView
  } else if kind is @domain.Image {
    @workbench.ImageView
  } else {
    @workbench.Unsupported
  }
}

///|
fn list_dir_effect(model : AppModel, path : String) -> @moui.Effect[Msg] {
  @moui.Effect::task(key="dir:" + path, start=emit => {
    let result = Ok(
      @filesystem.list_directory_sync(
        model.root,
        path,
        model.workspace_config,
        false,
      ),
    ) catch {
      err => Err(err.to_string())
    }
    emit(DirLoaded(path, result))
    None
  })
}

///|
/// Normal loads advance one MiB per frame. Previews use a smaller window so a
/// 512 KiB preview still paints several progress frames instead of flashing.
const FILE_LOAD_CHUNK_BYTES : Int32 = 1_048_576

///|
const FILE_PREVIEW_CHUNK_BYTES : Int32 = 65_536

///|
const FILE_PREVIEW_LIMIT_BYTES : Int64 = 524_288L

///|
fn chunk_size(load : FileLoad) -> Int32 {
  if load.preview {
    FILE_PREVIEW_CHUNK_BYTES
  } else {
    FILE_LOAD_CHUNK_BYTES
  }
}

///|
/// Read one window of an in-flight load, then finish it when the planned byte
/// count is reached. A short first read is reported as an error; a short later
/// read means the file shrank underneath the reader, so the bytes already read
/// are opened rather than looping forever.
fn advance_file_load(model : AppModel, path : String) -> Unit {
  match model.file_loads.get(path) {
    None => ()
    Some(load) =>
      if load.loaded < load.goal {
        let remaining = load.goal - load.loaded
        let want = remaining.min(chunk_size(load).to_int64()).to_int()
        let chunk = Some(
          @filesystem.read_file_chunk_sync(model.root, path, load.loaded, want),
        ) catch {
          err => {
            let reason = err.to_string()
            model.file_loads.remove(path)
            record_file_open_error(model, path, reason)
            model.set_status(
              trm(model, "无法读取 ", "Cannot read ") +
              path +
              trm(model, "：", ": ") +
              reason,
              true,
            )
            None
          }
        }
        match chunk {
          None => ()
          Some(bytes) =>
            if bytes.length() == 0 && load.loaded == 0L && load.goal > 0L {
              model.file_loads.remove(path)
              record_file_open_error(
                model,
                path,
                trm(
                  model, "文件为空或读取失败。", "the file is empty or the read failed.",
                ),
              )
              model.set_status(
                trm(
                  model,
                  "无法读取 " + path + "：文件为空或读取失败。",
                  "Cannot read " +
                  path +
                  ": the file is empty or the read failed.",
                ),
                true,
              )
            } else {
              load.chunks.push(bytes)
              load.loaded = load.loaded + bytes.length().to_int64()
              if load.loaded >= load.goal || bytes.length() < want {
                finish_file_load(model, path)
              }
            }
        }
      } else {
        finish_file_load(model, path)
      }
  }
}

///|
fn finish_file_load(model : AppModel, path : String) -> Unit {
  let load = match model.file_loads.remove_and_get(path) {
    Some(load) => load
    None => return
  }
  let mut bytes : Bytes = Bytes::make(0, b'\x00')
  for chunk in load.chunks {
    bytes = bytes + chunk
  }
  let loaded = @filesystem.loaded_text_file(
    path,
    bytes,
    load.full_size,
    load.preview,
  ) catch {
    err => {
      record_file_open_error(model, path, err.to_string())
      model.set_status(
        trm(model, "无法打开 ", "Cannot open ") +
        path +
        trm(model, "：", ": ") +
        err.to_string(),
        true,
      )
      return
    }
  }
  apply_loaded_file(model, path, loaded, preview_bytes=load.loaded)
}

///|
/// Remember why a path could not be opened. The editor pane reads this map to
/// replace the placeholder that otherwise never leaves a tab whose read failed.
fn record_file_open_error(
  model : AppModel,
  path : String,
  reason : String,
) -> Unit {
  model.file_open_errors.set(path, reason)
}

///|
fn advance_all_file_loads(model : AppModel) -> Unit {
  let paths : Array[String] = []
  for path, _ in model.file_loads {
    paths.push(path)
  }
  for path in paths {
    advance_file_load(model, path)
  }
}

///|
/// Start a guarded read. Small ordinary files complete in this call so a click
/// still opens them instantly; large files and previews stay in `file_loads`
/// and are advanced by the timer subscription one frame at a time.
fn start_file_load(model : AppModel, path : String) -> Bool {
  if model.store.is_open(path) {
    return true
  }
  // A retry starts clean: the tab may be showing the previous failure.
  model.file_open_errors.remove(path)
  let size = @filesystem.file_size_sync(model.root, path) catch {
    err => {
      record_file_open_error(model, path, err.to_string())
      model.set_status(
        trm(model, "无法打开 ", "Cannot open ") +
        path +
        trm(model, "：", ": ") +
        err.to_string(),
        true,
      )
      return false
    }
  }
  let preview = size > model.text_ceiling()
  let goal = if preview { size.min(FILE_PREVIEW_LIMIT_BYTES) } else { size }
  let load : FileLoad = {
    path,
    goal,
    full_size: size,
    loaded: 0L,
    preview,
    chunks: [],
  }
  model.file_loads.set(path, load)
  if goal == 0L || (!preview && goal <= FILE_LOAD_CHUNK_BYTES.to_int64()) {
    advance_file_load(model, path)
  }
  // A missing doc after a successful start means the guarded decode failed
  // synchronously; the status message is already set and the caller keeps the
  // tab, so the user can see the error instead of a permanently loading pane.
  true
}

///|
fn save_file_effect(model : AppModel, path : String) -> @moui.Effect[Msg] {
  @moui.Effect::task(key="save:" + path, start=emit => {
    match model.store.get(path) {
      Some(doc) => {
        let result = Ok(
          @filesystem.write_text_atomic_sync(
            model.root,
            path,
            doc.draft,
            @filesystem.Utf8,
            @filesystem.Lf,
            doc.revision,
          ),
        ) catch {
          err => Err(err.to_string())
        }
        emit(FileSaved(path, result))
      }
      None => ()
    }
    None
  })
}

///|
fn save_recent_effect(
  model : AppModel,
  services : @services.AppServices,
) -> @moui.Effect[Msg] {
  services
  .settings()
  .write(recent_settings_key(model.root), recent_paths_text(model.recent_paths))
  .effect(map=_ => RecentSaved)
}

///|
fn app_settings_read_effect(
  services : @services.AppServices,
) -> @moui.Effect[Msg] {
  services
  .settings()
  .read(app_settings_key())
  .effect(map=result => {
    AppSettingsLoaded(
      match result {
        Success(value) => value
        Failure(_) => None
        Cancelled => None
      },
    )
  })
}

///|
/// Query the host's light/dark appearance through the platform service. The
/// result is a message rather than a direct mutation because the appearance
/// service may complete on a worker; update decides whether the palette needs
/// to change, so repeated samples are cheap.
fn system_theme_effect(services : @services.AppServices) -> @moui.Effect[Msg] {
  services
  .appearance()
  .system_color_scheme()
  .effect(map=result => {
    match result {
      Success(scheme) => SystemThemeLoaded(scheme)
      Failure(_) => SystemThemeUnavailable
      Cancelled => SystemThemeUnavailable
    }
  })
}

///|
/// Push the stored appearance into the runtime palette and repaint open notes.
/// Views read palette accessors each frame, so this is all a mode/accent switch
/// needs before the next render.
fn apply_settings_theme(model : AppModel) -> Unit {
  apply_theme(model.settings.theme, system_dark=model.system_dark)
  refresh_note_palettes(model.note_sessions)
}

///|
fn save_app_settings_effect(
  model : AppModel,
  services : @services.AppServices,
) -> @moui.Effect[Msg] {
  services
  .settings()
  .write(
    app_settings_key(),
    @domain.app_settings_to_json_string(model.settings),
  )
  .effect(map=_ => AppSettingsSaved)
}

///|
/// Re-install the native menu bar with localized titles. macOS keeps the
/// installed action handler; the menu item order and action ids are stable
/// across languages, so clicks still dispatch to the same runtime commands.
/// The service is a no-op on hosts without a native menu bar.
fn application_menu_effect(
  model : AppModel,
  services : @services.AppServices,
) -> @moui.Effect[Msg] {
  let language = model.settings.language
  services
  .menus()
  .install_application(
    application_menus(primary_modifier=model.primary_modifier, language~),
  )
  .effect(map=_ => Noop)
}

///|
/// Load `.mospace/workspace.json` through the worker: ignore rules and the
/// text ceiling live in the workspace, not in application settings.
fn load_workspace_config_effect(model : AppModel) -> @moui.Effect[Msg] {
  @moui.Effect::task(key="workspace-config", start=emit => {
    enqueue(model, LoadWorkspaceConfig(root=model.root, emit~))
    Some(job_cancel())
  })
}

///|
fn save_workspace_config_effect(model : AppModel) -> @moui.Effect[Msg] {
  let text = @domain.workspace_config_to_json_string(model.workspace_config)
  @moui.Effect::task(key="workspace-config-save", start=emit => {
    enqueue(model, SaveWorkspaceConfig(root=model.root, text~, emit~))
    Some(job_cancel())
  })
}

///|
/// Translate a focused-surface key event into the bytes a VT100 shell expects.
/// The terminal surface deliberately does not advertise an IME session, so the
/// host reports printable keys as key events whose `key` is the character; the
/// fallback below sends it directly to the PTY. Meta combinations are app
/// shortcuts, not terminal input, so they are left alone.
fn terminal_key_bytes(event : @core.KeyboardEvent) -> String {
  if !event.pressed || event.modifiers.meta {
    return ""
  }
  if event.modifiers.control {
    match terminal_control_key(event.key) {
      Some(bytes) => return bytes
      None => ()
    }
  }
  match event.key {
    "Enter" => "\r"
    "Backspace" => "\u{7F}"
    "Tab" => "\t"
    "Escape" => "\u{1B}"
    "ArrowUp" => "\u{1B}[A"
    "ArrowDown" => "\u{1B}[B"
    "ArrowRight" => "\u{1B}[C"
    "ArrowLeft" => "\u{1B}[D"
    "Home" => "\u{1B}[H"
    "End" => "\u{1B}[F"
    "PageUp" => "\u{1B}[5~"
    "PageDown" => "\u{1B}[6~"
    "Insert" => "\u{1B}[2~"
    "Delete" => "\u{1B}[3~"
    "Space" | " " => " "
    // Without a text-input/IME session the macOS host delivers printable keys
    // as key events. The key name carries the character, so use it directly:
    // the shell only saw Enter/Backspace before this fallback and typing
    // letters looked like a dead terminal. Ctrl/Meta combos are handled above;
    // Alt is left alone because a terminal would need its ESC prefix
    // convention.
    _ =>
      if event.modifiers.alt {
        ""
      } else if event.key.length() == 1 {
        event.key
      } else {
        ""
      }
  }
}

///|
/// Ctrl+letter follows the ASCII `letter & 0x1F` convention (Ctrl+A is SOH,
/// Ctrl+C is ETX). The handful of punctuation combinations that terminals use
/// as aliases are mapped too; anything else with Control is not terminal input.
fn terminal_control_key(key : String) -> String? {
  if key.length() != 1 {
    return None
  }
  match key.get_char(0) {
    Some(c) => {
      if c.is_ascii_alphabetic() {
        return Some(
          (c.to_ascii_lowercase().to_int() - 96).unsafe_to_char().to_string(),
        )
      }
      match key {
        "@" => Some("\u{0}")
        "[" => Some("\u{1B}")
        "\\" => Some("\u{1C}")
        "]" => Some("\u{1D}")
        "^" => Some("\u{1E}")
        "_" => Some("\u{1F}")
        _ => None
      }
    }
    None => None
  }
}

///|
/// Only committed text is shell input. IME composition previews stay with the
/// input method until `CompositionEnd` or `InsertText` confirms them.
fn terminal_text_input(event : @core.TextInputEvent) -> String {
  match event {
    InsertText(text) => text
    CompositionEnd(text) => text
    _ => ""
  }
}

///|
/// Keep every terminal pane's poll loop running: one queued job per interval,
/// re-armed from `TerminalPoll`. Only a workspace with a terminal leaf needs
/// draining, and only an open terminal panel shows it.
fn terminal_poll_effect(model : AppModel) -> @moui.Effect[Msg] {
  if !model.terminal_open ||
    !model.terminal_live() ||
    model.terminal_poll_pending {
    return @moui.Effect::none()
  }
  model.terminal_poll_pending = true
  @moui.Effect::task(key="terminal:poll", start=emit => {
    enqueue(model, TerminalTick(emit~))
    Some(job_cancel())
  })
}

///|
/// One transcript row's height. It matches the frame `terminal_pane` gives each
/// row, which is what makes the content height exactly `rows * line_height`.
fn terminal_line_height(font_size : Double) -> Double {
  (font_size.max(10.0) * 1.45).max(14.0)
}

///|
/// Content-space y that puts the newest row at the bottom of `state`'s
/// viewport. Each pane measures its own viewport, so two terminals at
/// different sizes still land on their own last row.
fn terminal_bottom_offset(
  model : AppModel,
  state : TerminalPaneState,
) -> Double {
  let rows = state.transcript.line_count().to_double()
  let content = rows * terminal_line_height(model.settings.terminal.font_size)
  (content - state.pane_height).max(0.0)
}

///|
/// Ask one pane's transcript to follow the newest output. A fresh request id is
/// what the scroll view applies exactly once; the offset is the real bottom.
fn terminal_scroll_to_bottom(
  model : AppModel,
  state : TerminalPaneState,
) -> Unit {
  let bottom = terminal_bottom_offset(model, state)
  // The scroll view is controlled by this offset, so the model's copy has to
  // move with the request or the next rebuild would snap back.
  state.scroll = bottom
  state.scroll_id = state.scroll_id + 1
  state.scroll_request = @core.ScrollRequest::new(
    id=state.scroll_id,
    offset=@core.Point::new(x=0.0, y=bottom),
  )
}

///|
/// Ask the runtime observer to put keyboard focus on this terminal pane's
/// surface before the next input event. Called when the user focuses a
/// terminal, starts a shell, or restores a layout with a terminal pane.
fn request_terminal_focus(model : AppModel, pane_id : Int32) -> Unit {
  match model.layout.panes.node(pane_id) {
    Some(@workbench.Leaf(leaf)) =>
      if leaf.kind is @workbench.Terminal {
        model.terminal_focus_pending = true
        model.terminal_focus_pane = pane_id
      }
    _ => ()
  }
}

///|
/// Prefer the focused terminal, otherwise the first terminal leaf. A layout
/// with only document panes leaves the pending flag untouched.
fn request_terminal_focus_active(model : AppModel) -> Unit {
  let active = model.layout.active_pane
  match model.layout.panes.node(active) {
    Some(@workbench.Leaf(leaf)) =>
      if leaf.kind is @workbench.Terminal {
        request_terminal_focus(model, active)
        return
      }
    _ => ()
  }
  let primary = terminal_primary_pane(model)
  if primary >= 0 {
    request_terminal_focus(model, primary)
  }
}

///|
/// Only arm focus when the newly active pane is itself a terminal. Used by
/// step-navigation, where moving to a document must not pull focus back to a
/// background terminal leaf.
fn request_terminal_focus_if_active(model : AppModel) -> Unit {
  let active = model.layout.active_pane
  match model.layout.panes.node(active) {
    Some(@workbench.Leaf(leaf)) =>
      if leaf.kind is @workbench.Terminal {
        request_terminal_focus(model, active)
      }
    _ => ()
  }
}

///|
/// Start a shell in the workspace root. The pump reports the real outcome as
/// events: `Started` flips that pane to running, `Failed` writes the reason
/// into its transcript, so a bad path in the settings page is visible instead
/// of a pane stuck on "starting".
fn terminal_shell_path(model : AppModel) -> String {
  let configured = model.settings.terminal.shell.trim()
  if configured == "" {
    @terminal.default_shell()
  } else {
    model.settings.terminal.shell
  }
}

///|
/// Start shells for terminal leaves that have never had one. A restored layout,
/// a layout preset and a fresh split all create terminal leaves without state;
/// a session the user stopped on purpose still has a shell label and is left
/// alone. Returns whether at least one shell was queued.
fn ensure_terminal_sessions(model : AppModel) -> Bool {
  let mut started = false
  for pane_id in model.terminal_pane_ids() {
    let fresh = match model.terminals.get(pane_id) {
      None => true
      Some(state) =>
        state.session == 0 &&
        !state.start_pending &&
        state.shell_label == "" &&
        state.transcript.is_empty()
    }
    if fresh {
      begin_terminal_session(model, pane_id)
      started = true
    }
  }
  started
}

///|
/// Close shells whose terminal leaf no longer exists in the tree. Node ids are
/// never reused, so the state map can keep old entries without ever pointing a
/// new pane at an old shell; this pass only stops the orphaned children.
fn reap_terminal_sessions(model : AppModel) -> Unit {
  let alive = model.terminal_pane_ids()
  for pane_id, state in model.terminals {
    if !alive.contains(pane_id) && state.session != 0 {
      ignore(@terminal.close_session(id=state.session))
      state.session = 0
      state.running = false
      state.start_pending = false
    }
  }
}

///|
/// Defer the spawn to the pane's first real layout pass. `tput` and full-screen
/// programs query winsize as soon as the shell starts, so spawning before the
/// pane is measured leaves them on a stale grid.
fn begin_terminal_session(model : AppModel, pane_id : Int32) -> Unit {
  let state = model.terminal_state(pane_id)
  if state.session != 0 || state.start_pending {
    return
  }
  state.start_pending = true
  state.running = false
  state.shell_label = terminal_shell_path(model)
  // Starting a shell is an explicit request to see it; a maximized document
  // pane would otherwise keep the new terminal leaf off-screen.
  if model.maximized_pane == pane_id ||
    model.layout.panes.valid_leaf(model.maximized_pane) {
    model.maximized_pane = -1
  }
  // Force one fresh layout pass before spawning so the winsize handed to the
  // shell is this pane's, never a size left over from a previous session.
  state.pane_width = 0.0
  state.pane_height = 0.0
  request_terminal_focus_active(model)
  model.set_status(
    trm(model, "正在启动终端…", "Starting terminal…"),
    false,
  )
}

///|
fn start_terminal_session(
  model : AppModel,
  pane_id : Int32,
  cols : Int32,
  rows : Int32,
) -> Unit {
  let state = model.terminal_state(pane_id)
  state.start_pending = false
  let shell = terminal_shell_path(model)
  let rows = rows.max(2)
  let cols = cols.max(8)
  let id = @terminal.spawn(shell~, cwd=model.root, cols~, rows~)
  state.transcript.set_max_lines(model.settings.terminal.scrollback)
  if id == 0 {
    state.transcript.push_line(
      trm(
        model, "✕ 终端服务未启动：PTY 泵由桌面入口托管，请从应用窗口重试。",
        "✕ Terminal service is not running: the PTY pump is hosted by the desktop entry point; retry from the app window.",
      ),
    )
    state.session = 0
    state.running = false
  } else {
    state.session = id
    state.running = false
    state.shell_label = shell
    // No synthetic banner lines: a terminal shows the shell's own prompt, the
    // way VS Code does.
    state.transcript.clear()
    state.stick = true
    terminal_scroll_to_bottom(model, state)
    // The flag may have been consumed by an event while the spawn was pending;
    // arm it again so the first keystroke after the shell starts goes to the
    // surface rather than nowhere.
    request_terminal_focus_active(model)
  }
}

///|
fn remote_target_for(model : AppModel, host : String) -> @remote.Target {
  @remote.Target::new(
    host~,
    port=model.settings.remote.port,
    identity=model.settings.remote.identity,
    timeout_seconds=model.settings.remote.timeout_seconds,
  )
}

///|
fn remote_target_of(model : AppModel) -> @remote.Target {
  remote_target_for(model, model.remote_host)
}

///|
fn remote_list_effect(model : AppModel, path : String) -> @moui.Effect[Msg] {
  let target = remote_target_of(model)
  @moui.Effect::task(key="remote:" + target.host + ":" + path, start=emit => {
    enqueue(model, RemoteList(target~, path~, emit~))
    Some(job_cancel())
  })
}

///|
fn remote_read_effect(model : AppModel, path : String) -> @moui.Effect[Msg] {
  let target = remote_target_of(model)
  @moui.Effect::task(key="remote-read:" + target.host + ":" + path, start=emit => {
    enqueue(model, RemoteRead(target~, path~, emit~))
    Some(job_cancel())
  })
}

///|
/// The tree root is the login directory. Subdirectory entries stay relative
/// to it (`./notes`), which is exactly what `ssh ls` returns.
const REMOTE_ROOT_PATH : String = "."

///|
/// Collapse one branch and, when the breadcrumb pointed inside it, move the
/// breadcrumb to the branch's parent. Cached children stay in the map so
/// reopening the branch is instant.
fn remote_fold_dir(model : AppModel, path : String) -> Unit {
  model.remote_expanded[path] = false
  let parent = @remote.parent_path(path)
  let parent = if parent == "" { REMOTE_ROOT_PATH } else { parent }
  if model.remote_path == path || model.remote_path.has_prefix(path + "/") {
    model.remote_path = parent
  }
}

///|
/// One refresh loads the root, every expanded directory and the focused
/// directory, so cached trees stay fresh without losing expansion state.
fn remote_refresh_paths(model : AppModel) -> Array[String] {
  let paths : Array[String] = [REMOTE_ROOT_PATH]
  for path, expanded in model.remote_expanded {
    if expanded && !paths.contains(path) {
      paths.push(path)
    }
  }
  if model.remote_path != "" && !paths.contains(model.remote_path) {
    paths.push(model.remote_path)
  }
  paths
}

///|
fn remote_refresh_effect(
  model : AppModel,
  paths : Array[String],
) -> @moui.Effect[Msg] {
  let effects : Array[@moui.Effect[Msg]] = []
  for path in paths {
    model.remote_loading_dirs[path] = true
    effects.push(remote_list_effect(model, path))
  }
  model.remote_loading = model.remote_loading_dirs.length() > 0
  @moui.Effect::batch(effects)
}

///|
/// Discard the tree when the connection target changes. Open tabs keep their
/// own path/host maps, so a save still targets the host it was opened from.
fn reset_remote_tree(model : AppModel) -> Unit {
  model.remote_children = Map([])
  model.remote_expanded = Map([])
  model.remote_loading_dirs = Map([])
  model.remote_path = REMOTE_ROOT_PATH
  model.remote_file_path = ""
  model.remote_file_text = ""
  model.remote_loading = false
  model.remote_error = ""
}

///|
fn remote_write_effect(
  model : AppModel,
  store_path : String,
  host : String,
  path : String,
  text : String,
  expected_revision : @domain.Revision,
  force : Bool,
) -> @moui.Effect[Msg] {
  let target = remote_target_for(model, host)
  let suffix = if force { ":force" } else { "" }
  let key = "remote-write:" + host + ":" + path + suffix
  @moui.Effect::task(key~, start=emit => {
    enqueue(
      model,
      RemoteWrite(
        target~,
        store_path~,
        path~,
        text~,
        expected_revision~,
        force~,
        emit~,
      ),
    )
    Some(job_cancel())
  })
}

///|
fn ignore_patterns_from_text(text : String) -> Array[String] {
  let patterns : Array[String] = []
  for line in text.split("\n") {
    let pattern = line.trim().to_owned()
    if pattern != "" {
      patterns.push(pattern)
    }
  }
  patterns
}

///|
pub fn ignore_patterns_to_text(patterns : Array[String]) -> String {
  patterns.join("\n")
}

///|
/// Reload per-workspace layout and recent files. Both are application settings,
/// never files inside the workspace.
fn workspace_settings_effects(
  model : AppModel,
  services : @services.AppServices,
) -> @moui.Effect[Msg] {
  let settings = services.settings()
  @moui.Effect::batch([
    settings
    .read(layout_settings_key(model.root))
    .effect(map=result => {
      match result {
        Success(value) => LayoutLoaded(value)
        Failure(_) => LayoutLoaded(None)
        Cancelled => LayoutLoaded(None)
      }
    }),
    settings
    .read(recent_settings_key(model.root))
    .effect(map=result => {
      let value = match result {
        Success(value) => value
        Failure(_) => None
        Cancelled => None
      }
      RecentLoaded(model.root, value)
    }),
  ])
}

///|
/// Move the caret and viewport to a source offset. Notes use the rich-text
/// session; code files select the containing line.
fn jump_to_offset(model : AppModel, path : String, offset : Int32) -> Unit {
  if offset <= 0 {
    return
  }
  if @domain.is_markdown_path(path) {
    match model.note_sessions.get(path) {
      Some(_) => {
        select_note_range(model, offset, offset)
        if model.active_path() == path {
          scroll_note_to(model, offset)
        }
      }
      None => model.pending_location = Some({ path, offset, })
    }
  } else if @domain.classify_path(path) is @domain.Code {
    match model.store.get(path) {
      Some(doc) => {
        let line = @domain.line_at_offset(doc.draft, offset)
        model.code_sel_start = line
        model.code_sel_end = line
        model.code_scroll = (line - 4).max(0).to_double() * CODE_LINE_HEIGHT
        model.set_status(
          trm(model, "已跳转到第 ", "Jumped to line ") +
          line.to_string() +
          trm(model, " 行", ""),
          false,
        )
      }
      None => ()
    }
  }
}

///|
/// Open a resource inside the active editor group and record the navigation
/// location. Already-open documents are activated without rereading disk, so
/// unsaved drafts are never replaced by a stale on-disk snapshot.
fn open_location(
  model : AppModel,
  path : String,
  offset : Int32,
  record_history : Bool,
  services : @services.AppServices,
) -> @moui.Effect[Msg] {
  if path == "" {
    return @moui.Effect::none()
  }
  model.palette_open = false
  let group = model.layout.groups[model.layout.active_group]
  group.open(path, note_view(path, model.settings.open_mode), false)
  model.rename_source = path
  model.rename_target = ""
  if record_history {
    model.history.visit({ path, offset, })
  }
  let recent_changed = model.remember_recent(path)
  let layout = layout_effect(model, services)
  if model.store.is_open(path) {
    model.pending_location = None
    if offset > 0 {
      jump_to_offset(model, path, offset)
      model.set_status(trm(model, "已定位 ", "Located ") + path, false)
    } else {
      model.set_status(trm(model, "已打开 ", "Opened ") + path, false)
    }
    if recent_changed {
      @moui.Effect::batch([layout, save_recent_effect(model, services)])
    } else {
      layout
    }
  } else {
    model.pending_location = if offset > 0 {
      Some({ path, offset, })
    } else {
      None
    }
    ignore(start_file_load(model, path))
    if recent_changed {
      @moui.Effect::batch([layout, save_recent_effect(model, services)])
    } else {
      layout
    }
  }
}

///|
/// The reference whose source span contains `offset`. Link spans come from the
/// same UTF-16 offsets the editor reports, so a Cmd/Ctrl+click can resolve the
/// exact occurrence without re-parsing Markdown in the view layer.
fn link_occurrence_at_offset(
  index : @index.SearchIndex,
  path : String,
  offset : Int32,
) -> @domain.LinkOccurrence? {
  match index.get(path) {
    Some(record) => {
      for occurrence in record.links {
        if offset >= occurrence.span_from && offset <= occurrence.span_to {
          return Some(occurrence)
        }
      }
      None
    }
    None => None
  }
}

///|
fn heading_offset_for_fragment(
  index : @index.SearchIndex,
  path : String,
  fragment : String,
) -> Int32? {
  if fragment == "" {
    return None
  }
  match index.get(path) {
    Some(record) => {
      for heading in record.headings {
        if heading.slug == fragment {
          return Some(heading.from)
        }
      }
      let slug = @domain.heading_slug(fragment)
      for heading in record.headings {
        if heading.slug == slug {
          return Some(heading.from)
        }
      }
      None
    }
    None => None
  }
}

///|
/// Resolve a reference and navigate inside the workspace. Broken and ambiguous
/// references stay put and explain themselves in the status line instead of
/// silently opening the wrong document.
fn navigate_link(
  model : AppModel,
  source : String,
  kind : @domain.LinkKind,
  target : String,
  fragment : String,
  services : @services.AppServices,
) -> @moui.Effect[Msg] {
  let ctx = model.index.resolve_context()
  let resolved = @domain.resolve_link(source, kind, target, fragment, ctx)
  match resolved.status {
    @domain.Resolved => {
      let mut offset = 0
      if resolved.fragment != "" {
        match
          heading_offset_for_fragment(
            model.index,
            resolved.path,
            resolved.fragment,
          ) {
          Some(from) => offset = from
          None =>
            model.set_status(
              trm(
                model,
                "已打开 " +
                resolved.path +
                "，但没有找到标题 #" +
                resolved.fragment,
                "Opened " +
                resolved.path +
                ", but heading #" +
                resolved.fragment +
                " was not found",
              ),
              true,
            )
        }
      }
      open_location(model, resolved.path, offset, true, services)
    }
    @domain.Ambiguous => {
      model.set_status(
        trm(
          model, "链接有多个匹配：", "The link has multiple matches: ",
        ) +
        resolved.candidates.join(trm(model, "、", ", ")),
        true,
      )
      @moui.Effect::none()
    }
    @domain.Missing => {
      model.set_status(
        trm(model, "链接目标不存在：", "Link target does not exist: ") +
        resolved.path,
        true,
      )
      @moui.Effect::none()
    }
    @domain.External => {
      model.set_status(
        trm(
          model, "外部链接无法在应用内打开：", "External links cannot open inside the app: ",
        ) +
        target,
        false,
      )
      @moui.Effect::none()
    }
    @domain.Invalid => {
      model.set_status(
        trm(model, "链接格式无效。", "Invalid link format."),
        true,
      )
      @moui.Effect::none()
    }
  }
}

///|
fn activate_relative_tab(
  model : AppModel,
  delta : Int32,
  services : @services.AppServices,
) -> @moui.Effect[Msg] {
  let group = model.layout.groups[model.layout.active_group]
  let count = group.tabs.length()
  if count == 0 {
    return @moui.Effect::none()
  }
  let next = (group.active + delta + count) % count
  group.active = next
  let path = group.tabs[next].path
  open_location(model, path, 0, true, services)
}

///|
fn copy_wikilink_text(path : String) -> String? {
  if path == "" || !@domain.is_markdown_path(path) {
    return None
  }
  let stem = @domain.file_stem(path) catch { _ => path }
  let target = if path.has_suffix(".md") {
    path[:path.length() - 3].to_owned()
  } else {
    path
  }
  Some("[[" + target + "|" + stem + "]]")
}

///|
fn resize_base_for(model : AppModel, target : ResizeTarget) -> Double {
  match target {
    ResizeLeft => model.layout.left_width
    ResizeRight => model.layout.right_width
    ResizeSplit(index) => {
      let shares = model.layout.pane_shares()
      if index >= 0 && index.to_int() < shares.length() {
        shares[index.to_int()]
      } else {
        0.5
      }
    }
    ResizePane(node, seam) =>
      match model.layout.panes.node(node) {
        Some(@workbench.Split(_, children)) if seam >= 0 &&
          seam < children.length() => children[seam].ratio
        _ => 0.5
      }
    ResizeTerminal => model.terminal_height
    ResizeNone => 0.0
  }
}

///|
fn apply_pane_resize(
  model : AppModel,
  target : ResizeTarget,
  translation : Double,
) -> Unit {
  match target {
    ResizeLeft =>
      model.layout = model.layout.resize_left(model.resize_base + translation)
    ResizeRight =>
      model.layout = model.layout.resize_right(model.resize_base - translation)
    ResizeSplit(index) => {
      let delta = translation / model.resize_reference.max(1.0)
      model.layout = model.layout.resize_split(index, model.resize_base + delta)
    }
    ResizePane(node, seam) => {
      let delta = translation / model.resize_reference.max(1.0)
      model.layout = model.layout.resize_pane(
        node,
        seam,
        model.resize_base + delta,
      )
    }
    ResizeTerminal => {
      let height = (model.resize_base - translation).max(140.0).min(640.0)
      if height.to_int() != model.terminal_height.to_int() {
        model.terminal_height = height
        // Terminal panes measure themselves on the next layout pass; the
        // legacy seam only changes the stored preference.
      }
    }
    ResizeNone => ()
  }
}

///|
fn parent_folder_of(path : String) -> String {
  if path == "" {
    ""
  } else {
    @domain.parent_rel(path) catch {
      _ => ""
    }
  }
}

///|
/// Default destination for the import button and for drops on empty chrome:
/// the current icon-view folder, otherwise the active document's folder.
fn default_import_folder(model : AppModel) -> String {
  if model.file_view_mode is Grid {
    model.grid_folder
  } else {
    parent_folder_of(model.active_path())
  }
}

///|
fn expand_folder_with_ancestors(model : AppModel, folder : String) -> Unit {
  if folder == "" {
    return
  }
  let parts = folder.split("/")
  let current = StringBuilder()
  for part in parts {
    if part == "" {
      continue
    }
    if current.to_string() != "" {
      current.write_char('/')
    }
    current.write_string(part.to_owned())
    let path = current.to_string()
    if !model.expanded.contains(path) {
      model.expanded.push(path)
    }
  }
  model.refresh_tree_rows()
}

///|

///|
/// Expand a folder and request whichever listings are missing. Revealing a
/// nested folder in a tree that was never opened must load every ancestor, and
/// creating a file under it has the same requirement: a row only exists once
/// its parent's children are known.
fn reveal_folder_effects(
  model : AppModel,
  folder : String,
) -> Array[@moui.Effect[Msg]] {
  let effects : Array[@moui.Effect[Msg]] = []
  if folder == "" {
    return effects
  }
  let parts = folder.split("/")
  let current = StringBuilder()
  for part in parts {
    if part == "" {
      continue
    }
    if current.to_string() != "" {
      current.write_char('/')
    }
    current.write_string(part.to_owned())
    let path = current.to_string()
    if !model.expanded.contains(path) {
      model.expanded.push(path)
    }
    match model.tree_children.get(path) {
      Some(_) => ()
      None => effects.push(list_dir_effect(model, path))
    }
  }
  model.refresh_tree_rows()
  effects
}

///|
fn refresh_folder_sync(model : AppModel, folder : String) -> Unit {
  let entries = @filesystem.list_directory_sync(
    model.root,
    folder,
    model.workspace_config,
    false,
  ) catch {
    _ => return
  }
  model.tree_children[folder] = sort_directory_entries(entries)
}

///|
fn apply_import_outcome(
  model : AppModel,
  folder : String,
  outcome : @filesystem.ImportOutcome,
) -> Unit {
  expand_folder_with_ancestors(model, folder)
  if model.file_view_mode is Grid {
    model.grid_folder = folder
  }
  // Refresh synchronously before the next frame. An async list_dir task can
  // race with the just-renamed import target and leave the grid stale.
  for path in outcome.imported {
    if @domain.is_markdown_path(path) ||
      @domain.is_textual(@domain.classify_path(path)) {
      let size = @filesystem.file_size_sync(model.root, path) catch {
        _ => continue
      }
      if size > model.text_ceiling() {
        continue
      }
      let loaded = @filesystem.load_text_file_sync(model.root, path) catch {
        _ => continue
      }
      index_text(model, path, loaded.text, loaded.revision)
    }
  }
  refresh_folder_sync(model, "")
  if folder != "" {
    refresh_folder_sync(model, folder)
  }
  model.refresh_tree_rows()
  let failed = outcome.failed.length() > 0
  let mut message = outcome.summary(folder)
  if failed {
    message = message + "：" + outcome.failed[0]
  }
  model.set_status(message, failed)
}

///|
fn reset_workspace(model : AppModel, root : String) -> Unit {
  model.generation = model.generation + 1
  model.root = root
  model.store = @workbench.DocumentStore::new()
  model.layout = @workbench.LayoutState::default().clamp()
  model.index = @index.SearchIndex::new()
  model.tree_children = Map([])
  model.expanded = []
  model.tree_rows = []
  model.tree_error = ""
  model.search_results = []
  model.recent_paths = []
  model.palette_open = false
  model.palette_query = ""
  model.palette_index = 0
  model.palette_mode = PaletteMode::Files
  model.inspector_tab = InspectorTab::Outline
  model.sidebar_tab = SidebarTab::Files
  model.file_view_mode = FileViewMode::List
  model.grid_folder = ""
  model.resize_target = ResizeTarget::ResizeNone
  model.hovered_resize = ResizeTarget::ResizeNone
  model.pending_location = None
  model.file_loads = Map([])
  model.file_open_errors = Map([])
  model.history = @workbench.NavigationHistory::new()
  model.ai = AiPanelState::new()
  model.trash_entries = []
  model.trash_confirm_empty = false
  model.set_status(
    trm(model, "正在读取目录：", "Reading folder: ") + root,
    false,
  )
}

///|
fn index_text(
  model : AppModel,
  path : String,
  text : String,
  revision : @domain.Revision,
) -> Unit {
  if @domain.is_markdown_path(path) {
    model.index.upsert(@index.extract_markdown(path, text, revision))
  } else if @domain.is_textual(@domain.classify_path(path)) {
    model.index.upsert(@index.extract_plain(path, text, revision))
  }
  if model.search_query != "" {
    model.search_results = @index.search(model.index, model.search_query, 100)
  }
}

///|
fn request_ai_completion(
  model : AppModel,
  emit : (Msg) -> Unit,
  question : String,
  task : AiTask,
) -> Unit {
  if !model.provider.is_configured() {
    model.ai.busy = false
    model.ai.status = trm(
      model, "尚未配置模型 endpoint、模型名或 API key。", "Model endpoint, model name, or API key is not configured.",
    )
    return
  }
  let path = model.active_path()
  let mut messages : Array[@ai.ChatMessage] = []
  let mut sources : Array[@ai.SourceSnippet] = []
  let mut prompt_status = ""
  match task {
    Ask => {
      let snippets = @ai.collect_sources(model.index, question, 6, 300, 800)
      let bundle = @ai.build_context(snippets, 12_000)
      sources = bundle.included
      messages = [
        @ai.ChatMessage::system(@ai.grounded_system_prompt()),
        @ai.ChatMessage::user(@ai.grounded_user_prompt(question, bundle)),
      ]
    }
    ExplainCode =>
      match model.store.get(path) {
        Some(doc) if doc.kind is @domain.Code => {
          let start_line = model.code_sel_start.max(1)
          let end_line = if model.code_sel_end >= 0 {
            model.code_sel_end
          } else {
            start_line
          }
          let code = if model.code_sel_start >= 0 {
            code_range_text(doc.draft, start_line, end_line)
          } else {
            doc.draft[:4000].to_owned()
          }
          let snippet : @ai.SourceSnippet = {
            id: "S1",
            path,
            revision: doc.revision,
            from: 0,
            to: code.length(),
            excerpt: code,
            digest: "",
          }
          sources = [snippet]
          messages = [
            @ai.ChatMessage::system(
              "你是代码讲解助手。只解释给定代码的意图、关键流程和风险，不修改或执行代码；不要编造未出现的 API。",
            ),
            @ai.ChatMessage::user(
              "文件：" +
              path +
              "\n行范围：" +
              start_line.to_string() +
              "–" +
              end_line.to_string() +
              "\n\n```\n" +
              code +
              "\n```",
            ),
          ]
        }
        _ =>
          prompt_status = trm(
            model, "请先打开并选中一个代码文件。", "Open and select a code file first.",
          )
      }
    OrganizeNote => {
      let has_selection = model.note_sel_start >= 0 &&
        model.note_sel_end > model.note_sel_start
      if !has_selection {
        prompt_status = trm(
          model, "请先在笔记中选择要整理的文本。", "Select the text to organize in a note first.",
        )
      } else {
        match model.store.get(path) {
          Some(doc) if doc.kind is @domain.Markdown => {
            let chars = doc.draft.to_array()
            let start = model.note_sel_start.min(chars.length())
            let end = model.note_sel_end.min(chars.length())
            let selected = String::from_array(chars[start:end])
            messages = [
              @ai.ChatMessage::system(
                "你是笔记整理助手。把选区整理为更清晰的结构，保留原意和已有链接；只输出可替换选区的 Markdown，不添加未经资料支持的事实。",
              ),
              @ai.ChatMessage::user(
                "当前笔记：" + path + "\n选区：\n" + selected,
              ),
            ]
          }
          _ =>
            prompt_status = trm(
              model, "请先打开一篇 Markdown 笔记。", "Open a Markdown note first.",
            )
        }
      }
    }
    SuggestLinks => {
      let candidates : Array[String] = []
      for resource in model.index.resources() {
        if resource != path && candidates.length() < 40 {
          candidates.push(resource)
        }
      }
      let current = match model.store.get(path) {
        Some(doc) => doc.draft[:1200].to_owned()
        None => ""
      }
      messages = [
        @ai.ChatMessage::system(
          "你是知识库关联助手。只从候选路径中建议 1–5 个相关笔记，输出 Markdown 列表，每项写 [[路径|标题]] 和一句理由；不要创建不存在的路径。",
        ),
        @ai.ChatMessage::user(
          "当前笔记：" +
          path +
          "\n内容摘录：\n" +
          current +
          "\n\n候选路径：\n" +
          candidates.join("\n"),
        ),
      ]
    }
  }
  if prompt_status != "" {
    model.ai.busy = false
    model.ai.status = prompt_status
    return
  }
  let request_id = model.ai.request_id + 1
  model.ai.request_id = request_id
  model.ai.sources = sources
  model.ai.busy = true
  model.ai.answer = ""
  model.ai.task = task
  model.ai.status = trm(model, "正在请求模型…", "Requesting model…")
  model.ai.session.start(request_id)
  // The request runs on the background worker so a slow provider never blocks
  // the UI thread. `AiFinished` re-checks `request_id` before accepting a
  // result, so a cancelled or superseded request is simply discarded.
  enqueue(model, Ai(config=model.provider, messages~, request_id~, emit~))
}

///|
fn apply_ai_answer(model : AppModel) -> Unit {
  let path = model.active_path()
  if path == "" {
    model.set_status(
      trm(model, "请先打开一篇笔记。", "Open a note first."),
      true,
    )
    return
  }
  match model.store.get(path) {
    Some(doc) if doc.kind is @domain.Markdown => {
      let base = @domain.content_revision(doc.draft)
      let proposal : @ai.EditProposal = {
        kind: @ai.InsertAtCursor,
        target_path: path,
        base_revision: base,
        from: doc.draft.length(),
        to: doc.draft.length(),
        text: model.ai.answer,
        sources: model.ai.sources,
      }
      match @ai.apply_proposal(doc.draft, base, proposal) {
        @ai.Applied(text~, caret~) => {
          set_note_text(model, path, text, true)
          model.set_status(
            trm(
              model, "已插入 AI 回答，可撤销。", "AI answer inserted; undo is available.",
            ),
            false,
          )
          ignore(caret)
        }
        @ai.StaleRevision =>
          model.set_status(
            trm(
              model, "文档已变化，请重新生成后再插入。", "The document changed; regenerate before inserting.",
            ),
            true,
          )
        @ai.InvalidRange =>
          model.set_status(
            trm(model, "插入位置无效。", "Invalid insertion position."),
            true,
          )
        @ai.NotApplicable =>
          model.set_status(
            trm(
              model, "该操作只适用于笔记。", "This action only applies to notes.",
            ),
            true,
          )
      }
    }
    _ =>
      model.set_status(
        trm(
          model, "请先打开一篇 Markdown 笔记。", "Open a Markdown note first.",
        ),
        true,
      )
  }
}

///|
/// Remote tabs are read-only previews of another machine: they never belong in
/// the persisted layout, so a relaunch cannot restore a stale `ssh://` path.
fn persistable_layout(model : AppModel) -> @workbench.LayoutState {
  let groups : Array[@workbench.EditorGroupState] = []
  for group in model.layout.groups {
    let tabs : Array[@workbench.Tab] = []
    let mut active = -1
    for index, tab in group.tabs {
      if !is_remote_path(tab.path) {
        if index == group.active {
          active = tabs.length()
        }
        tabs.push(tab)
      }
    }
    if active < 0 {
      active = tabs.length() - 1
    }
    groups.push({ tabs, active, })
  }
  { ..model.layout, groups, }
}

///|
fn layout_effect(
  model : AppModel,
  services : @services.AppServices,
) -> @moui.Effect[Msg] {
  if !model.persist_layout {
    // Extra windows are independent arrangements on the same workspace. Only
    // the first window owns the saved layout, so a split or tab move in a
    // secondary window cannot rewrite the desktop the user left behind.
    return @moui.Effect::none()
  }
  services
  .settings()
  .write(
    "mospace:layout:" + model.root,
    @workbench.layout_to_json_string(persistable_layout(model)),
  )
  .effect(map=_ => LayoutSaved)
}

///|
fn rebuild_open_documents(model : AppModel) -> Unit {
  model.index = @index.SearchIndex::new()
  for doc in model.store.docs {
    index_text(model, doc.path, doc.draft, doc.revision)
  }
  model.refresh_tree_rows()
}

///|
fn rename_effect(model : AppModel, emit : (Msg) -> Unit) -> Unit {
  let source = model.rename_source
  let target = model.rename_target
  if source == "" || target == "" || source == target {
    model.set_status(
      trm(
        model, "请输入有效的源路径和目标路径。", "Enter valid source and target paths.",
      ),
      true,
    )
    return
  }
  let plan = @refactor.plan_rename(model.index, source, target)
  enqueue(
    model,
    Rename(
      root=model.root,
      plan~,
      index=model.index,
      operation_id="rename-" + @env.now().to_string(),
      emit~,
    ),
  )
}

///|
fn prompt_parent_folder(path : String) -> String {
  @domain.parent_rel(path) catch {
    _ => ""
  }
}

///|
fn prompt_join(folder : String, name : String) -> String {
  if folder == "" {
    name
  } else {
    folder + "/" + name
  }
}

///|
/// A create/rename prompt takes one segment, not a path: a slash would silently
/// create a directory tree from a mistyped name.
fn prompt_valid_name(name : String) -> Bool {
  name != "" &&
  name != "." &&
  name != ".." &&
  !name.contains("/") &&
  !name.contains("\\")
}

///|
/// A folder move must not land inside its own subtree, and a no-op move does
/// not deserve an error message from the rename pipeline.
fn prompt_move_allowed(source : String, target : String) -> Bool {
  target != source && !target.has_prefix(source + "/")
}

///|
fn prompt_show(
  model : AppModel,
  kind : PromptKind,
  target : String,
  value : String,
) -> Unit {
  model.prompt_open = true
  model.prompt_kind = kind
  model.prompt_target = target
  model.prompt_value = value
  model.prompt_error = ""
  model.prompt_focus_pending = true
}

///|
/// Create a file or folder off the UI thread, then let `PromptCreated` refresh
/// the tree and open the new file. The dialog closes before the disk work so a
/// slow disk never freezes the name input.
fn prompt_create_effect(
  model : AppModel,
  path : String,
  file : Bool,
) -> @moui.Effect[Msg] {
  @moui.Effect::task(key="prompt-create:" + path, start=emit => {
    let result = try {
      if file {
        @filesystem.create_empty_file_sync(model.root, path)
      } else {
        @filesystem.create_directory_sync(model.root, path)
      }
      Ok(path)
    } catch {
      error => Err(error.to_string())
    }
    emit(PromptCreated(file, result))
    Some(job_cancel())
  })
}

///|
fn trash_effect(model : AppModel, emit : (Msg) -> Unit, path : String) -> Unit {
  let result = try {
    ignore(
      @filesystem.move_to_trash_sync(model.root, path, @env.now().to_string()),
    )
    Ok(path)
  } catch {
    err => Err(err.to_string())
  }
  emit(TrashDone(result))
}

///|
fn trash_list_effect(model : AppModel, emit : (Msg) -> Unit) -> Unit {
  enqueue(model, ListTrash(root=model.root, emit~))
}

///|
fn refresh_after_restore(model : AppModel, path : String) -> Unit {
  let folder = @domain.parent_rel(path) catch { _ => "" }
  expand_folder_with_ancestors(model, folder)
  if @domain.is_markdown_path(path) ||
    @domain.is_textual(@domain.classify_path(path)) {
    let size = @filesystem.file_size_sync(model.root, path) catch {
      _ => return
    }
    if size > model.text_ceiling() {
      return
    }
    let loaded = @filesystem.load_text_file_sync(model.root, path) catch {
      _ => return
    }
    index_text(model, path, loaded.text, loaded.revision)
  }
  if folder != "" {
    refresh_folder_sync(model, folder)
  }
  refresh_folder_sync(model, "")
  model.refresh_tree_rows()
}

///|
fn set_note_text(
  model : AppModel,
  path : String,
  text : String,
  record_history : Bool,
) -> Unit {
  let before = match model.store.get(path) {
    Some(doc) => doc.draft
    None => ""
  }
  ignore(model.store.set_draft(path, text))
  match model.note_sessions.get(path) {
    Some(session) => model.note_sessions[path] = session.replace_source(text)
    None => model.note_sessions[path] = note_session(text)
  }
  index_text(model, path, text, @domain.content_revision(text))
  if record_history && before != text {
    let history = match model.histories.get(path) {
      Some(history) => history
      None => {
        let history = @workbench.DocHistory::new()
        model.histories[path] = history
        history
      }
    }
    history.record(before, text, @env.now().reinterpret_as_int64())
  }
}

///|
fn select_note_range(model : AppModel, start : Int32, end : Int32) -> Unit {
  model.note_sel_start = start
  model.note_sel_end = end
}

///|
fn scroll_note_to(model : AppModel, offset : Int32) -> Unit {
  let path = model.active_path()
  match model.note_sessions.get(path) {
    Some(session) => {
      let y = session.source_offset_y(offset)
      model.note_scroll_id = model.note_scroll_id + 1
      model.note_scroll_request = Some(
        @core.ScrollRequest::new(
          id=model.note_scroll_id,
          offset=@core.Point::new(x=0.0, y~),
        ),
      )
    }
    None => ()
  }
}

///|
fn note_find_selection(
  model : AppModel,
) -> @moui_richtext.MarkdownEditorSelection {
  let has_selection = model.note_sel_start >= 0 &&
    model.note_sel_end > model.note_sel_start
  {
    caret: model.note_sel_end.max(0),
    selection: if has_selection {
      Some(
        @core.TextRange::new(start=model.note_sel_start, end=model.note_sel_end),
      )
    } else {
      None
    },
  }
}

///|
/// Recompute matches from the active draft with the current query and options.
fn note_find_refresh(model : AppModel) -> Unit {
  let path = model.active_path()
  match model.store.get(path) {
    Some(doc) if doc.kind is @domain.Markdown =>
      model.note_find_matches = @moui_markdown.markdown_find_matches(
        doc.draft,
        model.note_find,
        options=model.note_find_options,
      )
    _ => model.note_find_matches = []
  }
}

///|
fn note_find_jump(model : AppModel, index : Int32) -> Unit {
  if model.note_find_matches.length() == 0 {
    return
  }
  let clamped = index.max(0).min(model.note_find_matches.length() - 1)
  model.note_find_index = clamped
  let range = model.note_find_matches[clamped]
  select_note_range(model, range.start, range.end)
  scroll_note_to(model, range.start)
}

///|
fn note_find_toggle(model : AppModel, option : FindOption) -> Unit {
  model.note_find_options = match option {
    MatchCase =>
      {
        ..model.note_find_options,
        case_sensitive: !model.note_find_options.case_sensitive,
      }
    WholeWord =>
      {
        ..model.note_find_options,
        whole_word: !model.note_find_options.whole_word,
      }
    Regex =>
      { ..model.note_find_options, regex: !model.note_find_options.regex, }
  }
}

///|
/// Keep a bounded LIFO of closed tabs for ⌘⇧T. Storing only the presentation
/// means undo-close goes through the normal disk-open path and cannot restore a
/// stale draft over a newer file.
fn remember_closed_tab(
  model : AppModel,
  tab : @workbench.Tab,
  group : Int32,
) -> Unit {
  // Remote previews are not backed by the local document store, so the normal
  // reopen path cannot restore them; keep them out of the undo stack.
  if is_remote_path(tab.path) {
    return
  }
  model.closed_tabs.push({
    path: tab.path,
    view: tab.view,
    pinned: tab.pinned,
    group,
  })
  if model.closed_tabs.length() > 16 {
    ignore(model.closed_tabs.remove(0))
  }
}

///|
/// Adopt a disk snapshot into the store and active layout. Shared by the
/// classic FileLoaded message and the chunked loader, so both paths reset
/// selections, index text and restore pending navigation identically. Bounded
/// previews are stored read-only and forced into the code viewer, because the
/// note editor would let the user type over a document that only holds the
/// first slice of the file.
fn apply_loaded_file(
  model : AppModel,
  path : String,
  loaded : @filesystem.LoadedFile,
  preview_bytes~ : Int64 = 0L,
) -> Unit {
  let read_only = loaded.truncated
  model.file_open_errors.remove(path)
  let was_open = model.store.is_open(path)
  let mut kept_dirty = false
  let mut reset_document = true
  if was_open {
    match model.store.get(path) {
      Some(doc) =>
        if doc.is_dirty() {
          kept_dirty = true
          reset_document = false
          index_text(model, path, doc.draft, doc.revision)
        } else {
          let unchanged = doc.saved == loaded.text &&
            doc.revision == loaded.revision
          ignore(model.store.replace_saved(path, loaded.text, loaded.revision))
          reset_document = !unchanged
          if read_only {
            model.index.upsert(@index.extract_plain(path, "", loaded.revision))
          } else {
            index_text(model, path, loaded.text, loaded.revision)
          }
        }
      None => ()
    }
  } else {
    ignore(
      model.store.open(
        path,
        loaded.text,
        loaded.revision,
        if read_only {
          @workbench.CodeView
        } else {
          note_view(path, model.settings.open_mode)
        },
      ),
    )
    if read_only {
      model.index.upsert(@index.extract_plain(path, "", loaded.revision))
    } else {
      index_text(model, path, loaded.text, loaded.revision)
    }
  }
  if !kept_dirty {
    ignore(model.store.set_read_only(path, read_only))
    if read_only {
      for group in model.layout.groups {
        ignore(group.set_view(path, @workbench.CodeView))
      }
    }
  }
  if reset_document {
    if !read_only && @domain.is_markdown_path(path) {
      model.note_sessions[path] = note_session(loaded.text)
      model.histories[path] = @workbench.DocHistory::new()
      model.note_find = ""
      model.note_find_matches = []
      model.note_find_index = 0
    }
    model.code_sel_start = -1
    model.code_sel_end = -1
    model.code_caret = 0
    model.code_caret_path = path
    model.note_sel_start = -1
    model.note_sel_end = -1
  }
  match model.pending_location {
    Some(location) =>
      if location.path == path {
        model.pending_location = None
        jump_to_offset(model, path, location.offset)
      }
    None => ()
  }
  let status = if kept_dirty {
    trm(
      model,
      "已打开 " + path + "（保留未保存修改）",
      "Opened " + path + " (unsaved changes kept)",
    )
  } else if read_only {
    let shown = if preview_bytes > 0L {
      format_byte_size(preview_bytes)
    } else {
      trm(model, "开头部分", "the beginning")
    }
    trm(model, "大文件只读预览 ", "Read-only large-file preview ") +
    path +
    trm(model, "（", " (") +
    format_byte_size(loaded.size) +
    trm(model, "，仅显示前 ", ", showing only the first ") +
    shown +
    trm(model, "）", ")")
  } else {
    trm(model, "已打开 ", "Opened ") + path
  }
  model.set_status(status, read_only && !kept_dirty)
}

///|
pub fn update(
  model : AppModel,
  msg : Msg,
  services : @services.AppServices,
) -> (AppModel, @moui.Effect[Msg]) {
  match msg {
    OpenFolderRequested => {
      let effect = services
        .files()
        .pick_directory(
          options=@services.FileDialogOptions::new(
            title=trm(
              model, "选择 MoSpace 工作空间目录", "Choose a MoSpace workspace folder",
            ),
          ),
        )
        .effect(map=result => {
          match result {
            Success(path) => FolderPicked(path)
            Failure(error) =>
              StatusMessage(
                trm(model, "无法选择目录：", "Cannot choose folder: ") +
                error.message,
              )
            Cancelled =>
              StatusMessage(
                trm(
                  model, "已取消选择目录。", "Folder selection cancelled.",
                ),
              )
          }
        })
      (model, effect)
    }
    FolderPicked(path) =>
      if path == "" {
        (model, @moui.Effect::none())
      } else {
        reset_workspace(model, path)
        (
          model,
          @moui.Effect::batch([
            list_dir_effect(model, ""),
            workspace_settings_effects(model, services),
          ]),
        )
      }
    WorkspaceOpened(path) => {
      reset_workspace(model, path)
      (
        model,
        @moui.Effect::batch([
          list_dir_effect(model, ""),
          workspace_settings_effects(model, services),
        ]),
      )
    }
    DirLoaded(path, result) => {
      match result {
        Ok(entries) => {
          model.tree_children[path] = sort_directory_entries(entries)
          model.tree_error = ""
          model.refresh_tree_rows()
          if path == "" {
            model.index_workspace()
          }
          model.set_status(
            if path == "" {
              trm(model, "工作空间已刷新", "Workspace refreshed")
            } else {
              trm(model, "已刷新 ", "Refreshed ") + path
            },
            false,
          )
        }
        Err(message) => {
          model.tree_error = message
          model.set_status(
            trm(model, "无法读取目录 ", "Cannot read folder ") +
            path +
            trm(model, "：", ": ") +
            message,
            true,
          )
        }
      }
      (model, @moui.Effect::none())
    }
    ToggleDir(path) => {
      model.tree_active = path
      if model.expanded.contains(path) {
        collapse_tree_dir(model, path)
        (model, @moui.Effect::none())
      } else {
        (model, expand_tree_dir(model, path))
      }
    }
    SelectFile(path) => {
      model.tree_active = path
      (model, open_location(model, path, 0, true, services))
    }
    /// One file-tree key press. The path is the row that received the key, which
    /// is also the keyboard cursor at that moment; the walk is resolved against
    /// the visible rows so a collapsed branch is never a landing spot.
    TreeNavKey(path, event) => {
      model.tree_active = path
      match tree_nav_step(event, model.tree_rows, model.expanded, path) {
        Some(target) => {
          let effect = match target.effect {
            FocusRow => @moui.Effect::none()
            ExpandRow => expand_tree_dir(model, target.id)
            CollapseRow => {
              collapse_tree_dir(model, target.id)
              @moui.Effect::none()
            }
            ActivateRow =>
              match tree_row_by_path(model.tree_rows, target.id) {
                Some(row) =>
                  if row.is_dir {
                    if model.expanded.contains(row.path) {
                      collapse_tree_dir(model, row.path)
                      @moui.Effect::none()
                    } else {
                      expand_tree_dir(model, row.path)
                    }
                  } else {
                    open_location(model, row.path, 0, true, services)
                  }
                None => @moui.Effect::none()
              }
          }
          model.tree_active = target.id
          model.tree_focus_pending = target.id
          (model, effect)
        }
        None => (model, @moui.Effect::none())
      }
    }
    FileLoaded(path, result) => {
      // A worker completion supersedes any chunked read for the same path.
      model.file_loads.remove(path)
      match result {
        Ok(loaded) => apply_loaded_file(model, path, loaded)
        Err(message) => {
          record_file_open_error(model, path, message)
          model.set_status(
            trm(model, "无法打开 ", "Cannot open ") +
            path +
            trm(model, "：", ": ") +
            message,
            true,
          )
        }
      }
      (model, @moui.Effect::none())
    }
    FileLoadTick => {
      advance_all_file_loads(model)
      (model, @moui.Effect::none())
    }
    DraftChanged(path, text) => {
      match model.store.get(path) {
        Some(doc) if doc.read_only =>
          model.set_status(
            trm(
              model, "大文件预览为只读，修改请使用外部编辑器。",
              "Large-file previews are read-only; edit them in an external editor.",
            ),
            true,
          )
        _ =>
          if model.store.set_draft(path, text) {
            index_text(model, path, text, @domain.content_revision(text))
          }
      }
      (model, @moui.Effect::none())
    }
    SaveRequested(path) => {
      let read_only = match model.store.get(path) {
        Some(doc) => doc.read_only
        None => false
      }
      if read_only {
        model.set_status(
          trm(
            model, "大文件预览为只读，修改请使用外部编辑器。",
            "Large-file previews are read-only; edit them in an external editor.",
          ),
          true,
        )
        (model, @moui.Effect::none())
      } else if is_remote_path(path) {
        match
          (
            model.store.get(path),
            model.remote_doc_paths.get(path),
            model.remote_doc_hosts.get(path),
          ) {
          (Some(doc), Some(remote_path), Some(host)) => {
            // The first conflict arms a warning; the next ⌘S on this tab is
            // the user's deliberate overwrite.
            let force = model.remote_conflict == path
            if force {
              model.remote_conflict = ""
            }
            (
              model,
              remote_write_effect(
                model,
                path,
                host,
                remote_path,
                doc.draft,
                doc.revision,
                force,
              ),
            )
          }
          _ => {
            model.set_status(
              trm(
                model, "找不到远端文件信息，请从远程面板重新打开后再保存。",
                "Remote file information is missing; reopen it from the remote panel before saving.",
              ),
              true,
            )
            (model, @moui.Effect::none())
          }
        }
      } else {
        (model, save_file_effect(model, path))
      }
    }
    FileSaved(path, result) => {
      match result {
        Ok(saved) => {
          ignore(model.store.mark_saved(path, saved.revision))
          match model.store.get(path) {
            Some(doc) => index_text(model, path, doc.draft, saved.revision)
            None => ()
          }
          model.set_status(
            if saved.wrote {
              trm(model, "已保存 ", "Saved ") + path
            } else {
              trm(model, "内容未变化 ", "Unchanged ") + path
            },
            false,
          )
        }
        Err(message) =>
          model.set_status(
            trm(model, "保存失败：", "Save failed: ") + message,
            true,
          )
      }
      (model, @moui.Effect::none())
    }
    RemoteSaveConflict(store_path) => {
      model.remote_conflict = store_path
      let host = match model.remote_doc_hosts.get(store_path) {
        Some(value) => value
        None => model.remote_host
      }
      let remote_path = match model.remote_doc_paths.get(store_path) {
        Some(value) => value
        None => store_path
      }
      model.set_status(
        trm(
          model,
          "远端文件 " +
          remote_display_path(host, remote_path) +
          " 已在外部修改，未覆盖；再次 ⌘S 将强制保存。",
          "Remote file " +
          remote_display_path(host, remote_path) +
          " changed externally and was not overwritten; press ⌘S again to force save.",
        ),
        true,
      )
      (model, @moui.Effect::none())
    }
    RemoteSaved(store_path, result) => {
      match result {
        Ok(_) => {
          if model.remote_conflict == store_path {
            model.remote_conflict = ""
          }
          match model.store.get(store_path) {
            Some(doc) => {
              let revision = @domain.content_revision(doc.draft)
              ignore(model.store.mark_saved(store_path, revision))
              index_text(model, store_path, doc.draft, revision)
            }
            None => ()
          }
          let host = match model.remote_doc_hosts.get(store_path) {
            Some(value) => value
            None => model.remote_host
          }
          let remote_path = match model.remote_doc_paths.get(store_path) {
            Some(value) => value
            None => store_path
          }
          model.set_status(
            trm(model, "已保存到远端 ", "Saved to remote ") +
            remote_display_path(host, remote_path),
            false,
          )
        }
        Err(message) =>
          model.set_status(
            trm(model, "远端保存失败：", "Remote save failed: ") +
            message,
            true,
          )
      }
      (model, @moui.Effect::none())
    }
    CloseTabRequested(path) => {
      // A close from the hidden-tab picker also dismisses the picker; the
      // strip click path is unaffected because the flag is already false.
      model.tab_overflow_open = false
      // Capture the tab's presentation before the store drops the document.
      let mut closing : (@workbench.Tab, Int32)? = None
      for group_index, group in model.layout.groups {
        match closing {
          None => {
            let index = group.find(path)
            if index >= 0 {
              closing = Some((group.tabs[index], group_index))
            }
          }
          Some(_) => ()
        }
      }
      match model.store.close(path, false) {
        @workbench.Closed => {
          match closing {
            Some((tab, group)) => remember_closed_tab(model, tab, group)
            None => ()
          }
          ignore(model.layout.forget_path(path))
          model.file_open_errors.remove(path)
          model.file_loads.remove(path)
          if is_remote_path(path) {
            let remaining : Array[String] = []
            for remote_path in model.remote_docs {
              if remote_path != path {
                remaining.push(remote_path)
              }
            }
            model.remote_docs = remaining
            model.remote_doc_paths.remove(path)
            model.remote_doc_hosts.remove(path)
            if model.remote_conflict == path {
              model.remote_conflict = ""
            }
          }
          model.set_status(trm(model, "已关闭 ", "Closed ") + path, false)
        }
        @workbench.RefusedDirty =>
          model.set_status(
            trm(
              model, "文档有未保存修改，请先保存。", "The document has unsaved changes; save it first.",
            ),
            true,
          )
        @workbench.NotFound =>
          match closing {
            Some((tab, group)) => {
              // A failed read or a restored tab owns a tab but no document; a
              // close must drop the chrome instead of reporting "not found"
              // and leaving the tab stuck on its placeholder.
              remember_closed_tab(model, tab, group)
              ignore(model.layout.forget_path(path))
              model.file_open_errors.remove(path)
              model.file_loads.remove(path)
              model.set_status(
                trm(model, "已关闭 ", "Closed ") + path,
                false,
              )
            }
            None =>
              model.set_status(
                trm(model, "文档不存在。", "Document not found."),
                true,
              )
          }
      }
      (model, @moui.Effect::none())
    }
    ContextMenuOpened(target) => {
      // The native menu is built from the program commands right after this
      // message is applied, so this slot has to be current before it returns.
      model.context_target = target
      (model, @moui.Effect::none())
    }
    CloseOtherTabsRequested(path) => {
      let mut group_index = -1
      for index, group in model.layout.groups {
        if group.find(path) >= 0 {
          group_index = index
        }
      }
      if group_index < 0 {
        model.set_status(
          trm(model, "标签不存在。", "Tab not found."),
          true,
        )
        (model, @moui.Effect::none())
      } else {
        let group = model.layout.groups[group_index]
        let mut blocked = false
        for tab in group.tabs {
          if tab.path != path {
            match model.store.get(tab.path) {
              Some(doc) => if doc.is_dirty() { blocked = true }
              None => ()
            }
          }
        }
        if blocked {
          model.set_status(
            trm(
              model, "其他标签有未保存修改，已保留。", "Other tabs have unsaved changes and were kept.",
            ),
            true,
          )
          (model, @moui.Effect::none())
        } else {
          let kept : Array[@workbench.Tab] = []
          let removed : Array[String] = []
          for tab in group.tabs {
            if tab.path == path {
              kept.push(tab)
            } else {
              removed.push(tab.path)
            }
          }
          for removed_path in removed {
            let mut elsewhere = false
            for index, other in model.layout.groups {
              if index != group_index && other.find(removed_path) >= 0 {
                elsewhere = true
              }
            }
            if !elsewhere {
              let removed_index = group.find(removed_path)
              if removed_index >= 0 {
                remember_closed_tab(
                  model,
                  group.tabs[removed_index],
                  group_index,
                )
              }
              ignore(model.store.close(removed_path, false))
            }
          }
          model.layout.groups[group_index] = { tabs: kept, active: 0, }
          model.set_status(
            trm(model, "已关闭其他标签。", "Closed other tabs."),
            false,
          )
          (model, layout_effect(model, services))
        }
      }
    }
    ToggleTabPinnedRequested(path) => {
      for group in model.layout.groups {
        let index = group.find(path)
        if index >= 0 {
          let tab = group.tabs[index]
          group.tabs[index] = { ..tab, pinned: !tab.pinned, }
        }
      }
      (model, layout_effect(model, services))
    }
    TabDrag(group_index, path, phase, position) =>
      match phase {
        @core.DragGesturePhase::Started | @core.DragGesturePhase::Changed => {
          if phase is @core.DragGesturePhase::Started {
            model.maximized_pane = -1
            match model.layout.panes.find_document(group_index) {
              Some(pane) => model.layout = model.layout.focus_pane(pane)
              None => ()
            }
            model.set_status(
              trm(
                model, "拖动标签：在同一标签栏内排序，拖到其他分区边缘拆分，放到中间移动。",
                "Drag a tab: reorder within its strip, drop on another pane's edge to split, or drop in the center to move it.",
              ),
              false,
            )
          }
          // Recompute on every move so the preview follows the pointer.
          model.tab_drag = Some(
            tab_drag_target(model, group_index, path, position),
          )
          (model, @moui.Effect::none())
        }
        @core.DragGesturePhase::Ended => {
          let pending = model.tab_drag
          model.tab_drag = None
          let mut changed = false
          match pending {
            Some(drag) =>
              if !drag.outside && drag.target_pane < 0 {
                if model.layout.move_tab(group_index, path, drag.index) {
                  model.set_status(
                    trm(model, "已调整标签顺序。", "Tab order updated."),
                    false,
                  )
                  changed = true
                } else {
                  model.set_status(
                    trm(model, "标签不存在。", "Tab not found."),
                    true,
                  )
                }
              } else if drag.target_pane >= 0 {
                match drag.zone {
                  @workbench.PaneDropZone::Center =>
                    match
                      model.layout.move_tab_to_group(
                        group_index,
                        path,
                        drag.target_group,
                      ) {
                      Some(next) => {
                        model.layout = next
                        model.set_status(
                          trm(
                            model, "已把标签移到目标分区。", "Tab moved to the target pane.",
                          ),
                          false,
                        )
                        changed = true
                      }
                      None =>
                        model.set_status(
                          trm(
                            model, "无法移动标签。", "Cannot move the tab.",
                          ),
                          true,
                        )
                    }
                  _ => {
                    let direction = match drag.zone {
                      @workbench.PaneDropZone::Left =>
                        @workbench.SplitDirection::Left
                      @workbench.PaneDropZone::Right =>
                        @workbench.SplitDirection::Right
                      @workbench.PaneDropZone::Up =>
                        @workbench.SplitDirection::Up
                      _ => @workbench.SplitDirection::Down
                    }
                    match
                      model.layout.split_tab_out(
                        group_index,
                        path,
                        drag.target_group,
                        drag.target_pane,
                        direction,
                      ) {
                      Some(next) => {
                        model.layout = next
                        model.set_status(
                          trm(
                            model, "已把标签拆分为新分区。", "Tab split into a new pane.",
                          ),
                          false,
                        )
                        changed = true
                      }
                      None =>
                        model.set_status(
                          trm(
                            model, "无法拆分标签分区。", "Cannot split the tab into a pane.",
                          ),
                          true,
                        )
                    }
                  }
                }
              } else {
                model.set_status(
                  trm(
                    model, "未放到有效分区，标签保持不变。", "No valid pane target; the tab was left unchanged.",
                  ),
                  false,
                )
              }
            None => ()
          }
          (
            model,
            if changed {
              layout_effect(model, services)
            } else {
              @moui.Effect::none()
            },
          )
        }
        @core.DragGesturePhase::Cancelled => {
          model.tab_drag = None
          model.set_status(
            trm(model, "已取消拖动标签。", "Tab drag cancelled."),
            false,
          )
          (model, @moui.Effect::none())
        }
        _ => (model, @moui.Effect::none())
      }
    UndoCloseTabRequested =>
      match model.closed_tabs.pop() {
        None => {
          model.set_status(
            trm(
              model, "没有可恢复的标签。", "No closed tab to restore.",
            ),
            false,
          )
          (model, @moui.Effect::none())
        }
        Some(entry) => {
          let group_index = if entry.group >= 0 &&
            entry.group < model.layout.groups.length() {
            entry.group
          } else {
            model.layout.active_group
          }
          model.layout = model.layout.activate_group(group_index)
          let effect = open_location(model, entry.path, 0, false, services)
          let group = model.layout.groups[group_index]
          let index = group.find(entry.path)
          if index >= 0 {
            ignore(group.set_view(entry.path, entry.view))
            let tab = group.tabs[index]
            group.tabs[index] = { ..tab, pinned: entry.pinned, }
            group.active = index
          }
          model.set_status(
            trm(model, "已重新打开 ", "Reopened ") + entry.path,
            false,
          )
          (model, @moui.Effect::batch([effect, layout_effect(model, services)]))
        }
      }
    Noop => (model, @moui.Effect::none())
    SplitRequested => {
      // The historical command splits to the right. Directional splits below
      // use the same pane tree, so a later down-split can nest in a row.
      let before = model.layout.panes.leaf_count()
      model.layout = model.layout.split()
      if model.layout.panes.leaf_count() > before {
        model.set_status(
          trm(
            model,
            "已拆分为 " +
            model.layout.panes.leaf_count().to_string() +
            " 个分区。",
            "Split into " +
            model.layout.panes.leaf_count().to_string() +
            " panes.",
          ),
          false,
        )
      } else {
        model.set_status(
          trm(
            model,
            "最多支持 " + @workbench.MAX_PANES.to_string() + " 个分区。",
            "At most " +
            @workbench.MAX_PANES.to_string() +
            " panes are supported.",
          ),
          false,
        )
      }
      model.maximized_pane = -1
      (model, layout_effect(model, services))
    }
    SplitPane(direction) => {
      let before = model.layout.panes.leaf_count()
      model.layout = model.layout.split_direction(direction)
      let label = match direction {
        @workbench.SplitDirection::Left => trm(model, "左", "to the left of")
        @workbench.SplitDirection::Right => trm(model, "右", "to the right of")
        @workbench.SplitDirection::Up => trm(model, "上", "above")
        @workbench.SplitDirection::Down => trm(model, "下", "below")
      }
      if model.layout.panes.leaf_count() > before {
        model.set_status(
          trm(
            model,
            "已在当前分区" + label + "侧新建分区。",
            "Created a new pane " + label + " the current pane.",
          ),
          false,
        )
      } else {
        model.set_status(
          trm(
            model,
            "无法继续拆分（最多 " +
            @workbench.MAX_PANES.to_string() +
            " 个分区）。",
            "Cannot split further (at most " +
            @workbench.MAX_PANES.to_string() +
            " panes).",
          ),
          false,
        )
      }
      model.maximized_pane = -1
      (model, layout_effect(model, services))
    }
    CloseSplitRequested => {
      model.layout = model.layout.close_split()
      model.maximized_pane = -1
      reap_terminal_sessions(model)
      model.set_status(
        trm(model, "已关闭当前分栏。", "Closed the current split."),
        false,
      )
      (model, layout_effect(model, services))
    }
    ClosePaneRequested => {
      model.layout = model.layout.close_active_pane()
      model.maximized_pane = -1
      model.terminal_open = model.layout.has_terminal()
      reap_terminal_sessions(model)
      model.set_status(
        trm(model, "已关闭当前分区。", "Closed the current pane."),
        false,
      )
      (model, layout_effect(model, services))
    }
    ClosePaneById(pane_id) => {
      model.layout = model.layout.focus_pane(pane_id).close_active_pane()
      model.maximized_pane = -1
      model.terminal_open = model.layout.has_terminal()
      reap_terminal_sessions(model)
      model.set_status(trm(model, "已关闭分区。", "Pane closed."), false)
      (model, layout_effect(model, services))
    }
    FocusPane(pane_id) => {
      model.layout = model.layout.focus_pane(pane_id)
      model.terminal_open = model.layout.has_terminal()
      request_terminal_focus(model, pane_id)
      (model, @moui.Effect::none())
    }
    ToggleMaximizePane => {
      if model.maximized_pane >= 0 {
        model.maximized_pane = -1
        model.set_status(
          trm(model, "已恢复分区布局。", "Restored the pane layout."),
          false,
        )
      } else if model.layout.panes.valid_leaf(model.layout.active_pane) {
        model.maximized_pane = model.layout.active_pane
        model.set_status(
          trm(
            model, "已最大化当前分区。", "Maximized the current pane.",
          ),
          false,
        )
      }
      (model, @moui.Effect::none())
    }
    MaximizePane(pane_id) => {
      model.layout = model.layout.focus_pane(pane_id)
      request_terminal_focus(model, pane_id)
      if model.maximized_pane == pane_id {
        model.maximized_pane = -1
        model.set_status(
          trm(model, "已恢复分区布局。", "Restored the pane layout."),
          false,
        )
      } else if model.layout.panes.valid_leaf(pane_id) {
        model.maximized_pane = pane_id
        model.set_status(
          trm(
            model, "已最大化当前分区。", "Maximized the current pane.",
          ),
          false,
        )
      }
      (model, @moui.Effect::none())
    }
    ApplyLayoutPreset(preset) => {
      // Presets replace the arrangement but keep every open tab. A terminal
      // preset docks the shell and starts a session only when none exists, so
      // switching layouts never restarts a shell that is already running.
      let before_terminal = model.layout.has_terminal()
      model.layout = model.layout.apply_preset(preset).clamp()
      model.maximized_pane = -1
      model.terminal_open = model.layout.has_terminal()
      reap_terminal_sessions(model)
      if model.terminal_open {
        ignore(ensure_terminal_sessions(model))
      }
      model.set_status(
        trm(
          model,
          preset.display_label(model.settings.language) + "布局已应用。",
          preset.display_label(model.settings.language) + " layout applied.",
        ),
        false,
      )
      let layout = layout_effect(model, services)
      let effect = if model.terminal_open && !before_terminal {
        @moui.Effect::batch([layout, terminal_poll_effect(model)])
      } else {
        layout
      }
      (model, effect)
    }
    FocusPaneStep(delta) => {
      let before = model.layout.active_pane
      model.layout = model.layout.focus_step(delta)
      model.terminal_open = model.layout.has_terminal()
      if model.layout.active_pane != before {
        request_terminal_focus_if_active(model)
        let label = match model.layout.active_pane_kind() {
          Some(@workbench.Terminal) =>
            trm(model, "终端分区", "terminal pane")
          _ => trm(model, "文档分区", "document pane")
        }
        model.set_status(
          trm(model, "已聚焦" + label + "。", "Focused the " + label + "."),
          false,
        )
        (model, layout_effect(model, services))
      } else {
        (model, @moui.Effect::none())
      }
    }
    EqualizePane(node_id) =>
      if model.layout.panes.split_node(node_id) {
        model.layout = model.layout.equalize_split(node_id)
        model.set_status(
          trm(model, "已平均分配该分隔。", "Splitter equalized."),
          false,
        )
        (model, layout_effect(model, services))
      } else {
        (model, @moui.Effect::none())
      }
    PaneDrag(pane_id, phase, position) => {
      let is_active = model.layout.panes.valid_leaf(pane_id)
      match phase {
        @core.DragGesturePhase::Started | @core.DragGesturePhase::Changed => {
          if is_active {
            let (target, zone) = match
              pane_drag_target(model, pane_id, position) {
              Some(pair) => pair
              None => (-1, @workbench.PaneDropZone::Center)
            }
            model.pane_drag = Some({ source: pane_id, position, target, zone, })
            if phase is @core.DragGesturePhase::Started {
              model.maximized_pane = -1
              model.layout = model.layout.focus_pane(pane_id)
              model.terminal_open = model.layout.has_terminal()
              if model.layout.panes.leaf_count() < 2 {
                model.set_status(
                  trm(
                    model, "只有一个分区，先拆分或打开终端再拖动。",
                    "There is only one pane; split it or open a terminal before dragging.",
                  ),
                  false,
                )
              } else {
                model.set_status(
                  trm(
                    model, "拖到目标分区边缘拆分，放到中间交换位置。",
                    "Drop on a pane edge to split, or in the center to swap positions.",
                  ),
                  false,
                )
              }
            }
          }
          (model, @moui.Effect::none())
        }
        @core.DragGesturePhase::Ended => {
          let pending = model.pane_drag
          model.pane_drag = None
          match pending {
            Some(drag) => {
              let (target, zone) = match
                pane_drag_target(model, drag.source, position) {
                Some(pair) => pair
                None => (drag.target, drag.zone)
              }
              if target >= 0 &&
                model.layout.panes.dock_leaf(drag.source, target, zone) {
                model.layout = model.layout.focus_pane(drag.source)
                model.terminal_open = model.layout.has_terminal()
                let zone_label = match zone {
                  @workbench.PaneDropZone::Left =>
                    trm(model, "左侧", "the left")
                  @workbench.PaneDropZone::Right =>
                    trm(model, "右侧", "the right")
                  @workbench.PaneDropZone::Up => trm(model, "上方", "the top")
                  @workbench.PaneDropZone::Down =>
                    trm(model, "下方", "the bottom")
                  @workbench.PaneDropZone::Center =>
                    trm(model, "中间", "the center")
                }
                model.set_status(
                  trm(
                    model,
                    "已把分区移到" + zone_label + "。",
                    "Pane moved to " + zone_label + ".",
                  ),
                  false,
                )
                (model, layout_effect(model, services))
              } else {
                model.set_status(
                  trm(
                    model, "未放到其他分区，布局保持不变。", "No other pane target; the layout is unchanged.",
                  ),
                  false,
                )
                (model, @moui.Effect::none())
              }
            }
            None => (model, @moui.Effect::none())
          }
        }
        @core.DragGesturePhase::Cancelled => {
          model.pane_drag = None
          model.set_status(
            trm(model, "已取消移动分区。", "Pane move cancelled."),
            false,
          )
          (model, @moui.Effect::none())
        }
        @core.DragGesturePhase::Idle | @core.DragGesturePhase::Pending =>
          (model, @moui.Effect::none())
      }
    }
    ToggleSidebar => {
      if model.focus_mode {
        // The rail is not visible in focus mode, so an explicit column command
        // is also a request to leave the transient layout and show the column.
        model.focus_mode = false
        model.layout.show_left = true
        model.set_status(
          trm(
            model, "已退出专注模式，文件栏已显示。", "Focus mode ended; the file sidebar is visible.",
          ),
          false,
        )
      } else {
        model.layout.show_left = !model.layout.show_left
      }
      (model, layout_effect(model, services))
    }
    ToggleInspector => {
      if model.focus_mode {
        model.focus_mode = false
        model.layout.show_right = true
        model.set_status(
          trm(
            model, "已退出专注模式，检查器已显示。", "Focus mode ended; the inspector is visible.",
          ),
          false,
        )
      } else {
        model.layout.show_right = !model.layout.show_right
        model.set_status(
          if model.layout.show_right {
            trm(model, "已显示检查器。", "Inspector shown.")
          } else {
            trm(
              model, "检查器已隐藏，⌘⌥I 恢复。", "Inspector hidden; press ⌘⌥I to restore.",
            )
          },
          false,
        )
      }
      (model, layout_effect(model, services))
    }
    ToggleFocusMode => {
      // Focus mode is a transient view state: it hides the rail and both
      // columns without rewriting the saved layout, so relaunching returns
      // to the workspace the user configured.
      model.focus_mode = !model.focus_mode
      model.set_status(
        if model.focus_mode {
          trm(
            model, "专注模式：文件栏与检查器已隐藏，⌘⇧D 退出。",
            "Focus mode: the file sidebar and inspector are hidden; press ⌘⇧D to exit.",
          )
        } else {
          trm(model, "已退出专注模式。", "Focus mode ended.")
        },
        false,
      )
      (model, @moui.Effect::none())
    }
    SearchChanged(query) => {
      model.search_query = query
      model.search_results = @index.search(model.index, query, 100)
      (model, @moui.Effect::none())
    }
    SearchOpenFirst =>
      if model.search_results.length() == 0 {
        model.set_status(
          if model.search_query == "" {
            trm(model, "请输入搜索关键词。", "Enter a search term.")
          } else {
            trm(model, "没有匹配结果。", "No matching results.")
          },
          true,
        )
        (model, @moui.Effect::none())
      } else {
        let hit = model.search_results[0]
        (model, open_location(model, hit.path, hit.offset, true, services))
      }
    SearchTag(tag) => {
      model.search_query = "tag:" + tag
      model.search_results = @index.search(model.index, model.search_query, 100)
      model.sidebar_tab = SidebarTab::Files
      model.set_status(
        "#" +
        tag +
        " · " +
        model.search_results.length().to_string() +
        trm(model, " 篇", " notes"),
        false,
      )
      (model, @moui.Effect::none())
    }
    PaletteOpen(mode) => {
      model.palette_open = true
      model.palette_mode = mode
      model.palette_query = ""
      model.palette_index = 0
      // A pending move belongs to this picker only; opening any other scope
      // abandons it instead of leaving a hidden source behind.
      match mode {
        Folders => ()
        _ => model.move_source = ""
      }
      (model, @moui.Effect::none())
    }
    PaletteClose => {
      model.palette_open = false
      model.move_source = ""
      (model, @moui.Effect::none())
    }
    PaletteModeChanged(mode) => {
      // Keep the query: the tabs narrow the same search, and retyping it after
      // peeking at another scope is pure friction.
      model.palette_mode = mode
      model.palette_index = 0
      (model, @moui.Effect::none())
    }
    PaletteQueryChanged(query) => {
      model.palette_query = query
      model.palette_index = 0
      palette_clamp_index(model)
      (model, @moui.Effect::none())
    }
    PaletteMove(delta) => {
      if model.palette_open {
        let count = palette_result_count(model)
        if count > 0 {
          model.palette_index = (model.palette_index + delta)
            .max(0)
            .min(count - 1)
        }
      }
      (model, @moui.Effect::none())
    }
    PaletteRunSelected => {
      let index = model.palette_index
      update(model, PaletteActivateIndex(index), services)
    }
    PaletteActivateIndex(index) =>
      if !model.palette_open {
        (model, @moui.Effect::none())
      } else {
        let count = palette_result_count(model)
        if index < 0 || index >= count {
          (model, @moui.Effect::none())
        } else {
          match model.palette_mode {
            Files =>
              match palette_prefix(model) {
                LinePrefix =>
                  match palette_line_target(model) {
                    Some((path, line)) =>
                      match model.store.get(path) {
                        Some(doc) => {
                          let offset = palette_line_start_offset(
                            doc.draft,
                            line,
                          )
                          model.palette_open = false
                          update(model, JumpToOffset(offset), services)
                        }
                        None => (model, @moui.Effect::none())
                      }
                    None => (model, @moui.Effect::none())
                  }
                _ => {
                  let hits = palette_scoped_results(model)
                  if index < hits.length() {
                    let hit = hits[index]
                    (
                      model,
                      open_location(model, hit.path, hit.offset, true, services),
                    )
                  } else {
                    (model, @moui.Effect::none())
                  }
                }
              }
            Search => {
              let hit = palette_search_results(model)[index]
              (
                model,
                open_location(model, hit.path, hit.offset, true, services),
              )
            }
            Commands => {
              let commands = palette_command_results(model)
              if index < commands.length() {
                let command = commands[index]
                model.palette_open = false
                update(model, command.message, services)
              } else {
                (model, @moui.Effect::none())
              }
            }
            Layout => {
              let presets = palette_layout_results(model)
              if index < presets.length() {
                let preset = presets[index]
                model.palette_open = false
                update(model, ApplyLayoutPreset(preset), services)
              } else {
                (model, @moui.Effect::none())
              }
            }
            Line =>
              match palette_line_number(model.palette_query) {
                Some(line) => {
                  let path = model.active_path()
                  match model.store.get(path) {
                    Some(doc) => {
                      let offset = palette_line_start_offset(doc.draft, line)
                      model.palette_open = false
                      update(model, JumpToOffset(offset), services)
                    }
                    None => (model, @moui.Effect::none())
                  }
                }
                None => (model, @moui.Effect::none())
              }
            Folders => {
              let folders = palette_folder_results(model)
              let source = model.move_source
              model.palette_open = false
              model.move_source = ""
              if index >= folders.length() || source == "" {
                (model, @moui.Effect::none())
              } else {
                let name = @domain.file_name(source) catch { _ => source }
                let target = prompt_join(folders[index], name)
                if !prompt_move_allowed(source, target) {
                  model.set_status(
                    trm(
                      model, "不能移动到自身或其子目录。", "Cannot move a path into itself or its own subfolder.",
                    ),
                    true,
                  )
                  (model, @moui.Effect::none())
                } else if target == source {
                  (model, @moui.Effect::none())
                } else {
                  model.rename_source = source
                  model.rename_target = target
                  update(model, RenameApplyRequested, services)
                }
              }
            }
          }
        }
      }
    OpenLocation(path, offset) =>
      (model, open_location(model, path, offset, true, services))
    JumpToOffset(offset) => {
      let path = model.active_path()
      if path == "" {
        model.set_status(
          trm(model, "请先打开一篇笔记。", "Open a note first."),
          true,
        )
      } else {
        model.history.visit({ path, offset, })
        jump_to_offset(model, path, offset)
      }
      (model, @moui.Effect::none())
    }
    LinkAtOffsetClicked(path, offset) =>
      match link_occurrence_at_offset(model.index, path, offset) {
        Some(occurrence) =>
          (
            model,
            navigate_link(
              model,
              occurrence.source,
              occurrence.kind,
              occurrence.target,
              occurrence.fragment,
              services,
            ),
          )
        None => (model, @moui.Effect::none())
      }
    LinkTargetClicked(source, target) =>
      match parse_wiki_link_url(target) {
        Some((dest, fragment)) =>
          (
            model,
            navigate_link(model, source, @domain.Wiki, dest, fragment, services),
          )
        None => {
          let (dest, fragment) = @domain.split_fragment(target)
          let kind = if dest == "" { @domain.Anchor } else { @domain.Markdown }
          (
            model,
            navigate_link(
              model,
              source,
              kind,
              dest.trim().to_owned(),
              fragment,
              services,
            ),
          )
        }
      }
    LinkTargetClickedInGroup(group_index, source, target) => {
      // Focus the pane the reader clicked before opening the target, so a
      // link in a background pane does not replace the active pane's file.
      if group_index >= 0 && group_index < model.layout.groups.length() {
        model.layout = model.layout.activate_group(group_index)
      }
      update(model, LinkTargetClicked(source, target), services)
    }
    BackRequested =>
      match model.history.go_back() {
        Some(location) =>
          (
            model,
            open_location(
              model,
              location.path,
              location.offset,
              false,
              services,
            ),
          )
        None => {
          model.set_status(
            trm(
              model, "没有可返回的位置。", "No location to go back to.",
            ),
            false,
          )
          (model, @moui.Effect::none())
        }
      }
    ForwardRequested =>
      match model.history.go_forward() {
        Some(location) =>
          (
            model,
            open_location(
              model,
              location.path,
              location.offset,
              false,
              services,
            ),
          )
        None => {
          model.set_status(
            trm(
              model, "没有可前进的位置。", "No location to go forward to.",
            ),
            false,
          )
          (model, @moui.Effect::none())
        }
      }
    NextTabRequested => (model, activate_relative_tab(model, 1, services))
    PrevTabRequested => (model, activate_relative_tab(model, -1, services))
    TabOverflowOpened(group_index, anchor) => {
      if group_index >= 0 && group_index < model.layout.groups.length() {
        model.tab_overflow_open = true
        model.tab_overflow_group = group_index
        model.tab_overflow_anchor = anchor
      }
      (model, @moui.Effect::none())
    }
    TabOverflowClosed => {
      model.tab_overflow_open = false
      (model, @moui.Effect::none())
    }
    SetInspectorTab(tab) => {
      model.inspector_tab = tab
      // Picking an inspector page is also a request to see it: palette
      // commands such as 「显示回收站」 must reveal a hidden inspector. If the
      // window is in focus mode, the page request leaves that transient view.
      if model.focus_mode {
        model.focus_mode = false
        model.layout.show_right = true
        model.set_status(
          trm(
            model, "已退出专注模式，检查器已显示。", "Focus mode ended; the inspector is visible.",
          ),
          false,
        )
      } else if !model.layout.show_right {
        model.layout.show_right = true
        model.set_status(
          trm(model, "已显示检查器。", "Inspector shown."),
          false,
        )
      }
      (model, layout_effect(model, services))
    }
    SetSidebarTab(tab) => {
      model.sidebar_tab = tab
      model.search_query = ""
      model.search_results = []
      // The trash lives under the file tree now, so opening that page is what
      // asks for the listing; the key stops a second switch from stacking a
      // second scan over the first.
      if tab is Trash {
        model.trash_confirm_empty = false
        let list = @moui.Effect::task(key="trash:list", start=emit => {
          trash_list_effect(model, emit)
          Some(job_cancel())
        })
        (model, list)
      } else {
        (model, @moui.Effect::none())
      }
    }
    SetFileViewMode(mode) => {
      let initial_folder = if model.grid_folder == "" {
        parent_folder_of(model.active_path())
      } else {
        model.grid_folder
      }
      model.file_view_mode = mode
      if mode is Grid {
        model.sidebar_tab = SidebarTab::Files
        model.grid_folder = initial_folder
        if model.tree_children.contains(model.grid_folder) {
          (model, @moui.Effect::none())
        } else {
          (model, list_dir_effect(model, model.grid_folder))
        }
      } else {
        (model, @moui.Effect::none())
      }
    }
    PaneResize(target, phase, translation, reference) =>
      match phase {
        @core.DragGesturePhase::Started => {
          model.resize_target = target
          model.resize_base = resize_base_for(model, target)
          model.resize_reference = reference
          model.hovered_resize = target
          (model, @moui.Effect::none())
        }
        @core.DragGesturePhase::Changed => {
          if model.resize_target == target {
            apply_pane_resize(model, target, translation)
          }
          (model, @moui.Effect::none())
        }
        @core.DragGesturePhase::Ended =>
          if model.resize_target == target {
            apply_pane_resize(model, target, translation)
            model.resize_target = ResizeTarget::ResizeNone
            model.hovered_resize = ResizeTarget::ResizeNone
            (model, layout_effect(model, services))
          } else {
            (model, @moui.Effect::none())
          }
        @core.DragGesturePhase::Cancelled => {
          model.resize_target = ResizeTarget::ResizeNone
          model.hovered_resize = ResizeTarget::ResizeNone
          (model, @moui.Effect::none())
        }
        _ => (model, @moui.Effect::none())
      }
    ResetPaneSize(target) => {
      match target {
        ResizeLeft => model.layout = model.layout.resize_left(260.0)
        ResizeRight => model.layout = model.layout.resize_right(320.0)
        ResizeSplit(index) => {
          let shares = model.layout.pane_shares()
          let boundary = index.to_int()
          if boundary >= 0 && boundary + 1 < shares.length() {
            model.layout = model.layout.resize_split(
              index,
              (shares[boundary] + shares[boundary + 1]) / 2.0,
            )
          }
        }
        ResizePane(node, seam) =>
          match model.layout.panes.node(node) {
            Some(@workbench.Split(_, children)) if seam >= 0 &&
              seam + 1 < children.length() => {
              let share = (children[seam].ratio + children[seam + 1].ratio) /
                2.0
              model.layout = model.layout.resize_pane(node, seam, share)
            }
            _ => ()
          }
        ResizeTerminal => model.terminal_height = 220.0
        ResizeNone => ()
      }
      (model, layout_effect(model, services))
    }
    PaneHover(target, inside) => {
      model.hovered_resize = if inside {
        target
      } else if model.hovered_resize == target {
        ResizeTarget::ResizeNone
      } else {
        model.hovered_resize
      }
      (model, @moui.Effect::none())
    }
    RowHover(key, inside) => {
      model.hover_key = if inside {
        key
      } else if model.hover_key == key {
        ""
      } else {
        model.hover_key
      }
      (model, @moui.Effect::none())
    }
    GridFolderChanged(path) => {
      model.grid_folder = path
      if model.tree_children.contains(path) {
        (model, @moui.Effect::none())
      } else {
        (model, list_dir_effect(model, path))
      }
    }
    GridFolderUp => {
      let parent = parent_folder_of(model.grid_folder)
      model.grid_folder = parent
      if model.tree_children.contains(parent) {
        (model, @moui.Effect::none())
      } else {
        (model, list_dir_effect(model, parent))
      }
    }
    ImportFileRequested => {
      let folder = default_import_folder(model)
      let effect = services
        .files()
        .open_file(
          options=@services.FileDialogOptions::new(
            title=trm(model, "导入文件到 ", "Import file into ") +
              (if folder == "" {
                trm(model, "工作空间", "the workspace")
              } else {
                folder
              }),
          ),
        )
        .effect(map=result => {
          match result {
            Success(path) => ImportPicked(path, folder)
            Failure(error) =>
              StatusMessage(
                trm(model, "无法选择文件：", "Cannot choose file: ") +
                error.message,
              )
            Cancelled =>
              StatusMessage(
                trm(model, "已取消导入。", "Import cancelled."),
              )
          }
        })
      (model, effect)
    }
    ImportPicked(path, folder) =>
      if path == "" {
        (model, @moui.Effect::none())
      } else {
        let outcome = @filesystem.import_external_files_sync(
          model.root,
          folder,
          [path],
        )
        apply_import_outcome(model, folder, outcome)
        (model, @moui.Effect::none())
      }
    ImportFilesRequested(sources, folder) => {
      if sources.length() == 0 {
        model.set_status(
          trm(model, "没有可导入的文件。", "No files to import."),
          true,
        )
      } else {
        let outcome = @filesystem.import_external_files_sync(
          model.root,
          folder,
          sources,
        )
        apply_import_outcome(model, folder, outcome)
      }
      (model, @moui.Effect::none())
    }
    FilesImported(folder, outcome) => {
      apply_import_outcome(model, folder, outcome)
      (model, @moui.Effect::none())
    }
    CopyWikiLinkRequested =>
      match copy_wikilink_text(model.active_path()) {
        Some(link) => (model, @moui.Effect::send(ClipboardWriteRequested(link)))
        None => {
          model.set_status(
            trm(
              model, "请先打开一篇 Markdown 笔记。", "Open a Markdown note first.",
            ),
            true,
          )
          (model, @moui.Effect::none())
        }
      }
    AiQuestionChanged(question) => {
      model.ai.question = question
      (model, @moui.Effect::none())
    }
    AiAsk => {
      let question = model.ai.question
      if question.trim() == "" {
        model.ai.status = trm(model, "请输入问题。", "Enter a question.")
        (model, @moui.Effect::none())
      } else {
        let effect = @moui.Effect::task(key="ai:ask", start=emit => {
          request_ai_completion(model, emit, question, Ask)
          Some(job_cancel())
        })
        (model, effect)
      }
    }
    AiFinished(request_id, result) =>
      if request_id != model.ai.request_id ||
        !model.ai.session.is_current(request_id) {
        (model, @moui.Effect::none())
      } else {
        model.ai.busy = false
        match result {
          Ok(text) => {
            model.ai.answer = text
            let allowed : Array[String] = []
            for snippet in model.ai.sources {
              allowed.push(snippet.id)
            }
            let report = @ai.validate_citations(text, allowed)
            model.ai.status = if report.unknown.length() > 0 {
              trm(
                model, "回答包含未知来源标记：", "The answer contains unknown source markers: ",
              ) +
              report.unknown.join(", ")
            } else if model.ai.task is ExplainCode {
              trm(
                model, "代码解释完成，可插入或替换笔记。", "Code explanation ready to insert or replace in a note.",
              )
            } else if model.ai.task is OrganizeNote {
              trm(
                model, "整理完成，可替换选区。", "Text organized; ready to replace the selection.",
              )
            } else if model.ai.task is SuggestLinks {
              trm(
                model, "关联建议完成。", "Related-note suggestions ready.",
              )
            } else {
              trm(
                model, "回答完成，可预览后插入笔记。", "Answer ready; preview it, then insert into a note.",
              )
            }
            ignore(model.ai.session.complete(request_id, text))
          }
          Err(message) => {
            model.ai.answer = ""
            model.ai.status = message
            ignore(model.ai.session.fail(request_id, message))
          }
        }
        (model, @moui.Effect::none())
      }
    AiCancel => {
      model.ai.session.cancel()
      model.ai.busy = false
      model.ai.status = trm(model, "请求已取消。", "Request cancelled.")
      (model, @moui.Effect::none())
    }
    AiInsertRequested => {
      apply_ai_answer(model)
      (model, @moui.Effect::none())
    }
    ClipboardWriteRequested(text) => {
      let effect = services
        .clipboard()
        .write_text(text)
        .effect(map=result => {
          match result {
            Success(_) => ClipboardWritten(Ok(()))
            Failure(error) => ClipboardWritten(Err(error.message))
            Cancelled =>
              ClipboardWritten(Err(trm(model, "已取消", "Cancelled")))
          }
        })
      (model, effect)
    }
    ClipboardWritten(result) => {
      match result {
        Ok(_) =>
          model.set_status(
            trm(model, "已复制到剪贴板。", "Copied to clipboard."),
            false,
          )
        Err(message) =>
          model.set_status(
            trm(
              model, "无法写入剪贴板：", "Cannot write to clipboard: ",
            ) +
            message,
            true,
          )
      }
      (model, @moui.Effect::none())
    }
    NewNoteRequested => {
      let untitled = trm(model, "未命名", "Untitled")
      let mut candidate = "notes/" + untitled + ".md"
      let mut index = 1
      while model.store.is_open(candidate) ||
            model.index.get(candidate) is Some(_) {
        candidate = "notes/" + untitled + "-" + index.to_string() + ".md"
        index = index + 1
      }
      let text = "# " + untitled + "\n\n"
      let root = model.root
      let effect = @moui.Effect::task(key="new-note", start=emit => {
        let result = Ok(
          @filesystem.write_text_atomic_sync(
            root,
            candidate,
            text,
            @filesystem.Utf8,
            @filesystem.Lf,
            @domain.Revision::zero(),
          ),
        ) catch {
          err => Err(err.to_string())
        }
        emit(NewNoteSaved(candidate, result))
        None
      })
      (model, effect)
    }
    NewNoteSaved(path, result) =>
      match result {
        Ok(_) => {
          model.set_status(
            trm(model, "已创建新笔记：", "Created a new note: ") + path,
            false,
          )
          let open = open_location(model, path, 0, true, services)
          (model, @moui.Effect::batch([open, list_dir_effect(model, "")]))
        }
        Err(message) => {
          model.set_status(
            trm(model, "新建笔记失败：", "Failed to create a note: ") +
            message,
            true,
          )
          (model, @moui.Effect::none())
        }
      }
    NewWindowRequested => {
      let opened = request_new_window(model.root)
      if opened {
        model.set_status(
          trm(model, "已打开新窗口。", "Opened a new window."),
          false,
        )
      } else {
        model.set_status(
          trm(
            model, "当前平台不支持多窗口。", "Multiple windows are not supported on this platform.",
          ),
          true,
        )
      }
      (model, @moui.Effect::none())
    }
    WindowFocusTick => {
      match model.window_focus_probe {
        Some(probe) => {
          let focused = probe()
          if focused >= 0 {
            match model.window_focus_handler {
              Some(handler) => handler(focused)
              None => ()
            }
          }
        }
        None => ()
      }
      (model, @moui.Effect::none())
    }
    CloseWindowRequested => {
      let closed = request_close_window()
      if closed {
        model.set_status(
          trm(model, "正在关闭窗口…", "Closing window…"),
          false,
        )
      } else {
        model.set_status(
          trm(
            model, "当前平台不支持关闭窗口命令。", "Closing windows is not supported on this platform.",
          ),
          true,
        )
      }
      (model, @moui.Effect::none())
    }
    RefreshRequested => {
      let effects = [list_dir_effect(model, "")]
      if model.file_view_mode is Grid && model.grid_folder != "" {
        effects.push(list_dir_effect(model, model.grid_folder))
      }
      (model, @moui.Effect::batch(effects))
    }
    ActivateTab(path) => {
      let group = model.layout.groups[model.layout.active_group]
      let index = group.find(path)
      if index >= 0 {
        group.active = index
      }
      (model, open_location(model, path, 0, true, services))
    }
    ActivateTabInGroup(group_index, path) =>
      if group_index < 0 || group_index >= model.layout.groups.length() {
        (model, @moui.Effect::none())
      } else {
        // Picking a hidden tab dismisses the picker; activating an already
        // visible tab leaves it closed.
        model.tab_overflow_open = false
        model.layout = model.layout.activate_group(group_index)
        let group = model.layout.groups[group_index]
        let index = group.find(path)
        if index >= 0 {
          group.active = index
        }
        (model, open_location(model, path, 0, true, services))
      }
    FocusGroup(group_index) =>
      if group_index < 0 || group_index >= model.layout.groups.length() {
        (model, @moui.Effect::none())
      } else {
        // Re-activate even when the group is already active: focus may be on a
        // terminal pane, and clicking its neighboring document must move focus
        // back to that group's document leaf.
        let before_group = model.layout.active_group
        let before_pane = model.layout.active_pane
        model.layout = model.layout.activate_group(group_index)
        if model.layout.active_group != before_group ||
          model.layout.active_pane != before_pane {
          (model, layout_effect(model, services))
        } else {
          (model, @moui.Effect::none())
        }
      }
    CodeScrolled(offset) => {
      model.code_scroll = offset
      (model, @moui.Effect::none())
    }
    CodeCaretChanged(caret) => {
      let path = model.active_path()
      model.code_caret = caret
      model.code_caret_path = path
      match model.store.get(path) {
        Some(doc) if doc.kind is @domain.Code => {
          let line = @domain.line_at_offset(doc.draft, caret)
          let rows = (model.code_viewport_height / CODE_LINE_HEIGHT)
            .to_int()
            .max(3)
          let first = (model.code_scroll / CODE_LINE_HEIGHT).to_int().max(0) + 1
          // Keep one line of padding above and below the caret; the rich
          // editor's scroll window is controlled by the app, so without this
          // arrow keys and typing can move the caret off-screen.
          if line < first + 2 {
            model.code_scroll = (line - 2).max(0).to_double() * CODE_LINE_HEIGHT
          } else if line > first + rows - 2 {
            model.code_scroll = (line - rows + 2).max(0).to_double() *
              CODE_LINE_HEIGHT
          }
        }
        _ => ()
      }
      (model, @moui.Effect::none())
    }
    ToggleSourceMode => {
      model.note_source_mode = !model.note_source_mode
      // Source mode is an editing surface: leaving reading mode is explicit
      // here so the two toolbar toggles never disagree.
      if model.layout.set_active_view(@workbench.NoteEdit) {
        (model, layout_effect(model, services))
      } else {
        (model, @moui.Effect::none())
      }
    }
    ToggleReadMode => {
      let group = model.layout.groups[model.layout.active_group]
      match group.active_tab() {
        Some(tab) =>
          if model.store.get(tab.path) is Some(doc) && doc.read_only {
            model.set_status(
              trm(
                model, "大文件预览为只读，已固定使用代码视图。",
                "Large-file previews are read-only; the code view stays active.",
              ),
              true,
            )
            (model, @moui.Effect::none())
          } else if is_remote_path(tab.path) {
            model.set_status(
              trm(
                model, "远端文件为只读预览。", "Remote files open as read-only previews.",
              ),
              false,
            )
            (model, @moui.Effect::none())
          } else if !@domain.is_markdown_path(tab.path) {
            model.set_status(
              trm(
                model, "阅读模式仅适用于 Markdown 笔记。", "Reading mode only applies to Markdown notes.",
              ),
              false,
            )
            (model, @moui.Effect::none())
          } else {
            let next = if tab.view is @workbench.NoteRead {
              @workbench.NoteEdit
            } else {
              @workbench.NoteRead
            }
            if model.layout.set_active_view(next) {
              if next is @workbench.NoteRead {
                model.note_source_mode = false
                model.set_status(
                  trm(
                    model, "阅读模式：正文按阅读行宽排版，链接可跳转。",
                    "Reading mode: text uses the reading measure and links are navigable.",
                  ),
                  false,
                )
              } else {
                model.set_status(
                  trm(model, "已回到编辑模式。", "Back to edit mode."),
                  false,
                )
              }
              (model, layout_effect(model, services))
            } else {
              (model, @moui.Effect::none())
            }
          }
        None => (model, @moui.Effect::none())
      }
    }
    ToggleCodeMode => {
      let group = model.layout.groups[model.layout.active_group]
      match group.active_tab() {
        Some(tab) => {
          let remote = is_remote_path(tab.path)
          let read_only = match model.store.get(tab.path) {
            Some(doc) => doc.read_only
            None => false
          }
          let editable = if read_only {
            false
          } else if remote {
            true
          } else {
            @domain.classify_path(tab.path) is @domain.Code
          }
          if read_only {
            model.set_status(
              trm(
                model, "大文件预览为只读，不能进入代码编辑。",
                "Large-file previews are read-only and cannot enter code editing.",
              ),
              true,
            )
            (model, @moui.Effect::none())
          } else if editable {
            let next = if tab.view is @workbench.CodeEdit {
              @workbench.CodeView
            } else {
              @workbench.CodeEdit
            }
            if model.layout.set_active_view(next) {
              if next is @workbench.CodeEdit {
                model.set_status(
                  if remote {
                    trm(
                      model, "远端编辑：⌘S 写回远端文件。", "Remote editing: ⌘S writes back to the remote file.",
                    )
                  } else {
                    trm(
                      model, "代码编辑：⌘S 保存，编辑会写回原文件。",
                      "Code editing: ⌘S saves back to the original file.",
                    )
                  },
                  false,
                )
              } else {
                model.set_status(
                  trm(
                    model, "代码预览：点击行可选中，只读。", "Code preview: click a line to select it; read-only.",
                  ),
                  false,
                )
              }
              (model, layout_effect(model, services))
            } else {
              (model, @moui.Effect::none())
            }
          } else {
            model.set_status(
              trm(
                model, "当前标签不是代码文件。", "The current tab is not a code file.",
              ),
              false,
            )
            (model, @moui.Effect::none())
          }
        }
        None => (model, @moui.Effect::none())
      }
    }
    ProviderEndpointChanged(value) => {
      model.provider.endpoint = value
      model.settings = {
        ..model.settings,
        ai: { ..model.settings.ai, endpoint: value, },
      }
      (model, save_app_settings_effect(model, services))
    }
    ProviderModelChanged(value) => {
      model.provider.model = value
      model.settings = {
        ..model.settings,
        ai: { ..model.settings.ai, model: value, },
      }
      (model, save_app_settings_effect(model, services))
    }
    ProviderKeyChanged(value) => {
      // The key is session-only on purpose: it is never written to disk.
      model.provider.api_key = value
      (model, @moui.Effect::none())
    }
    SettingsOpen => {
      model.settings_open = true
      (model, @moui.Effect::none())
    }
    SettingsClose => {
      model.settings_open = false
      (model, save_app_settings_effect(model, services))
    }
    SettingsSectionSelected(section) => {
      model.settings_section = section
      (model, @moui.Effect::none())
    }
    AppSettingsLoaded(value) => {
      match value {
        Some(text) =>
          match @domain.app_settings_from_json_string(text) {
            Some(settings) => model.settings = settings
            None => ()
          }
        None => ()
      }
      relocalize_idle_texts(model)
      for _, state in model.terminals {
        state.transcript.set_max_lines(model.settings.terminal.scrollback)
      }
      // The remote panel starts on the last host it connected to, like VS
      // Code's remote window. A value typed before settings finish loading
      // wins over the stored one.
      if model.remote_host == "" {
        model.remote_host = model.settings.remote.host
      }
      model.accent_draft = model.settings.theme.accent
      apply_settings_theme(model)
      if model.provider.endpoint == "" {
        model.provider.endpoint = model.settings.ai.endpoint
      }
      if model.provider.model == "" {
        model.provider.model = model.settings.ai.model
      }
      let menus = application_menu_effect(model, services)
      // The stored preference may be "system"; fetch the host appearance now
      // instead of waiting for the first poll interval.
      if model.settings.theme.mode is @domain.SystemMode {
        (model, @moui.Effect::batch([menus, system_theme_effect(services)]))
      } else {
        (model, menus)
      }
    }
    AppSettingsSaved => (model, @moui.Effect::none())
    SetNoteOpenMode(mode) => {
      model.settings = { ..model.settings, open_mode: mode, }
      (model, save_app_settings_effect(model, services))
    }
    SetLanguage(language) => {
      model.settings = { ..model.settings, language, }
      relocalize_idle_texts(model)
      (
        model,
        @moui.Effect::batch([
          save_app_settings_effect(model, services),
          application_menu_effect(model, services),
        ]),
      )
    }
    SetThemeMode(mode) => {
      model.settings = {
        ..model.settings,
        theme: { ..model.settings.theme, mode, },
      }
      apply_settings_theme(model)
      let save = save_app_settings_effect(model, services)
      match mode {
        @domain.SystemMode =>
          (model, @moui.Effect::batch([save, system_theme_effect(services)]))
        _ => (model, save)
      }
    }
    ThemeAccentChanged(value) => {
      model.accent_draft = value
      match @domain.normalize_accent_color(value) {
        Some(accent) => {
          model.settings = {
            ..model.settings,
            theme: { ..model.settings.theme, accent, },
          }
          apply_settings_theme(model)
          (model, save_app_settings_effect(model, services))
        }
        // Keep the draft so the field can show the in-progress text; the
        // applied palette stays on the last valid accent.
        None => (model, @moui.Effect::none())
      }
    }
    ThemeAccentReset => {
      let accent = @domain.ThemePrefs::default().accent
      model.accent_draft = accent
      model.settings = {
        ..model.settings,
        theme: { ..model.settings.theme, accent, },
      }
      apply_settings_theme(model)
      (model, save_app_settings_effect(model, services))
    }
    SystemThemePoll =>
      if model.settings.theme.mode is @domain.SystemMode {
        (model, system_theme_effect(services))
      } else {
        (model, @moui.Effect::none())
      }
    SystemThemeLoaded(scheme) => {
      let dark = match scheme {
        @core.Dark => true
        _ => false
      }
      if model.system_dark == dark {
        (model, @moui.Effect::none())
      } else {
        model.system_dark = dark
        // The host value is cached even when an explicit light/dark choice is
        // active, so switching to "follow system" is instant and needs no
        // extra round trip.
        if model.settings.theme.mode is @domain.SystemMode {
          apply_settings_theme(model)
        }
        (model, @moui.Effect::none())
      }
    }
    SystemThemeUnavailable => (model, @moui.Effect::none())
    ReadingWidthStep(delta) => {
      model.settings = {
        ..model.settings,
        reading_width: model.settings.reading_width + delta.to_double() * 20.0,
      }.clamp()
      (model, save_app_settings_effect(model, services))
    }
    TerminalShellChanged(value) => {
      model.settings = {
        ..model.settings,
        terminal: { ..model.settings.terminal, shell: value, },
      }
      (model, save_app_settings_effect(model, services))
    }
    TerminalFontStep(delta) => {
      model.settings = {
        ..model.settings,
        terminal: {
          ..model.settings.terminal,
          font_size: model.settings.terminal.font_size + delta.to_double(),
        },
      }.clamp()
      // Every terminal pane re-measures on the next layout pass and resizes
      // its own shell then; nothing global to poke here.
      (model, save_app_settings_effect(model, services))
    }
    TerminalScrollbackStep(delta) => {
      model.settings = {
        ..model.settings,
        terminal: {
          ..model.settings.terminal,
          scrollback: model.settings.terminal.scrollback + delta * 500,
        },
      }.clamp()
      for _, state in model.terminals {
        state.transcript.set_max_lines(model.settings.terminal.scrollback)
      }
      (model, save_app_settings_effect(model, services))
    }
    RemoteIdentityChanged(value) => {
      model.settings = {
        ..model.settings,
        remote: { ..model.settings.remote, identity: value, },
      }
      (model, save_app_settings_effect(model, services))
    }
    RemotePortStep(delta) => {
      model.settings = {
        ..model.settings,
        remote: {
          ..model.settings.remote,
          port: model.settings.remote.port + delta,
        },
      }.clamp()
      (model, save_app_settings_effect(model, services))
    }
    RemoteTimeoutStep(delta) => {
      model.settings = {
        ..model.settings,
        remote: {
          ..model.settings.remote,
          timeout_seconds: model.settings.remote.timeout_seconds + delta * 5,
        },
      }.clamp()
      (model, save_app_settings_effect(model, services))
    }
    RenameChanged(value) => {
      model.rename_target = value
      (model, @moui.Effect::none())
    }
    RenameApplyRequested => {
      let effect = @moui.Effect::task(key="rename-apply", start=emit => {
        rename_effect(model, emit)
        Some(job_cancel())
      })
      (model, effect)
    }
    RenameApplied(result) =>
      match result {
        Ok(target) => {
          let source = model.rename_source
          ignore(model.store.rename(source, target))
          ignore(model.layout.rename_path(source, target))
          match model.note_sessions.get(source) {
            Some(session) => {
              model.note_sessions[target] = session
              model.note_sessions.remove(source)
            }
            None => ()
          }
          match model.histories.get(source) {
            Some(history) => {
              model.histories[target] = history
              model.histories.remove(source)
            }
            None => ()
          }
          if model.recent_paths.contains(source) {
            model.recent_paths = model.recent_paths.map(path => {
              if path == source {
                target
              } else {
                path
              }
            })
          }
          model.rename_source = target
          model.rename_target = ""
          rebuild_open_documents(model)
          model.set_status(
            trm(model, "已更新引用：", "References updated: ") +
            source +
            " → " +
            target,
            false,
          )
          (model, list_dir_effect(model, ""))
        }
        Err(message) => {
          model.set_status(
            trm(model, "重命名失败：", "Rename failed: ") + message,
            true,
          )
          (model, @moui.Effect::none())
        }
      }
    TrashRequested => {
      let path = model.active_path()
      if path == "" {
        model.set_status(
          trm(model, "请先打开一个文件。", "Open a file first."),
          true,
        )
        (model, @moui.Effect::none())
      } else {
        let effect = @moui.Effect::task(key="trash", start=emit => {
          trash_effect(model, emit, path)
          Some(job_cancel())
        })
        (model, effect)
      }
    }
    TrashPathRequested(path) =>
      if path == "" {
        model.set_status(
          trm(model, "没有可删除的文件。", "No file to delete."),
          true,
        )
        (model, @moui.Effect::none())
      } else {
        let effect = @moui.Effect::task(key="trash:" + path, start=emit => {
          trash_effect(model, emit, path)
          Some(job_cancel())
        })
        (model, effect)
      }
    TrashDone(result) =>
      match result {
        Ok(path) => {
          ignore(model.store.close(path, true))
          ignore(model.layout.forget_path(path))
          model.note_sessions.remove(path)
          model.histories.remove(path)
          model.recent_paths = model.recent_paths.filter(item => item != path)
          model.set_status(
            trm(model, "已移入回收站：", "Moved to Trash: ") + path,
            false,
          )
          (model, list_dir_effect(model, ""))
        }
        Err(message) => {
          model.set_status(
            trm(model, "删除失败：", "Delete failed: ") + message,
            true,
          )
          (model, @moui.Effect::none())
        }
      }
    NewFileInFolderRequested(folder) => {
      prompt_show(model, PromptKind::NewFile, folder, "")
      (model, @moui.Effect::none())
    }
    NewFolderInFolderRequested(folder) => {
      prompt_show(model, PromptKind::NewFolder, folder, "")
      (model, @moui.Effect::none())
    }
    RenamePathRequested(path) =>
      if path == "" {
        (model, @moui.Effect::none())
      } else {
        let name = @domain.file_name(path) catch { _ => path }
        prompt_show(model, PromptKind::RenamePath, path, name)
        (model, @moui.Effect::none())
      }
    MovePathRequested(path) =>
      if path == "" {
        (model, @moui.Effect::none())
      } else {
        // A move picks a destination folder; the picker is the palette in
        // folder mode, so an invalid destination never has to be typed.
        model.move_source = path
        update(model, PaletteOpen(PaletteMode::Folders), services)
      }
    RevealPathRequested(folder) => {
      let effects = reveal_folder_effects(model, folder)
      model.layout.show_left = true
      model.sidebar_tab = SidebarTab::Files
      model.set_status(
        trm(model, "已展开所在目录：", "Revealed folder: ") +
        (if folder == "" { "/" } else { folder }),
        false,
      )
      if effects.length() == 0 {
        (model, @moui.Effect::none())
      } else {
        (model, @moui.Effect::batch(effects))
      }
    }
    PromptChanged(value) => {
      model.prompt_value = value
      model.prompt_error = ""
      (model, @moui.Effect::none())
    }
    PromptClose => {
      model.prompt_open = false
      model.prompt_error = ""
      (model, @moui.Effect::none())
    }
    PromptAccept =>
      if !model.prompt_open {
        (model, @moui.Effect::none())
      } else {
        let kind = model.prompt_kind
        let typed = model.prompt_value.trim().to_owned()
        // An empty create submit means "use the default name"; rename still
        // requires a real name.
        let value = if typed == "" { prompt_default_name(kind) } else { typed }
        let source = model.prompt_target
        match kind {
          NewFile | NewFolder =>
            if !prompt_valid_name(value) {
              model.prompt_error = trm(
                model, "名称不能为空，也不能包含 / 或 \\。", "Name must be non-empty and cannot contain / or \\.",
              )
              (model, @moui.Effect::none())
            } else {
              let target = prompt_join(source, value)
              if @filesystem.path_exists_sync(model.root, target) {
                model.prompt_error = trm(
                  model, "同名文件或文件夹已存在。", "A file or folder with that name already exists.",
                )
                (model, @moui.Effect::none())
              } else {
                model.prompt_open = false
                model.prompt_error = ""
                let file = kind is NewFile
                (model, prompt_create_effect(model, target, file))
              }
            }
          RenamePath =>
            if !prompt_valid_name(value) {
              model.prompt_error = trm(
                model, "新名称不能为空，也不能包含 / 或 \\。", "New name must be non-empty and cannot contain / or \\.",
              )
              (model, @moui.Effect::none())
            } else {
              let target = prompt_join(prompt_parent_folder(source), value)
              if target == source {
                model.prompt_open = false
                (model, @moui.Effect::none())
              } else {
                model.prompt_open = false
                model.prompt_error = ""
                model.rename_source = source
                model.rename_target = target
                update(model, RenameApplyRequested, services)
              }
            }
        }
      }
    PromptCreated(file, result) =>
      match result {
        Ok(path) => {
          let folder = prompt_parent_folder(path)
          let reveal = reveal_folder_effects(model, folder)
          reveal.push(list_dir_effect(model, ""))
          model.set_status(trm(model, "已创建 ", "Created ") + path, false)
          if file {
            let open_effect = open_location(model, path, 0, true, services)
            reveal.push(open_effect)
          }
          (model, @moui.Effect::batch(reveal))
        }
        Err(message) => {
          model.prompt_error = ""
          model.set_status(
            trm(model, "创建失败：", "Create failed: ") + message,
            true,
          )
          (model, @moui.Effect::none())
        }
      }
    TrashListLoaded(result) =>
      match result {
        Ok(entries) => {
          model.trash_entries = entries
          (model, @moui.Effect::none())
        }
        Err(message) => {
          model.set_status(
            trm(model, "无法读取回收站：", "Cannot read Trash: ") +
            message,
            true,
          )
          (model, @moui.Effect::none())
        }
      }
    TrashRestoreRequested(stamp, path) => {
      let effect = @moui.Effect::task(
        key="trash:restore:" + stamp + "/" + path,
        start=emit => {
          enqueue(
            model,
            RestoreTrash(root=model.root, entry={ stamp, path, }, emit~),
          )
          Some(job_cancel())
        },
      )
      (model, effect)
    }
    TrashRestoreDone(result) =>
      match result {
        Ok(path) => {
          refresh_after_restore(model, path)
          model.set_status(
            trm(model, "已恢复：", "Restored: ") + path,
            false,
          )
          let reload = @moui.Effect::task(key="trash:list", start=emit => {
            trash_list_effect(model, emit)
            Some(job_cancel())
          })
          (model, reload)
        }
        Err(message) => {
          model.set_status(
            trm(model, "恢复失败：", "Restore failed: ") + message,
            true,
          )
          (model, @moui.Effect::none())
        }
      }
    TrashEmptyRequested =>
      if model.trash_entries.length() == 0 {
        model.set_status(
          trm(model, "回收站已经为空。", "Trash is already empty."),
          false,
        )
        (model, @moui.Effect::none())
      } else if !model.trash_confirm_empty {
        model.trash_confirm_empty = true
        model.set_status(
          trm(
            model, "再次点击“确认清空”将永久删除回收站中的文件。",
            "Click “Empty Trash” again to permanently delete the files in Trash.",
          ),
          true,
        )
        (model, @moui.Effect::none())
      } else {
        model.trash_confirm_empty = false
        let effect = @moui.Effect::task(key="trash:empty", start=emit => {
          enqueue(model, EmptyTrash(root=model.root, emit~))
          Some(job_cancel())
        })
        (model, effect)
      }
    TrashEmptyDone(result) =>
      match result {
        Ok(count) => {
          model.trash_entries = []
          model.trash_confirm_empty = false
          model.set_status(
            trm(
              model,
              "已永久删除 " + count.to_string() + " 个回收站文件。",
              "Permanently deleted " + count.to_string() + " files from Trash.",
            ),
            false,
          )
          (model, @moui.Effect::none())
        }
        Err(message) => {
          model.trash_confirm_empty = false
          model.set_status(
            trm(model, "清空回收站失败：", "Failed to empty Trash: ") +
            message,
            true,
          )
          (model, @moui.Effect::none())
        }
      }
    CodeFindChanged(query) => {
      model.code_query = query
      let path = model.active_path()
      match model.store.get(path) {
        Some(doc) if doc.kind is @domain.Code => {
          let matches = code_find_lines(doc.draft, query)
          model.code_find_count = matches.length()
          if matches.length() > 0 {
            model.code_sel_start = matches[0]
            model.code_sel_end = matches[0]
            model.code_find_index = 1
            model.code_scroll = (matches[0] - 4).max(0).to_double() *
              CODE_LINE_HEIGHT
            model.set_status(
              trm(model, "代码匹配 ", "Code match ") +
              matches.length().to_string() +
              trm(model, " 行", " lines"),
              false,
            )
          } else {
            model.code_find_index = 0
            if query != "" {
              model.set_status(
                trm(
                  model, "代码中未找到匹配。", "No matches found in the code.",
                ),
                false,
              )
            }
          }
        }
        _ => ()
      }
      (model, @moui.Effect::none())
    }
    CodeFindNext => {
      let path = model.active_path()
      match model.store.get(path) {
        Some(doc) if doc.kind is @domain.Code => {
          let matches = code_find_lines(doc.draft, model.code_query)
          code_find_step(model, matches, 1)
        }
        _ => ()
      }
      (model, @moui.Effect::none())
    }
    CodeFindPrev => {
      let path = model.active_path()
      match model.store.get(path) {
        Some(doc) if doc.kind is @domain.Code => {
          let matches = code_find_lines(doc.draft, model.code_query)
          code_find_step(model, matches, -1)
        }
        _ => ()
      }
      (model, @moui.Effect::none())
    }
    CodeLineClicked(line) => {
      if model.code_sel_start < 0 || model.code_sel_start == model.code_sel_end {
        if model.code_sel_start == line {
          model.code_sel_start = line
          model.code_sel_end = line
        } else if model.code_sel_start < 0 {
          model.code_sel_start = line
          model.code_sel_end = line
        } else {
          model.code_sel_end = line
        }
      } else {
        model.code_sel_start = line
        model.code_sel_end = line
      }
      (model, @moui.Effect::none())
    }
    CodeCopySelectionRequested => {
      let path = model.active_path()
      match model.store.get(path) {
        Some(doc) if doc.kind is @domain.Code => {
          let start = if model.code_sel_start >= 1 {
            model.code_sel_start
          } else {
            1
          }
          let end = if model.code_sel_end >= start {
            model.code_sel_end
          } else {
            start
          }
          let text = code_range_text(doc.draft, start, end)
          if text == "" {
            model.set_status(
              trm(
                model, "请先点击代码行选择内容。", "Click code lines to select content first.",
              ),
              true,
            )
            (model, @moui.Effect::none())
          } else {
            (model, @moui.Effect::send(ClipboardWriteRequested(text)))
          }
        }
        _ => {
          model.set_status(
            trm(
              model, "当前没有可复制的代码文件。", "There is no code file to copy from.",
            ),
            true,
          )
          (model, @moui.Effect::none())
        }
      }
    }
    CodeExplainRequested => {
      let effect = @moui.Effect::task(key="ai:explain", start=emit => {
        request_ai_completion(model, emit, "", ExplainCode)
        Some(job_cancel())
      })
      (model, effect)
    }
    NoteSelectionChanged(start, end) => {
      model.note_sel_start = start
      model.note_sel_end = end
      (model, @moui.Effect::none())
    }
    AiOrganizeRequested => {
      let effect = @moui.Effect::task(key="ai:organize", start=emit => {
        request_ai_completion(model, emit, "", OrganizeNote)
        Some(job_cancel())
      })
      (model, effect)
    }
    AiSuggestLinksRequested => {
      let effect = @moui.Effect::task(key="ai:links", start=emit => {
        request_ai_completion(model, emit, "", SuggestLinks)
        Some(job_cancel())
      })
      (model, effect)
    }
    AiReplaceSelectionRequested => {
      let path = model.active_path()
      match model.store.get(path) {
        Some(doc) if doc.kind is @domain.Markdown =>
          if model.note_sel_start < 0 ||
            model.note_sel_end <= model.note_sel_start {
            model.set_status(
              trm(
                model, "请先在笔记中选择要替换的文本。", "Select the text to replace in the note first.",
              ),
              true,
            )
          } else {
            let base = @domain.content_revision(doc.draft)
            let proposal : @ai.EditProposal = {
              kind: @ai.ReplaceSelection,
              target_path: path,
              base_revision: base,
              from: model.note_sel_start,
              to: model.note_sel_end,
              text: model.ai.answer,
              sources: model.ai.sources,
            }
            match @ai.apply_proposal(doc.draft, base, proposal) {
              @ai.Applied(text~, caret~) => {
                set_note_text(model, path, text, true)
                model.note_sel_start = caret
                model.note_sel_end = caret
                model.set_status(
                  trm(
                    model, "已替换选区，可撤销。", "Selection replaced; undo is available.",
                  ),
                  false,
                )
              }
              @ai.StaleRevision =>
                model.set_status(
                  trm(
                    model, "文档已变化，请重新生成后再替换。", "The document changed; regenerate before replacing.",
                  ),
                  true,
                )
              @ai.InvalidRange =>
                model.set_status(
                  trm(model, "选区无效。", "Invalid selection."),
                  true,
                )
              @ai.NotApplicable =>
                model.set_status(
                  trm(
                    model, "该操作只适用于笔记。", "This action only applies to notes.",
                  ),
                  true,
                )
            }
          }
        _ =>
          model.set_status(
            trm(
              model, "请先打开一篇 Markdown 笔记。", "Open a Markdown note first.",
            ),
            true,
          )
      }
      (model, @moui.Effect::none())
    }
    NoteTransaction(path, transaction) => {
      let before = match model.store.get(path) {
        Some(doc) => doc.draft
        None => transaction.previous_source
      }
      let session = match model.note_sessions.get(path) {
        Some(session) => session
        None => note_session(before)
      }
      let next = session.apply(transaction)
      model.note_sessions[path] = next
      let after = next.source()
      ignore(model.store.set_draft(path, after))
      index_text(model, path, after, @domain.content_revision(after))
      let selection_end = match transaction.selection {
        Some(range) => range.end
        None => transaction.caret
      }
      let selection_start = match transaction.selection {
        Some(range) => range.start
        None => transaction.caret
      }
      let selection_before = if model.note_sel_start >= 0 {
        Some((model.note_sel_start, model.note_sel_end))
      } else {
        None
      }
      if before != after {
        let history = match model.histories.get(path) {
          Some(history) => history
          None => {
            let history = @workbench.DocHistory::new()
            model.histories[path] = history
            history
          }
        }
        history.record(
          before,
          after,
          @env.now().reinterpret_as_int64(),
          selection_before~,
          selection_after=Some((selection_start, selection_end)),
        )
      }
      select_note_range(model, selection_start, selection_end)
      if model.note_find_open {
        note_find_refresh(model)
      }
      (model, @moui.Effect::none())
    }
    NoteFindChanged(query) => {
      model.note_find = query
      note_find_refresh(model)
      model.note_find_index = 0
      if model.note_find_matches.length() > 0 {
        note_find_jump(model, 0)
      }
      (model, @moui.Effect::none())
    }
    NoteFindOpened => {
      model.note_find_open = true
      if model.note_find == "" {
        let path = model.active_path()
        match model.store.get(path) {
          Some(doc) if doc.kind is @domain.Markdown =>
            match
              @moui_markdown.markdown_find_seed_from_caret_word(
                doc.draft,
                note_find_selection(model),
              ) {
              Some(seed) => model.note_find = seed.query
              None => ()
            }
          _ => ()
        }
      }
      note_find_refresh(model)
      if model.note_find_matches.length() > 0 {
        let active = @moui_markdown.markdown_find_active_index(
          model.note_find_matches,
          note_find_selection(model),
        )
        note_find_jump(model, if active >= 0 { active } else { 0 })
      }
      (model, @moui.Effect::none())
    }
    NoteReplaceOpened => {
      model.note_find_open = true
      note_find_refresh(model)
      if model.note_find_matches.length() > 0 {
        note_find_jump(model, 0)
      }
      (model, @moui.Effect::none())
    }
    NoteFindClosed => {
      model.note_find_open = false
      model.note_find_matches = []
      (model, @moui.Effect::none())
    }
    NoteReplaceChanged(text) => {
      model.note_replace = text
      (model, @moui.Effect::none())
    }
    NoteFindOptionToggled(option) => {
      note_find_toggle(model, option)
      note_find_refresh(model)
      model.note_find_index = 0
      if model.note_find_matches.length() > 0 {
        note_find_jump(model, 0)
      }
      (model, @moui.Effect::none())
    }
    NoteFindNext => {
      if model.note_find_matches.length() > 0 {
        note_find_jump(model, model.note_find_index + 1)
      }
      (model, @moui.Effect::none())
    }
    NoteFindPrev => {
      if model.note_find_matches.length() > 0 {
        note_find_jump(model, model.note_find_index - 1)
      }
      (model, @moui.Effect::none())
    }
    NoteReplaceCurrent => {
      let path = model.active_path()
      match model.store.get(path) {
        Some(doc) if doc.kind is @domain.Markdown => {
          let matches = model.note_find_matches
          if matches.length() > 0 {
            let active = @moui_markdown.markdown_find_active_index(
              matches,
              note_find_selection(model),
            )
            let index = if active >= 0 {
              active
            } else {
              model.note_find_index.max(0).min(matches.length() - 1)
            }
            let range = matches[index]
            let replacement = model.note_replace
            let after = @moui_markdown.markdown_replace_source_range(
              doc.draft,
              range,
              replacement,
            )
            let replacement_length = @moui_richtext.markdown_editor_text_length(
              replacement,
            )
            let transaction = @moui_richtext.MarkdownEditTransaction::from_sources(
              doc.draft,
              after,
              caret=range.start + replacement_length,
              selection=Some(
                @core.TextRange::new(
                  start=range.start,
                  end=range.start + replacement_length,
                ),
              ),
            )
            update(model, NoteTransaction(path, transaction), services)
          } else {
            (model, @moui.Effect::none())
          }
        }
        _ => (model, @moui.Effect::none())
      }
    }
    NoteReplaceAll => {
      let path = model.active_path()
      match model.store.get(path) {
        Some(doc) if doc.kind is @domain.Markdown => {
          let matches = model.note_find_matches
          if matches.length() > 0 {
            let after = @moui_markdown.markdown_replace_all_matches(
              doc.draft,
              matches,
              model.note_replace,
            )
            let caret = model.note_sel_start.max(0)
            let transaction = @moui_richtext.MarkdownEditTransaction::from_sources(
              doc.draft,
              after,
              caret~,
            )
            update(model, NoteTransaction(path, transaction), services)
          } else {
            (model, @moui.Effect::none())
          }
        }
        _ => (model, @moui.Effect::none())
      }
    }
    FormatCommandRequested(command) => {
      let group = model.layout.groups[model.layout.active_group]
      let editable = match group.active_tab() {
        Some(tab) => tab.view is @workbench.NoteEdit
        None => false
      }
      if !editable {
        (model, @moui.Effect::none())
      } else {
        let path = model.active_path()
        match model.store.get(path) {
          Some(doc) if doc.kind is @domain.Markdown => {
            let source = doc.draft
            let result = @moui_richtext.markdown_editor_apply_command_at(
              source,
              command,
              Some(note_find_selection(model)),
            )
            if result.source == source {
              (model, @moui.Effect::none())
            } else {
              let transaction = @moui_richtext.MarkdownEditTransaction::from_sources(
                source,
                result.source,
                caret=result.caret,
                selection=result.selection,
              )
              update(model, NoteTransaction(path, transaction), services)
            }
          }
          _ => (model, @moui.Effect::none())
        }
      }
    }
    UndoRequested => {
      let path = model.active_path()
      match model.histories.get(path) {
        Some(history) =>
          match history.undo_entry() {
            Some(entry) => {
              set_note_text(model, path, entry.before, false)
              match entry.selection_before {
                Some((start, end)) => select_note_range(model, start, end)
                None => ()
              }
              if model.note_find_open {
                note_find_refresh(model)
              }
              model.set_status(trm(model, "已撤销。", "Undone."), false)
            }
            None =>
              model.set_status(
                trm(model, "没有可撤销的编辑。", "Nothing to undo."),
                false,
              )
          }
        None =>
          model.set_status(
            trm(model, "没有可撤销的编辑。", "Nothing to undo."),
            false,
          )
      }
      (model, @moui.Effect::none())
    }
    RedoRequested => {
      let path = model.active_path()
      match model.histories.get(path) {
        Some(history) =>
          match history.redo_entry() {
            Some(entry) => {
              set_note_text(model, path, entry.after, false)
              match entry.selection_after {
                Some((start, end)) => select_note_range(model, start, end)
                None => ()
              }
              if model.note_find_open {
                note_find_refresh(model)
              }
              model.set_status(trm(model, "已重做。", "Redone."), false)
            }
            None =>
              model.set_status(
                trm(model, "没有可重做的编辑。", "Nothing to redo."),
                false,
              )
          }
        None =>
          model.set_status(
            trm(model, "没有可重做的编辑。", "Nothing to redo."),
            false,
          )
      }
      (model, @moui.Effect::none())
    }
    LayoutLoaded(value) => {
      model.layout_loaded = true
      // The launch window owns the saved desktop. A second window on the same
      // workspace starts from a clean layout instead of duplicating the first
      // window's tabs (two independent copies of one document would race on
      // save).
      if model.persist_layout {
        match value {
          Some(text) =>
            match @workbench.layout_from_json_string(text) {
              Some(layout) => {
                model.layout = layout
                model.maximized_pane = -1
                model.terminal_open = layout.has_terminal()
                model.inspector_tab = InspectorTab::Outline
              }
              None => ()
            }
          None => ()
        }
      }
      // A restored layout that contains a terminal should come back with a
      // live shell, like an editor restoring its terminal tab. Without this
      // the pane says "未运行" and typing does nothing until the user finds
      // the play button.
      let terminal_effect = if model.terminal_open &&
        ensure_terminal_sessions(model) {
        terminal_poll_effect(model)
      } else {
        @moui.Effect::none()
      }
      // Restored tabs reference paths, not document contents. Start a guarded
      // read for every group's active tab; ordinary files finish inline, while
      // oversized previews stay in `file_loads` and progress by timer tick.
      for group in model.layout.groups {
        match group.active_tab() {
          Some(tab) =>
            if !model.store.is_open(tab.path) {
              ignore(start_file_load(model, tab.path))
            }
          None => ()
        }
      }
      (model, terminal_effect)
    }
    LayoutSaved => (model, @moui.Effect::none())
    WorkspaceConfigLoaded(value) => {
      match value {
        Some(text) =>
          match @domain.workspace_config_from_json_string(text) {
            Some(config) => model.workspace_config = config
            None => ()
          }
        None => ()
      }
      (model, list_dir_effect(model, ""))
    }
    WorkspaceConfigSaved(result) => {
      match result {
        Ok(_) =>
          model.set_status(
            trm(
              model, "工作空间规则已保存。", "Workspace rules saved.",
            ),
            false,
          )
        Err(message) =>
          model.set_status(
            trm(
              model, "保存工作空间规则失败：", "Failed to save workspace rules: ",
            ) +
            message,
            true,
          )
      }
      (model, @moui.Effect::none())
    }
    WorkspaceConfigSaveRequested => (model, save_workspace_config_effect(model))
    WorkspaceIgnoreChanged(text) => {
      model.workspace_config = {
        ..model.workspace_config,
        ignore: ignore_patterns_from_text(text),
      }
      (model, @moui.Effect::none())
    }
    WorkspaceFollowSymlinksChanged(flag) => {
      model.workspace_config = {
        ..model.workspace_config,
        follow_symlinks: flag,
      }
      (
        model,
        @moui.Effect::batch([
          save_workspace_config_effect(model),
          list_dir_effect(model, ""),
        ]),
      )
    }
    RecentLoaded(root, value) => {
      if root == model.root {
        match value {
          Some(text) =>
            model.recent_paths = recent_paths_merge(
              model.recent_paths,
              recent_paths_from_text(text),
              12,
            )
          None => ()
        }
      }
      (model, @moui.Effect::none())
    }
    RecentSaved => (model, @moui.Effect::none())
    TerminalToggle => {
      // The terminal is a pane in the same tree as documents, so toggling it
      // docks beside them instead of opening a separate bottom strip.
      model.settings_open = false
      let had_terminal = model.layout.has_terminal()
      model.layout = model.layout.toggle_terminal()
      model.terminal_open = model.layout.has_terminal()
      if !model.layout.panes.valid_leaf(model.maximized_pane) {
        model.maximized_pane = -1
      }
      if model.terminal_open && !had_terminal {
        ignore(ensure_terminal_sessions(model))
        model.set_status(
          trm(model, "终端分区已打开。", "Terminal pane opened."),
          false,
        )
      } else if !model.terminal_open && had_terminal {
        reap_terminal_sessions(model)
        model.set_status(
          trm(model, "终端分区已关闭。", "Terminal pane closed."),
          false,
        )
      } else if model.terminal_open {
        ignore(ensure_terminal_sessions(model))
        model.set_status(
          trm(
            model, "已定位到终端分区。", "Focused the terminal pane.",
          ),
          false,
        )
      }
      (model, terminal_poll_effect(model))
    }
    NewTerminalRequested => {
      // A new terminal is a new pane with its own shell. Splitting right of the
      // active pane matches the editor's own split gesture, so opening a second
      // shell never replaces or resizes the first.
      let before = model.layout.panes.leaf_count()
      model.layout = model.layout.split_direction(@workbench.Right)
      model.maximized_pane = -1
      if model.layout.panes.leaf_count() > before {
        ignore(ensure_terminal_sessions(model))
        model.set_status(
          trm(
            model,
            "已新建终端分区（" +
            model.layout.panes.leaf_count().to_string() +
            " 个分区）。",
            "New terminal pane created (" +
            model.layout.panes.leaf_count().to_string() +
            " panes).",
          ),
          false,
        )
      } else {
        model.set_status(
          trm(
            model,
            "无法继续拆分（最多 " +
            @workbench.MAX_PANES.to_string() +
            " 个分区）。",
            "Cannot split further (at most " +
            @workbench.MAX_PANES.to_string() +
            " panes).",
          ),
          false,
        )
      }
      (model, terminal_poll_effect(model))
    }
    TerminalStartRequested(pane_id) => {
      model.settings_open = false
      let state = model.terminal_state(pane_id)
      if state.session != 0 {
        model.set_status(
          trm(
            model, "该终端会话已在运行，先结束当前会话。", "This terminal session is already running; end it first.",
          ),
          false,
        )
      } else {
        begin_terminal_session(model, pane_id)
      }
      (model, terminal_poll_effect(model))
    }
    TerminalStopRequested(pane_id) => {
      let state = model.terminal_state(pane_id)
      state.start_pending = false
      if state.session != 0 {
        ignore(@terminal.close_session(id=state.session))
        state.session = 0
        state.running = false
        state.transcript.push_line(
          trm(model, "● 会话已结束。", "● Session ended."),
        )
      }
      (model, @moui.Effect::none())
    }
    TerminalKey(pane_id, event) => {
      let state = model.terminal_state(pane_id)
      // Meta+C / Meta+V are the platform clipboard gestures: a terminal
      // selection is copied into the system clipboard, and a paste is read
      // back into the shell, instead of reaching the PTY as stray bytes.
      // Meta+V is handled solely by the Edit > Paste command registered for a
      // focused terminal; handling it here as well would paste twice.
      if event.modifiers.meta && event.key == "c" {
        let text = terminal_selection_text(state)
        if text != "" {
          model.set_status(
            trm(
              model, "已复制终端选中内容。", "Terminal selection copied.",
            ),
            false,
          )
          (model, @moui.Effect::send(ClipboardWriteRequested(text)))
        } else {
          (model, @moui.Effect::none())
        }
      } else {
        if state.session != 0 {
          let bytes = terminal_key_bytes(event)
          if bytes != "" {
            ignore(@terminal.write_text(id=state.session, text=bytes))
            state.stick = true
            terminal_scroll_to_bottom(model, state)
          }
        }
        (model, @moui.Effect::none())
      }
    }
    TerminalTextInput(pane_id, value) => {
      let state = model.terminal_state(pane_id)
      if state.session != 0 && value != "" {
        ignore(@terminal.write_text(id=state.session, text=value))
        state.stick = true
        terminal_scroll_to_bottom(model, state)
      }
      (model, @moui.Effect::none())
    }
    TerminalInterrupt(pane_id) => {
      let state = model.terminal_state(pane_id)
      if state.session != 0 {
        ignore(@terminal.write_text(id=state.session, text="\u{03}"))
        state.stick = true
        terminal_scroll_to_bottom(model, state)
      }
      (model, @moui.Effect::none())
    }
    TerminalClear(pane_id) => {
      let state = model.terminal_state(pane_id)
      state.transcript.clear()
      state.stick = true
      state.sel_active = false
      terminal_scroll_to_bottom(model, state)
      (model, @moui.Effect::none())
    }
    TerminalFollow(pane_id) => {
      let state = model.terminal_state(pane_id)
      state.stick = true
      terminal_scroll_to_bottom(model, state)
      (model, @moui.Effect::none())
    }
    TerminalPoll => {
      model.terminal_poll_pending = false
      // Every pending pane starts once its own grid has a real size. A pane
      // restored from disk waits for its first layout pass too.
      for pane_id in model.terminal_pane_ids() {
        let state = model.terminal_state(pane_id)
        if state.start_pending &&
          state.session == 0 &&
          model.terminal_open &&
          state.pane_width > 0.0 &&
          state.pane_height > 0.0 {
          start_terminal_session(model, pane_id, state.cols, state.rows)
        }
      }
      if !model.terminal_live() {
        (model, terminal_poll_effect(model))
      } else {
        // A single PTY hub feeds every window. Claim parked events for this
        // window first, then poll for new ones and park the rest, so two open
        // windows never steal each other's terminal output.
        let events = terminal_backlog_take(model)
        let incoming = @terminal.poll_events(128)
        for event in terminal_events_claim(model, incoming) {
          events.push(event)
        }
        let ack_sessions : Array[Int32] = []
        let ack_sequences : Array[Int32] = []
        let fed_panes : Array[Int32] = []
        for event in events {
          match event {
            Started(id~, pid~) => {
              ignore(pid)
              let pane_id = model.terminal_pane_for_session(id)
              if pane_id >= 0 {
                let state = model.terminal_state(pane_id)
                state.running = true
                // Session state lives in the pane header and the status bar;
                // printing it into the transcript would pollute the shell.
                model.set_status(
                  trm(
                    model, "终端会话已启动。", "Terminal session started.",
                  ),
                  false,
                )
              }
            }
            Output(id~, sequence~, data~) => {
              let pane_id = model.terminal_pane_for_session(id)
              if pane_id >= 0 {
                let state = model.terminal_state(pane_id)
                state.transcript.feed(data)
                if !fed_panes.contains(pane_id) {
                  fed_panes.push(pane_id)
                }
                ack_sessions.push(id)
                ack_sequences.push(sequence)
              }
            }
            Exited(id~, code~) => {
              let pane_id = model.terminal_pane_for_session(id)
              if pane_id >= 0 {
                let state = model.terminal_state(pane_id)
                state.running = false
                // The shell is gone: forget the id so the header offers a fresh
                // start instead of a stop button for a dead session.
                state.session = 0
                state.transcript.flush()
                state.transcript.push_line(
                  trm(
                    model,
                    "● 进程已退出（" + code.to_string() + "）",
                    "● Process exited (" + code.to_string() + ")",
                  ),
                )
                model.set_status(
                  trm(
                    model, "终端进程已退出。", "Terminal process exited.",
                  ),
                  false,
                )
              }
            }
            Failed(id~, message~) => {
              let pane_id = model.terminal_pane_for_session(id)
              if pane_id >= 0 {
                let state = model.terminal_state(pane_id)
                state.running = false
                state.session = 0
                state.transcript.push_line("✕ " + message)
                model.set_status(
                  trm(
                    model, "终端启动失败：", "Terminal failed to start: ",
                  ) +
                  message,
                  false,
                )
              }
            }
          }
        }
        for index in 0..<ack_sessions.length() {
          ignore(
            @terminal.ack(id=ack_sessions[index], sequence=ack_sequences[index]),
          )
        }
        for pane_id in fed_panes {
          let state = model.terminal_state(pane_id)
          if state.stick {
            terminal_scroll_to_bottom(model, state)
          }
        }
        (model, terminal_poll_effect(model))
      }
    }
    TerminalScrolled(pane_id, y) => {
      let state = model.terminal_state(pane_id)
      // Scrolling towards the top means the user is reading history: stop
      // following. A programmatic jump lands further down and keeps it.
      if y + 1.0 < state.scroll {
        state.stick = false
      }
      state.scroll = y
      (model, @moui.Effect::none())
    }
    TerminalWheel(pane_id, delta) => {
      let state = model.terminal_state(pane_id)
      let bottom = terminal_bottom_offset(model, state)
      let next = (state.scroll - delta).max(0.0).min(bottom)
      // Moving towards older output stops following; landing back at the
      // bottom resumes it, so new output can never leave the user stranded.
      if next + 0.5 < state.scroll {
        state.stick = false
      } else if next >= bottom - 0.5 {
        state.stick = true
      }
      state.scroll = next
      state.scroll_id = state.scroll_id + 1
      state.scroll_request = @core.ScrollRequest::new(
        id=state.scroll_id,
        offset=@core.Point::new(x=0.0, y=next),
      )
      (model, @moui.Effect::none())
    }
    TerminalSelected(pane_id, phase, row, col) => {
      let state = model.terminal_state(pane_id)
      let total = state.transcript.line_count()
      let last_row = (total - 1).max(0)
      let last_col = (state.cols - 1).max(0)
      let row = row.max(0).min(last_row)
      let col = col.max(0).min(last_col)
      match phase {
        @core.Down => {
          state.sel_active = true
          state.sel_anchor_row = row
          state.sel_anchor_col = col
          state.sel_focus_row = row
          state.sel_focus_col = col
        }
        @core.Move =>
          if state.sel_active {
            state.sel_focus_row = row
            state.sel_focus_col = col
          }
        @core.Up =>
          if state.sel_active &&
            state.sel_anchor_row == state.sel_focus_row &&
            state.sel_anchor_col == state.sel_focus_col {
            // A plain click is not a selection.
            state.sel_active = false
          }
        _ => ()
      }
      (model, @moui.Effect::none())
    }
    TerminalCopy(pane_id) => {
      // -1 means "whatever terminal is focused": the palette and menu command
      // has no pane of its own to point at.
      let pane_id = if pane_id >= 0 {
        pane_id
      } else {
        terminal_primary_pane(model)
      }
      if pane_id < 0 {
        model.set_status(
          trm(
            model, "当前没有终端分区。", "There is no terminal pane.",
          ),
          false,
        )
        (model, @moui.Effect::none())
      } else {
        let state = model.terminal_state(pane_id)
        let text = terminal_selection_text(state)
        if text == "" {
          model.set_status(
            trm(
              model, "终端没有选中的文本。", "The terminal has no selected text.",
            ),
            false,
          )
          (model, @moui.Effect::none())
        } else {
          model.set_status(
            trm(
              model, "已复制终端选中内容。", "Terminal selection copied.",
            ),
            false,
          )
          (model, @moui.Effect::send(ClipboardWriteRequested(text)))
        }
      }
    }
    TerminalCopyFocused => {
      let pane_id = terminal_focused_pane(model)
      if pane_id >= 0 {
        let text = terminal_selection_text(model.terminal_state(pane_id))
        if text != "" {
          model.set_status(
            trm(
              model, "已复制终端选中内容。", "Terminal selection copied.",
            ),
            false,
          )
          (model, @moui.Effect::send(ClipboardWriteRequested(text)))
        } else {
          // A menu click with no selection is not an error; stay quiet.
          (model, @moui.Effect::none())
        }
      } else {
        (model, @moui.Effect::none())
      }
    }
    TerminalPasteRequested(pane_id) => {
      let pane_id = if pane_id >= 0 {
        pane_id
      } else {
        terminal_focused_pane(model)
      }
      if pane_id < 0 {
        (model, @moui.Effect::none())
      } else if model.terminal_state(pane_id).session == 0 {
        model.set_status(
          trm(
            model, "终端会话尚未启动。", "The terminal session has not started.",
          ),
          false,
        )
        (model, @moui.Effect::none())
      } else {
        let effect = services
          .clipboard()
          .read_text()
          .effect(map=result => {
            match result {
              Success(text) => TerminalPasteFinished(pane_id, Ok(text))
              Failure(error) =>
                TerminalPasteFinished(pane_id, Err(error.message))
              Cancelled =>
                TerminalPasteFinished(
                  pane_id,
                  Err(trm(model, "已取消", "Cancelled")),
                )
            }
          })
        (model, effect)
      }
    }
    TerminalPasteFinished(pane_id, result) => {
      match result {
        Ok(text) =>
          if text != "" {
            let state = model.terminal_state(pane_id)
            if state.session != 0 {
              ignore(@terminal.write_text(id=state.session, text~))
              state.stick = true
              model.set_status(
                trm(model, "已粘贴剪贴板内容。", "Clipboard pasted."),
                false,
              )
            }
          }
        Err(message) =>
          model.set_status(
            trm(
              model, "无法读取剪贴板：", "Cannot read the clipboard: ",
            ) +
            message,
            true,
          )
      }
      (model, @moui.Effect::none())
    }
    RemoteToggle => {
      // The title-bar globe reveals the sidebar's remote page instead of
      // opening a separate dialog, so browsing remote folders feels like
      // browsing local ones.
      model.settings_open = false
      model.palette_open = false
      model.focus_mode = false
      model.layout.show_left = true
      model.sidebar_tab = SidebarTab::Remote
      (model, layout_effect(model, services))
    }
    RemoteHostChanged(value) => {
      model.remote_host = value
      (model, @moui.Effect::none())
    }
    RemoteConnectRequested => {
      let host = model.remote_host.trim().to_owned()
      if host == "" {
        model.remote_error = trm(
          model, "请先填写 user@host 或 ssh 别名。", "Enter user@host or an ssh alias first.",
        )
        (model, @moui.Effect::none())
      } else {
        model.remote_host = host
        // VS Code keeps the remote window's target; remember this host so
        // the next launch starts on it.
        if model.settings.remote.host != host {
          model.settings = {
            ..model.settings,
            remote: { ..model.settings.remote, host, },
          }
        }
        if model.remote_root_host != host {
          reset_remote_tree(model)
          model.remote_root_host = host
        }
        model.remote_error = ""
        let paths = remote_refresh_paths(model)
        (
          model,
          @moui.Effect::batch([
            remote_refresh_effect(model, paths),
            save_app_settings_effect(model, services),
          ]),
        )
      }
    }
    RemoteListed(path, result) => {
      model.remote_loading_dirs.remove(path)
      match result {
        Ok(listing) => {
          model.remote_children[path] = sort_remote_entries(listing.entries)
          if path == REMOTE_ROOT_PATH {
            model.remote_error = ""
          }
        }
        Err(message) => {
          model.remote_error = message
          // A failed subdirectory collapses instead of showing an empty
          // expanded branch; a failed root drops stale children.
          if path != REMOTE_ROOT_PATH {
            remote_fold_dir(model, path)
          } else {
            model.remote_children.remove(REMOTE_ROOT_PATH)
          }
        }
      }
      model.remote_loading = model.remote_loading_dirs.length() > 0
      (model, @moui.Effect::none())
    }
    RemoteOpenEntry(path) =>
      if path == "" {
        (model, @moui.Effect::none())
      } else {
        model.remote_file_path = path
        model.remote_file_text = ""
        let parent = @remote.parent_path(path)
        model.remote_path = if parent == "" { REMOTE_ROOT_PATH } else { parent }
        model.remote_loading = true
        (model, remote_read_effect(model, path))
      }
    RemoteToggleDir(path) =>
      if model.remote_expanded.get(path).unwrap_or(false) {
        remote_fold_dir(model, path)
        (model, @moui.Effect::none())
      } else {
        model.remote_expanded[path] = true
        model.remote_path = path
        match model.remote_children.get(path) {
          Some(_) => (model, @moui.Effect::none())
          None => {
            model.remote_loading_dirs[path] = true
            model.remote_loading = true
            model.remote_error = ""
            (model, remote_list_effect(model, path))
          }
        }
      }
    RemoteCollapseAll => {
      model.remote_expanded = Map([])
      model.remote_path = REMOTE_ROOT_PATH
      (model, @moui.Effect::none())
    }
    RemoteFileLoaded(path, result) => {
      // A directory refresh may still be in flight; keep the footer honest.
      model.remote_loading = model.remote_loading_dirs.length() > 0
      model.remote_file_path = path
      let effects = match result {
        Ok(text) => {
          model.remote_file_text = text
          let store_path = remote_store_path(model.remote_host, path)
          if @domain.classify_path(store_path) is @domain.Image {
            model.remote_error = trm(
              model, "远端图片暂不支持预览。", "Remote image previews are not supported yet.",
            )
            @moui.Effect::none()
          } else {
            let revision = @domain.content_revision(text)
            let mut kept_dirty = false
            if model.store.is_open(store_path) {
              match model.store.get(store_path) {
                Some(doc) =>
                  if doc.is_dirty() {
                    kept_dirty = true
                  } else {
                    ignore(
                      model.store.replace_saved(store_path, text, revision),
                    )
                    if model.remote_conflict == store_path {
                      model.remote_conflict = ""
                    }
                  }
                None => ()
              }
            } else {
              ignore(
                model.store.open(
                  store_path,
                  text,
                  revision,
                  @workbench.CodeView,
                ),
              )
            }
            if !model.remote_docs.contains(store_path) {
              model.remote_docs.push(store_path)
            }
            model.remote_doc_paths[store_path] = path
            model.remote_doc_hosts[store_path] = model.remote_host
            let group = model.layout.groups[model.layout.active_group]
            group.open(store_path, @workbench.CodeView, false)
            model.remote_error = ""
            let label = remote_display_path(model.remote_host, path)
            model.set_status(
              if kept_dirty {
                trm(model, "已打开远端文件 ", "Opened remote file ") +
                label +
                trm(
                  model, "（保留未保存修改）", " (unsaved changes kept)",
                )
              } else {
                trm(model, "已打开远端文件 ", "Opened remote file ") +
                label
              },
              false,
            )
            layout_effect(model, services)
          }
        }
        Err(message) => {
          model.remote_error = message
          @moui.Effect::none()
        }
      }
      (model, effects)
    }
    StatusMessage(message) => {
      model.set_status(message, false)
      (model, @moui.Effect::none())
    }
    NoticeTick => {
      // The subscription is only active while the toast is visible, so this
      // sample also decides when the runtime may stop the native timer.
      if model.status_toast_active && @env.now() >= model.status_expires_at {
        model.status_toast_active = false
      }
      (model, @moui.Effect::none())
    }
    ToastDismissed => {
      model.status_toast_active = false
      (model, @moui.Effect::none())
    }
  }
}
