///|
/// A flattened file-tree row. Children are materialized lazily per expanded
/// directory; the tree is never built as one eager recursive structure.
#derive(Eq, Debug, ToJson)
pub(all) struct TreeRow {
  path : String
  label : String
  depth : Int32
  is_dir : Bool
}

///|
#derive(Eq, Debug, ToJson)
pub(all) enum AppViewMode {
  Workspace
  Note
  Code
  Search
}

///|
/// What the pointer last secondary-clicked. The native context menu is built
/// from the program's ActionCommands after the event is dispatched, so the
/// update loop derives the menu from this single slot. It is cleared on every
/// pointer press before the hit view records its own target, which keeps a
/// right-click on empty chrome from showing the previous target's menu.
#derive(Eq, Debug, ToJson)
pub(all) enum ContextTarget {
  ContextNone
  /// A tab in an editor group: group index plus document path.
  ContextTab(Int32, String)
  /// A file-tree row: path plus whether it is a directory.
  ContextFile(String, Bool)
  /// The active editor surface of a group.
  ContextEditor(Int32)
  /// A terminal pane by pane id.
  ContextTerminal(Int32)
}

///|
/// The small name/path prompt that file-tree actions open. One dialog serves
/// create, rename and move so those flows share validation, focus and dismissal
/// semantics instead of growing three near-identical overlays.
#derive(Eq, Debug, ToJson)
pub(all) enum PromptKind {
  NewFile
  NewFolder
  RenamePath
}

///|
/// Right inspector pages. The outline is the default reading companion; links
/// keeps backlinks, tags and broken references together; AI is the writing
/// assistant (ask, explain, organise, suggest links). Trash moved to the left
/// sidebar, where deletion already starts: the file tree and the trash list are
/// two views of the same workspace rather than a reading companion.
#derive(Eq, Debug, ToJson)
pub(all) enum InspectorTab {
  Outline
  Links
  Ai
}

///|
pub fn InspectorTab::label(self : InspectorTab) -> String {
  match self {
    Outline => "大纲"
    Links => "链接"
    Ai => "AI"
  }
}

///|
pub fn InspectorTab::display_label(
  self : InspectorTab,
  language : @domain.Language,
) -> String {
  match self {
    Outline => tr(language, "大纲", "Outline")
    Links => tr(language, "链接", "Links")
    Ai => tr(language, "AI 助手", "AI")
  }
}

///|
/// Draggable chrome edges. `ResizeNone` means no active resize.
#derive(Eq, Debug, ToJson)
pub(all) enum ResizeTarget {
  ResizeNone
  ResizeLeft
  ResizeRight
  /// The seam between editor column `index` and column `index + 1`.
  ResizeSplit(Int32)
  /// A seam inside the pane tree: the split node id and the child just before
  /// the seam. Unlike `ResizeSplit`, this works for nested rows and columns.
  ResizePane(Int32, Int32)
  /// The bottom terminal panel's top seam.
  ResizeTerminal
}

///|
/// File explorer presentation. The list keeps the lazy tree; the grid is a
/// one-folder icon browser with its own current directory.
#derive(Eq, Debug, ToJson)
pub(all) enum FileViewMode {
  List
  Grid
}

///|
pub fn FileViewMode::label(self : FileViewMode) -> String {
  match self {
    List => "列表"
    Grid => "图标"
  }
}

///|
pub fn FileViewMode::display_label(
  self : FileViewMode,
  language : @domain.Language,
) -> String {
  match self {
    List => tr(language, "列表", "List")
    Grid => tr(language, "图标", "Grid")
  }
}

///|
pub fn sort_directory_entries(
  entries : Array[@filesystem.DirectoryEntry],
) -> Array[@filesystem.DirectoryEntry] {
  let sorted = entries.copy()
  sorted.sort_by((a, b) => {
    if a.is_dir != b.is_dir {
      if a.is_dir {
        -1
      } else {
        1
      }
    } else {
      @domain.compare_text(a.name.to_lower(), b.name.to_lower())
    }
  })
  sorted
}

///|
/// Remote tree rows: folders first, then files, names case-insensitively.
pub fn sort_remote_entries(
  entries : Array[@remote.Entry],
) -> Array[@remote.Entry] {
  let sorted = entries.copy()
  sorted.sort_by((a, b) => {
    if a.is_dir != b.is_dir {
      if a.is_dir {
        -1
      } else {
        1
      }
    } else {
      @domain.compare_text(a.name.to_lower(), b.name.to_lower())
    }
  })
  sorted
}

///|
/// Left sidebar pages. Search temporarily takes over either page when the
/// query is non-empty.
#derive(Eq, Debug, ToJson)
pub(all) enum SidebarTab {
  Files
  Tags
  /// Browsing a remote folder over ssh, listed in the same sidebar as local
  /// files.
  Remote
  /// Deleted resources. Reachable from the footer entry under the tree, not
  /// from a fourth segment: three 36pt segments already fill the track a
  /// 240pt sidebar can give them.
  Trash
}

///|
pub fn SidebarTab::label(self : SidebarTab) -> String {
  match self {
    Files => "文件"
    Tags => "标签"
    Remote => "远程"
    Trash => "回收站"
  }
}

///|
pub fn SidebarTab::display_label(
  self : SidebarTab,
  language : @domain.Language,
) -> String {
  match self {
    Files => tr(language, "文件", "Files")
    Tags => tr(language, "标签", "Tags")
    Remote => tr(language, "远程", "Remote")
    Trash => tr(language, "回收站", "Trash")
  }
}

