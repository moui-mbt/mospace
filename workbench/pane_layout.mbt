///|
fn direction_axis(direction : SplitDirection) -> PaneAxis {
  match direction {
    Left | Right => Row
    Up | Down => Column
  }
}

///|
fn direction_new_first(direction : SplitDirection) -> Bool {
  match direction {
    Left | Up => true
    Right | Down => false
  }
}

///|
/// The leaf that currently owns keyboard focus. A stale id from a closed pane
/// falls back to the active document group rather than rendering nothing.
fn LayoutState::effective_active_pane(self : LayoutState) -> Int32? {
  if self.panes.valid_leaf(self.active_pane) {
    return Some(self.active_pane)
  }
  match self.panes.find_document(self.active_group) {
    Some(id) => Some(id)
    None => self.panes.first_document()
  }
}

///|
/// Create a new editor group next to the active one, copying its active tab so
/// the split starts from the document the reader was looking at. The pane is
/// placed on the requested side of the active leaf; the group array order and
/// active index follow the existing tab semantics.
pub fn LayoutState::split_direction(
  self : LayoutState,
  direction : SplitDirection,
) -> LayoutState {
  match self.effective_active_pane() {
    Some(active_id) =>
      match self.panes.leaf_kind(active_id) {
        Some(Document(source_index)) =>
          self.split_document(active_id, source_index, direction)
        Some(Terminal) => self.split_terminal(active_id, direction)
        None => self
      }
    None => self
  }
}

///|
fn LayoutState::split_document(
  self : LayoutState,
  active_id : Int32,
  source_index : Int32,
  direction : SplitDirection,
) -> LayoutState {
  let count = self.groups.length()
  if count >= MAX_GROUPS || self.panes.leaf_count() >= MAX_PANES {
    return self
  }
  let source = self.groups[source_index]
  let group = EditorGroupState::new()
  match source.active_tab() {
    Some(tab) => group.open(tab.path, tab.view, false)
    None => ()
  }
  let groups : Array[EditorGroupState] = []
  for index, existing in self.groups {
    groups.push(existing)
    if index == source_index {
      groups.push(group)
    }
  }
  // Document indexes are group indexes. Inserting at source + 1 shifts every
  // later document leaf, including leaves in unrelated branches of the tree.
  self.panes.shift_documents(source_index, 1)
  let fresh = match
    self.panes.split_leaf(
      active_id,
      direction_axis(direction),
      Document(source_index + 1),
      0.5,
      direction_new_first(direction),
    ) {
    Some(id) => id
    None => return self
  }
  let next = {
    ..self,
    groups,
    active_group: source_index + 1,
    active_pane: fresh,
  }
  { ..next, split_ratios: next.pane_shares(), }
}

///|
/// Splitting a terminal docks another terminal view beside it. Both panes show
/// the same PTY transcript, which is the useful "one shell, two windows"
/// behaviour; the session remains a single owned process.
fn LayoutState::split_terminal(
  self : LayoutState,
  active_id : Int32,
  direction : SplitDirection,
) -> LayoutState {
  if self.panes.leaf_count() >= MAX_PANES {
    return self
  }
  match
    self.panes.split_leaf(
      active_id,
      direction_axis(direction),
      Terminal,
      0.5,
      direction_new_first(direction),
    ) {
    Some(fresh) => { ..self, active_pane: fresh, }
    None => self
  }
}

///|
pub fn LayoutState::focus_pane(
  self : LayoutState,
  pane_id : Int32,
) -> LayoutState {
  if !self.panes.valid_leaf(pane_id) {
    return self
  }
  match self.panes.leaf_kind(pane_id) {
    Some(Document(index)) =>
      { ..self, active_pane: pane_id, active_group: index, }
    Some(Terminal) => { ..self, active_pane: pane_id, }
    None => self
  }
}

///|
pub fn LayoutState::active_pane_kind(self : LayoutState) -> PaneKind? {
  match self.effective_active_pane() {
    Some(id) => self.panes.leaf_kind(id)
    None => None
  }
}

///|
pub fn LayoutState::has_terminal(self : LayoutState) -> Bool {
  self.panes.has_terminal()
}

///|
pub fn LayoutState::terminal_pane(self : LayoutState) -> Int32? {
  self.panes.find_terminal()
}

