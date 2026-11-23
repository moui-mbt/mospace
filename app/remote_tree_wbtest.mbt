///|
fn tree_test_model() -> AppModel {
  let queue : @aqueue.Queue[Job] = @aqueue.Queue::Queue(kind=Unbounded)
  AppModel::new("/tmp/mospace-remote-tree-test", queue)
}

///|
test "remote visible rows indent by depth and stop at collapsed branches" {
  let model = tree_test_model()
  model.remote_children["."] = [
    @remote.Entry::new(name="notes", path="./notes", is_dir=true),
    @remote.Entry::new(name="a.md", path="./a.md", is_dir=false),
    @remote.Entry::new(name="src", path="./src", is_dir=true),
  ]
  model.remote_children["./notes"] = [
    @remote.Entry::new(name="daily", path="./notes/daily", is_dir=true),
    @remote.Entry::new(name="todo.md", path="./notes/todo.md", is_dir=false),
  ]
  model.remote_children["./notes/daily"] = [
    @remote.Entry::new(
      name="2026-11-22.md",
      path="./notes/daily/2026-11-22.md",
      is_dir=false,
    ),
  ]
  // Nothing is expanded, so only the root listing is visible.
  let rows = remote_visible_rows(model)
  assert_eq(rows.map(row => row.entry.path), ["./notes", "./a.md", "./src"])
  assert_eq(remote_visible_count(model), 3)
  model.remote_expanded["./notes"] = true
  let expanded = remote_visible_rows(model)
  assert_eq(expanded.map(row => row.entry.path), [
    "./notes", "./notes/daily", "./notes/todo.md", "./a.md", "./src",
  ])
  assert_eq(expanded[0].depth, 0)
  assert_eq(expanded[1].depth, 1)
  assert_eq(expanded[2].depth, 1)
  assert_eq(remote_visible_count(model), 5)
  // A nested expansion adds a third indentation level, but only while every
  // ancestor on its branch is still open.
  model.remote_expanded["./notes/daily"] = true
  let nested = remote_visible_rows(model)
  assert_eq(nested.map(row => row.entry.path), [
    "./notes", "./notes/daily", "./notes/daily/2026-11-22.md", "./notes/todo.md",
    "./a.md", "./src",
  ])
  assert_eq(nested[2].depth, 2)
  model.remote_expanded["./notes"] = false
  let collapsed = remote_visible_rows(model)
  assert_eq(collapsed.map(row => row.entry.path), ["./notes", "./a.md", "./src"])
  // The nested flag survives the collapse: reopening restores the subtree.
  model.remote_expanded["./notes"] = true
  assert_eq(remote_visible_count(model), 6)
}
