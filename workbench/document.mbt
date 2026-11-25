///|
/// The presentation a tab uses for a document. The source text is shared; the
/// view only decides rendering and available commands.
#derive(Eq, Debug, ToJson)
pub(all) enum DocumentView {
  NoteEdit
  NoteRead
  CodeView
  CodeEdit
  ImageView
  Unsupported
}

///|
pub fn DocumentView::label(self : DocumentView) -> String {
  match self {
    NoteEdit => "note-edit"
    NoteRead => "note-read"
    CodeView => "code-view"
    CodeEdit => "code-edit"
    ImageView => "image-view"
    Unsupported => "unsupported"
  }
}

///|
/// One open document in the workbench. There is exactly one instance per
/// resource path; tabs and split groups reference this entry instead of
/// keeping independent buffers, which prevents two panes from overwriting
/// each other.
#derive(Eq, Debug, ToJson)
pub(all) struct OpenDocument {
  path : String
  title : String
  kind : @domain.ResourceKind
  saved : String
  draft : String
  revision : @domain.Revision
  view : DocumentView
  pinned : Bool
  /// Set for bounded previews of oversized files. Editing and saving are
  /// refused until the document is reopened through a normal sized load.
  read_only : Bool
}

///|
pub fn OpenDocument::is_dirty(self : OpenDocument) -> Bool {
  self.saved != self.draft
}

///|
pub fn OpenDocument::with_draft(
  self : OpenDocument,
  draft : String,
) -> OpenDocument {
  { ..self, draft, }
}

///|
pub fn OpenDocument::saved_as(
  self : OpenDocument,
  text : String,
  revision : @domain.Revision,
) -> OpenDocument {
  { ..self, saved: text, draft: text, revision, }
}

///|
#derive(Eq, Debug, ToJson)
pub(all) struct DocumentStore {
  docs : Array[OpenDocument]
}

///|
pub fn DocumentStore::new() -> DocumentStore {
  { docs: [], }
}

///|
pub fn DocumentStore::find(self : DocumentStore, path : String) -> Int32 {
  let mut found = -1
  for i, doc in self.docs {
    if doc.path == path {
      found = i
    }
  }
  found
}

///|
pub fn DocumentStore::get(self : DocumentStore, path : String) -> OpenDocument? {
  let index = self.find(path)
  if index < 0 {
    None
  } else {
    Some(self.docs[index])
  }
}

///|
pub fn DocumentStore::is_open(self : DocumentStore, path : String) -> Bool {
  self.find(path) >= 0
}

///|
/// Open a document or return the existing instance. Re-opening never resets a
/// dirty draft; callers that intentionally reload from disk must close first
/// or use `replace_saved`.
pub fn DocumentStore::open(
  self : DocumentStore,
  path : String,
  text : String,
  revision : @domain.Revision,
  view : DocumentView,
) -> OpenDocument {
  let index = self.find(path)
  if index >= 0 {
    return self.docs[index]
  }
  let title = @domain.file_name(path) catch { _ => path }
  let kind = @domain.classify_path(path)
  let doc = {
    path,
    title,
    kind,
    saved: text,
    draft: text,
    revision,
    view,
    pinned: false,
    read_only: false,
  }
  self.docs.push(doc)
  doc
}

///|
pub fn DocumentStore::set_draft(
  self : DocumentStore,
  path : String,
  draft : String,
) -> Bool {
  let index = self.find(path)
  if index < 0 {
    return false
  }
  self.docs[index] = self.docs[index].with_draft(draft)
  true
}

///|
pub fn DocumentStore::mark_saved(
  self : DocumentStore,
  path : String,
  revision : @domain.Revision,
) -> Bool {
  let index = self.find(path)
  if index < 0 {
    return false
  }
  let doc = self.docs[index]
  self.docs[index] = doc.saved_as(doc.draft, revision)
  true
}

///|
pub fn DocumentStore::replace_saved(
  self : DocumentStore,
  path : String,
  text : String,
  revision : @domain.Revision,
) -> Bool {
  let index = self.find(path)
  if index < 0 {
    return false
  }
  let doc = self.docs[index]
  self.docs[index] = { ..doc, saved: text, draft: text, revision, }
  true
}

///|
pub fn DocumentStore::set_view(
  self : DocumentStore,
  path : String,
  view : DocumentView,
) -> Bool {
  let index = self.find(path)
  if index < 0 {
    return false
  }
  self.docs[index] = { ..self.docs[index], view, }
  true
}

