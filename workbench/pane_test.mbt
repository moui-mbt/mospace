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