///|
/// One overlay serves the keyboard-first navigation modes plus the layout
/// gallery, which applies a whole pane arrangement in one step.
#derive(Eq, Debug, ToJson)
pub(all) enum PaletteMode {
  Files
  Commands
  Search
  Layout
  Line
  /// Folder picker for moving a file; entered from the tree action, not from
  /// a palette tab, so there is no matching tab in the tab row.
  Folders
}

///|
/// Quick-open scope chosen by a leading character in the Files tab, following
/// the editor convention: `:` is a line number, `@` searches symbols across the
/// workspace and `~` narrows the list to recently opened files. The prefix
/// changes the result set, not the palette tab, so typing it feels like a mode
/// switch without a second click.
#derive(Eq, Debug, ToJson)
pub(all) enum PalettePrefix {
  NoPrefix
  LinePrefix
  SymbolPrefix
  RecentPrefix
}

///|
/// Whether a path is present in a small string list (recent files, visible
/// tabs). Lists here are bounded by the session, so a linear scan stays cheap
/// and keeps the call sites reading order-explicit.
fn path_in_list(paths : Array[String], path : String) -> Bool {
  let mut found = false
  for candidate in paths {
    if candidate == path {
      found = true
    }
  }
  found
}

///|
/// Find-bar option toggles. The markdown addon owns the matcher; the app only
/// flips these booleans.
#derive(Eq, Debug, ToJson)
pub(all) enum FindOption {
  MatchCase
  WholeWord
  Regex
}

///|
pub fn PaletteMode::label(self : PaletteMode) -> String {
  match self {
    Files => "文件"
    Commands => "命令"
    Search => "搜索"
    Layout => "布局"
    Line => "行"
    Folders => "文件夹"
  }
}

///|
pub fn PaletteMode::display_label(
  self : PaletteMode,
  language : @domain.Language,
) -> String {
  match self {
    Files => tr(language, "文件", "Files")
    Commands => tr(language, "命令", "Commands")
    Search => tr(language, "搜索", "Search")
    Layout => tr(language, "布局", "Layout")
    Line => tr(language, "跳转行", "Go to Line")
    Folders => tr(language, "移动到", "Move to")
  }
}

///|
pub fn PaletteMode::placeholder(
  self : PaletteMode,
  language : @domain.Language,
) -> String {
  match self {
    Files =>
      tr(
        language, "输入文件名；:行号、@标题、~最近文件…", "Type a file name; :line, @heading, ~recent…",
      )
    Commands => tr(language, "输入命令名称…", "Type a command name…")
    Search =>
      tr(
        language, "搜索笔记、代码与标签…", "Search notes, code and tags…",
      )
    Layout =>
      tr(
        language, "选择布局，或输入「终端」「四格」…", "Choose a layout, or type terminal / grid…",
      )
    Line =>
      tr(
        language, "输入行号，回车跳转…", "Type a line number and press Enter…",
      )
    Folders =>
      tr(
        language, "输入目标文件夹，回车移动…", "Type a destination folder, Enter to move…",
      )
  }
}

///|
#derive(Eq, Debug, ToJson)
pub(all) struct TagSummary {
  tag : String
  count : Int32
}

///|
#derive(Debug)
pub(all) struct AiPanelState {
  mut question : String
  mut answer : String
  mut status : String
  mut sources : Array[@ai.SourceSnippet]
  mut busy : Bool
  mut request_id : UInt64
  mut session : @ai.AiSession
  mut task : AiTask
}

///|
pub fn AiPanelState::new() -> AiPanelState {
  {
    question: "",
    answer: "",
    status: "提问会从当前工作空间检索资料，并附上来源。",
    sources: [],
    busy: false,
    request_id: 0,
    session: @ai.AiSession::new(),
    task: Ask,
  }
}

///|
#derive(Eq, Debug, ToJson)
pub(all) enum AiTask {
  Ask
  ExplainCode
  OrganizeNote
  SuggestLinks
}

///|
/// Settings sheet sections. The left rail of the settings page owns this
/// value; the sheet renders one section at a time.
#derive(Eq, Debug)
pub(all) enum SettingsSection {
  GeneralSettings
  AppearanceSettings
  ReadingSettings
  TerminalSettings
  RemoteSettings
  AiSettings
  ShortcutSettings
  WorkspaceSettings
  AboutSettings
}

///|
pub fn SettingsSection::label(self : SettingsSection) -> String {
  match self {
    GeneralSettings => "通用"
    AppearanceSettings => "外观"
    ReadingSettings => "阅读"
    TerminalSettings => "终端"
    RemoteSettings => "远程"
    AiSettings => "AI"
    ShortcutSettings => "快捷键"
    WorkspaceSettings => "工作空间"
    AboutSettings => "关于"
  }
}

///|
pub fn SettingsSection::display_label(
  self : SettingsSection,
  language : @domain.Language,
) -> String {
  match self {
    GeneralSettings => tr(language, "通用", "General")
    AppearanceSettings => tr(language, "外观", "Appearance")
    ReadingSettings => tr(language, "阅读", "Reading")
    TerminalSettings => tr(language, "终端", "Terminal")
    RemoteSettings => tr(language, "远程", "Remote")
    AiSettings => "AI"
    ShortcutSettings => tr(language, "快捷键", "Shortcuts")
    WorkspaceSettings => tr(language, "工作空间", "Workspace")
    AboutSettings => tr(language, "关于", "About")
  }
}

///|
/// Display order of the settings rail. One list feeds both the rail and the
/// keyboard section cycling, so a section can never be unreachable.
pub fn settings_sections() -> Array[SettingsSection] {
  [
    GeneralSettings,
    AppearanceSettings,
    ReadingSettings,
    TerminalSettings,
    RemoteSettings,
    AiSettings,
    ShortcutSettings,
    WorkspaceSettings,
    AboutSettings,
  ]
}

