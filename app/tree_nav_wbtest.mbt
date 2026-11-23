///|
fn tree_nav_test_model(expanded : Array[String]) -> AppModel {
  let queue : @aqueue.Queue[Job] = @aqueue.Queue::Queue(kind=Unbounded)
  let model = AppModel::new("/tmp/mospace-tree-nav-test", queue)
  model.tree_children = Map([
    (
      "",
      [
        { path: "docs", name: "docs", is_dir: true, kind: @domain.Directory, },
        { path: "notes", name: "notes", is_dir: true, kind: @domain.Directory, },
        {
          path: "root.md",
          name: "root.md",
          is_dir: false,
          kind: @domain.Markdown,
        },
      ],
    ),
    (
      "docs",
      [
        {
          path: "docs/a.md",
          name: "a.md",
          is_dir: false,
          kind: @domain.Markdown,
        },
        {
          path: "docs/b.md",
          name: "b.md",
          is_dir: false,
          kind: @domain.Markdown,
        },
      ],
    ),
    (
      "notes",
      [
        {
          path: "notes/c.md",
          name: "c.md",
          is_dir: false,
          kind: @domain.Markdown,
        },
      ],
    ),
  ])
  model.expanded = expanded
  model.refresh_tree_rows()
  model
}

///|
fn tree_nav_key(key : String) -> @core.KeyboardEvent {
  @core.KeyboardEvent::new(key~)
}

///|
fn tree_nav_step_id(step : TreeNavStep?) -> String {
  match step {
    Some(value) => value.id
    None => ""
  }
}

///|
fn tree_nav_step_effect(step : TreeNavStep?) -> TreeNavEffect? {
  match step {
    Some(value) => Some(value.effect)
    None => None
  }
}

///|
test "tree walk moves the cursor over visible rows in render order" {
  let model = tree_nav_test_model(["docs"])
  // Visible: docs, docs/a.md, docs/b.md, notes, root.md — the collapsed notes
  // subtree must not become a landing spot.
  assert_eq(model.tree_rows.length(), 5)
  let down = tree_nav_step(
    tree_nav_key("ArrowDown"),
    model.tree_rows,
    model.expanded,
    "docs",
  )
  assert_eq(tree_nav_step_id(down), "docs/a.md")
  assert_eq(tree_nav_step_effect(down), Some(FocusRow))
  let further = tree_nav_step(
    tree_nav_key("ArrowDown"),
    model.tree_rows,
    model.expanded,
    "docs/b.md",
  )
  assert_eq(tree_nav_step_id(further), "notes")
  let up = tree_nav_step(
    tree_nav_key("ArrowUp"),
    model.tree_rows,
    model.expanded,
    "docs/a.md",
  )
  assert_eq(tree_nav_step_id(up), "docs")
}

///|
test "tree walk reaches the edges with Home and End" {
  let model = tree_nav_test_model(["docs", "notes"])
  let home = tree_nav_step(
    tree_nav_key("Home"),
    model.tree_rows,
    model.expanded,
    "root.md",
  )
  assert_eq(tree_nav_step_id(home), "docs")
  let end = tree_nav_step(
    tree_nav_key("End"),
    model.tree_rows,
    model.expanded,
    "docs",
  )
  assert_eq(tree_nav_step_id(end), "root.md")
}

///|
test "left folds an open branch and steps out of a collapsed one" {
  let model = tree_nav_test_model(["docs"])
  let fold = tree_nav_step(
    tree_nav_key("ArrowLeft"),
    model.tree_rows,
    model.expanded,
    "docs",
  )
  assert_eq(tree_nav_step_id(fold), "docs")
  assert_eq(tree_nav_step_effect(fold), Some(CollapseRow))
  let parent = tree_nav_step(
    tree_nav_key("ArrowLeft"),
    model.tree_rows,
    model.expanded,
    "docs/a.md",
  )
  assert_eq(tree_nav_step_id(parent), "docs")
  assert_eq(tree_nav_step_effect(parent), Some(FocusRow))
}

///|
test "right opens a collapsed branch and steps into an open one" {
  // `notes` is collapsed; its child rows are not materialized, so the app-level
  // fallback has to supply the Expand effect.
  let collapsed = tree_nav_test_model(["docs"])
  let open = tree_nav_step(
    tree_nav_key("ArrowRight"),
    collapsed.tree_rows,
    collapsed.expanded,
    "notes",
  )
  assert_eq(tree_nav_step_id(open), "notes")
  assert_eq(tree_nav_step_effect(open), Some(ExpandRow))
  let expanded = tree_nav_test_model(["docs", "notes"])
  let child = tree_nav_step(
    tree_nav_key("ArrowRight"),
    expanded.tree_rows,
    expanded.expanded,
    "docs",
  )
  assert_eq(tree_nav_step_id(child), "docs/a.md")
  assert_eq(tree_nav_step_effect(child), Some(FocusRow))
  // A leaf has nowhere to step into.
  let leaf = tree_nav_step(
    tree_nav_key("ArrowRight"),
    expanded.tree_rows,
    expanded.expanded,
    "docs/a.md",
  )
  assert_true(leaf is None)
}

///|
test "shift modifiers and key releases do not move the cursor" {
  let model = tree_nav_test_model(["docs"])
  let release = tree_nav_step(
    @core.KeyboardEvent::new(key="ArrowDown", pressed=false),
    model.tree_rows,
    model.expanded,
    "docs",
  )
  assert_true(release is None)
  let unrelated = tree_nav_step(
    @core.KeyboardEvent::new(key="a", text=Some("a")),
    model.tree_rows,
    model.expanded,
    "docs",
  )
  assert_true(unrelated is None)
}

///|
test "arrow keys move the keyboard cursor without opening a document" {
  let model = tree_nav_test_model(["docs"])
  let services = @services.AppServices::unavailable()
  assert_eq(model.active_path(), "")
  let (next, _) = update(
    model,
    TreeNavKey("docs", tree_nav_key("ArrowDown")),
    services,
  )
  // The cursor is on docs/a.md, but nothing was opened: the tree's active row
  // and the document store's selected path stay separate.
  assert_eq(next.tree_active, "docs/a.md")
  assert_eq(next.tree_focus_pending, "docs/a.md")
  assert_eq(next.active_path(), "")
  let (opened, _) = update(next, SelectFile("docs/a.md"), services)
  assert_eq(opened.tree_active, "docs/a.md")
}

///|
test "expanding with the right arrow opens the branch in place" {
  let model = tree_nav_test_model([])
  let services = @services.AppServices::unavailable()
  assert_false(model.expanded.contains("docs"))
  let (next, _) = update(
    model,
    TreeNavKey("docs", tree_nav_key("ArrowRight")),
    services,
  )
  assert_true(next.expanded.contains("docs"))
  assert_eq(next.tree_active, "docs")
  assert_eq(next.tree_focus_pending, "docs")
}
