///|
fn window_test_model(root : String) -> AppModel {
  let queue : @aqueue.Queue[Job] = @aqueue.Queue::Queue(kind=Unbounded)
  AppModel::new(root, queue)
}

///|
test "new window command asks the host to open a window on the current root" {
  let root = "/tmp/mospace-window-test"
  let model = window_test_model(root)
  let services = @services.AppServices::unavailable()
  let opened : Array[String] = []
  set_new_window_handler(current_root => opened.push(current_root))
  let (next, _) = update(model, NewWindowRequested, services)
  clear_new_window_handler()
  assert_eq(opened, [root])
  assert_eq(next.status, "已打开新窗口。")
  assert_false(next.status_error)
}

///|
test "close window command asks the host to close the key window" {
  let model = window_test_model("/tmp/mospace-window-close-test")
  let services = @services.AppServices::unavailable()
  let calls = Ref(0)
  set_close_window_handler(() => {
    calls.val = calls.val + 1
    true
  })
  let (next, _) = update(model, CloseWindowRequested, services)
  clear_close_window_handler()
  assert_eq(calls.val, 1)
  assert_eq(next.status, "正在关闭窗口…")
}

///|
test "window commands report unsupported platforms instead of doing nothing" {
  let model = window_test_model("/tmp/mospace-window-unsupported")
  let services = @services.AppServices::unavailable()
  clear_new_window_handler()
  clear_close_window_handler()
  let (next, _) = update(model, NewWindowRequested, services)
  assert_true(next.status_error)
  assert_true(next.status.contains("不支持"))
  let (closed, _) = update(next, CloseWindowRequested, services)
  assert_true(closed.status_error)
  assert_true(closed.status.contains("不支持"))
}

///|
test "extra windows use an independent non-persisted layout" {
  let queue : @aqueue.Queue[Job] = @aqueue.Queue::Queue(kind=Unbounded)
  let model = AppModel::new(
    "/tmp/mospace-window-layout",
    queue,
    persist_layout=false,
  )
  assert_false(model.persist_layout)
  let services = @services.AppServices::unavailable()
  let (split, _) = update(model, SplitRequested, services)
  assert_eq(split.layout.groups.length(), 2)
  assert_false(split.persist_layout)
}

///|
test "a second window ignores the persisted desktop layout" {
  let saved = @workbench.LayoutState::default()
  saved.groups[0].open("notes/restored.md", @workbench.NoteRead, true)
  let encoded = @workbench.layout_to_json_string(saved)
  let queue : @aqueue.Queue[Job] = @aqueue.Queue::Queue(kind=Unbounded)
  let services = @services.AppServices::unavailable()
  let secondary = AppModel::new(
    "/tmp/mospace-window-secondary",
    queue,
    persist_layout=false,
  )
  let (fresh, _) = update(secondary, LayoutLoaded(Some(encoded)), services)
  assert_eq(fresh.layout.groups[0].tabs.length(), 0)
  assert_true(fresh.layout.groups[0].active_tab() is None)
  // The launch window keeps restoring its saved tabs.
  let primary = AppModel::new("/tmp/mospace-window-primary", queue)
  let (restored, _) = update(primary, LayoutLoaded(Some(encoded)), services)
  assert_eq(restored.layout.groups[0].tabs.length(), 1)
  assert_eq(
    restored.layout.groups[0].active_tab().unwrap().path,
    "notes/restored.md",
  )
}

///|
test "window commands appear in the catalog with their shortcuts" {
  let model = window_test_model("/tmp/mospace-window-catalog")
  let commands = app_commands(model)
  let new_window = find_app_command(commands, "new-window").unwrap()
  assert_eq(new_window.label, "新建窗口")
  assert_eq(new_window.shortcut.unwrap().display(), "⌘⇧N")
  let close_window = find_app_command(commands, "close-window").unwrap()
  assert_eq(close_window.label, "关闭窗口")
  assert_eq(close_window.shortcut.unwrap().display(), "⌘⇧W")
  let english = command_display_label(new_window, @domain.En)
  assert_eq(english, "New Window")
}