///|
/// A pane's frame in window points, captured during the render pass. The view
/// is the only place that knows the resolved nested split geometry, so it
/// records the frames for the pointer handler to hit-test; it is presentation
/// cache, never layout state that survives a frame.
pub(all) struct PaneBounds {
  pane : Int32
  x : Double
  y : Double
  width : Double
  height : Double
}

///|
/// An in-flight pane drag. `target` is -1 until the pointer is over another
/// pane; `zone` drives both the live drop preview and the commit.
#derive(Debug, Eq)
pub(all) struct PaneDrag {
  source : Int32
  position : @core.Point
  target : Int32
  zone : @workbench.PaneDropZone
}

///|
/// Hit-test a drag position against the frames captured by the pane renderer.
/// Edge bands are proportional to the smaller side of the pane, capped so a
/// large pane still has a generous centre target. The source pane is skipped:
/// a drag only previews when it is over a different pane.
fn pane_drag_target(
  model : AppModel,
  source : Int32,
  point : @core.Point,
) -> (Int32, @workbench.PaneDropZone)? {
  for bounds in model.pane_bounds {
    if bounds.pane != source &&
      point.x >= bounds.x &&
      point.x <= bounds.x + bounds.width &&
      point.y >= bounds.y &&
      point.y <= bounds.y + bounds.height {
      let left = point.x - bounds.x
      let right = bounds.x + bounds.width - point.x
      let top = point.y - bounds.y
      let bottom = bounds.y + bounds.height - point.y
      let short_side = if bounds.width < bounds.height {
        bounds.width
      } else {
        bounds.height
      }
      let threshold = (short_side * 0.22).min(36.0).max(14.0)
      let zone = if left <= right && left <= top && left <= bottom {
        if left <= threshold {
          @workbench.PaneDropZone::Left
        } else {
          @workbench.PaneDropZone::Center
        }
      } else if right <= top && right <= bottom {
        if right <= threshold {
          @workbench.PaneDropZone::Right
        } else {
          @workbench.PaneDropZone::Center
        }
      } else if top <= bottom {
        if top <= threshold {
          @workbench.PaneDropZone::Up
        } else {
          @workbench.PaneDropZone::Center
        }
      } else if bottom <= threshold {
        @workbench.PaneDropZone::Down
      } else {
        @workbench.PaneDropZone::Center
      }
      return Some((bounds.pane, zone))
    }
  }
  None
}

///|
/// A tab's frame in window points, captured by the tab strip renderer. Tabs are
/// clipped to a visible window, so drags hit-test these slots instead of
/// dividing the strip evenly across every tab in the group.
pub(all) struct TabBounds {
  group : Int32
  index : Int32
  path : String
  x : Double
  y : Double
  width : Double
  height : Double
}

///|
/// An in-flight tab drag. `outside` switches the drop from a reorder inside the
/// source strip to a pane target; `zone` then decides merge (`Center`) or split
/// at an edge.
#derive(Debug, Eq)
pub(all) struct TabDrag {
  group : Int32
  path : String
  position : @core.Point
  index : Int32
  outside : Bool
  target_pane : Int32
  target_group : Int32
  zone : @workbench.PaneDropZone
}

///|
/// A closed tab remembered for ⌘⇧T. Only presentation is stored: the document
/// body is re-read through the normal open path, so an undo-close can never
/// resurrect a stale draft over a newer file.
pub(all) struct ClosedTab {
  path : String
  view : @workbench.DocumentView
  pinned : Bool
  group : Int32
}

///|
/// Resolve a tab drag position into either a reorder slot in the source strip
/// or a pane drop target. The source pane's strip bands are measured in window
/// points; the strip itself is the top 40pt of the pane.
fn tab_drag_target(
  model : AppModel,
  source_group : Int32,
  path : String,
  point : @core.Point,
) -> TabDrag {
  let source_pane = match model.layout.panes.find_document(source_group) {
    Some(pane) => pane
    None => -1
  }
  let mut source_bounds : PaneBounds? = None
  for bounds in model.pane_bounds {
    if bounds.pane == source_pane {
      source_bounds = Some(bounds)
    }
  }
  let in_strip = match source_bounds {
    Some(bounds) =>
      point.x >= bounds.x &&
      point.x <= bounds.x + bounds.width &&
      point.y >= bounds.y &&
      point.y <= bounds.y + 44.0
    None => false
  }
  if in_strip {
    // Tabs are ordered left to right: the first slot whose midpoint is right of
    // the pointer receives the tab. Past every slot appends to the visible end.
    let visible : Array[TabBounds] = []
    for bounds in model.tab_bounds {
      if bounds.group == source_group {
        visible.push(bounds)
      }
    }
    let mut index = match visible.length() {
      0 => 0
      count => visible[count - 1].index + 1
    }
    for bounds in visible {
      if point.x < bounds.x + bounds.width / 2.0 {
        index = bounds.index
        break
      }
    }
    return {
      group: source_group,
      path,
      position: point,
      index,
      outside: false,
      target_pane: -1,
      target_group: -1,
      zone: @workbench.PaneDropZone::Center,
    }
  }
  // Outside the strip the drag can merge into another document pane or split
  // it at an edge. Terminal panes are skipped: a tab is a document, not a PTY.
  let mut target_pane = -1
  let mut target_group = -1
  let mut zone = @workbench.PaneDropZone::Center
  for bounds in model.pane_bounds {
    if bounds.pane == source_pane {
      continue
    }
    if point.x < bounds.x ||
      point.x > bounds.x + bounds.width ||
      point.y < bounds.y ||
      point.y > bounds.y + bounds.height {
      continue
    }
    let group = match model.layout.panes.leaf_kind(bounds.pane) {
      Some(@workbench.Document(group)) => group
      _ => continue
    }
    let left = point.x - bounds.x
    let right = bounds.x + bounds.width - point.x
    let top = point.y - bounds.y
    let bottom = bounds.y + bounds.height - point.y
    let short_side = if bounds.width < bounds.height {
      bounds.width
    } else {
      bounds.height
    }
    let threshold = (short_side * 0.22).min(36.0).max(14.0)
    let next_zone = if left <= right && left <= top && left <= bottom {
      if left <= threshold {
        @workbench.PaneDropZone::Left
      } else {
        @workbench.PaneDropZone::Center
      }
    } else if right <= top && right <= bottom {
      if right <= threshold {
        @workbench.PaneDropZone::Right
      } else {
        @workbench.PaneDropZone::Center
      }
    } else if top <= bottom {
      if top <= threshold {
        @workbench.PaneDropZone::Up
      } else {
        @workbench.PaneDropZone::Center
      }
    } else if bottom <= threshold {
      @workbench.PaneDropZone::Down
    } else {
      @workbench.PaneDropZone::Center
    }
    target_pane = bounds.pane
    target_group = group
    zone = next_zone
    break
  }
  {
    group: source_group,
    path,
    position: point,
    index: -1,
    outside: true,
    target_pane,
    target_group,
    zone,
  }
}

