///|
fn open_test_tab(layout : @workbench.LayoutState, path : String) -> Unit {
  layout.groups[0].open(path, @workbench.NoteEdit, false)
}

///|
test "a vertical split nests inside a horizontal row" {
  let layout = @workbench.LayoutState::default()
  open_test_tab(layout, "a.md")
  let row = layout.split_direction(@workbench.Right)
  let nested = row.split_direction(@workbench.Down)
  assert_eq(nested.groups.length(), 3)
  assert_eq(nested.active_group, 2)
  assert_eq(nested.panes.document_order(), [0, 1, 2])
  match nested.panes.root_split() {
    Some((@workbench.Row, children)) => {
      assert_eq(children.length(), 2)
      match nested.panes.node(children[1].node) {
        Some(@workbench.Split(@workbench.Column, stacked)) =>
          assert_eq(stacked.length(), 2)
        _ => fail("the second column should contain a vertical split")
      }
    }
    _ => fail("the root should stay a horizontal row")
  }
}

///|
test "split left docks the new pane before the active one" {
  let layout = @workbench.LayoutState::default()
  open_test_tab(layout, "a.md")
  let split = layout.split_direction(@workbench.Left)
  assert_eq(split.groups.length(), 2)
  assert_eq(split.active_group, 1)
  assert_eq(split.panes.document_order(), [1, 0])
  assert_eq(split.groups[split.active_group].active_tab().unwrap().path, "a.md")
}

///|
test "the terminal is a pane that can be hidden without closing documents" {
  let layout = @workbench.LayoutState::default()
  open_test_tab(layout, "a.md")
  let with_terminal = layout.toggle_terminal()
  assert_true(with_terminal.has_terminal())
  assert_true(
    with_terminal.panes.leaf_kind(with_terminal.active_pane)
    is Some(@workbench.Terminal),
  )
  assert_eq(with_terminal.panes.document_order(), [0])
  let hidden = with_terminal.toggle_terminal()
  assert_false(hidden.has_terminal())
  assert_eq(hidden.panes.document_order(), [0])
  assert_true(
    hidden.panes.leaf_kind(hidden.active_pane) is Some(@workbench.Document(0)),
  )
}

///|
test "closing a document split keeps a docked terminal alive" {
  let layout = @workbench.LayoutState::default()
  open_test_tab(layout, "a.md")
  let split = layout.split()
  split.groups[1].open("b.md", @workbench.NoteEdit, false)
  let docked = split.open_terminal()
  let closed = docked.close_split()
  assert_eq(closed.groups.length(), 1)
  assert_true(closed.has_terminal())
  assert_eq(closed.panes.document_order(), [0])
}

///|
test "pane tree round trips through layout json" {
  let layout = @workbench.LayoutState::default()
  open_test_tab(layout, "a.md")
  let split = layout.split_direction(@workbench.Right)
  split.groups[1].open("b.md", @workbench.NoteEdit, false)
  let docked = split.open_terminal()
  let decoded = @workbench.layout_from_json_string(
    @workbench.layout_to_json_string(docked),
  ).unwrap()
  assert_eq(decoded.groups.length(), 2)
  assert_true(decoded.has_terminal())
  assert_eq(decoded.panes.document_order(), [0, 1])
}

///|
test "single preset merges every group and tab into one pane" {
  let layout = @workbench.LayoutState::default()
  open_test_tab(layout, "a.md")
  let split = layout.split()
  split.groups[1].open("b.md", @workbench.NoteEdit, false)
  let merged = split.apply_preset(@workbench.Single)
  assert_eq(merged.groups.length(), 1)
  assert_eq(merged.groups[0].tabs.length(), 2)
  assert_eq(merged.active_group, 0)
  assert_eq(merged.panes.leaf_count(), 1)
  assert_true(
    merged.panes.leaf_kind(merged.active_pane) is Some(@workbench.Document(0)),
  )
}

///|
test "grid preset builds two by two panes in reading order" {
  let layout = @workbench.LayoutState::default()
  open_test_tab(layout, "a.md")
  let grid = layout.apply_preset(@workbench.Grid)
  assert_eq(grid.groups.length(), 4)
  assert_eq(grid.panes.leaf_count(), 4)
  assert_eq(grid.panes.document_order(), [0, 1, 2, 3])
  match grid.panes.root_split() {
    Some((@workbench.Column, rows)) => {
      assert_eq(rows.length(), 2)
      assert_true(
        grid.panes.node(rows[0].node)
        is Some(@workbench.Split(@workbench.Row, _)),
      )
      assert_true(
        grid.panes.node(rows[1].node)
        is Some(@workbench.Split(@workbench.Row, _)),
      )
    }
    _ => fail("the grid should be two stacked rows")
  }
}

