///|
/// What a leaf pane shows. Document panes point at one editor group, so the
/// group keeps owning tabs and documents; a terminal pane is a second kind of
/// view that can be docked anywhere in the same tree.
#derive(Eq, Debug, ToJson)
pub(all) enum PaneKind {
  Document(Int32)
  Terminal
}

///|
#derive(Eq, Debug, ToJson)
pub(all) struct PaneLeaf {
  kind : PaneKind
}

///|
/// Split direction. A row places children left to right; a column stacks them
/// top to bottom. Both axes can nest, so a pane can be split in any direction
/// regardless of how it was created.
#derive(Eq, Debug, ToJson)
pub(all) enum PaneAxis {
  Row
  Column
}

///|
#derive(Eq, Debug, ToJson)
pub(all) struct PaneChild {
  node : Int32
  ratio : Double
}

///|
#derive(Eq, Debug, ToJson)
pub(all) enum PaneNode {
  Leaf(PaneLeaf)
  Split(PaneAxis, Array[PaneChild])
}

///|
/// A small arena for pane nodes. Nodes are append-only: splitting a leaf adds a
/// fresh split and a fresh leaf, then rewrites the old leaf's parent reference.
/// That keeps node ids stable while the tree is rearranged, which is what drag
/// seams and persisted focus need.
#derive(Eq, Debug, ToJson)
pub(all) struct PaneTree {
  nodes : Array[PaneNode]
  mut root : Int32
}

///|
/// The most panes a workspace will show at once. This is a comfort limit, not a
/// technical one: more panes on a laptop drop below a usable text measure.
pub const MAX_PANES : Int32 = 8

///|
/// Lower bound of a sibling's share during a seam drag. It keeps both sides of
/// every split wide enough to show a tab strip and a few lines.
pub const MIN_PANE_RATIO : Double = 0.16

///|
/// Where a new pane is docked relative to the active one. Four directions make
/// both axes reachable from the same command surface.
#derive(Eq, Debug, ToJson)
pub(all) enum SplitDirection {
  Left
  Right
  Up
  Down
}

///|
/// The drop zone of a dragged pane over another pane. Edge zones split the
/// target along that edge; `Center` swaps the two panes instead of changing the
/// tree shape. The zones match what the drag preview draws.
#derive(Eq, Debug, ToJson)
pub(all) enum PaneDropZone {
  Left
  Right
  Up
  Down
  Center
}

///|
pub fn PaneTree::single(kind : PaneKind) -> PaneTree {
  { nodes: [Leaf({ kind, })], root: 0, }
}

///|
/// Build the classic side-by-side arrangement from a flat group list. Used for
/// the initial layout and as the migration path for older saved layouts.
pub fn PaneTree::from_groups(count : Int32, ratios : Array[Double]) -> PaneTree {
  let leaves : Array[PaneNode] = []
  let children : Array[PaneChild] = []
  let actual = count.max(1)
  for index in 0..<actual {
    let id = leaves.length()
    leaves.push(Leaf({ kind: Document(index), }))
    children.push({
      node: id,
      ratio: if index < ratios.length() {
        ratios[index].max(MIN_PANE_RATIO)
      } else {
        1.0 / actual.to_double()
      },
    })
  }
  if actual == 1 {
    { nodes: leaves, root: 0, }
  } else {
    leaves.push(Split(Row, children))
    { nodes: leaves, root: leaves.length() - 1, }
  }
}

///|
pub fn PaneTree::node(self : PaneTree, id : Int32) -> PaneNode? {
  if id < 0 || id >= self.nodes.length() {
    None
  } else {
    Some(self.nodes[id])
  }
}

///|
pub fn PaneTree::leaf_kind(self : PaneTree, id : Int32) -> PaneKind? {
  match self.node(id) {
    Some(Leaf(leaf)) => Some(leaf.kind)
    _ => None
  }
}

///|
pub fn PaneTree::leaf(self : PaneTree, id : Int32) -> Bool {
  match self.node(id) {
    Some(Leaf(_)) => true
    _ => false
  }
}