///|
/// One terminal pane's live state. A pane owns exactly one shell: its session
/// id, transcript, cell grid and viewport measurements travel together, so
/// two terminal panes can run different shells at different sizes.
pub(all) struct TerminalPaneState {
  mut session : Int32
  mut running : Bool
  /// A start was requested but the pane has not measured its first real cell
  /// grid yet. Spawning earlier would give the shell a stale winsize.
  mut start_pending : Bool
  mut shell_label : String
  transcript : @terminal.TerminalScreen
  /// Follow the newest output. Cleared when the user scrolls back.
  mut stick : Bool
  mut scroll : Double
  mut scroll_id : Int32
  /// Latest scroll request; the scroll view applies each id exactly once.
  mut scroll_request : @core.ScrollRequest
  /// Live PTY geometry in cells, measured from this pane's own frame.
  mut cols : Int32
  mut rows : Int32
  mut pane_height : Double
  mut pane_width : Double
  /// Mouse selection over the character grid, in transcript row/column space.
  mut sel_active : Bool
  mut sel_anchor_row : Int32
  mut sel_anchor_col : Int32
  mut sel_focus_row : Int32
  mut sel_focus_col : Int32
}

///|
pub fn TerminalPaneState::new() -> TerminalPaneState {
  {
    session: 0,
    running: false,
    start_pending: false,
    shell_label: "",
    transcript: @terminal.TerminalScreen::new(),
    stick: true,
    scroll: 0.0,
    scroll_id: 0,
    scroll_request: @core.ScrollRequest::new(
      id=0,
      offset=@core.Point::new(x=0.0, y=0.0),
    ),
    cols: 100,
    rows: 30,
    pane_height: 160.0,
    pane_width: 0.0,
    sel_active: false,
    sel_anchor_row: -1,
    sel_anchor_col: 0,
    sel_focus_row: -1,
    sel_focus_col: 0,
  }
}

///|
/// One document reading in chunks across frames. Large files and read-only
/// previews fill `chunks` a bounded window at a time so the editor can show a
/// percentage instead of freezing while a whole file is pulled into memory.
struct FileLoad {
  path : String
  /// Bytes this load intends to read. For a large-file preview this is the
  /// preview cap, not the full file size.
  goal : Int64
  /// Full on-disk size, shown in the preview banner and warning toast.
  full_size : Int64
  mut loaded : Int64
  preview : Bool
  chunks : Array[Bytes]
}