///|
test "terminal preset docks a full-height pane without touching documents" {
  let layout = @workbench.LayoutState::default()
  open_test_tab(layout, "a.md")
  let docked = layout.apply_preset(@workbench.TerminalRight)
  assert_eq(docked.groups.length(), 1)
  assert_true(docked.has_terminal())
  match docked.panes.root_split() {
    Some((@workbench.Row, children)) => {
      assert_eq(children.length(), 2)
      assert_true(
        docked.panes.leaf_kind(children[0].node) is Some(@workbench.Document(0)),
      )
      assert_true(
        docked.panes.leaf_kind(children[1].node) is Some(@workbench.Terminal),
      )
      assert_true(children[1].ratio > 0.2 && children[1].ratio < 0.4)
    }
    _ => fail("the terminal should be a full-height right column")
  }
  let bottom = docked.apply_preset(@workbench.TerminalBottom)
  assert_true(bottom.has_terminal())
  match bottom.panes.root_split() {
    Some((@workbench.Column, children)) =>
      assert_true(
        bottom.panes.leaf_kind(children[1].node) is Some(@workbench.Terminal),
      )
    _ => fail("the terminal should move to a full-width bottom strip")
  }
}

///|
test "focus steps through documents and the terminal with wrapping" {
  let layout = @workbench.LayoutState::default()
  open_test_tab(layout, "a.md")
  let split = layout.split()
  split.groups[1].open("b.md", @workbench.NoteEdit, false)
  let first = split.panes.find_document(0).unwrap()
  let focused = split.focus_pane(first)
  let next = focused.focus_step(1)
  assert_eq(next.active_group, 1)
  let previous = focused.focus_step(-1)
  assert_eq(previous.active_group, 1)
  let docked = previous.open_terminal()
  let document = docked.panes.find_document(0).unwrap()
  let from_document = docked.focus_pane(document)
  let wrapped = from_document.focus_step(-1)
  assert_true(
    wrapped.panes.leaf_kind(wrapped.active_pane) is Some(@workbench.Terminal),
  )
}

///|
test "equalizing a split gives every child the same share" {
  let layout = @workbench.LayoutState::default()
  open_test_tab(layout, "a.md")
  let split = layout.split()
  let node = split.panes.root
  let resized = split.resize_pane(node, 0, 0.75)
  let even = resized.equalize_split(node)
  let shares = even.panes.child_shares(node)
  assert_true(shares[0] > 0.49 && shares[0] < 0.51)
  assert_true(shares[1] > 0.49 && shares[1] < 0.51)
}

///|
test "dragging a seam changes only the pair around it" {
  let layout = @workbench.LayoutState::default()
  open_test_tab(layout, "a.md")
  let split = layout.split()
  match split.panes.root_split() {
    Some((_, children)) => {
      let first = split.panes.child_shares(split.panes.root)
      let node = split.panes.root
      ignore(children)
      let resized = split.resize_pane(node, 0, 0.7)
      let after = resized.panes.child_shares(node)
      assert_true(after[0] > first[0])
      assert_true(after[0] + after[1] > 0.99)
      assert_true(after[0] + after[1] < 1.01)
    }
    _ => fail("expected a two-pane row")
  }
}

///|
test "drag-docking a pane onto another edge keeps its node id" {
  let tree = @workbench.PaneTree::from_groups(3, [0.34, 0.33, 0.33])
  let moving = tree.find_document(0).unwrap()
  let target = tree.find_document(2).unwrap()
  assert_true(tree.dock_leaf(moving, target, @workbench.Left))
  assert_eq(tree.leaf_count(), 3)
  assert_eq(tree.document_order(), [1, 0, 2])
  assert_eq(tree.find_document(0), Some(moving))
  match tree.leaf_kind(moving) {
    Some(@workbench.Document(0)) => ()
    _ => fail("the moved pane should keep its document group")
  }
}

///|
test "drag-docking out of a two-pane split collapses and re-splits it" {
  let tree = @workbench.PaneTree::from_groups(2, [0.5, 0.5])
  let moving = tree.find_document(0).unwrap()
  let target = tree.find_document(1).unwrap()
  assert_true(tree.dock_leaf(moving, target, @workbench.Down))
  assert_eq(tree.leaf_count(), 2)
  assert_eq(tree.document_order(), [1, 0])
  match tree.node(tree.root) {
    Some(@workbench.Split(@workbench.Column, children)) =>
      assert_eq(children.length(), 2)
    _ => fail("dropping below the target should create a column split")
  }
}

