///|
/// One of the arrangements the layout gallery can apply. The presets cover the
/// common shapes directly; any of them can still be split or resized afterwards
/// because they all produce the same pane tree.
#derive(Eq, Debug, ToJson)
pub(all) enum LayoutPreset {
  Single
  Columns
  Rows
  Grid
  TerminalRight
  TerminalBottom
}

///|
pub fn LayoutPreset::label(self : LayoutPreset) -> String {
  match self {
    Single => "单分区"
    Columns => "左右双栏"
    Rows => "上下双行"
    Grid => "四宫格"
    TerminalRight => "终端在右侧"
    TerminalBottom => "终端在底部"
  }
}

///|
pub fn LayoutPreset::description(self : LayoutPreset) -> String {
  match self {
    Single => "把所有标签合并到一个分区"
    Columns => "两个等宽分区，适合左右对照"
    Rows => "两个等高分区，适合上下对照"
    Grid => "2×2 四个分区，每格独立视图"
    TerminalRight => "保留文档布局，右侧新增整高终端"
    TerminalBottom => "保留文档布局，底部新增整宽终端"
  }
}

///|
/// Localized preset name for the palette and the applied-layout status line.
pub fn LayoutPreset::display_label(
  self : LayoutPreset,
  language : @domain.Language,
) -> String {
  match language {
    @domain.Zh => self.label()
    @domain.En =>
      match self {
        Single => "Single Pane"
        Columns => "Two Columns"
        Rows => "Two Rows"
        Grid => "Four Grid"
        TerminalRight => "Terminal Right"
        TerminalBottom => "Terminal Bottom"
      }
  }
}

///|
/// Localized one-line explanation shown under the preset name.
pub fn LayoutPreset::display_description(
  self : LayoutPreset,
  language : @domain.Language,
) -> String {
  match language {
    @domain.Zh => self.description()
    @domain.En =>
      match self {
        Single => "Merge every tab into one pane"
        Columns => "Two equal-width panes for side-by-side reading"
        Rows => "Two equal-height panes for stacked reading"
        Grid => "A 2×2 grid of four independent panes"
        TerminalRight =>
          "Keep the document layout and add a full-height terminal on the right"
        TerminalBottom =>
          "Keep the document layout and add a full-width terminal at the bottom"
      }
  }
}

///|
pub fn LayoutPreset::keywords(self : LayoutPreset) -> String {
  match self {
    Single => "单栏 合并 single focus"
    Columns => "左右 双栏 双列 分栏 columns"
    Rows => "上下 双行 双列 rows"
    Grid => "四格 2x2 grid matrix 宫格"
    TerminalRight => "终端 右 侧栏 terminal right"
    TerminalBottom => "终端 下 底部 terminal bottom"
  }
}

///|
pub fn LayoutPreset::all() -> Array[LayoutPreset] {
  [Single, Columns, Rows, Grid, TerminalRight, TerminalBottom]
}

///|
fn even_ratios(count : Int32) -> Array[Double] {
  let ratios : Array[Double] = []
  let each = 1.0 / count.max(1).to_double()
  for _ in 0..<count.max(1) {
    ratios.push(each)
  }
  ratios
}

///|
fn columns_tree() -> PaneTree {
  PaneTree::from_groups(2, [0.5, 0.5])
}

///|
fn rows_tree() -> PaneTree {
  let nodes : Array[PaneNode] = [
    Leaf({ kind: Document(0), }),
    Leaf({ kind: Document(1), }),
  ]
  let root = nodes.length()
  nodes.push(
    Split(Column, [{ node: 0, ratio: 0.5, }, { node: 1, ratio: 0.5, }]),
  )
  { nodes, root, }
}

///|
fn grid_tree() -> PaneTree {
  let nodes : Array[PaneNode] = [
    Leaf({ kind: Document(0), }),
    Leaf({ kind: Document(1), }),
    Leaf({ kind: Document(2), }),
    Leaf({ kind: Document(3), }),
  ]
  let top = nodes.length()
  nodes.push(Split(Row, [{ node: 0, ratio: 0.5, }, { node: 1, ratio: 0.5, }]))
  let bottom = nodes.length()
  nodes.push(Split(Row, [{ node: 2, ratio: 0.5, }, { node: 3, ratio: 0.5, }]))
  let root = nodes.length()
  nodes.push(
    Split(Column, [{ node: top, ratio: 0.5, }, { node: bottom, ratio: 0.5, }]),
  )
  { nodes, root, }
}

