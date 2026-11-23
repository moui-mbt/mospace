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
  assert_eq(first.count, 6)
  model.palette_index = 8
  let last = palette_window(model)
  assert_eq(last.start, 3)
  assert_eq(last.count, 6)
}

///|
test "command palette keeps one more visible row than file rows" {
  assert_eq(palette_visible_rows(PaletteMode::Files), 6)
  assert_eq(palette_visible_rows(PaletteMode::Search), 6)
  assert_eq(palette_visible_rows(PaletteMode::Commands), 7)
  assert_eq(palette_visible_rows(PaletteMode::Layout), 6)
}

///|
test "layout palette offers every preset and filters by keyword" {
  let model = palette_test_model()
  model.palette_mode = PaletteMode::Layout
  model.palette_query = ""
  assert_eq(palette_result_count(model), 6)
  model.palette_query = "终端"
  let terminal = palette_layout_results(model)
  assert_eq(terminal.length(), 2)
  assert_true(terminal.contains(@workbench.TerminalRight))
  assert_true(terminal.contains(@workbench.TerminalBottom))
  model.palette_query = "2x2"
  assert_eq(palette_layout_results(model), [@workbench.Grid])
}

///|
test "palette list height tracks the visible rows instead of a fixed box" {
  let model = palette_test_model()
  model.palette_mode = PaletteMode::Files
  assert_eq(palette_list_height(model), 104.0)
  palette_seed(model, "notes/alpha.md", "# Alpha")
  assert_eq(palette_list_height(model), 46.0)
  palette_seed(model, "notes/beta.md", "# Beta")
  assert_eq(palette_list_height(model), 94.0)
  model.palette_mode = PaletteMode::Commands
  model.palette_query = "标签"
  let command_rows = palette_window(model).count
  assert_true(command_rows > 0)
  assert_eq(
    palette_list_height(model),
    command_rows.to_double() * 38.0 + (command_rows - 1).to_double() * 2.0,
  )
}

///|
test "palette snippets drop markdown markers and collapse whitespace" {
  assert_eq(palette_snippet("# 设计\n\n保存流程"), "设计 保存流程")
  assert_eq(palette_snippet("**粗体** 与 `code`"), "粗体 与 code")
  assert_eq(
    palette_snippet("标题 #2 C# 与 话题#3"),
    "标题 #2 C# 与 话题#3",
  )
  assert_eq(palette_snippet("   "), "")
}

///|
test "palette snippets clip by width, not by character count" {
  // A 540pt column at 11pt: 49 CJK glyphs, or 70 latin glyphs, plus the ellipsis.
  let clipped = palette_snippet("字".repeat(60))
  assert_eq(clipped.char_length(), 49)
  assert_true(clipped.has_suffix("…"))
  let short = palette_snippet("a".repeat(120))
  assert_eq(short.char_length(), 69)
  assert_true(short.has_suffix("…"))
}

///|
test "palette path labels stay inside the detail column" {
  assert_eq(palette_path_label("notes/design.md"), "notes/design.md")
  let label = palette_path_label("folder/sub/".repeat(12))
  assert_true(label.char_length() <= 68)
  assert_true(label.has_suffix("…"))
}

///|
test "palette tabs keep the query when the scope changes" {
  let model = palette_test_model()
  let services = @services.AppServices::unavailable()
  let (open, _) = update(model, PaletteOpen(PaletteMode::Files), services)
  let (typed, _) = update(open, PaletteQueryChanged("设计"), services)
  let (scoped, _) = update(
    typed,
    PaletteModeChanged(PaletteMode::Search),
    services,
  )
  assert_true(scoped.palette_mode is Search)
  assert_eq(scoped.palette_query, "设计")
}

///|
test "palette file names strip the directory" {
  assert_eq(file_name_of("notes/2026/设计.md"), "设计.md")
  assert_eq(file_name_of("README.md"), "README.md")
}

///|
test "search rows name the file behind a repeated heading" {
  let model = palette_test_model()
  palette_seed(model, "README.md", "# MoSpace\n\n正文")
  palette_seed(model, "docs/NOTES.md", "# MoSpace\n\n正文")
  model.palette_query = "MoSpace"
  let tags = palette_search_results(model).map(hit => palette_hit_tag(hit))
  assert_true(tags.any(tag => tag.has_prefix("README.md")))
  assert_true(tags.any(tag => tag.has_prefix("NOTES.md")))
}

