///|
pub(all) enum Msg {
  OpenFolderRequested
  FolderPicked(String)
  WorkspaceOpened(String)
  DirLoaded(String, Result[Array[@filesystem.DirectoryEntry], String])
  ToggleDir(String)
  SelectFile(String)
  FileLoaded(String, Result[@filesystem.LoadedFile, String])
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
  RefreshRequested
  StatusMessage(String)
  ActivateTab(String)
  ActivateTabInGroup(Int32, String)
  FocusGroup(Int32)
  CodeScrolled(Double)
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
  SetThemeMode(@domain.ThemeMode)
  ThemeAccentChanged(String)
  ThemeAccentReset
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
  RemotePathChanged(String)
  RemoteConnectRequested
  RemoteListed(Result[@remote.Listing, String])
  RemoteOpenEntry(Int32)
  RemoteUpRequested
  RemoteFileLoaded(String, Result[String, String])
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
    model.set_status("后台任务队列不可用，请稍后重试。", true)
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
  model.code_scroll = (selected - 4).max(0).to_double() * 20.0
  model.set_status(
    "代码匹配 " + position.to_string() + "/" + count.to_string() + " 行",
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
fn load_file_effect(model : AppModel, path : String) -> @moui.Effect[Msg] {
  @moui.Effect::task(key="file:" + path, start=emit => {
    let result = Ok(@filesystem.load_text_file_sync(model.root, path)) catch {
      err => Err(err.to_string())
    }
    emit(FileLoaded(path, result))
    None
  })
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
/// Push the stored appearance into the runtime palette and repaint open notes.
/// Views read palette accessors each frame, so this is all a mode/accent switch
/// needs before the next render.
fn apply_settings_theme(model : AppModel) -> Unit {
  apply_theme(model.settings.theme)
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
  model.set_status("正在启动终端…", false)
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
      "✕ 终端服务未启动：PTY 泵由桌面入口托管，请从应用窗口重试。",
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
fn remote_target_of(model : AppModel) -> @remote.Target {
  @remote.Target::new(
    host=model.remote_host,
    port=model.settings.remote.port,
    identity=model.settings.remote.identity,
    timeout_seconds=model.settings.remote.timeout_seconds,
  )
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
        model.code_scroll = (line - 4).max(0).to_double() * 20.0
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
      model.set_status("已定位 " + path, false)
    } else {
      model.set_status("已打开 " + path, false)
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
    let effects = [load_file_effect(model, path), layout]
    if recent_changed {
      effects.push(save_recent_effect(model, services))
    }
    @moui.Effect::batch(effects)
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
              "已打开 " +
              resolved.path +
              "，但没有找到标题 #" +
              resolved.fragment,
              true,
            )
        }
      }
      open_location(model, resolved.path, offset, true, services)
    }
    @domain.Ambiguous => {
      model.set_status(
        "链接有多个匹配：" + resolved.candidates.join("、"),
        true,
      )
      @moui.Effect::none()
    }
    @domain.Missing => {
      model.set_status("链接目标不存在：" + resolved.path, true)
      @moui.Effect::none()
    }
    @domain.External => {
      model.set_status(
        "外部链接无法在应用内打开：" + target,
        false,
      )
      @moui.Effect::none()
    }
    @domain.Invalid => {
      model.set_status("链接格式无效。", true)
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
  model.history = @workbench.NavigationHistory::new()
  model.ai = AiPanelState::new()
  model.trash_entries = []
  model.trash_confirm_empty = false
  model.set_status("正在读取目录：" + root, false)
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
    model.ai.status = "尚未配置模型 endpoint、模型名或 API key。"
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
        _ => prompt_status = "请先打开并选中一个代码文件。"
      }
    OrganizeNote => {
      let has_selection = model.note_sel_start >= 0 &&
        model.note_sel_end > model.note_sel_start
      if !has_selection {
        prompt_status = "请先在笔记中选择要整理的文本。"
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
          _ => prompt_status = "请先打开一篇 Markdown 笔记。"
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
  model.ai.status = "正在请求模型…"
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
    model.set_status("请先打开一篇笔记。", true)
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
          model.set_status("已插入 AI 回答，可撤销。", false)
          ignore(caret)
        }
        @ai.StaleRevision =>
          model.set_status(
            "文档已变化，请重新生成后再插入。", true,
          )
        @ai.InvalidRange => model.set_status("插入位置无效。", true)
        @ai.NotApplicable =>
          model.set_status("该操作只适用于笔记。", true)
      }
    }
    _ => model.set_status("请先打开一篇 Markdown 笔记。", true)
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
    model.set_status("请输入有效的源路径和目标路径。", true)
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
fn note_find_jump(model : AppModel, index : Int32) -> Unit {
  if model.note_find_offsets.length() == 0 {
    return
  }
  let clamped = index.max(0).min(model.note_find_offsets.length() - 1)
  model.note_find_index = clamped
  let offset = model.note_find_offsets[clamped]
  select_note_range(model, offset, offset + model.note_find.length())
  scroll_note_to(model, offset)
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
            title="选择 MoSpace 工作空间目录",
          ),
        )
        .effect(map=result => {
          match result {
            Success(path) => FolderPicked(path)
            Failure(error) =>
              StatusMessage("无法选择目录：" + error.message)
            Cancelled => StatusMessage("已取消选择目录。")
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
              "工作空间已刷新"
            } else {
              "已刷新 " + path
            },
            false,
          )
        }
        Err(message) => {
          model.tree_error = message
          model.set_status("无法读取目录 " + path + "：" + message, true)
        }
      }
      (model, @moui.Effect::none())
    }
    ToggleDir(path) =>
      if model.expanded.contains(path) {
        model.expanded = model.expanded.filter(item => item != path)
        model.refresh_tree_rows()
        (model, @moui.Effect::none())
      } else {
        model.expanded.push(path)
        model.refresh_tree_rows()
        (model, list_dir_effect(model, path))
      }
    SelectFile(path) => (model, open_location(model, path, 0, true, services))
    FileLoaded(path, result) => {
      match result {
        Ok(loaded) => {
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
                  ignore(
                    model.store.replace_saved(
                      path,
                      loaded.text,
                      loaded.revision,
                    ),
                  )
                  reset_document = !unchanged
                  index_text(model, path, loaded.text, loaded.revision)
                }
              None => ()
            }
          } else {
            ignore(
              model.store.open(
                path,
                loaded.text,
                loaded.revision,
                note_view(path, model.settings.open_mode),
              ),
            )
            index_text(model, path, loaded.text, loaded.revision)
          }
          if reset_document {
            if @domain.is_markdown_path(path) {
              model.note_sessions[path] = note_session(loaded.text)
              model.histories[path] = @workbench.DocHistory::new()
              model.note_find = ""
              model.note_find_offsets = []
              model.note_find_index = 0
            }
            model.code_sel_start = -1
            model.code_sel_end = -1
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
          model.set_status(
            if kept_dirty {
              "已打开 " + path + "（保留未保存修改）"
            } else {
              "已打开 " + path
            },
            false,
          )
        }
        Err(message) =>
          model.set_status("无法打开 " + path + "：" + message, true)
      }
      (model, @moui.Effect::none())
    }
    DraftChanged(path, text) => {
      if model.store.set_draft(path, text) {
        index_text(model, path, text, @domain.content_revision(text))
      }
      (model, @moui.Effect::none())
    }
    SaveRequested(path) =>
      if is_remote_path(path) {
        model.set_status(
          "远端文件为只读预览，未写入磁盘。", false,
        )
        (model, @moui.Effect::none())
      } else {
        (model, save_file_effect(model, path))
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
              "已保存 " + path
            } else {
              "内容未变化 " + path
            },
            false,
          )
        }
        Err(message) => model.set_status("保存失败：" + message, true)
      }
      (model, @moui.Effect::none())
    }
    CloseTabRequested(path) => {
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
          if is_remote_path(path) {
            let remaining : Array[String] = []
            for remote_path in model.remote_docs {
              if remote_path != path {
                remaining.push(remote_path)
              }
            }
            model.remote_docs = remaining
          }
          model.set_status("已关闭 " + path, false)
        }
        @workbench.RefusedDirty =>
          model.set_status("文档有未保存修改，请先保存。", true)
        @workbench.NotFound => model.set_status("文档不存在。", true)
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
        model.set_status("标签不存在。", true)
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
            "其他标签有未保存修改，已保留。", true,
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
          model.set_status("已关闭其他标签。", false)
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
              "拖动标签：在同一标签栏内排序，拖到其他分区边缘拆分，放到中间移动。",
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
                  model.set_status("已调整标签顺序。", false)
                  changed = true
                } else {
                  model.set_status("标签不存在。", true)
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
                          "已把标签移到目标分区。", false,
                        )
                        changed = true
                      }
                      None => model.set_status("无法移动标签。", true)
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
                          "已把标签拆分为新分区。", false,
                        )
                        changed = true
                      }
                      None =>
                        model.set_status("无法拆分标签分区。", true)
                    }
                  }
                }
              } else {
                model.set_status(
                  "未放到有效分区，标签保持不变。", false,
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
          model.set_status("已取消拖动标签。", false)
          (model, @moui.Effect::none())
        }
        _ => (model, @moui.Effect::none())
      }
    UndoCloseTabRequested =>
      match model.closed_tabs.pop() {
        None => {
          model.set_status("没有可恢复的标签。", false)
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
          model.set_status("已重新打开 " + entry.path, false)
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
          "已拆分为 " +
          model.layout.panes.leaf_count().to_string() +
          " 个分区。",
          false,
        )
      } else {
        model.set_status(
          "最多支持 " + @workbench.MAX_PANES.to_string() + " 个分区。",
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
        @workbench.SplitDirection::Left => "左"
        @workbench.SplitDirection::Right => "右"
        @workbench.SplitDirection::Up => "上"
        @workbench.SplitDirection::Down => "下"
      }
      if model.layout.panes.leaf_count() > before {
        model.set_status(
          "已在当前分区" + label + "侧新建分区。",
          false,
        )
      } else {
        model.set_status(
          "无法继续拆分（最多 " +
          @workbench.MAX_PANES.to_string() +
          " 个分区）。",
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
      model.set_status("已关闭当前分栏。", false)
      (model, layout_effect(model, services))
    }
    ClosePaneRequested => {
      model.layout = model.layout.close_active_pane()
      model.maximized_pane = -1
      model.terminal_open = model.layout.has_terminal()
      reap_terminal_sessions(model)
      model.set_status("已关闭当前分区。", false)
      (model, layout_effect(model, services))
    }
    ClosePaneById(pane_id) => {
      model.layout = model.layout.focus_pane(pane_id).close_active_pane()
      model.maximized_pane = -1
      model.terminal_open = model.layout.has_terminal()
      reap_terminal_sessions(model)
      model.set_status("已关闭分区。", false)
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
        model.set_status("已恢复分区布局。", false)
      } else if model.layout.panes.valid_leaf(model.layout.active_pane) {
        model.maximized_pane = model.layout.active_pane
        model.set_status("已最大化当前分区。", false)
      }
      (model, @moui.Effect::none())
    }
    MaximizePane(pane_id) => {
      model.layout = model.layout.focus_pane(pane_id)
      request_terminal_focus(model, pane_id)
      if model.maximized_pane == pane_id {
        model.maximized_pane = -1
        model.set_status("已恢复分区布局。", false)
      } else if model.layout.panes.valid_leaf(pane_id) {
        model.maximized_pane = pane_id
        model.set_status("已最大化当前分区。", false)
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
      model.set_status(preset.label() + "布局已应用。", false)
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
          Some(@workbench.Terminal) => "终端分区"
          _ => "文档分区"
        }
        model.set_status("已聚焦" + label + "。", false)
        (model, layout_effect(model, services))
      } else {
        (model, @moui.Effect::none())
      }
    }
    EqualizePane(node_id) =>
      if model.layout.panes.split_node(node_id) {
        model.layout = model.layout.equalize_split(node_id)
        model.set_status("已平均分配该分隔。", false)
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
                  "只有一个分区，先拆分或打开终端再拖动。", false,
                )
              } else {
                model.set_status(
                  "拖到目标分区边缘拆分，放到中间交换位置。",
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
                  @workbench.PaneDropZone::Left => "左侧"
                  @workbench.PaneDropZone::Right => "右侧"
                  @workbench.PaneDropZone::Up => "上方"
                  @workbench.PaneDropZone::Down => "下方"
                  @workbench.PaneDropZone::Center => "中间"
                }
                model.set_status(
                  "已把分区移到" + zone_label + "。",
                  false,
                )
                (model, layout_effect(model, services))
              } else {
                model.set_status(
                  "未放到其他分区，布局保持不变。", false,
                )
                (model, @moui.Effect::none())
              }
            }
            None => (model, @moui.Effect::none())
          }
        }
        @core.DragGesturePhase::Cancelled => {
          model.pane_drag = None
          model.set_status("已取消移动分区。", false)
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
        model.set_status("已退出专注模式，文件栏已显示。", false)
      } else {
        model.layout.show_left = !model.layout.show_left
      }
      (model, layout_effect(model, services))
    }
    ToggleInspector => {
      if model.focus_mode {
        model.focus_mode = false
        model.layout.show_right = true
        model.set_status("已退出专注模式，检查器已显示。", false)
      } else {
        model.layout.show_right = !model.layout.show_right
        model.set_status(
          if model.layout.show_right {
            "已显示检查器。"
          } else {
            "检查器已隐藏，⌘⌥I 恢复。"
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
          "专注模式：文件栏与检查器已隐藏，⌘⇧D 退出。"
        } else {
          "已退出专注模式。"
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
            "请输入搜索关键词。"
          } else {
            "没有匹配结果。"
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
        "#" + tag + " · " + model.search_results.length().to_string() + " 篇",
        false,
      )
      (model, @moui.Effect::none())
    }
    PaletteOpen(mode) => {
      model.palette_open = true
      model.palette_mode = mode
      model.palette_query = ""
      model.palette_index = 0
      (model, @moui.Effect::none())
    }
    PaletteClose => {
      model.palette_open = false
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
            Files => {
              let hit = palette_file_results(model)[index]
              (
                model,
                open_location(model, hit.path, hit.offset, true, services),
              )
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
          }
        }
      }
    OpenLocation(path, offset) =>
      (model, open_location(model, path, offset, true, services))
    JumpToOffset(offset) => {
      let path = model.active_path()
      if path == "" {
        model.set_status("请先打开一篇笔记。", true)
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
          model.set_status("没有可返回的位置。", false)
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
          model.set_status("没有可前进的位置。", false)
          (model, @moui.Effect::none())
        }
      }
    NextTabRequested => (model, activate_relative_tab(model, 1, services))
    PrevTabRequested => (model, activate_relative_tab(model, -1, services))
    SetInspectorTab(tab) => {
      model.inspector_tab = tab
      // Picking an inspector page is also a request to see it: palette
      // commands such as 「显示回收站」 must reveal a hidden inspector. If the
      // window is in focus mode, the page request leaves that transient view.
      if model.focus_mode {
        model.focus_mode = false
        model.layout.show_right = true
        model.set_status("已退出专注模式，检查器已显示。", false)
      } else if !model.layout.show_right {
        model.layout.show_right = true
        model.set_status("已显示检查器。", false)
      }
      model.trash_confirm_empty = false
      let layout = layout_effect(model, services)
      if tab is Trash {
        let list = @moui.Effect::task(key="trash:list", start=emit => {
          trash_list_effect(model, emit)
          Some(job_cancel())
        })
        (model, @moui.Effect::batch([layout, list]))
      } else {
        (model, layout)
      }
    }
    SetSidebarTab(tab) => {
      model.sidebar_tab = tab
      model.search_query = ""
      model.search_results = []
      (model, @moui.Effect::none())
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
            title="导入文件到 " +
              (if folder == "" { "工作空间" } else { folder }),
          ),
        )
        .effect(map=result => {
          match result {
            Success(path) => ImportPicked(path, folder)
            Failure(error) =>
              StatusMessage("无法选择文件：" + error.message)
            Cancelled => StatusMessage("已取消导入。")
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
        model.set_status("没有可导入的文件。", true)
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
          model.set_status("请先打开一篇 Markdown 笔记。", true)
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
        model.ai.status = "请输入问题。"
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
              "回答包含未知来源标记：" + report.unknown.join(", ")
            } else if model.ai.task is ExplainCode {
              "代码解释完成，可插入或替换笔记。"
            } else if model.ai.task is OrganizeNote {
              "整理完成，可替换选区。"
            } else if model.ai.task is SuggestLinks {
              "关联建议完成。"
            } else {
              "回答完成，可预览后插入笔记。"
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
      model.ai.status = "请求已取消。"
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
            Cancelled => ClipboardWritten(Err("已取消"))
          }
        })
      (model, effect)
    }
    ClipboardWritten(result) => {
      match result {
        Ok(_) => model.set_status("已复制到剪贴板。", false)
        Err(message) =>
          model.set_status("无法写入剪贴板：" + message, true)
      }
      (model, @moui.Effect::none())
    }
    NewNoteRequested => {
      let mut candidate = "notes/未命名.md"
      let mut index = 1
      while model.store.is_open(candidate) ||
            model.index.get(candidate) is Some(_) {
        candidate = "notes/未命名-" + index.to_string() + ".md"
        index = index + 1
      }
      let text = "# 未命名\n\n"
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
          model.set_status("已创建新笔记：" + path, false)
          let open = open_location(model, path, 0, true, services)
          (model, @moui.Effect::batch([open, list_dir_effect(model, "")]))
        }
        Err(message) => {
          model.set_status("新建笔记失败：" + message, true)
          (model, @moui.Effect::none())
        }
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
          if is_remote_path(tab.path) {
            model.set_status("远端文件为只读预览。", false)
            (model, @moui.Effect::none())
          } else if !@domain.is_markdown_path(tab.path) {
            model.set_status(
              "阅读模式仅适用于 Markdown 笔记。", false,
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
                  "阅读模式：正文按阅读行宽排版，链接可跳转。",
                  false,
                )
              } else {
                model.set_status("已回到编辑模式。", false)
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
        Some(tab) =>
          if is_remote_path(tab.path) {
            model.set_status(
              "远端文件为只读预览，不能编辑。", false,
            )
            (model, @moui.Effect::none())
          } else if @domain.classify_path(tab.path) is @domain.Code {
            let next = if tab.view is @workbench.CodeEdit {
              @workbench.CodeView
            } else {
              @workbench.CodeEdit
            }
            if model.layout.set_active_view(next) {
              if next is @workbench.CodeEdit {
                model.set_status(
                  "代码编辑：⌘S 保存，编辑会写回原文件。", false,
                )
              } else {
                model.set_status(
                  "代码预览：点击行可选中，只读。", false,
                )
              }
              (model, layout_effect(model, services))
            } else {
              (model, @moui.Effect::none())
            }
          } else {
            model.set_status("当前标签不是代码文件。", false)
            (model, @moui.Effect::none())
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
      for _, state in model.terminals {
        state.transcript.set_max_lines(model.settings.terminal.scrollback)
      }
      model.accent_draft = model.settings.theme.accent
      apply_settings_theme(model)
      if model.provider.endpoint == "" {
        model.provider.endpoint = model.settings.ai.endpoint
      }
      if model.provider.model == "" {
        model.provider.model = model.settings.ai.model
      }
      (model, @moui.Effect::none())
    }
    AppSettingsSaved => (model, @moui.Effect::none())
    SetNoteOpenMode(mode) => {
      model.settings = { ..model.settings, open_mode: mode, }
      (model, save_app_settings_effect(model, services))
    }
    SetThemeMode(mode) => {
      model.settings = {
        ..model.settings,
        theme: { ..model.settings.theme, mode, },
      }
      apply_settings_theme(model)
      (model, save_app_settings_effect(model, services))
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
            "已更新引用：" + source + " → " + target,
            false,
          )
          (model, list_dir_effect(model, ""))
        }
        Err(message) => {
          model.set_status("重命名失败：" + message, true)
          (model, @moui.Effect::none())
        }
      }
    TrashRequested => {
      let path = model.active_path()
      if path == "" {
        model.set_status("请先打开一个文件。", true)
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
        model.set_status("没有可删除的文件。", true)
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
          model.set_status("已移入回收站：" + path, false)
          (model, list_dir_effect(model, ""))
        }
        Err(message) => {
          model.set_status("删除失败：" + message, true)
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
          model.set_status("无法读取回收站：" + message, true)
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
          model.set_status("已恢复：" + path, false)
          let reload = @moui.Effect::task(key="trash:list", start=emit => {
            trash_list_effect(model, emit)
            Some(job_cancel())
          })
          (model, reload)
        }
        Err(message) => {
          model.set_status("恢复失败：" + message, true)
          (model, @moui.Effect::none())
        }
      }
    TrashEmptyRequested =>
      if model.trash_entries.length() == 0 {
        model.set_status("回收站已经为空。", false)
        (model, @moui.Effect::none())
      } else if !model.trash_confirm_empty {
        model.trash_confirm_empty = true
        model.set_status(
          "再次点击“确认清空”将永久删除回收站中的文件。",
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
            "已永久删除 " + count.to_string() + " 个回收站文件。",
            false,
          )
          (model, @moui.Effect::none())
        }
        Err(message) => {
          model.trash_confirm_empty = false
          model.set_status("清空回收站失败：" + message, true)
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
            model.code_scroll = (matches[0] - 4).max(0).to_double() * 20.0
            model.set_status(
              "代码匹配 " + matches.length().to_string() + " 行",
              false,
            )
          } else {
            model.code_find_index = 0
            if query != "" {
              model.set_status("代码中未找到匹配。", false)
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
            model.set_status("请先点击代码行选择内容。", true)
            (model, @moui.Effect::none())
          } else {
            (model, @moui.Effect::send(ClipboardWriteRequested(text)))
          }
        }
        _ => {
          model.set_status("当前没有可复制的代码文件。", true)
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
              "请先在笔记中选择要替换的文本。", true,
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
                model.set_status("已替换选区，可撤销。", false)
              }
              @ai.StaleRevision =>
                model.set_status(
                  "文档已变化，请重新生成后再替换。", true,
                )
              @ai.InvalidRange => model.set_status("选区无效。", true)
              @ai.NotApplicable =>
                model.set_status("该操作只适用于笔记。", true)
            }
          }
        _ => model.set_status("请先打开一篇 Markdown 笔记。", true)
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
      if before != after {
        let history = match model.histories.get(path) {
          Some(history) => history
          None => {
            let history = @workbench.DocHistory::new()
            model.histories[path] = history
            history
          }
        }
        history.record(before, after, @env.now().reinterpret_as_int64())
      }
      let selection_end = match transaction.selection {
        Some(range) => range.end
        None => transaction.caret
      }
      let selection_start = match transaction.selection {
        Some(range) => range.start
        None => transaction.caret
      }
      select_note_range(model, selection_start, selection_end)
      (model, @moui.Effect::none())
    }
    NoteFindChanged(query) => {
      model.note_find = query
      let path = model.active_path()
      match model.store.get(path) {
        Some(doc) if doc.kind is @domain.Markdown => {
          model.note_find_offsets = @workbench.find_offsets(doc.draft, query)
          model.note_find_index = 0
          if model.note_find_offsets.length() > 0 {
            note_find_jump(model, 0)
            model.set_status(
              "匹配 " + model.note_find_offsets.length().to_string() + " 处",
              false,
            )
          } else if query != "" {
            model.set_status("笔记中未找到匹配。", false)
          }
        }
        _ => ()
      }
      (model, @moui.Effect::none())
    }
    NoteFindNext => {
      if model.note_find_offsets.length() > 0 {
        note_find_jump(model, model.note_find_index + 1)
      }
      (model, @moui.Effect::none())
    }
    NoteFindPrev => {
      if model.note_find_offsets.length() > 0 {
        note_find_jump(model, model.note_find_index - 1)
      }
      (model, @moui.Effect::none())
    }
    UndoRequested => {
      let path = model.active_path()
      match model.histories.get(path) {
        Some(history) =>
          match history.undo() {
            Some(text) => {
              set_note_text(model, path, text, false)
              model.set_status("已撤销。", false)
            }
            None => model.set_status("没有可撤销的编辑。", false)
          }
        None => model.set_status("没有可撤销的编辑。", false)
      }
      (model, @moui.Effect::none())
    }
    RedoRequested => {
      let path = model.active_path()
      match model.histories.get(path) {
        Some(history) =>
          match history.redo() {
            Some(text) => {
              set_note_text(model, path, text, false)
              model.set_status("已重做。", false)
            }
            None => model.set_status("没有可重做的编辑。", false)
          }
        None => model.set_status("没有可重做的编辑。", false)
      }
      (model, @moui.Effect::none())
    }
    LayoutLoaded(value) => {
      model.layout_loaded = true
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
      // Restored tabs reference paths, not document contents. Load every
      // group's active tab so a cold start does not leave a pane stuck on
      // "reading" (split panes restore two documents).
      let loads : Array[@moui.Effect[Msg]] = []
      for group in model.layout.groups {
        match group.active_tab() {
          Some(tab) =>
            if !model.store.is_open(tab.path) {
              loads.push(load_file_effect(model, tab.path))
            }
          None => ()
        }
      }
      if loads.length() == 0 {
        (model, terminal_effect)
      } else {
        loads.push(terminal_effect)
        (model, @moui.Effect::batch(loads))
      }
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
        Ok(_) => model.set_status("工作空间规则已保存。", false)
        Err(message) =>
          model.set_status("保存工作空间规则失败：" + message, true)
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
        model.set_status("终端分区已打开。", false)
      } else if !model.terminal_open && had_terminal {
        reap_terminal_sessions(model)
        model.set_status("终端分区已关闭。", false)
      } else if model.terminal_open {
        ignore(ensure_terminal_sessions(model))
        model.set_status("已定位到终端分区。", false)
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
          "已新建终端分区（" +
          model.layout.panes.leaf_count().to_string() +
          " 个分区）。",
          false,
        )
      } else {
        model.set_status(
          "无法继续拆分（最多 " +
          @workbench.MAX_PANES.to_string() +
          " 个分区）。",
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
          "该终端会话已在运行，先结束当前会话。", false,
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
        state.transcript.push_line("● 会话已结束。")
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
          model.set_status("已复制终端选中内容。", false)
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
        let events = @terminal.poll_events(128)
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
                model.set_status("终端会话已启动。", false)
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
                  "● 进程已退出（" + code.to_string() + "）",
                )
                model.set_status("终端进程已退出。", false)
              }
            }
            Failed(id~, message~) => {
              let pane_id = model.terminal_pane_for_session(id)
              if pane_id >= 0 {
                let state = model.terminal_state(pane_id)
                state.running = false
                state.session = 0
                state.transcript.push_line("✕ " + message)
                model.set_status("终端启动失败：" + message, false)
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
        model.set_status("当前没有终端分区。", false)
        (model, @moui.Effect::none())
      } else {
        let state = model.terminal_state(pane_id)
        let text = terminal_selection_text(state)
        if text == "" {
          model.set_status("终端没有选中的文本。", false)
          (model, @moui.Effect::none())
        } else {
          model.set_status("已复制终端选中内容。", false)
          (model, @moui.Effect::send(ClipboardWriteRequested(text)))
        }
      }
    }
    TerminalCopyFocused => {
      let pane_id = terminal_focused_pane(model)
      if pane_id >= 0 {
        let text = terminal_selection_text(model.terminal_state(pane_id))
        if text != "" {
          model.set_status("已复制终端选中内容。", false)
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
        model.set_status("终端会话尚未启动。", false)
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
              Cancelled => TerminalPasteFinished(pane_id, Err("已取消"))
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
              model.set_status("已粘贴剪贴板内容。", false)
            }
          }
        Err(message) =>
          model.set_status("无法读取剪贴板：" + message, true)
      }
      (model, @moui.Effect::none())
    }
    RemoteToggle => {
      // The rail glyph reveals the sidebar's remote page instead of opening a
      // separate dialog, so browsing remote folders feels like browsing local
      // ones.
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
    RemotePathChanged(value) => {
      model.remote_path = value
      (model, @moui.Effect::none())
    }
    RemoteConnectRequested =>
      if model.remote_host == "" {
        model.remote_error = "请先填写 user@host 或 ssh 别名。"
        (model, @moui.Effect::none())
      } else {
        let path = if model.remote_path == "" { "." } else { model.remote_path }
        model.remote_path = path
        model.remote_loading = true
        model.remote_error = ""
        model.remote_entries = []
        (model, remote_list_effect(model, path))
      }
    RemoteListed(result) => {
      model.remote_loading = false
      match result {
        Ok(listing) => {
          model.remote_entries = listing.entries
          model.remote_path = listing.path
          model.remote_error = ""
        }
        Err(message) => {
          model.remote_entries = []
          model.remote_error = message
        }
      }
      (model, @moui.Effect::none())
    }
    RemoteOpenEntry(index) => {
      let entries = model.remote_entries
      if index >= 0 && index < entries.length() {
        let entry = entries[index]
        if entry.is_dir {
          model.remote_path = entry.path
          model.remote_loading = true
          model.remote_error = ""
          (model, remote_list_effect(model, entry.path))
        } else {
          model.remote_file_path = entry.path
          model.remote_file_text = ""
          model.remote_loading = true
          (model, remote_read_effect(model, entry.path))
        }
      } else {
        (model, @moui.Effect::none())
      }
    }
    RemoteUpRequested => {
      let parent = @remote.parent_path(model.remote_path)
      if parent == "" {
        (model, @moui.Effect::none())
      } else {
        model.remote_path = parent
        model.remote_loading = true
        model.remote_error = ""
        (model, remote_list_effect(model, parent))
      }
    }
    RemoteFileLoaded(path, result) => {
      model.remote_loading = false
      model.remote_file_path = path
      let effects = match result {
        Ok(text) => {
          model.remote_file_text = text
          let store_path = remote_store_path(model.remote_host, path)
          if @domain.classify_path(store_path) is @domain.Image {
            model.remote_error = "远端图片暂不支持预览。"
            @moui.Effect::none()
          } else {
            let revision = @domain.content_revision(text)
            if model.store.is_open(store_path) {
              ignore(model.store.replace_saved(store_path, text, revision))
            } else {
              ignore(
                model.store.open(
                  store_path,
                  text,
                  revision,
                  @workbench.CodeView,
                ),
              )
              model.remote_docs.push(store_path)
            }
            let group = model.layout.groups[model.layout.active_group]
            group.open(store_path, @workbench.CodeView, false)
            model.remote_error = ""
            model.set_status("已打开远端预览 " + path, false)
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
  }
}
