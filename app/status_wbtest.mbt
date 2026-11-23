///|
fn status_test_model() -> AppModel {
  let queue : @aqueue.Queue[Job] = @aqueue.Queue::Queue(kind=Unbounded)
  AppModel::new("/tmp/mospace-status-test", queue)
}

///|
test "status line and column count code points" {
  let (line, column) = line_column_at_offset("a\nbc", 4)
  assert_eq(line, 2)
  assert_eq(column, 3)
  let (cjk_line, cjk_column) = line_column_at_offset("中文\nx", 3)
  assert_eq(cjk_line, 2)
  assert_eq(cjk_column, 1)
  let (clamped_line, clamped_column) = line_column_at_offset("a\n", 99)
  assert_eq(clamped_line, 2)
  assert_eq(clamped_column, 1)
}

///|
test "status bar names the active language mode" {
  assert_eq(status_language("src/main.mbt"), "MoonBit")
  assert_eq(status_language("moon.mod"), "MoonBit")
  assert_eq(status_language("notes/设计.md"), "Markdown")
  assert_eq(status_language("notes/readme.txt"), "纯文本")
  assert_eq(status_language("assets/cover.png"), "图片")
  assert_eq(status_language(""), "")
}

///|
test "status feedback is transient and dismissible" {
  let model = status_test_model()
  let services = @services.AppServices::unavailable()
  let now = @env.now()
  model.set_status("已打开 notes/a.md", false)
  assert_true(model.status_toast_active)
  assert_true(model.status_expires_at >= now)
  let (dismissed, _) = update(model, ToastDismissed, services)
  assert_false(dismissed.status_toast_active)
  assert_eq(dismissed.status, "已打开 notes/a.md")
}

///|
test "notice expiry hides an overdue toast" {
  let model = status_test_model()
  let services = @services.AppServices::unavailable()
  model.set_status("保存失败：磁盘已满", true)
  assert_true(model.status_toast_active)
  assert_true(model.status_error)
  model.status_expires_at = 0UL
  let (expired, _) = update(model, NoticeTick, services)
  assert_false(expired.status_toast_active)
  assert_eq(expired.status, "保存失败：磁盘已满")
  // A tick before the deadline must leave the toast alone.
  model.status_toast_active = true
  model.status_expires_at = @env.now() + 60_000UL
  let (visible, _) = update(model, NoticeTick, services)
  assert_true(visible.status_toast_active)
}

///|
test "status cursor follows the editable code caret" {
  let model = status_test_model()
  let path = "src/main.mbt"
  let document = model.store.open(
    path,
    "a\nbc",
    @domain.content_revision("a\nbc"),
    @workbench.CodeEdit,
  )
  model.code_caret = 4
  model.code_caret_path = path
  assert_eq(
    status_cursor(model, path, @workbench.CodeEdit, Some(document)),
    "行 2，列 3",
  )
  // The read-only sheet reports a selected line rather than a caret.
  model.code_sel_start = 2
  model.code_sel_end = 2
  assert_eq(
    status_cursor(model, path, @workbench.CodeView, Some(document)),
    "行 2",
  )
  // A caret remembered from another tab must not leak into this one.
  model.code_caret_path = "src/other.mbt"
  assert_eq(
    status_cursor(model, path, @workbench.CodeEdit, Some(document)),
    "行 1，列 1",
  )
}