///|
test "palette tab hover keys are scoped per mode" {
  let model = palette_test_model()
  model.hover_key = "palette:tab:search"
  assert_true(palette_tab_hovered(model, PaletteMode::Search))
  assert_true(!palette_tab_hovered(model, PaletteMode::Files))
  assert_eq(palette_tab_key(PaletteMode::Commands), "palette:tab:commands")
  assert_eq(palette_tab_key(PaletteMode::Layout), "palette:tab:layout")
}

///|
test "palette command groups map to their own icons" {
  assert_eq(palette_group_icon("导航"), "compass")
  assert_eq(palette_group_icon("文件"), "file-text")
  assert_eq(palette_group_icon("视图"), "panel-left")
  assert_eq(palette_group_icon("编辑"), "pencil")
  assert_eq(palette_group_icon("AI"), "zap")
  assert_eq(palette_group_icon("其它"), "more-horizontal")
  for group in ["导航", "文件", "视图", "编辑", "AI", "其它"] {
    assert_true(@views.lucide_has(palette_group_icon(group)))
  }
  assert_eq(palette_mode_shortcut(PaletteMode::Files), "⌘P")
  assert_eq(palette_mode_shortcut(PaletteMode::Commands), "⌘⇧P")
  assert_eq(palette_mode_shortcut(PaletteMode::Search), "⌘⇧F")
  assert_eq(palette_mode_shortcut(PaletteMode::Layout), "⌘⇧L")
}

///|
test "quick-open prefixes select line, symbol and recent scopes" {
  let model = palette_test_model()
  model.palette_mode = PaletteMode::Files
  model.palette_query = ":12"
  assert_true(palette_prefix(model) is LinePrefix)
  assert_eq(palette_scoped_query(model), "12")
  model.palette_query = "@保存"
  assert_true(palette_prefix(model) is SymbolPrefix)
  assert_eq(palette_scoped_query(model), "保存")
  model.palette_query = "~设计"
  assert_true(palette_prefix(model) is RecentPrefix)
  assert_eq(palette_scoped_query(model), "设计")
  model.palette_query = "设计"
  assert_true(palette_prefix(model) is NoPrefix)
  // Other tabs keep their own semantics: a colon there is literal text.
  model.palette_mode = PaletteMode::Commands
  model.palette_query = ":12"
  assert_true(palette_prefix(model) is NoPrefix)
}

///|
test "symbol scope searches headings with source positions" {
  let model = palette_test_model()
  palette_seed(
    model, "notes/design.md", "# 设计\n\n正文\n\n## 保存流程\n\n内容",
  )
  model.palette_mode = PaletteMode::Files
  model.palette_query = "@保存"
  let hits = palette_symbol_results(model)
  assert_eq(hits.length(), 1)
  assert_eq(hits[0].title, "保存流程")
  assert_eq(hits[0].path, "notes/design.md")
  assert_eq(hits[0].line, 5)
  assert_true(hits[0].offset > 0)
  // A bare @ lists every heading in the workspace.
  model.palette_query = "@"
  assert_eq(palette_result_count(model), 2)
}

///|
test "recent scope lists only recently opened files in recency order" {
  let model = palette_test_model()
  palette_seed(model, "notes/alpha.md", "# Alpha\n")
  palette_seed(model, "notes/beta.md", "# Beta\n")
  palette_seed(model, "notes/gamma.md", "# Gamma\n")
  model.recent_paths = ["notes/beta.md", "notes/gamma.md"]
  model.palette_mode = PaletteMode::Files
  model.palette_query = "~"
  let hits = palette_recent_results(model)
  assert_eq(hits.length(), 2)
  assert_eq(hits[0].path, "notes/beta.md")
  assert_eq(hits[1].path, "notes/gamma.md")
  model.palette_query = "~beta"
  assert_eq(palette_recent_results(model).length(), 1)
  // The scope never reaches outside the recent stack.
  model.palette_query = "~alpha"
  assert_eq(palette_recent_results(model).length(), 0)
}

///|
test "line scope resolves the active document and rejects non-numbers" {
  let model = palette_test_model()
  let path = "notes/design.md"
  let text = "one\ntwo\nthree\n"
  ignore(
    model.store.open(
      path,
      text,
      @domain.content_revision(text),
      @workbench.NoteEdit,
    ),
  )
  model.layout.groups[0].open(path, @workbench.NoteEdit, false)
  model.palette_mode = PaletteMode::Files
  model.palette_query = ":2"
  assert_eq(palette_result_count(model), 1)
  match palette_line_target(model) {
    Some((target, line)) => {
      assert_eq(target, path)
      assert_eq(line, 2)
    }
    None => fail("expected the active document to resolve a line")
  }
  model.palette_query = ":abc"
  assert_eq(palette_result_count(model), 0)
  model.palette_query = ":"
  assert_eq(palette_result_count(model), 0)
}