///|
fn PaneTree::append(self : PaneTree, node : PaneNode) -> Int32 {
  self.nodes.push(node)
  self.nodes.length() - 1
}

///|
/// Replace a child reference anywhere in the tree. The tree is a strict tree
/// (one parent per node), so the first match is the only match.
fn PaneTree::replace_reference(
  self : PaneTree,
  node_id : Int32,
  target : Int32,
  replacement : Int32,
) -> Bool {
  match self.node(node_id) {
    Some(Split(_, children)) => {
      let mut changed = false
      for index, child in children {
        if child.node == target {
          children[index] = { ..child, node: replacement, }
          changed = true
        } else if self.replace_reference(child.node, target, replacement) {
          changed = true
        }
      }
      changed
    }
    _ => false
  }
}

///|
/// Split one leaf into two children. `new_share` is the new pane's share of
/// the pair; `new_first` docks it before the existing leaf (left or top).
/// Returns the new leaf id, or `None` when `leaf_id` is not a leaf.
pub fn PaneTree::split_leaf(
  self : PaneTree,
  leaf_id : Int32,
  axis : PaneAxis,
  new_kind : PaneKind,
  new_share : Double,
  new_first : Bool,
) -> Int32? {
  if !self.leaf(leaf_id) {
    return None
  }
  let share = new_share.max(0.12).min(0.88)
  let fresh = self.append(Leaf({ kind: new_kind, }))
  let children : Array[PaneChild] = if new_first {
    [{ node: fresh, ratio: share, }, { node: leaf_id, ratio: 1.0 - share, }]
  } else {
    [{ node: leaf_id, ratio: 1.0 - share, }, { node: fresh, ratio: share, }]
  }
  let split_id = self.append(Split(axis, children))
  if self.root == leaf_id {
    self.root = split_id
  } else {
    ignore(self.replace_reference(self.root, leaf_id, split_id))
  }
  Some(fresh)
}

///|
fn PaneTree::first_leaf(self : PaneTree, node_id : Int32) -> Int32? {
  match self.node(node_id) {
    Some(Leaf(_)) => Some(node_id)
    Some(Split(_, children)) => {
      for child in children {
        match self.first_leaf(child.node) {
          Some(id) => return Some(id)
          None => ()
        }
      }
      None
    }
    None => None
  }
}

///|
/// Remove one leaf, collapsing a parent split that drops to a single child.
/// Returns a surviving leaf to focus, or `None` when the tree became empty.
pub fn PaneTree::remove_leaf(self : PaneTree, leaf_id : Int32) -> Int32? {
  if !self.leaf(leaf_id) {
    return None
  }
  if self.root == leaf_id {
    return None
  }
  match self.remove_child(self.root, leaf_id) {
    Some((survivor, _parent_id)) => Some(survivor)
    None => None
  }
}

///|
fn PaneTree::remove_child(
  self : PaneTree,
  node_id : Int32,
  target : Int32,
) -> (Int32, Int32)? {
  match self.node(node_id) {
    Some(Split(_, children)) => {
      let mut direct = -1
      for index, child in children {
        if child.node == target {
          direct = index
        }
      }
      if direct >= 0 {
        ignore(children.remove(direct))
        if children.length() == 1 {
          let survivor = children[0].node
          if self.root == node_id {
            self.root = survivor
          } else {
            ignore(self.replace_reference(self.root, node_id, survivor))
          }
          return Some((survivor, node_id))
        }
        let survivor = if children.length() == 0 {
          None
        } else {
          let pick = direct.min(children.length() - 1)
          Some(children[pick].node)
        }
        PaneTree::normalize_children(children)
        match survivor {
          Some(id) => return Some((self.first_leaf(id).unwrap_or(id), node_id))
          None => return None
        }
      }
      for child in children {
        match self.remove_child(child.node, target) {
          Some(result) => return Some(result)
          None => ()
        }
      }
      None
    }
    _ => None
  }
}