///|
pub fn DocumentStore::set_read_only(
  self : DocumentStore,
  path : String,
  read_only : Bool,
) -> Bool {
  let index = self.find(path)
  if index < 0 {
    return false
  }
  self.docs[index] = { ..self.docs[index], read_only, }
  true
}

///|
#derive(Eq, Debug, ToJson)
pub(all) enum CloseResult {
  Closed
  RefusedDirty
  NotFound
}

///|
pub fn DocumentStore::close(
  self : DocumentStore,
  path : String,
  force : Bool,
) -> CloseResult {
  let index = self.find(path)
  if index < 0 {
    return NotFound
  }
  if self.docs[index].is_dirty() && !force {
    return RefusedDirty
  }
  ignore(self.docs.remove(index))
  Closed
}

///|
/// Rename a document identity without changing its draft. Used by the file
/// transaction after the file itself has moved.
pub fn DocumentStore::rename(
  self : DocumentStore,
  from : String,
  to : String,
) -> Bool {
  let index = self.find(from)
  if index < 0 {
    return false
  }
  let title = @domain.file_name(to) catch { _ => to }
  let doc = self.docs[index]
  self.docs[index] = { ..doc, path: to, title, }
  true
}

///|
pub fn DocumentStore::dirty_paths(self : DocumentStore) -> Array[String] {
  let paths : Array[String] = []
  for doc in self.docs {
    if doc.is_dirty() {
      paths.push(doc.path)
    }
  }
  paths
}

///|
/// A tab is always a projection of an open document. `view` can differ from
/// the document's preferred view when the same note is open in read mode in
/// one group and edit mode in another.
#derive(Eq, Debug, ToJson)
pub(all) struct Tab {
  path : String
  view : DocumentView
  pinned : Bool
}

///|
#derive(Eq, Debug, ToJson)
pub(all) struct EditorGroupState {
  tabs : Array[Tab]
  mut active : Int32
}

///|
pub fn EditorGroupState::new() -> EditorGroupState {
  { tabs: [], active: -1, }
}

///|
pub fn EditorGroupState::active_tab(self : EditorGroupState) -> Tab? {
  if self.active < 0 || self.active >= self.tabs.length() {
    None
  } else {
    Some(self.tabs[self.active])
  }
}

///|
pub fn EditorGroupState::find(self : EditorGroupState, path : String) -> Int32 {
  let mut found = -1
  for i, tab in self.tabs {
    if tab.path == path {
      found = i
    }
  }
  found
}

///|
/// Change one tab's presentation without reordering tabs or touching content.
/// Returns true when the view actually changed.
pub fn EditorGroupState::set_view(
  self : EditorGroupState,
  path : String,
  view : DocumentView,
) -> Bool {
  let index = self.find(path)
  if index < 0 {
    return false
  }
  let tab = self.tabs[index]
  if tab.view == view {
    return false
  }
  self.tabs[index] = { ..tab, view, }
  true
}

///|
/// Open or focus a tab. A pinned tab keeps its position and view. A note in
/// reading mode also keeps its view when reopened, so clicking a file in the
/// sidebar never silently drops the user out of the reading surface; leaving
/// reading mode stays an explicit toggle handled by the application layer.
/// The same rule applies to a code tab in edit mode: re-clicking the file must
/// not turn the editable surface back into a preview.
pub fn EditorGroupState::open(
  self : EditorGroupState,
  path : String,
  view : DocumentView,
  pinned : Bool,
) -> Unit {
  let index = self.find(path)
  if index >= 0 {
    let existing = self.tabs[index]
    self.tabs[index] = {
      ..existing,
      view: if existing.pinned ||
        (existing.view is NoteRead && view is NoteEdit) ||
        (existing.view is CodeEdit && view is CodeView) {
        existing.view
      } else {
        view
      },
      pinned: existing.pinned || pinned,
    }
    self.active = index
    return
  }
  self.tabs.push({ path, view, pinned, })
  self.active = self.tabs.length() - 1
}

///|
pub fn EditorGroupState::close(self : EditorGroupState, path : String) -> Bool {
  let index = self.find(path)
  if index < 0 {
    return false
  }
  ignore(self.tabs.remove(index))
  if self.tabs.length() == 0 {
    self.active = -1
  } else if self.active >= self.tabs.length() {
    self.active = self.tabs.length() - 1
  } else if index < self.active {
    self.active = self.active - 1
  }
  true
}

