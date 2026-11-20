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
/// Right inspector pages. The outline is the default reading companion; links
/// keeps backlinks, tags and broken references together; AI owns the assistant.
#derive(Eq, Debug, ToJson)
pub(all) enum InspectorTab {
  Outline
  Links
  Ai
  Trash
}

///|
pub fn InspectorTab::label(self : InspectorTab) -> String {
  match self {
    Outline => "大纲"
    Links => "链接"
    Ai => "AI"
    Trash => "回收站"
  }
}

///|
/// Draggable chrome edges. `ResizeNone` means no active resize.
#derive(Eq, Debug, ToJson)
pub(all) enum ResizeTarget {
  ResizeNone
  ResizeLeft
  ResizeRight
  ResizeSplit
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
/// Left sidebar pages. Search temporarily takes over either page when the
/// query is non-empty.
#derive(Eq, Debug, ToJson)
pub(all) enum SidebarTab {
  Files
  Tags
}

///|
pub fn SidebarTab::label(self : SidebarTab) -> String {
  match self {
    Files => "文件"
    Tags => "标签"
  }
}

///|
/// One overlay serves three keyboard-first navigation modes.
#derive(Eq, Debug, ToJson)
pub(all) enum PaletteMode {
  Files
  Commands
  Search
}

///|
pub fn PaletteMode::label(self : PaletteMode) -> String {
  match self {
    Files => "文件"
    Commands => "命令"
    Search => "搜索"
  }
}

///|
pub fn PaletteMode::placeholder(self : PaletteMode) -> String {
  match self {
    Files => "输入文件名或路径…"
    Commands => "输入命令名称…"
    Search => "搜索笔记、代码与标签…"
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
  mut search_query : String
  mut search_results : Array[@index.SearchHit]
  mut recent_paths : Array[String]
  mut palette_open : Bool
  mut palette_mode : PaletteMode
  mut palette_query : String
  mut palette_index : Int32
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
  mut note_source_mode : Bool
  mut code_query : String
  mut code_scroll : Double
  mut code_sel_start : Int32
  mut code_sel_end : Int32
  mut note_sel_start : Int32
  mut note_sel_end : Int32
  mut ai_task : AiTask
  mut note_sessions : Map[String, @moui_richtext.MarkdownDocumentSession]
  mut histories : Map[String, @workbench.DocHistory]
  mut note_find : String
  mut note_find_offsets : Array[Int32]
  mut note_find_index : Int32
  mut note_scroll_request : @core.ScrollRequest?
  mut note_scroll_id : Int32
  mut status : String
  mut status_error : Bool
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
  /// Transient distraction-free view. Not persisted: leaving the desktop
  /// session always returns to the workspace layout saved on disk.
  mut focus_mode : Bool
}

///|
pub fn AppModel::new(root : String, queue : @aqueue.Queue[Job]) -> AppModel {
  {
    root,
    store: @workbench.DocumentStore::new(),
    layout: @workbench.LayoutState::default().clamp(),
    index: @index.SearchIndex::new(),
    tree_rows: [],
    tree_children: Map([]),
    expanded: [],
    tree_error: "",
    search_query: "",
    search_results: [],
    recent_paths: [],
    palette_open: false,
    palette_mode: PaletteMode::Files,
    palette_query: "",
    palette_index: 0,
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
    note_source_mode: false,
    code_query: "",
    code_scroll: 0.0,
    code_sel_start: -1,
    code_sel_end: -1,
    note_sel_start: -1,
    note_sel_end: -1,
    ai_task: Ask,
    note_sessions: Map([]),
    histories: Map([]),
    note_find: "",
    note_find_offsets: [],
    note_find_index: 0,
    note_scroll_request: None,
    note_scroll_id: 0,
    status: "打开目录后即可开始阅读与记录。",
    status_error: false,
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
    focus_mode: false,
  }
}

///|
/// Layout and recent-file state are per workspace and stored in application
/// settings, never inside the workspace directory.
pub fn layout_settings_key(root : String) -> String {
  "mospace:layout:" + root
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
pub fn AppModel::set_status(
  self : AppModel,
  message : String,
  error : Bool,
) -> Unit {
  self.status = message
  self.status_error = error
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
      @domain.WorkspaceConfig::default(),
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