///|
fn PaneTree::normalize_children(children : Array[PaneChild]) -> Unit {
  let mut total = 0.0
  for child in children {
    total = total + child.ratio.max(0.01)
  }
  if total <= 0.0 {
    let even = 1.0 / children.length().to_double()
    for index, child in children {
      children[index] = { ..child, ratio: even, }
    }
  } else {
    for index, child in children {
      children[index] = { ..child, ratio: child.ratio.max(0.01) / total, }
    }
  }
}

///|
/// Whether the tree holds exactly one leaf for every document group in
/// `0..<count`, and no stale group index. Terminal leaves are allowed anywhere.
pub fn PaneTree::documents_valid(self : PaneTree, count : Int32) -> Bool {
  if count <= 0 {
    return false
  }
  let seen : Array[Bool] = []
  for _ in 0..<count {
    seen.push(false)
  }
  let mut valid = true
  self.check_documents(self.root, seen, count) &&
  ({
    for index in 0..<count {
      if !seen[index] {
        valid = false
      }
    }
    valid
  })
}

///|
fn PaneTree::check_documents(
  self : PaneTree,
  node_id : Int32,
  seen : Array[Bool],
  count : Int32,
) -> Bool {
  match self.node(node_id) {
    Some(Leaf(leaf)) =>
      match leaf.kind {
        Document(group) =>
          if group < 0 || group >= count || seen[group] {
            false
          } else {
            seen[group] = true
            true
          }
        Terminal => true
      }
    Some(Split(_, children)) => {
      let mut valid = true
      for child in children {
        if !self.check_documents(child.node, seen, count) {
          valid = false
        }
      }
      valid
    }
    None => false
  }
}

///|
/// Normalize every split's child ratios to sum to 1. Parsing arbitrary JSON
/// and older layouts can leave ratios in other units; making them consistent
/// once means drag deltas and render shares use the same scale.
pub fn PaneTree::normalize_all(self : PaneTree) -> Unit {
  self.normalize_node(self.root)
}

///|
fn PaneTree::normalize_node(self : PaneTree, node_id : Int32) -> Unit {
  match self.node(node_id) {
    Some(Split(_, children)) => {
      for child in children {
        self.normalize_node(child.node)
      }
      PaneTree::normalize_children(children)
    }
    _ => ()
  }
}

///|
/// Apply ratios to a simple row of document panes. Returns false when the tree
/// has a different shape, in which case the caller keeps its nested geometry.
pub fn PaneTree::apply_row_ratios(
  self : PaneTree,
  ratios : Array[Double],
) -> Bool {
  match self.node(self.root) {
    Some(Split(Row, children)) => {
      if ratios.length() != children.length() {
        return false
      }
      for index, child in children {
        match self.leaf_kind(child.node) {
          Some(Document(group)) if group == index => ()
          _ => return false
        }
      }
      for index, child in children {
        children[index] = { ..child, ratio: ratios[index].max(0.01), }
      }
      true
    }
    _ => false
  }
}

///|
/// The ratios of a simple row of document panes, one per group. `pane_shares`
/// uses this when the tree is still the classic side-by-side arrangement so
/// legacy seams and tests read the same geometry as the renderer.
pub fn PaneTree::row_document_ratios(self : PaneTree) -> Array[Double]? {
  match self.node(self.root) {
    Some(Split(Row, children)) => {
      let ratios : Array[Double] = []
      let mut matched = true
      for index, child in children {
        match self.leaf_kind(child.node) {
          Some(Document(group)) =>
            if group == index {
              ratios.push(child.ratio.max(0.01))
            } else {
              matched = false
            }
          _ => matched = false
        }
      }
      if matched && ratios.length() == children.length() {
        Some(normalize_ratios(ratios))
      } else {
        None
      }
    }
    _ => None
  }
}