///|
/// Copy the first `target` groups and fold any extra tabs into the last kept
/// group. Missing groups are created by cloning the active tab, matching what
/// a manual split does. Every tab keeps its own view and pin state.
fn LayoutState::fit_preset_groups(
  self : LayoutState,
  target : Int32,
) -> Array[EditorGroupState] {
  let actual = target.max(1).min(MAX_GROUPS)
  let count = self.groups.length()
  let groups : Array[EditorGroupState] = []
  for index in 0..<count.min(actual) {
    let original = self.groups[index]
    let tabs : Array[Tab] = []
    for tab in original.tabs {
      tabs.push(tab)
    }
    groups.push({ tabs, active: original.active, })
  }
  if count > actual {
    let last = groups[actual - 1]
    for index in actual..<count {
      for tab in self.groups[index].tabs {
        last.open(tab.path, tab.view, tab.pinned)
      }
    }
  } else if count < actual {
    let source_index = self.active_group.max(0).min(count - 1)
    let template = self.groups[source_index].active_tab()
    while groups.length() < actual {
      let group = EditorGroupState::new()
      match template {
        Some(tab) => group.open(tab.path, tab.view, false)
        None => ()
      }
      groups.push(group)
    }
  }
  groups
}

///|
fn preset_tree(
  preset : LayoutPreset,
  groups : Array[EditorGroupState],
  wanted : String?,
) -> (Array[EditorGroupState], Int32, PaneTree) {
  let mut active = groups.length() - 1
  match wanted {
    Some(path) => {
      let mut found = false
      let preferred = active.max(0)
      if preferred < groups.length() && groups[preferred].find(path) >= 0 {
        groups[preferred].active = groups[preferred].find(path)
        active = preferred
        found = true
      }
      if !found {
        for index, group in groups {
          let tab_index = group.find(path)
          if tab_index >= 0 {
            group.active = tab_index
            active = index
            break
          }
        }
      }
    }
    None => ()
  }
  let panes = match preset {
    Single => PaneTree::single(Document(0))
    Columns => columns_tree()
    Rows => rows_tree()
    Grid => grid_tree()
    _ => PaneTree::from_groups(groups.length(), [])
  }
  (groups, active.max(0).min(groups.length() - 1), panes)
}

///|
fn LayoutState::dock_preset_terminal(
  self : LayoutState,
  axis : PaneAxis,
) -> LayoutState {
  let panes = self.panes.copy()
  while true {
    match panes.find_terminal() {
      Some(id) => ignore(panes.remove_leaf(id))
      None => break
    }
  }
  if panes.leaf_count() >= MAX_PANES {
    return self
  }
  let share = if axis is Row { 0.3 } else { 0.28 }
  match panes.wrap_root(axis, Terminal, share, false) {
    Some(_) => {
      let active_group = self.active_group.max(0).min(self.groups.length() - 1)
      let active_pane = match panes.find_document(active_group) {
        Some(id) => id
        None => panes.first_document().unwrap_or(panes.root)
      }
      { ..self, panes, active_pane, }
    }
    None => self
  }
}

///|
/// Replace the arrangement with one of the gallery presets. Document groups
/// (and their tabs) are preserved; terminal presets keep the current document
/// geometry and dock a full-height/full-width shell beside it. Applying a
/// preset never opens or restarts a PTY: that stays an app-layer concern.
pub fn LayoutState::apply_preset(
  self : LayoutState,
  preset : LayoutPreset,
) -> LayoutState {
  if self.groups.length() == 0 {
    return self
  }
  match preset {
    TerminalRight => self.dock_preset_terminal(Row)
    TerminalBottom => self.dock_preset_terminal(Column)
    _ => {
      let count = self.groups.length()
      let source_index = self.active_group.max(0).min(count - 1)
      let wanted = match self.groups[source_index].active_tab() {
        Some(tab) => Some(tab.path)
        None => None
      }
      let target = match preset {
        Single => 1
        Columns | Rows => 2
        Grid => 4
        _ => count
      }
      let groups = self.fit_preset_groups(target)
      let (groups, active, panes) = preset_tree(preset, groups, wanted)
      let active_pane = match panes.find_document(active) {
        Some(id) => id
        None => panes.first_document().unwrap_or(panes.root)
      }
      {
        ..self,
        groups,
        active_group: active,
        panes,
        active_pane,
        split_ratios: even_ratios(groups.length()),
      }
    }
  }
}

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
/// Reorder a tab inside one editor group.
pub fn LayoutState::move_tab(
  self : LayoutState,
  group_index : Int32,
  path : String,
  to : Int32,
) -> Bool {
  if group_index < 0 || group_index >= self.groups.length() {
    return false
  }
  self.groups[group_index].move_tab(path, to)
}