///|
/// Remove one tab and hand it back so it can be moved into another group.
/// The active index shifts the same way it does on close.
pub fn EditorGroupState::take(self : EditorGroupState, path : String) -> Tab? {
  let index = self.find(path)
  if index < 0 {
    return None
  }
  let tab = self.tabs.remove(index)
  if self.tabs.length() == 0 {
    self.active = -1
  } else if self.active >= self.tabs.length() {
    self.active = self.tabs.length() - 1
  } else if index < self.active {
    self.active = self.active - 1
  }
  Some(tab)
}

///|
/// Reorder a tab inside its group. Dropping past the end appends it, and the
/// moved tab becomes active so the drag always lands on a visible result.
pub fn EditorGroupState::move_tab(
  self : EditorGroupState,
  path : String,
  to : Int32,
) -> Bool {
  let index = self.find(path)
  if index < 0 {
    return false
  }
  let tab = self.tabs.remove(index)
  let target = to.max(0).min(self.tabs.length())
  self.tabs.insert(target, tab)
  self.active = target
  true
}

///|
/// A stable, compact description of the layout that can be restored after a
/// restart. It never contains document content.
#derive(Eq, Debug, ToJson)
pub(all) struct LayoutState {
  left_width : Double
  right_width : Double
  /// Relative width of every editor column, one entry per group. Entries are
  /// normalized to sum to 1 when read through `pane_shares`.
  split_ratios : Array[Double]
  mut show_left : Bool
  mut show_right : Bool
  groups : Array[EditorGroupState]
  active_group : Int32
  /// The pane arrangement that renders the document groups and any docked
  /// terminal. Group indexes stay the public handle for tabs; panes only say
  /// where each group sits and how the seams divide space.
  panes : PaneTree
  active_pane : Int32
}

///|
/// The most editor columns the workspace will show. Past four columns every
/// pane drops below a useful reading width on a laptop display.
pub const MAX_GROUPS : Int32 = 4

///|
/// Lower bound of one column's share of the editor width. Wider windows get
/// narrower floors at higher column counts, so three or four columns stay
/// reachable instead of freezing at the two-column minimum.
fn min_pane_share(count : Int32) -> Double {
  (0.6 / count.max(1).to_double()).max(0.12)
}

///|
pub fn LayoutState::default() -> LayoutState {
  {
    left_width: 240.0,
    right_width: 300.0,
    split_ratios: [1.0],
    show_left: true,
    show_right: true,
    groups: [EditorGroupState::new()],
    active_group: 0,
    panes: PaneTree::single(Document(0)),
    active_pane: 0,
  }
}

///|
fn clamp(value : Double, low : Double, high : Double) -> Double {
  if value < low {
    low
  } else if value > high {
    high
  } else {
    value
  }
}

///|
/// The pane shares actually used for layout: one normalized entry per group,
/// with missing entries filled evenly and the per-column floor respected.
pub fn LayoutState::pane_shares(self : LayoutState) -> Array[Double] {
  let count = self.groups.length().max(1)
  let floor = min_pane_share(count)
  let even = 1.0 / count.to_double()
  let source = match self.panes.row_document_ratios() {
    Some(ratios) => ratios
    None => self.split_ratios
  }
  let shares : Array[Double] = []
  for index in 0..<count {
    let value = if index < source.length() { source[index] } else { even }
    shares.push(value.max(floor))
  }
  let mut total = 0.0
  for share in shares {
    total = total + share
  }
  let normalized : Array[Double] = []
  if total <= 0.0 {
    for _ in 0..<count {
      normalized.push(even)
    }
  } else {
    for share in shares {
      normalized.push(share / total)
    }
  }
  normalized
}