///|
/// The complete application state. All content lives in `store`; the index is
/// a rebuildable projection and never owns the only copy of a document.
pub(all) struct AppModel {
  mut root : String
  mut store : @workbench.DocumentStore
  mut layout : @workbench.LayoutState
  mut index : @index.SearchIndex
  mut tree_rows : Array[TreeRow]
  mut tree_children : Map[String, Array[@filesystem.DirectoryEntry]]
  mut expanded : Array[String]
  mut tree_error : String
  /// The tree row under the keyboard cursor. This is deliberately separate from
  /// the open document: arrow keys walk the tree without opening anything, so
  /// the row with the focus ring and the row painted as "currently open" can be
  /// two different rows.
  mut tree_active : String
  /// Row waiting for a runtime focus move. The update loop cannot call
  /// `AppRuntime::focus_key`; the event observer consumes this before the next
  /// event is dispatched, the same way the prompt dialog focuses its field.
  mut tree_focus_pending : String
  mut search_query : String
  mut search_results : Array[@index.SearchHit]
  mut recent_paths : Array[String]
  mut palette_open : Bool
  mut palette_mode : PaletteMode
  mut palette_query : String
  mut palette_index : Int32
  /// File-tree prompt (new file/folder, rename, move). `prompt_target` is the
  /// folder being created into or the path being renamed/moved; `prompt_value`
  /// is the text the dialog shows.
  mut prompt_open : Bool
  mut prompt_kind : PromptKind
  mut prompt_target : String
  mut prompt_value : String
  mut prompt_error : String
  /// Set when a prompt opens; the event observer focuses its text field before
  /// the next event, so the dialog is typeable without a click.
  mut prompt_focus_pending : Bool
  /// File being moved by the folder picker. Empty when the picker is closed.
  mut move_source : String
  mut context_target : ContextTarget
  mut inspector_tab : InspectorTab
  mut sidebar_tab : SidebarTab
  mut file_view_mode : FileViewMode
  mut grid_folder : String
  mut resize_target : ResizeTarget
  mut resize_base : Double
  mut resize_reference : Double
  mut hovered_resize : ResizeTarget
  mut hover_key : String
  mut pending_location : @workbench.Location?
  /// In-flight chunked reads keyed by path. Layout restore can legitimately
  /// load several documents at once, so this is a map rather than one slot.
  mut file_loads : Map[String, FileLoad]
  /// Why a path failed to open, keyed by path. A failed read leaves no
  /// document and no in-flight load, so without this the editor pane would sit
  /// on the "Reading …" placeholder forever; the pane shows the reason instead
  /// and the next successful read clears it.
  mut file_open_errors : Map[String, String]
  mut note_source_mode : Bool
  mut code_query : String
  mut code_scroll : Double
  /// Height of the editable code viewport, sampled by the caret tracker so
  /// arrow keys and typing keep the caret inside the visible band.
  mut code_viewport_height : Double
  mut code_sel_start : Int32
  mut code_sel_end : Int32
  /// Caret offset and its source path. The status bar shows line:column only
  /// when the caret belongs to the active file, so switching tabs cannot leave
  /// a stale position from the previous document on screen.
  mut code_caret : Int32
  mut code_caret_path : String
  /// Matching-line count and 1-based position for the current code find, so
  /// the viewer toolbar can show progress without rescanning the draft.
  mut code_find_count : Int32
  mut code_find_index : Int32
  mut note_sel_start : Int32
  mut note_sel_end : Int32
  mut ai_task : AiTask
  mut note_sessions : Map[String, @moui_richtext.MarkdownDocumentSession]
  mut histories : Map[String, @workbench.DocHistory]
  mut note_find : String
  /// The find bar replaced the old header field: it is a modal-ish editor
  /// widget that stays open across edits until Escape or its close button.
  mut note_find_open : Bool
  mut note_replace : String
  mut note_find_options : @moui_markdown.MarkdownFindOptions
  /// Matches of `note_find` under `note_find_options`, recomputed on every
  /// query/option/source change. Ranges are editor offsets, not byte offsets.
  mut note_find_matches : Array[@core.TextRange]
  mut note_find_index : Int32
  mut note_scroll_request : @core.ScrollRequest?
  mut note_scroll_id : Int32
  mut status : String
  mut status_error : Bool
  /// Status feedback is a transient notification, not a permanent sentence in
  /// the status bar. `status_expires_at` is a Unix-millisecond deadline; the
  /// timer subscription samples it while the toast is visible.
  mut status_toast_active : Bool
  mut status_expires_at : UInt64
  mut ai : AiPanelState
  mut provider : @ai.ProviderConfig
  mut queue : @aqueue.Queue[Job]
  mut history : @workbench.NavigationHistory
  mut generation : Int64
  mut rename_source : String
  mut rename_target : String
  mut trash_entries : Array[@filesystem.TrashEntry]
  mut trash_confirm_empty : Bool
  mut layout_loaded : Bool
  /// Whether layout changes are written back to the workspace settings. The
  /// first window owns the persisted desktop layout; additional windows have
  /// independent arrangements that must not overwrite it.
  mut persist_layout : Bool
  /// Platform focus probe. Native multi-window hosts install this so a timer
  /// tick can follow the key window and point the global menu bar at that
  /// window's runtime. Tests and single-window hosts leave it unset.
  mut window_focus_probe : (() -> Int32)?
  /// Receives the key window's session id when it changes. The platform entry
  /// point rebinds native menu actions to that window's runtime.
  mut window_focus_handler : ((Int32) -> Unit)?
  /// Application preferences loaded from the platform settings store.
  mut settings : @domain.AppSettings
  /// Latest host appearance, sampled through the appearance service. The
  /// system preference resolves against this value, so a saved "follow
  /// system" choice survives an OS appearance switch without rewriting the
  /// preference itself.
  mut system_dark : Bool
  /// In-progress accent text. Kept separate from the applied accent so a
  /// half-typed hex value never repaints the whole workspace, and an invalid
  /// draft stays visible in the field instead of snapping back.
  mut accent_draft : String
  mut settings_open : Bool
  mut settings_section : SettingsSection
  /// The host accelerator (Meta on macOS, Control elsewhere). Language
  /// changes rebuild the native menu labels without restarting, so the menu
  /// builder needs the same modifier mapping the runtime shortcuts use.
  mut primary_modifier : PrimaryModifier
  /// Workspace policy loaded from `.mospace/workspace.json`.
  mut workspace_config : @domain.WorkspaceConfig
  /// Transient distraction-free view. Not persisted: leaving the desktop
  /// session always returns to the workspace layout saved on disk.
  mut focus_mode : Bool
  /// Bottom terminal panel: open/hidden is a session-visible preference, the
  /// PTY itself lives in the terminal service.
  mut terminal_open : Bool
  /// Pane id temporarily expanded to the whole editor area, or -1. Maximizing
  /// is a view state, not a layout change: closing or splitting a pane clears
  /// it rather than rewriting the user's arrangement.
  mut maximized_pane : Int32
  /// Free pane dragging: the source handle stays active until the pointer is
  /// released. Bounds are refreshed each frame by the pane renderer.
  mut pane_drag : PaneDrag?
  mut pane_bounds : Array[PaneBounds]
  /// Frames of the visible tab slots, refreshed each render; tab drags use them
  /// for reorder hit-testing while the strip window changes with the pane.
  mut tab_bounds : Array[TabBounds]
  mut tab_drag : TabDrag?
  /// Hidden-tab picker. The strip folds tabs away once the pane narrows; the
  /// picker is the second way to reach those tabs besides the page arrows. The
  /// anchor point is captured when it opens so the surface cannot drift between
  /// the press and the frame that paints it.
  mut tab_overflow_open : Bool
  mut tab_overflow_group : Int32
  mut tab_overflow_anchor : @core.Point
  /// Most-recently closed tabs for ⌘⇧T, newest at the end. Session-only, like
  /// the terminal transcript: it is never serialized into the layout.
  mut closed_tabs : Array[ClosedTab]
  mut editor_origin_x : Double
  mut editor_origin_y : Double
  /// Dragged height of the legacy bottom panel, in points. The terminal is a
  /// pane in the workspace tree now; this stays for the persisted settings and
  /// old commands, while the live grid uses each pane's geometry.
  mut terminal_height : Double
  /// Per-pane PTY state, keyed by pane id. Each terminal pane owns its own
  /// shell, transcript, scroll position, selection and cell grid, so splitting
  /// or opening a second terminal never steals the first one's session.
  mut terminals : Map[Int32, TerminalPaneState]
  /// One poll job is in flight. The poll loop re-arms itself from `TerminalPoll`,
  /// and this flag keeps two panels' worth of re-arms from starting a second,
  /// parallel chain.
  mut terminal_poll_pending : Bool
  /// The terminal surface claims focus on pointer presses, but a session that
  /// starts from a header button or a restored layout has no click on the grid.
  /// The first event after this is set makes the runtime focus
  /// `terminal-input-<pane>` before handling that event, so typing works right
  /// after pressing play (or immediately after a cold start).
  mut terminal_focus_pending : Bool
  mut terminal_focus_pane : Int32
  /// Remote folder browser, rendered as the sidebar's third page. Every `ssh`
  /// job runs through the worker queue.
  mut remote_host : String
  /// Host the loaded tree belongs to. A different host discards the tree so
  /// stale directories never appear under a new connection.
  mut remote_root_host : String
  /// Directory currently focused in the tree, shown in the breadcrumb and
  /// kept across refresh.
  mut remote_path : String
  /// Children per directory path. The root is `"."` (the login directory);
  /// subdirectories key their entries by the path returned in the listing.
  mut remote_children : Map[String, Array[@remote.Entry]]
  /// Directories expanded in the tree. Cached children stay in
  /// `remote_children`, so re-expanding is instant after a refresh.
  mut remote_expanded : Map[String, Bool]
  /// Directories with an in-flight `ssh ls`. Refresh loads the root, every
  /// expanded directory and the current path, so a slow subtree never blocks
  /// the rest of the tree.
  mut remote_loading_dirs : Map[String, Bool]
  mut remote_loading : Bool
  mut remote_error : String
  mut remote_file_path : String
  mut remote_file_text : String
  /// Store paths (`ssh://host/path`) opened from the remote browser. They are
  /// kept out of the persisted layout.
  mut remote_docs : Array[String]
  /// Real remote path and host for each `ssh://` store path. The synthetic
  /// store key prefixes a leading slash, which would turn a home-relative
  /// remote path into an absolute one; keeping the original path here lets a
  /// save write back to exactly the file that was opened.
  mut remote_doc_paths : Map[String, String]
  mut remote_doc_hosts : Map[String, String]
  /// Store path whose save found a newer remote revision. The warning is
  /// armed here so the next save on the same tab overwrites deliberately
  /// instead of silently clobbering the external change.
  mut remote_conflict : String
}

