///|
/// Keys the file tree walks itself. Enter/Space stay out of this list: the
/// row's focus frame already maps them to its primary action, so they keep
/// working even when the app ignores a navigation message.
fn tree_nav_message(path : String, event : @core.KeyboardEvent) -> Msg? {
  if !event.pressed {
    return None
  }
  let key = if event.key != "" { event.key } else { event.code }
  match key {
    "ArrowDown"
    | "Down"
    | "ArrowUp"
    | "Up"
    | "Home"
    | "End"
    | "ArrowLeft"
    | "Left"
    | "ArrowRight"
    | "Right" => Some(TreeNavKey(path, event))
    _ => None
  }
}

///|
fn tree_is_right_key(event : @core.KeyboardEvent) -> Bool {
  let key = if event.key != "" { event.key } else { event.code }
  key == "ArrowRight" || key == "Right"
}

///|
/// Rebuild the nested item structure from the flattened visible rows.
///
/// The app keeps the tree flattened (`tree_rows` in render order) because
/// children are materialized lazily. MoUI's keyboard walk needs nesting only to
/// answer "does this row have children" and "who is this row's parent", so
/// indentation levels are enough to rebuild the visible skeleton: a row at
/// depth d is a child of the last row at depth d-1.
fn tree_items_from_rows(rows : Array[TreeRow]) -> Array[@data.TreeItem] {
  let items : Array[@data.TreeItem] = []
  ignore(append_tree_items(rows, 0, 0, items))
  items
}

///|
fn append_tree_items(
  rows : Array[TreeRow],
  start : Int32,
  depth : Int32,
  items : Array[@data.TreeItem],
) -> Int32 {
  let mut i = start
  while i < rows.length() && rows[i].depth == depth {
    let row = rows[i]
    i = i + 1
    let children : Array[@data.TreeItem] = []
    if row.is_dir && i < rows.length() && rows[i].depth > depth {
      i = append_tree_items(rows, i, depth + 1, children)
    }
    items.push(@data.tree_item(id=row.path, label=row.label, children~))
  }
  i
}

///|
fn tree_row_by_path(rows : Array[TreeRow], path : String) -> TreeRow? {
  for row in rows {
    if row.path == path {
      return Some(row)
    }
  }
  None
}

///|
/// What one tree key press asks the app to do. MoUI's `TreeNavigationEffect`
/// constructors are readable from the outside but not constructible, so the app
/// keeps its own copy: it needs to add the "collapsed branch expands" case that
/// the visible-row walk cannot see.
#derive(Eq, Debug)
pub(all) enum TreeNavEffect {
  FocusRow
  ExpandRow
  CollapseRow
  ActivateRow
}

///|
#derive(Eq, Debug)
pub(all) struct TreeNavStep {
  id : String
  effect : TreeNavEffect
}

///|
/// Resolve one tree key press into a row plus an effect, the way VSCode's file
/// explorer behaves: Up/Down move the cursor, Home/End jump to the edges,
/// Left folds a branch or steps out to the parent, Right opens a branch or
/// steps into the first child, Enter/Space activate the row.
///
/// The walk itself comes from `@data.tree_navigation_target` over the visible
/// rows. The only app-side rule is the expand fallback: rebuilding items from
/// visible rows cannot know that a *collapsed* directory still has children,
/// so MoUI reports no target for ArrowRight on one. A directory is always
/// expandable, so the app supplies the Expand effect for that case.
fn tree_nav_step(
  event : @core.KeyboardEvent,
  rows : Array[TreeRow],
  expanded : Array[String],
  active : String,
) -> TreeNavStep? {
  let items = tree_items_from_rows(rows)
  match @data.tree_navigation_target(event, items, expanded~, active~) {
    Some(target) => {
      let effect = match target.effect {
        @data.TreeNavigationEffect::Focus => FocusRow
        @data.TreeNavigationEffect::Expand => ExpandRow
        @data.TreeNavigationEffect::Collapse => CollapseRow
        @data.TreeNavigationEffect::Activate => ActivateRow
      }
      Some({ id: target.id, effect, })
    }
    None =>
      if tree_is_right_key(event) {
        match tree_row_by_path(rows, active) {
          Some(row) =>
            if row.is_dir && !expanded.contains(row.path) {
              Some({ id: row.path, effect: ExpandRow, })
            } else {
              None
            }
          None => None
        }
      } else {
        None
      }
  }
}

///|
/// Open one branch and list its children unless the directory is cached.
fn expand_tree_dir(model : AppModel, path : String) -> @moui.Effect[Msg] {
  if model.expanded.contains(path) {
    return @moui.Effect::none()
  }
  model.expanded.push(path)
  model.refresh_tree_rows()
  list_dir_effect(model, path)
}

///|
fn collapse_tree_dir(model : AppModel, path : String) -> Unit {
  model.expanded = model.expanded.filter(item => item != path)
  model.refresh_tree_rows()
}