///|
pub fn LayoutState::clamp(self : LayoutState) -> LayoutState {
  let groups : Array[EditorGroupState] = if self.groups.length() == 0 {
    [EditorGroupState::new()]
  } else if self.groups.length() > MAX_GROUPS {
    self.groups[:MAX_GROUPS].to_owned()
  } else {
    self.groups
  }
  let active = self.active_group.max(0).min(groups.length() - 1)
  // A loaded layout can reference a group that no longer exists or carry a
  // stale terminal pane. Rebuild from the group list only when the tree no
  // longer describes exactly those groups; otherwise keep its arrangement.
  let panes = if self.panes.documents_valid(groups.length()) {
    // A loaded v2 layout still carries per-column shares. Apply them to the
    // migrated simple row before `split_ratios` is normalized below.
    ignore(self.panes.apply_row_ratios(self.split_ratios))
    self.panes
  } else {
    PaneTree::from_groups(groups.length(), self.split_ratios)
  }
  panes.normalize_all()
  let active_pane = if panes.valid_leaf(self.active_pane) {
    self.active_pane
  } else {
    match panes.find_document(active) {
      Some(id) => id
      None => panes.first_document().unwrap_or(panes.root)
    }
  }
  let staged = { ..self, groups, active_group: active, panes, active_pane, }
  {
    ..staged,
    left_width: clamp(self.left_width, 180.0, 480.0),
    right_width: clamp(self.right_width, 220.0, 560.0),
    split_ratios: staged.pane_shares(),
  }
}

///|
/// Switch the active tab's presentation. Reading mode is a pane state, so a
/// split group keeps its own view; returns true when a tab actually changed.
pub fn LayoutState::set_active_view(
  self : LayoutState,
  view : DocumentView,
) -> Bool {
  if self.groups.length() == 0 {
    return false
  }
  let index = self.active_group.max(0).min(self.groups.length() - 1)
  let group = self.groups[index]
  match group.active_tab() {
    Some(tab) => group.set_view(tab.path, view)
    None => false
  }
}

///|
/// Split the active pane to the right, copying its document into a new group.
/// Directional variants live in `pane_layout.mbt`; this keeps the original
/// command and its shortcuts working.
pub fn LayoutState::split(self : LayoutState) -> LayoutState {
  self.split_direction(Right)
}

///|
/// Resize one boundary: `share` is the new share of the column on the left of
/// the seam, taken from the pair's combined width so the rest of the row does
/// not move.
pub fn LayoutState::resize_split(
  self : LayoutState,
  index : Int32,
  share : Double,
) -> LayoutState {
  let shares = self.pane_shares()
  if shares.length() < 2 {
    return self
  }
  let boundary = index.max(0).min(shares.length() - 2)
  let pair = shares[boundary] + shares[boundary + 1]
  let floor = min_pane_share(shares.length())
  let limit = if pair - floor > floor { pair - floor } else { pair / 2.0 }
  let next = share.max(floor).min(limit)
  shares[boundary] = next
  shares[boundary + 1] = pair - next
  // Keep the pane tree in step when it is still the classic row of document
  // panes, so the renderer and the legacy seam agree on geometry.
  match self.panes.root_split() {
    Some((Row, children)) if children.length() >= 2 =>
      self.panes.resize_seam(self.panes.root, boundary, next)
    _ => ()
  }
  { ..self, split_ratios: shares, }
}

///|
/// Resize the left explorer column. Widths are clamped so the center editor
/// always retains usable space.
pub fn LayoutState::resize_left(
  self : LayoutState,
  width : Double,
) -> LayoutState {
  { ..self, left_width: width.max(220.0).min(420.0), }
}

///|
pub fn LayoutState::resize_right(
  self : LayoutState,
  width : Double,
) -> LayoutState {
  { ..self, right_width: width.max(280.0).min(560.0), }
}

///|
/// Focus one editor group without changing its tabs.
pub fn LayoutState::activate_group(
  self : LayoutState,
  index : Int32,
) -> LayoutState {
  if self.groups.length() == 0 {
    return self
  }
  let clamped = index.max(0).min(self.groups.length() - 1)
  let pane = match self.panes.find_document(clamped) {
    Some(id) => id
    None => self.active_pane
  }
  { ..self, active_group: clamped, active_pane: pane, }
}

///|
/// Remove a path from every group, for example after a confirmed close.
pub fn LayoutState::forget_path(
  self : LayoutState,
  path : String,
) -> LayoutState {
  for group in self.groups {
    ignore(group.close(path))
  }
  self
}

///|
/// Replace a path in tabs after a rename or move.
pub fn LayoutState::rename_path(
  self : LayoutState,
  from : String,
  to : String,
) -> LayoutState {
  for group in self.groups {
    for i, tab in group.tabs {
      if tab.path == from {
        group.tabs[i] = { ..tab, path: to, }
      }
    }
  }
  self
}
