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
  mut quick_open : String
  mut quick_results : Array[@index.SearchHit]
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
  mut layout_loaded : Bool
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
    quick_open: "",
    quick_results: [],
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
    layout_loaded: false,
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
