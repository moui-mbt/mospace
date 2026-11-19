///|
fn palette_test_model() -> AppModel {
  let queue : @aqueue.Queue[Job] = @aqueue.Queue::Queue(kind=Unbounded)
  AppModel::new("/tmp/mospace-palette-test", queue)
}

///|
fn palette_seed(model : AppModel, path : String, text : String) -> Unit {
  model.index.upsert(
    @index.extract_markdown(path, text, @domain.content_revision(text)),
  )
}

///|
test "file palette ranks matches and respects recent boost" {
  let model = palette_test_model()
  palette_seed(model, "notes/architecture.md", "# 架构\n\n设计说明")
  palette_seed(model, "notes/archive.md", "# 归档\n\n旧内容")
  palette_seed(model, "notes/design.md", "# 设计\n\n保存流程")
  model.palette_mode = PaletteMode::Files
  model.palette_query = "arch"
  let hits = palette_file_results(model)
  assert_eq(hits.length(), 2)
  assert_eq(hits[0].path, "notes/architecture.md")
  model.recent_paths = ["notes/archive.md"]
  let boosted = palette_file_results(model)
  assert_eq(boosted[0].path, "notes/archive.md")
}

///|
test "search palette stays empty until a query is typed" {
  let model = palette_test_model()
  palette_seed(model, "notes/design.md", "# 设计\n\n保存流程")
  model.palette_mode = PaletteMode::Search
  model.palette_query = ""
  assert_eq(palette_result_count(model), 0)
  model.palette_query = "保存"
  assert_eq(palette_result_count(model), 1)
}

///|
test "command palette filters the shared catalog" {
  let model = palette_test_model()
  model.palette_mode = PaletteMode::Commands
  model.palette_query = "标签"
  let commands = palette_command_results(model)
  assert_true(commands.any(command => command.id == "sidebar-tags"))
  assert_true(commands.any(command => command.id == "inspector-links"))
}

///|
test "palette selection clamps and the window follows it" {
  let model = palette_test_model()
  model.palette_mode = PaletteMode::Files
  for i in 0..<9 {
    let path = "notes/note-" + i.to_string() + ".md"
    palette_seed(model, path, "# Note " + i.to_string())
  }
  assert_eq(palette_result_count(model), 9)
  model.palette_index = 99
  palette_clamp_index(model)
  assert_eq(model.palette_index, 8)
  model.palette_index = 0
  let first = palette_window(model)
  assert_eq(first.start, 0)
  assert_eq(first.count, 7)
  model.palette_index = 8
  let last = palette_window(model)
  assert_eq(last.start, 2)
  assert_eq(last.count, 7)
}