///|
pub fn AppModel::new(
  root : String,
  queue : @aqueue.Queue[Job],
  persist_layout~ : Bool = true,
) -> AppModel {
  {
    root,
    store: @workbench.DocumentStore::new(),
    layout: @workbench.LayoutState::default().clamp(),
    index: @index.SearchIndex::new(),
    tree_rows: [],
    tree_children: Map([]),
    expanded: [],
    tree_error: "",
    tree_active: "",
    tree_focus_pending: "",
    search_query: "",
    search_results: [],
    recent_paths: [],
    palette_open: false,
    palette_mode: PaletteMode::Files,
    palette_query: "",
    palette_index: 0,
    prompt_open: false,
    prompt_kind: PromptKind::NewFile,
    prompt_target: "",
    prompt_value: "",
    prompt_error: "",
    prompt_focus_pending: false,
    move_source: "",
    context_target: ContextTarget::ContextNone,
    inspector_tab: InspectorTab::Outline,
    sidebar_tab: SidebarTab::Files,
    file_view_mode: FileViewMode::List,
    grid_folder: "",
    resize_target: ResizeTarget::ResizeNone,
    resize_base: 0.0,
    resize_reference: 1.0,
    hovered_resize: ResizeTarget::ResizeNone,
    hover_key: "",
    pending_location: None,
    file_loads: Map([]),
    file_open_errors: Map([]),
    note_source_mode: false,
    code_query: "",
    code_scroll: 0.0,
    code_viewport_height: 400.0,
    code_sel_start: -1,
    code_sel_end: -1,
    code_caret: 0,
    code_caret_path: "",
    code_find_count: 0,
    code_find_index: 0,
    note_sel_start: -1,
    note_sel_end: -1,
    ai_task: Ask,
    note_sessions: Map([]),
    histories: Map([]),
    note_find: "",
    note_find_open: false,
    note_replace: "",
    note_find_options: @moui_markdown.MarkdownFindOptions::default(),
    note_find_matches: [],
    note_find_index: 0,
    note_scroll_request: None,
    note_scroll_id: 0,
    status: "打开目录后即可开始阅读与记录。",
    status_error: false,
    status_toast_active: false,
    status_expires_at: 0UL,
    ai: AiPanelState::new(),
    provider: {
      endpoint: "",
      model: "",
      api_key: "",
      timeout_ms: 60_000,
      max_output_tokens: 1024,
    },
    queue,
    history: @workbench.NavigationHistory::new(),
    generation: 0,
    rename_source: "",
    rename_target: "",
    trash_entries: [],
    trash_confirm_empty: false,
    layout_loaded: false,
    persist_layout,
    window_focus_probe: None,
    window_focus_handler: None,
    settings: @domain.AppSettings::default(),
    system_dark: false,
    accent_draft: @domain.ThemePrefs::default().accent,
    settings_open: false,
    settings_section: GeneralSettings,
    primary_modifier: PrimaryModifier::Control,
    workspace_config: @domain.WorkspaceConfig::default(),
    focus_mode: false,
    terminal_open: false,
    maximized_pane: -1,
    pane_drag: None,
    pane_bounds: [],
    tab_bounds: [],
    tab_drag: None,
    tab_overflow_open: false,
    tab_overflow_group: 0,
    tab_overflow_anchor: @core.Point::new(x=0.0, y=0.0),
    closed_tabs: [],
    editor_origin_x: 0.0,
    editor_origin_y: 0.0,
    terminal_height: 220.0,
    terminals: Map([]),
    terminal_poll_pending: false,
    terminal_focus_pending: false,
    terminal_focus_pane: -1,
    remote_host: "",
    remote_root_host: "",
    remote_path: "",
    remote_children: Map([]),
    remote_expanded: Map([]),
    remote_loading_dirs: Map([]),
    remote_loading: false,
    remote_error: "",
    remote_file_path: "",
    remote_file_text: "",
    remote_docs: [],
    remote_doc_paths: Map([]),
    remote_doc_hosts: Map([]),
    remote_conflict: "",
  }
}