///|
/// Move a tab from one editor group into another. The target pane is focused
/// and its group becomes active; the source group may be left empty, which is
/// the same state a manually split empty pane shows.
pub fn LayoutState::move_tab_to_group(
  self : LayoutState,
  from_group : Int32,
  path : String,
  to_group : Int32,
) -> LayoutState? {
  if from_group == to_group ||
    from_group < 0 ||
    to_group < 0 ||
    from_group >= self.groups.length() ||
    to_group >= self.groups.length() {
    return None
  }
  let tab = match self.groups[from_group].take(path) {
    Some(tab) => tab
    None => return None
  }
  self.groups[to_group].open(tab.path, tab.view, tab.pinned)
  match self.panes.find_document(to_group) {
    Some(pane) => Some(self.focus_pane(pane))
    None => Some({ ..self, active_group: to_group, })
  }
}

///|
/// Split the pane that shows `target_group` along `direction` and put the
/// dragged tab into the fresh group. The tab is removed from `source_group`
/// first; a refused split restores it, so a drag never loses a tab.
pub fn LayoutState::split_tab_out(
  self : LayoutState,
  source_group : Int32,
  path : String,
  target_group : Int32,
  target_pane : Int32,
  direction : SplitDirection,
) -> LayoutState? {
  if source_group < 0 ||
    source_group >= self.groups.length() ||
    target_group < 0 ||
    target_group >= self.groups.length() ||
    self.groups.length() >= MAX_GROUPS ||
    self.panes.leaf_count() >= MAX_PANES ||
    !self.panes.valid_leaf(target_pane) {
    return None
  }
  let tab = match self.groups[source_group].take(path) {
    Some(tab) => tab
    None => return None
  }
  let group = EditorGroupState::new()
  group.open(tab.path, tab.view, tab.pinned)
  let groups : Array[EditorGroupState] = []
  for index, existing in self.groups {
    groups.push(existing)
    if index == target_group {
      groups.push(group)
    }
  }
  // Group indexes are also document indexes in the pane tree: inserting after
  // the target shifts every later document leaf by one.
  self.panes.shift_documents(target_group, 1)
  let fresh = match
    self.panes.split_leaf(
      target_pane,
      direction_axis(direction),
      Document(target_group + 1),
      0.5,
      direction_new_first(direction),
    ) {
    Some(id) => id
    None => {
      // The tree refused the split after the tab was taken; put it back.
      self.groups[source_group].open(tab.path, tab.view, tab.pinned)
      self.panes.shift_documents(target_group, -1)
      return None
    }
  }
  let next = {
    ..self,
    groups,
    active_group: target_group + 1,
    active_pane: fresh,
  }
  Some({ ..next, split_ratios: next.pane_shares(), })
}

///|
/// Splitting a terminal docks another terminal pane beside it. Each terminal
/// pane owns its own shell session (see `TerminalPaneState`), so the new pane
/// starts independent rather than mirroring the source transcript.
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
/// document downward into a 34% strip, close to a VS Code panel with enough
/// rows for a prompt, command output and the next prompt at once; repeated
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
      match self.panes.split_leaf(target, Column, Terminal, 0.34, false) {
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
/// Move focus to the next (`+1`) or previous (`-1`) pane in visual order,
/// wrapping at both ends. A terminal pane participates in the cycle exactly
/// like a document pane.
pub fn LayoutState::focus_step(
  self : LayoutState,
  delta : Int32,
) -> LayoutState {
  let order = self.panes.leaf_order()
  if order.length() == 0 {
    return self
  }
  let current = match self.effective_active_pane() {
    Some(id) => id
    None => order[0]
  }
  let mut index = 0
  for cursor, id in order {
    if id == current {
      index = cursor
    }
  }
  let raw = if delta < 0 { index - 1 } else { index + 1 }
  let next = if raw < 0 {
    order.length() - 1
  } else if raw >= order.length() {
    0
  } else {
    raw
  }
  self.focus_pane(order[next])
}

///|
/// Give one split's children equal shares. Double-clicking its seam calls this.
pub fn LayoutState::equalize_split(
  self : LayoutState,
  node_id : Int32,
) -> LayoutState {
  ignore(self.panes.equalize_split(node_id))
  self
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
