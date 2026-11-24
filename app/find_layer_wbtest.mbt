///|
fn find_layer_test_model() -> AppModel {
  let queue : @aqueue.Queue[Job] = @aqueue.Queue::Queue(kind=Unbounded)
  AppModel::new("/tmp/mospace-find-layer", queue)
}

///|
fn find_layer_labels(
  model : AppModel,
  width : Double,
  height : Double,
) -> Array[String] {
  let view = editor_area(model, width, height).theme(app_theme())
  let runtime = @runtime.AppRuntime::new_view(
    root=view,
    size=@core.Size::new(width~, height~),
  )
  ignore(runtime.layout())
  match runtime.read_semantics() {
    Ok(@runtime.Full(value)) => value.nodes().map(node => node.label)
    _ => abort("expected full semantics snapshot")
  }
}

///|
test "find bar sits inside the pane and switches to compact on a normal editor" {
  let model = find_layer_test_model()
  model.pane_bounds = [
    { pane: 0, x: 440.0, y: 20.0, width: 608.0, height: 600.0, },
  ]
  let slot = find_bar_slot(model)
  // A 608pt editor island (1280 window with the sidebar and inspector open)
  // cannot hold the ~968pt full row, so the compact form (604pt) is used and
  // right-aligned with a 2pt edge inside the pane.
  assert_true(slot.compact)
  assert_true(slot.tight)
  assert_false(slot.narrow)
  assert_eq(slot.width, 604.0)
  assert_eq(slot.x, 440.0 + 2.0)
  assert_eq(slot.y, 20.0 + 41.0 + 79.0 + 6.0)
  assert_false(slot.clip)
  // The right edge stays inside the pane, well short of the inspector at 960.
  assert_true(slot.x + slot.width <= 440.0 + 608.0)
}

///|
test "find bar keeps the full row when the pane can hold it" {
  let model = find_layer_test_model()
  model.pane_bounds = [
    { pane: 0, x: 40.0, y: 20.0, width: 1100.0, height: 700.0, },
  ]
  let slot = find_bar_slot(model)
  assert_false(slot.compact)
  assert_false(slot.tight)
  assert_false(slot.narrow)
  assert_eq(slot.width, 1016.0)
  assert_eq(slot.x, 40.0 + 1100.0 - 1016.0 - 18.0)
  assert_false(slot.clip)
}

///|
test "narrow split caps and clips the compact bar at the pane width" {
  let model = find_layer_test_model()
  model.pane_bounds = [
    { pane: 0, x: 800.0, y: 20.0, width: 300.0, height: 700.0, },
  ]
  let slot = find_bar_slot(model)
  assert_true(slot.compact)
  assert_true(slot.tight)
  assert_true(slot.narrow)
  assert_true(slot.clip)
  // 300pt of pane: the bar is capped at 298pt and clipped, so the trailing
  // buttons cannot land on the neighbouring pane.
  assert_eq(slot.width, 298.0)
  assert_eq(slot.x, 800.0 + 300.0 - 298.0 - 1.0)
  // 264pt of content still fits the one-row note header.
  assert_eq(slot.y, 20.0 + 41.0 + 79.0 + 6.0)
}

///|
test "a narrow single pane uses the two-row bar without clipping" {
  let model = find_layer_test_model()
  model.pane_bounds = [
    { pane: 0, x: 500.0, y: 20.0, width: 500.0, height: 700.0, },
  ]
  let slot = find_bar_slot(model)
  assert_true(slot.narrow)
  assert_false(slot.clip)
  // The two-row layout takes the whole pane box; its flexible fields absorb the
  // difference, so every button stays on screen.
  assert_eq(slot.width, 498.0)
  assert_eq(slot.x, 500.0 + 1.0)
  assert_eq(slot.y, 20.0 + 41.0 + 79.0 + 6.0)
}

///|
test "a very narrow pane uses the stacked header offset" {
  let model = find_layer_test_model()
  model.pane_bounds = [
    { pane: 0, x: 900.0, y: 20.0, width: 200.0, height: 700.0, },
  ]
  let slot = find_bar_slot(model)
  assert_true(slot.compact)
  assert_true(slot.tight)
  assert_true(slot.narrow)
  assert_true(slot.clip)
  assert_eq(slot.width, 198.0)
  assert_eq(slot.y, 20.0 + 41.0 + 109.0 + 6.0)
}

///|
test "failed reads are recorded and cleared when the tab closes" {
  let model = find_layer_test_model()
  let services = @services.AppServices::unavailable()
  model.layout.groups[0].open("notes/missing.md", @workbench.NoteEdit, false)
  let (failed, _) = update(
    model,
    FileLoaded("notes/missing.md", Err("No such file or directory")),
    services,
  )
  assert_eq(
    failed.file_open_errors.get("notes/missing.md"),
    Some("No such file or directory"),
  )
  let (closed, _) = update(
    failed,
    CloseTabRequested("notes/missing.md"),
    services,
  )
  assert_true(closed.file_open_errors.get("notes/missing.md") is None)
}

///|
test "a successful read clears the recorded error" {
  let model = find_layer_test_model()
  let services = @services.AppServices::unavailable()
  model.file_open_errors.set("notes/a.md", "stale failure")
  let loaded : @filesystem.LoadedFile = {
    path: "notes/a.md",
    text: "# A",
    encoding: @filesystem.Utf8,
    line_ending: @filesystem.Lf,
    revision: @domain.content_revision("# A"),
    size: 3L,
    had_lone_cr: false,
    truncated: false,
  }
  let (opened, _) = update(
    model,
    FileLoaded("notes/a.md", Ok(loaded)),
    services,
  )
  assert_true(opened.file_open_errors.get("notes/a.md") is None)
  assert_eq(opened.store.get("notes/a.md").unwrap().draft, "# A")
}

///|
test "a failed tab shows the reason instead of the reading placeholder" {
  let model = find_layer_test_model()
  model.layout.groups[0].open("notes/missing.md", @workbench.NoteEdit, false)
  model.file_open_errors.set("notes/missing.md", "No such file or directory")
  let labels = find_layer_labels(model, 600.0, 400.0)
  assert_true(labels.any(label => label.contains("无法打开")))
  assert_true(labels.any(label => label.contains("No such file or directory")))
  assert_false(labels.any(label => label.contains("正在读取")))
}

///|
test "narrow find bar keeps every control in the tree" {
  let model = find_layer_test_model()
  let view = narrow_find_bar_view(model, 447.0).theme(app_theme())
  let runtime = @runtime.AppRuntime::new_view(
    root=view,
    size=@core.Size::new(width=447.0, height=90.0),
  )
  ignore(runtime.layout())
  match runtime.read_semantics() {
    Ok(@runtime.Full(value)) => {
      let labels = value.nodes().map(node => node.label)
      assert_true(labels.any(label => label.contains("区分大小写")))
      assert_true(labels.any(label => label.contains("区分大小写")))
      assert_true(labels.any(label => label.contains("替换")))
      assert_true(labels.any(label => label.contains("全部")))
    }
    _ => abort("expected full semantics snapshot")
  }
}