///|
/// The state of one terminal pane, created on first use. Pane ids are never
/// reused by the tree, so the map can only grow with the workspace's panes.
pub fn AppModel::terminal_state(
  self : AppModel,
  pane_id : Int32,
) -> TerminalPaneState {
  match self.terminals.get(pane_id) {
    Some(state) => state
    None => {
      let state = TerminalPaneState::new()
      self.terminals[pane_id] = state
      state
    }
  }
}

///|
/// Every terminal leaf in layout order. Used by lifecycle helpers that start
/// restored panes and close shells whose pane disappeared.
pub fn AppModel::terminal_pane_ids(self : AppModel) -> Array[Int32] {
  let ids : Array[Int32] = []
  for pane_id in self.layout.panes.leaf_order() {
    match self.layout.panes.node(pane_id) {
      Some(@workbench.Leaf(leaf)) =>
        if leaf.kind is @workbench.Terminal {
          ids.push(pane_id)
        }
      _ => ()
    }
  }
  ids
}

///|
/// Whether any terminal has a live shell or a spawn in flight. The poll loop
/// stays armed while this is true and stops once every shell is gone.
pub fn AppModel::terminal_live(self : AppModel) -> Bool {
  for pane_id in self.terminal_pane_ids() {
    match self.terminals.get(pane_id) {
      Some(state) =>
        if state.session != 0 || state.start_pending {
          return true
        }
      None => ()
    }
  }
  false
}

///|
/// Find the pane that owns a PTY session id. Events from a session whose pane
/// was closed are dropped instead of being mixed into another transcript.
pub fn AppModel::terminal_pane_for_session(
  self : AppModel,
  session : Int32,
) -> Int32 {
  for pane_id in self.terminal_pane_ids() {
    match self.terminals.get(pane_id) {
      Some(state) => if state.session == session { return pane_id }
      None => ()
    }
  }
  -1
}

///|
/// Remote documents live in the store under a synthetic `ssh://host/path`
/// scheme so they can be opened as tabs without ever touching a local file.
pub fn remote_store_path(host : String, path : String) -> String {
  let suffix = if path.has_prefix("/") { path } else { "/" + path }
  "ssh://" + host + suffix
}

///|
pub fn is_remote_path(path : String) -> Bool {
  path.has_prefix("ssh://")
}

///|
/// The `host:path` label shown for a remote document. The browser starts at
/// the login directory, so a leading `./` is noise in the header.
pub fn remote_display_path(host : String, path : String) -> String {
  let cleaned = if path == "." {
    ""
  } else if path.has_prefix("./") {
    path[2:].to_owned()
  } else {
    path
  }
  if host == "" {
    cleaned
  } else if cleaned == "" {
    host + ":."
  } else {
    host + ":" + cleaned
  }
}

///|
/// Layout and recent-file state are per workspace and stored in application
/// settings, never inside the workspace directory.
pub fn layout_settings_key(root : String) -> String {
  "mospace:layout:" + root
}

///|
/// Application preferences are per install, not per workspace: one record in
/// the platform settings store, never inside a workspace directory.
pub fn app_settings_key() -> String {
  "mospace:app-settings:v1"
}

///|
pub fn recent_settings_key(root : String) -> String {
  "mospace:recent:" + root
}

///|
pub fn recent_paths_push(
  paths : Array[String],
  path : String,
  limit : Int32,
) -> Array[String] {
  if path == "" || limit <= 0 {
    return paths.copy()
  }
  let next : Array[String] = [path]
  for item in paths {
    if item != path && next.length() < limit {
      next.push(item)
    }
  }
  next
}

///|
pub fn recent_paths_merge(
  older : Array[String],
  newer : Array[String],
  limit : Int32,
) -> Array[String] {
  let next = newer.copy()
  for item in older {
    if next.length() >= limit {
      break
    }
    if !next.contains(item) {
      next.push(item)
    }
  }
  next
}

///|
pub fn recent_paths_text(paths : Array[String]) -> String {
  paths.join("\n")
}

///|
pub fn recent_paths_from_text(text : String) -> Array[String] {
  let paths : Array[String] = []
  for line in text.split("\n") {
    let trimmed = line.trim().to_owned()
    if trimmed == "" {
      continue
    }
    let normalized = @domain.normalize_rel(trimmed) catch { _ => "" }
    if normalized != "" && !paths.contains(normalized) {
      paths.push(normalized)
    }
  }
  paths
}