///|
fn normalize_ratios(ratios : Array[Double]) -> Array[Double] {
  let result : Array[Double] = []
  let mut total = 0.0
  for ratio in ratios {
    total = total + ratio.max(0.01)
  }
  for ratio in ratios {
    result.push(if total > 0.0 { ratio.max(0.01) / total } else { 0.0 })
  }
  result
}

///|
/// All document group indices in visual order. Used to find a sensible focus
/// target after a close and to present status text in reading order.
pub fn PaneTree::document_order(self : PaneTree) -> Array[Int32] {
  let order : Array[Int32] = []
  self.collect_documents(self.root, order)
  order
}

///|
fn PaneTree::collect_documents(
  self : PaneTree,
  node_id : Int32,
  order : Array[Int32],
) -> Unit {
  match self.node(node_id) {
    Some(Leaf(leaf)) =>
      match leaf.kind {
        Document(index) => order.push(index)
        Terminal => ()
      }
    Some(Split(_, children)) =>
      for child in children {
        self.collect_documents(child.node, order)
      }
    None => ()
  }
}

///|
pub fn PaneTree::find_document(self : PaneTree, group_index : Int32) -> Int32? {
  self.find_leaf(self.root, Document(group_index))
}

///|
pub fn PaneTree::find_terminal(self : PaneTree) -> Int32? {
  self.find_leaf(self.root, Terminal)
}

///|
fn PaneTree::find_leaf(
  self : PaneTree,
  node_id : Int32,
  kind : PaneKind,
) -> Int32? {
  match self.node(node_id) {
    Some(Leaf(leaf)) => if leaf.kind == kind { Some(node_id) } else { None }
    Some(Split(_, children)) => {
      for child in children {
        match self.find_leaf(child.node, kind) {
          Some(id) => return Some(id)
          None => ()
        }
      }
      None
    }
    None => None
  }
}

///|
/// Number of visible leaves. The workspace stops adding panes at `MAX_PANES`.
pub fn PaneTree::leaf_count(self : PaneTree) -> Int32 {
  self.count_leaves(self.root)
}

///|
fn PaneTree::count_leaves(self : PaneTree, node_id : Int32) -> Int32 {
  match self.node(node_id) {
    Some(Leaf(_)) => 1
    Some(Split(_, children)) => {
      let mut total = 0
      for child in children {
        total = total + self.count_leaves(child.node)
      }
      total
    }
    None => 0
  }
}

///|
pub fn PaneTree::has_terminal(self : PaneTree) -> Bool {
  self.find_terminal() != None
}

///|
/// Shift document group indices after a group is inserted or removed. The
/// index at `pivot` is left alone; everything strictly after it moves.
pub fn PaneTree::shift_documents(
  self : PaneTree,
  pivot : Int32,
  delta : Int32,
) -> Unit {
  self.shift_node(self.root, pivot, delta)
}

///|
fn PaneTree::shift_node(
  self : PaneTree,
  node_id : Int32,
  pivot : Int32,
  delta : Int32,
) -> Unit {
  match self.node(node_id) {
    Some(Split(_, children)) =>
      for child in children {
        self.shift_node(child.node, pivot, delta)
      }
    Some(Leaf(leaf)) =>
      match leaf.kind {
        Document(index) =>
          if index > pivot {
            self.nodes[node_id] = Leaf({ kind: Document(index + delta), })
          }
        Terminal => ()
      }
    None => ()
  }
}

///|
/// A structural copy of the tree. Leaf and child records are immutable, so
/// only the node and children arrays need their own storage; pane ids stay
/// stable, which lets a preset rearrange a copy without touching the live
/// tree until it is ready to replace it.
pub fn PaneTree::copy(self : PaneTree) -> PaneTree {
  let nodes : Array[PaneNode] = []
  for node in self.nodes {
    match node {
      Leaf(leaf) => nodes.push(Leaf(leaf))
      Split(axis, children) => {
        let copied : Array[PaneChild] = []
        for child in children {
          copied.push(child)
        }
        nodes.push(Split(axis, copied))
      }
    }
  }
  { nodes, root: self.root, }
}