///|
/// Show the terminal as a docked pane. The first terminal splits the active
/// document downward into a 28% strip, close to a VS Code panel; repeated
/// toggles focus the existing pane instead of stacking duplicates.
pub fn LayoutState::open_terminal(self : LayoutState) -> LayoutState {
  match self.panes.find_terminal() {
    Some(id) => self.focus_pane(id)
    None => {
      if self.panes.leaf_count() >= MAX_PANES {
        return self
      }
      let target = match self.effective_active_pane() {
        Some(id) => id
        None => return self
      }
      match self.panes.split_leaf(target, Column, Terminal, 0.28, false) {
        Some(id) => { ..self, active_pane: id, }
        None => self
      }
    }
  }
}

///|
/// Hide every terminal leaf, leaving document panes untouched. If the focused
/// pane was a terminal, focus returns to the active document group.
pub fn LayoutState::close_terminal(self : LayoutState) -> LayoutState {
  let mut closed = false
  while true {
    match self.panes.find_terminal() {
      Some(id) => {
        ignore(self.panes.remove_leaf(id))
        closed = true
      }
      None => break
    }
  }
  if !closed {
    return self
  }
  let active = if self.panes.valid_leaf(self.active_pane) {
    self.active_pane
  } else {
    match self.panes.find_document(self.active_group) {
      Some(id) => id
      None => self.panes.first_document().unwrap_or(self.panes.root)
    }
  }
  { ..self, active_pane: active, }
}

///|
pub fn LayoutState::toggle_terminal(self : LayoutState) -> LayoutState {
  if self.has_terminal() {
    self.close_terminal()
  } else {
    self.open_terminal()
  }
}

///|
/// Close the focused pane. A terminal pane simply disappears; a document pane
/// merges into its neighbor so no open tab is lost.
pub fn LayoutState::close_active_pane(self : LayoutState) -> LayoutState {
  match self.effective_active_pane() {
    Some(id) =>
      match self.panes.leaf_kind(id) {
        Some(Terminal) => self.close_terminal()
        Some(Document(index)) => {
          let next = { ..self, active_group: index, active_pane: id, }
          next.close_split()
        }
        None => self
      }
    None => self
  }
}

///|
/// Resize the seam after child `seam` of one split. `share` is the new
/// normalized share of the near child within the split.
pub fn LayoutState::resize_pane(
  self : LayoutState,
  node_id : Int32,
  seam : Int32,
  share : Double,
) -> LayoutState {
  self.panes.resize_seam(node_id, seam, share)
  self
}

///|
/// Close the active document column, merging its tabs into the column on its
/// left (or the right when the first column closes). Its leaf is removed from
/// the pane tree and a sibling document pane takes focus, so a terminal docked
/// nearby is never accidentally closed.
pub fn LayoutState::close_split(self : LayoutState) -> LayoutState {
  let count = self.groups.length()
  if count < 2 {
    return self
  }
  let index = self.active_group.max(0).min(count - 1)
  let target_index = if index == 0 { 1 } else { index - 1 }
  let target = self.groups[target_index]
  let active_path = match target.active_tab() {
    Some(tab) => Some(tab.path)
    None => None
  }
  for tab in self.groups[index].tabs {
    target.open(tab.path, tab.view, tab.pinned)
  }
  match active_path {
    Some(path) =>
      match target.find(path) {
        found if found >= 0 => target.active = found
        _ => ()
      }
    None => ()
  }
  // Remove the closing group's pane before folding indexes, so the leaf is
  // still addressable by its old document index.
  match self.panes.find_document(index) {
    Some(leaf) => ignore(self.panes.remove_leaf(leaf))
    None => ()
  }
  let groups : Array[EditorGroupState] = []
  for cursor in 0..<count {
    if cursor != index {
      groups.push(self.groups[cursor])
    }
  }
  self.panes.shift_documents(index, -1)
  let new_active = if index == 0 { 0 } else { index - 1 }
  let active_pane = match self.panes.find_document(new_active) {
    Some(id) => id
    None =>
      match self.panes.first_document() {
        Some(id) => id
        None => self.panes.root
      }
  }
  let next = { ..self, groups, active_group: new_active, active_pane, }
  { ..next, split_ratios: next.pane_shares(), }
}