///|
pub fn AppModel::remember_recent(self : AppModel, path : String) -> Bool {
  let next = recent_paths_push(self.recent_paths, path, 12)
  if next == self.recent_paths {
    false
  } else {
    self.recent_paths = next
    true
  }
}

///|
pub fn AppModel::active_path(self : AppModel) -> String {
  let group = self.layout.groups[self.layout.active_group]
  match group.active_tab() {
    Some(tab) => tab.path
    None => ""
  }
}

///|
pub fn AppModel::active_document(self : AppModel) -> @workbench.OpenDocument? {
  let path = self.active_path()
  if path == "" {
    None
  } else {
    self.store.get(path)
  }
}

///|
/// How long a normal action acknowledgement stays on screen. Errors get longer
/// because they carry a next step the reader has to parse.
fn status_toast_timeout(error : Bool) -> UInt64 {
  if error {
    6500UL
  } else {
    3800UL
  }
}

///|
pub fn AppModel::set_status(
  self : AppModel,
  message : String,
  error : Bool,
) -> Unit {
  self.status = message
  self.status_error = error
  self.status_toast_active = true
  self.status_expires_at = @env.now() + status_toast_timeout(error)
}

///|
pub fn AppModel::refresh_tree_rows(self : AppModel) -> Unit {
  let rows : Array[TreeRow] = []
  let root_entries = self.tree_children.get("").unwrap_or([])
  append_tree_rows(self, root_entries, 0, rows)
  self.tree_rows = rows
}

///|
fn append_tree_rows(
  model : AppModel,
  entries : Array[@filesystem.DirectoryEntry],
  depth : Int32,
  rows : Array[TreeRow],
) -> Unit {
  for entry in entries {
    rows.push({
      path: entry.path,
      label: entry.name,
      depth,
      is_dir: entry.is_dir,
    })
    if entry.is_dir && model.expanded.contains(entry.path) {
      match model.tree_children.get(entry.path) {
        Some(children) => append_tree_rows(model, children, depth + 1, rows)
        None => ()
      }
    }
  }
}

///|
/// Workspace text ceiling, used before reading or indexing a file. A damaged
/// or zero setting falls back to the default rather than disabling the guard.
fn AppModel::text_ceiling(self : AppModel) -> Int64 {
  if self.workspace_config.max_text_bytes > 0L {
    self.workspace_config.max_text_bytes
  } else {
    @domain.WorkspaceConfig::default().max_text_bytes
  }
}

///|
/// Progress snapshot for tests and diagnostics: loaded, goal, full size,
/// preview flag. The loader owns the mutable record so callers cannot mutate
/// it while the timer is advancing.
pub fn AppModel::file_load_state(
  self : AppModel,
  path : String,
) -> (Int64, Int64, Int64, Bool)? {
  match self.file_loads.get(path) {
    Some(load) => Some((load.loaded, load.goal, load.full_size, load.preview))
    None => None
  }
}

///|
/// Index every textual file under the workspace. Files that are already open
/// keep their dirty draft as the indexed snapshot; this prevents an index scan
/// from discarding unsaved edits.
pub fn AppModel::index_workspace(self : AppModel) -> Unit {
  let stack : Array[String] = [""]
  while stack.length() > 0 {
    let dir = stack.pop().unwrap()
    let entries = @filesystem.list_directory_sync(
      self.root,
      dir,
      self.workspace_config,
      false,
    ) catch {
      _ => continue
    }
    for entry in entries {
      if entry.is_dir {
        stack.push(entry.path)
      } else if @domain.is_textual(entry.kind) {
        if self.store.is_open(entry.path) {
          let doc = self.store.get(entry.path)
          if doc is Some(doc) {
            if doc.kind is @domain.Markdown {
              self.index.upsert(
                @index.extract_markdown(entry.path, doc.draft, doc.revision),
              )
            } else {
              self.index.upsert(
                @index.extract_plain(entry.path, doc.draft, doc.revision),
              )
            }
          }
        } else {
          let size = @filesystem.file_size_sync(self.root, entry.path) catch {
            _ => continue
          }
          if size > self.text_ceiling() {
            // Oversized files are still discoverable by name in quick open,
            // but their content never enters the search index.
            self.index.upsert(
              @index.extract_plain(entry.path, "", @domain.Revision::zero()),
            )
            continue
          }
          let loaded = @filesystem.load_text_file_sync(self.root, entry.path) catch {
            _ => continue
          }
          if entry.kind is @domain.Markdown {
            self.index.upsert(
              @index.extract_markdown(entry.path, loaded.text, loaded.revision),
            )
          } else {
            self.index.upsert(
              @index.extract_plain(entry.path, loaded.text, loaded.revision),
            )
          }
        }
      }
    }
  }
  if self.search_query != "" {
    self.search_results = @index.search(self.index, self.search_query, 100)
  }
}

///|
/// Rebuild the index from the current document store. This is the explicit
/// "index is derived data" path; it never reads or writes user content.
pub fn AppModel::rebuild_index(self : AppModel) -> Unit {
  self.index = @index.SearchIndex::new()
  for doc in self.store.docs {
    if doc.kind is @domain.Markdown {
      self.index.upsert(
        @index.extract_markdown(doc.path, doc.draft, doc.revision),
      )
    } else if @domain.is_textual(doc.kind) {
      self.index.upsert(@index.extract_plain(doc.path, doc.draft, doc.revision))
    }
  }
  let query = self.search_query
  if query != "" {
    self.search_results = @index.search(self.index, query, 100)
  }
}