///|
/// Surround the whole tree with a new leaf on `axis`. Used by the terminal
/// presets: the document arrangement keeps its nested geometry and the
/// terminal becomes a full-height column or full-width strip beside it.
/// Returns the new leaf id.
pub fn PaneTree::wrap_root(
  self : PaneTree,
  axis : PaneAxis,
  new_kind : PaneKind,
  new_share : Double,
  new_first : Bool,
) -> Int32? {
  if self.nodes.length() == 0 {
    return None
  }
  let share = new_share.max(0.12).min(0.88)
  let old_root = self.root
  let fresh = self.append(Leaf({ kind: new_kind, }))
  let children : Array[PaneChild] = if new_first {
    [{ node: fresh, ratio: share, }, { node: old_root, ratio: 1.0 - share, }]
  } else {
    [{ node: old_root, ratio: 1.0 - share, }, { node: fresh, ratio: share, }]
  }
  let split_id = self.append(Split(axis, children))
  self.root = split_id
  Some(fresh)
}

///|
/// Move a leaf pane to an edge of another leaf, or swap the two panes when the
/// drop zone is `Center`. The moving node id is preserved, so focus, a shared
/// terminal session and document tabs all follow the pane instead of jumping to
/// a fresh node. Edge docking removes the leaf first: that collapses a parent
/// split which dropped to one child before the target is split again, so a pane
/// can be dragged out of a nested arrangement and re-docked anywhere.
pub fn PaneTree::dock_leaf(
  self : PaneTree,
  moving : Int32,
  target : Int32,
  zone : PaneDropZone,
) -> Bool {
  if moving == target ||
    !self.leaf(moving) ||
    !self.leaf(target) ||
    !self.contains_node(self.root, moving) ||
    !self.contains_node(self.root, target) {
    return false
  }
  if zone is Center {
    let moving_kind = match self.leaf_kind(moving) {
      Some(kind) => kind
      None => return false
    }
    let target_kind = match self.leaf_kind(target) {
      Some(kind) => kind
      None => return false
    }
    self.nodes[moving] = Leaf({ kind: target_kind, })
    self.nodes[target] = Leaf({ kind: moving_kind, })
    return true
  }
  // The only way to remove the root leaf is a single-pane tree, which has no
  // other pane to target. Guard before mutating so a failed drag is a no-op.
  if self.root == moving {
    return false
  }
  let (axis, new_first) = match zone {
    Left => (Row, true)
    Right => (Row, false)
    Up => (Column, true)
    Down => (Column, false)
    Center => (Row, false)
  }
  match self.remove_leaf(moving) {
    Some(_) => ()
    None => return false
  }
  // `remove_leaf` keeps the arena append-only; the moving node must no longer
  // be reachable before it can be spliced in under the target.
  if self.contains_node(self.root, moving) {
    return false
  }
  let share = 0.5
  let children : Array[PaneChild] = if new_first {
    [{ node: moving, ratio: share, }, { node: target, ratio: 1.0 - share, }]
  } else {
    [{ node: target, ratio: 1.0 - share, }, { node: moving, ratio: share, }]
  }
  let split_id = self.append(Split(axis, children))
  if self.root == target {
    self.root = split_id
    true
  } else {
    self.replace_reference(self.root, target, split_id)
  }
}

///|
/// Give every child of a split the same share. Double-clicking a seam is the
/// quick "reset this split" gesture; nested splits are untouched.
pub fn PaneTree::equalize_split(self : PaneTree, node_id : Int32) -> Bool {
  match self.node(node_id) {
    Some(Split(_, children)) => {
      if children.length() == 0 {
        return false
      }
      let even = 1.0 / children.length().to_double()
      for index, child in children {
        children[index] = { ..child, ratio: even, }
      }
      true
    }
    _ => false
  }
}

///|
/// Every leaf in visual order, terminals included. Focus cycling uses this so
/// a docked shell is reachable from the keyboard like any document pane.
pub fn PaneTree::leaf_order(self : PaneTree) -> Array[Int32] {
  let order : Array[Int32] = []
  self.collect_leaves(self.root, order)
  order
}

