///|
test "document store keeps one buffer per resource" {
  let store = @workbench.DocumentStore::new()
  let doc = store.open(
    "notes/a.md",
    "# A",
    @domain.content_revision("# A"),
    @workbench.NoteEdit,
  )
  assert_eq(doc.title, "a.md")
  assert_eq(store.docs.length(), 1)
  let again = store.open(
    "notes/a.md",
    "# A",
    @domain.content_revision("# A"),
    @workbench.NoteEdit,
  )
  assert_eq(again.saved, "# A")
  assert_eq(store.docs.length(), 1)
  ignore(store.set_draft("notes/a.md", "# A edited"))
  assert_true(store.get("notes/a.md").unwrap().is_dirty())
  assert_eq(store.close("notes/a.md", false), @workbench.RefusedDirty)
  assert_eq(store.close("notes/a.md", true), @workbench.Closed)
  assert_eq(store.docs.length(), 0)
}

///|
test "saving updates the baseline without losing later edits" {
  let store = @workbench.DocumentStore::new()
  ignore(
    store.open(
      "a.md",
      "one",
      @domain.content_revision("one"),
      @workbench.NoteEdit,
    ),
  )
  ignore(store.set_draft("a.md", "two"))
  assert_true(store.mark_saved("a.md", @domain.content_revision("two")))
  assert_false(store.get("a.md").unwrap().is_dirty())
  ignore(store.set_draft("a.md", "three"))
  assert_true(store.get("a.md").unwrap().is_dirty())
  assert_eq(store.get("a.md").unwrap().saved, "two")
}

///|
test "tabs deduplicate, pin and survive renames" {
  let group = @workbench.EditorGroupState::new()
  group.open("notes/a.md", @workbench.NoteEdit, false)
  group.open("notes/b.md", @workbench.CodeView, false)
  assert_eq(group.tabs.length(), 2)
  assert_eq(group.active, 1)
  group.open("notes/a.md", @workbench.NoteRead, true)
  assert_eq(group.tabs.length(), 2)
  assert_eq(group.active, 0)
  assert_true(group.tabs[0].pinned)
  assert_eq(group.tabs[0].view, @workbench.NoteRead)
  group.open("notes/a.md", @workbench.CodeView, false)
  assert_eq(group.tabs[0].view, @workbench.NoteRead)
  ignore(group.close("notes/a.md"))
  assert_eq(group.tabs.length(), 1)
  assert_eq(group.active, 0)
}

///|
test "reading view is a pane state that survives reopening" {
  let group = @workbench.EditorGroupState::new()
  group.open("notes/a.md", @workbench.NoteRead, false)
  group.open("notes/b.md", @workbench.NoteEdit, false)
  // Clicking the file again must not drop the note out of reading mode.
  group.open("notes/a.md", @workbench.NoteEdit, false)
  assert_eq(group.tabs[0].view, @workbench.NoteRead)
  assert_eq(group.active, 0)
  assert_true(group.set_view("notes/b.md", @workbench.NoteRead))
  assert_eq(group.tabs[1].view, @workbench.NoteRead)
  assert_false(group.set_view("notes/b.md", @workbench.NoteRead))
  assert_false(group.set_view("notes/missing.md", @workbench.NoteRead))
  let layout = @workbench.LayoutState::default()
  assert_false(layout.set_active_view(@workbench.NoteRead))
  let first = layout.groups[0]
  first.open("notes/a.md", @workbench.NoteEdit, false)
  assert_true(layout.set_active_view(@workbench.NoteRead))
  assert_false(layout.set_active_view(@workbench.NoteRead))
  let restored = @workbench.layout_from_json_string(
    @workbench.layout_to_json_string(layout),
  ).unwrap()
  assert_eq(restored.groups[0].tabs[0].view, @workbench.NoteRead)
  assert_true(layout.set_active_view(@workbench.NoteEdit))
  let edited = @workbench.layout_from_json_string(
    @workbench.layout_to_json_string(layout),
  ).unwrap()
  assert_eq(edited.groups[0].tabs[0].view, @workbench.NoteEdit)
}

///|
test "layout splits to two groups and clamps invalid sizes" {
  let layout = @workbench.LayoutState::default()
  let group = layout.groups[0]
  group.open("a.md", @workbench.NoteEdit, false)
  let split = layout.split()
  assert_eq(split.groups.length(), 2)
  assert_eq(split.groups[1].tabs.length(), 1)
  let clamped = {
    ..split,
    left_width: 10.0,
    right_width: 9999.0,
    split_ratios: [0.99, 0.01],
  }
  let safe = clamped.clamp()
  assert_eq(safe.left_width, 180.0)
  assert_eq(safe.right_width, 560.0)
  let shares = safe.pane_shares()
  assert_true(shares[0] > shares[1])
  assert_eq(safe.close_split().groups.length(), 1)
}

///|
test "layout round trips through json" {
  let layout = @workbench.LayoutState::default().clamp()
  let group = layout.groups[0]
  group.open("notes/设计.md", @workbench.NoteEdit, true)
  group.open("src/main.mbt", @workbench.CodeView, false)
  let encoded = @workbench.layout_to_json_string(layout)
  let decoded = @workbench.layout_from_json_string(encoded).unwrap()
  assert_eq(decoded.groups.length(), 1)
  assert_eq(decoded.groups[0].tabs.length(), 2)
  assert_eq(decoded.groups[0].tabs[0].path, "notes/设计.md")
  assert_true(decoded.groups[0].tabs[0].pinned)
  assert_eq(decoded.groups[0].active, 1)
  assert_eq(@workbench.layout_from_json_string("{"), None)
}

///|
test "navigation back and forward restore locations" {
  let history = @workbench.NavigationHistory::new()
  history.visit({ path: "a.md", offset: 10, })
  history.visit({ path: "b.md", offset: 0, })
  history.visit({ path: "b.md", offset: 0, })
  assert_eq(history.back.length(), 1)
  let back = history.go_back().unwrap()
  assert_eq(back.path, "a.md")
  assert_true(history.can_go_forward())
  let forward = history.go_forward().unwrap()
  assert_eq(forward.path, "b.md")
  assert_true(history.can_go_back())
  assert_eq(history.back.length(), 1)
}

///|
test "per-document history merges typing and supports undo redo" {
  let history = @workbench.DocHistory::new()
  history.record("a", "ab", 1000L)
  history.record("ab", "abc", 1200L)
  assert_true(history.can_undo())
  assert_eq(history.undo(), Some("a"))
  assert_true(history.can_redo())
  assert_eq(history.redo(), Some("abc"))
  assert_eq(history.undo(), Some("a"))
  assert_eq(history.undo(), None)
}

///|
test "separate histories do not share stacks" {
  let left = @workbench.DocHistory::new()
  let right = @workbench.DocHistory::new()
  left.record("a", "b", 0L)
  right.record("x", "y", 0L)
  assert_eq(left.undo(), Some("a"))
  assert_eq(right.undo(), Some("x"))
  assert_eq(left.undo(), None)
}

///|
test "find offsets are case-insensitive and non-overlapping" {
  assert_eq(@workbench.find_offsets("abc ABC abc", "abc"), [0, 4, 8])
  assert_eq(@workbench.find_offsets("保存流程", "流程"), [2])
  assert_eq(@workbench.find_offsets("abc", "z"), [])
}