///|
test "dropping on the centre swaps the two pane views" {
  let tree = @workbench.PaneTree::from_groups(2, [0.5, 0.5])
  let first = tree.find_document(0).unwrap()
  let second = tree.find_document(1).unwrap()
  assert_true(tree.dock_leaf(first, second, @workbench.Center))
  assert_eq(tree.leaf_count(), 2)
  assert_eq(tree.document_order(), [1, 0])
  assert_true(tree.leaf_kind(first) is Some(@workbench.Document(1)))
  assert_true(tree.leaf_kind(second) is Some(@workbench.Document(0)))
}

///|
test "drag-docking rejects a pane onto itself and preserves a failed drop" {
  let tree = @workbench.PaneTree::from_groups(2, [0.5, 0.5])
  let pane = tree.find_document(0).unwrap()
  let before = tree.document_order()
  assert_false(tree.dock_leaf(pane, pane, @workbench.Right))
  assert_false(tree.dock_leaf(pane, 999, @workbench.Right))
  assert_eq(tree.document_order(), before)
  assert_eq(tree.leaf_count(), 2)
}

///|
test "a terminal pane can be dragged to another split without losing its node" {
  let layout = @workbench.LayoutState::default()
  open_test_tab(layout, "a.md")
  let split = layout.split()
  split.groups[1].open("b.md", @workbench.NoteEdit, false)
  let docked = split.open_terminal()
  let terminal = docked.panes.find_terminal().unwrap()
  let document = docked.panes.find_document(1).unwrap()
  assert_true(docked.panes.dock_leaf(terminal, document, @workbench.Up))
  assert_eq(docked.panes.leaf_count(), 3)
  assert_eq(docked.panes.find_terminal(), Some(terminal))
  assert_eq(docked.panes.document_order(), [0, 1])
}

///|
test "moving a tab within its group reorders it and keeps it active" {
  let layout = @workbench.LayoutState::default()
  open_test_tab(layout, "a.md")
  open_test_tab(layout, "b.md")
  open_test_tab(layout, "c.md")
  assert_true(layout.move_tab(0, "c.md", 0))
  assert_eq(layout.groups[0].tabs.map(fn(tab) { tab.path }), [
    "c.md", "a.md", "b.md",
  ])
  assert_eq(layout.groups[0].active, 0)
}

///|
test "moving a tab to another group moves it out of the source" {
  let layout = @workbench.LayoutState::default()
  open_test_tab(layout, "a.md")
  let split = layout.split()
  split.groups[0].open("b.md", @workbench.NoteEdit, false)
  let moved = split.move_tab_to_group(0, "b.md", 1).unwrap()
  assert_eq(moved.groups[0].tabs.map(fn(tab) { tab.path }), ["a.md"])
  assert_eq(moved.groups[1].tabs.map(fn(tab) { tab.path }), ["a.md", "b.md"])
  assert_eq(moved.active_group, 1)
  assert_true(
    moved.panes.leaf_kind(moved.active_pane) is Some(@workbench.Document(1)),
  )
}

///|
test "dragging a tab to a pane edge splits it into a fresh group" {
  let layout = @workbench.LayoutState::default()
  open_test_tab(layout, "a.md")
  open_test_tab(layout, "b.md")
  let source_pane = layout.panes.find_document(0).unwrap()
  let split = layout
    .split_tab_out(0, "b.md", 0, source_pane, @workbench.Right)
    .unwrap()
  assert_eq(split.groups.length(), 2)
  assert_eq(split.groups[0].tabs.map(fn(tab) { tab.path }), ["a.md"])
  assert_eq(split.groups[1].tabs.map(fn(tab) { tab.path }), ["b.md"])
  assert_eq(split.active_group, 1)
  assert_eq(split.panes.document_order(), [0, 1])
  assert_true(
    split.panes.leaf_kind(split.active_pane) is Some(@workbench.Document(1)),
  )
}

///|
test "layout presets have english display labels and descriptions" {
  assert_eq(
    @workbench.LayoutPreset::Single.display_label(@domain.En),
    "Single Pane",
  )
  assert_eq(
    @workbench.LayoutPreset::Columns.display_label(@domain.En),
    "Two Columns",
  )
  assert_eq(
    @workbench.LayoutPreset::Grid.display_label(@domain.En),
    "Four Grid",
  )
  assert_eq(
    @workbench.LayoutPreset::TerminalRight.display_description(@domain.En),
    "Keep the document layout and add a full-height terminal on the right",
  )
}