///|
fn PaneTree::collect_leaves(
  self : PaneTree,
  node_id : Int32,
  order : Array[Int32],
) -> Unit {
  match self.node(node_id) {
    Some(Leaf(_)) => order.push(node_id)
    Some(Split(_, children)) =>
      for child in children {
        self.collect_leaves(child.node, order)
      }
    None => ()
  }
}

///|
/// The root split and its children, if the tree is one level deep. Used by the
/// legacy resize API to keep the old row layout and the pane renderer aligned.
pub fn PaneTree::root_split(self : PaneTree) -> (PaneAxis, Array[PaneChild])? {
  match self.node(self.root) {
    Some(Split(axis, children)) => Some((axis, children))
    _ => None
  }
}

///|
/// One split's child ratios, normalized for direct use as layout shares.
pub fn PaneTree::child_shares(
  self : PaneTree,
  node_id : Int32,
) -> Array[Double] {
  let result : Array[Double] = []
  match self.node(node_id) {
    Some(Split(_, children)) => {
      let mut total = 0.0
      for child in children {
        total = total + child.ratio.max(0.01)
      }
      for child in children {
        result.push(
          if total > 0.0 {
            child.ratio.max(0.01) / total
          } else {
            1.0 / children.length().to_double()
          },
        )
      }
      result
    }
    _ => result
  }
}

///|
/// Resize the seam after child `seam`. `share` is the new share of the child on
/// the near side of the seam, measured against the pair it belongs to, so the
/// pair's total stays constant and the rest of the split does not move.
pub fn PaneTree::resize_seam(
  self : PaneTree,
  node_id : Int32,
  seam : Int32,
  share : Double,
) -> Unit {
  match self.node(node_id) {
    Some(Split(_, children)) => {
      if seam < 0 || seam >= children.length() - 1 {
        return
      }
      let first = children[seam]
      let second = children[seam + 1]
      let pair = first.ratio.max(MIN_PANE_RATIO) +
        second.ratio.max(MIN_PANE_RATIO)
      let floor = MIN_PANE_RATIO.min(pair / 2.0)
      let limit = pair - floor
      let near = share.max(floor).min(limit)
      children[seam] = { ..first, ratio: near, }
      children[seam + 1] = { ..second, ratio: pair - near, }
    }
    _ => ()
  }
}

///|
/// The split node a seam belongs to. A persisted seam id is a node id, and the
/// node must still be a split with at least two children.
pub fn PaneTree::split_node(self : PaneTree, node_id : Int32) -> Bool {
  match self.node(node_id) {
    Some(Split(_, children)) => children.length() >= 2
    _ => false
  }
}

///|
/// Validate a node id as a real leaf in the current tree. Pane ids left over in
/// a model after a close are ignored instead of rendering a blank view.
pub fn PaneTree::valid_leaf(self : PaneTree, node_id : Int32) -> Bool {
  match self.leaf_kind(node_id) {
    Some(_) => self.contains_node(self.root, node_id)
    None => false
  }
}

///|
fn PaneTree::contains_node(
  self : PaneTree,
  node_id : Int32,
  target : Int32,
) -> Bool {
  if node_id == target {
    return true
  }
  match self.node(node_id) {
    Some(Split(_, children)) => {
      for child in children {
        if self.contains_node(child.node, target) {
          return true
        }
      }
      false
    }
    _ => false
  }
}

///|
/// The leaf nearest to a node in visual order; used when the active terminal
/// pane closes and focus must land on a document.
pub fn PaneTree::first_document(self : PaneTree) -> Int32? {
  let order = self.document_order()
  if order.length() == 0 {
    None
  } else {
    self.find_document(order[0])
  }
}

///|
pub fn PaneAxis::label(self : PaneAxis) -> String {
  match self {
    Row => "row"
    Column => "column"
  }
}
