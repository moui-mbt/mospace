///|
fn navigation_test_model() -> AppModel {
  let queue : @aqueue.Queue[Job] = @aqueue.Queue::Queue(kind=Unbounded)
  AppModel::new("/tmp/mospace-navigation-test", queue)
}

///|
fn active_view(model : AppModel) -> @workbench.DocumentView {
  match model.layout.groups[model.layout.active_group].active_tab() {
    Some(tab) => tab.view
    None => @workbench.NoteEdit
  }
}

///|
test "recent paths push, merge and parse defensively" {
  let pushed = recent_paths_push(["notes/b.md", "notes/c.md"], "notes/a.md", 2)
  assert_eq(pushed, ["notes/a.md", "notes/b.md"])
  let bumped = recent_paths_push(pushed, "notes/b.md", 2)
  assert_eq(bumped, ["notes/b.md", "notes/a.md"])
  let merged = recent_paths_merge(
    ["notes/b.md", "notes/c.md"],
    ["notes/a.md"],
    3,
  )
  assert_eq(merged, ["notes/a.md", "notes/b.md", "notes/c.md"])
  let parsed = recent_paths_from_text(
    "/absolute.md\nnotes/a.md\n../escape.md\n\nnotes/a.md",
  )
  assert_eq(parsed, ["notes/a.md"])
}

///|
test "wiki link text uses a path target and readable alias" {
  assert_eq(
    copy_wikilink_text("notes/设计.md").unwrap(),
    "[[notes/设计|设计]]",
  )
  assert_true(copy_wikilink_text("src/save.mbt") is None)
  assert_true(copy_wikilink_text("") is None)
}

///|
test "loading an open dirty document keeps the local draft" {
  let model = navigation_test_model()
  let services = @services.AppServices::unavailable()
  ignore(
    model.store.open(
      "notes/a.md",
      "# 磁盘",
      @domain.content_revision("# 磁盘"),
      @workbench.NoteEdit,
    ),
  )
  ignore(model.store.set_draft("notes/a.md", "# 本地草稿"))
  let loaded : @filesystem.LoadedFile = {
    path: "notes/a.md",
    text: "# 磁盘",
    encoding: @filesystem.Utf8,
    line_ending: @filesystem.Lf,
    revision: @domain.content_revision("# 磁盘"),
    size: 3L,
    had_lone_cr: false,
  }
  let (next, _) = update(model, FileLoaded("notes/a.md", Ok(loaded)), services)
  assert_eq(next.store.get("notes/a.md").unwrap().draft, "# 本地草稿")
  assert_true(next.status.contains("保留未保存修改"))
}

///|
test "history back and forward activate the previous document" {
  let model = navigation_test_model()
  let services = @services.AppServices::unavailable()
  for path in ["notes/a.md", "notes/b.md"] {
    let text = "# " + path
    ignore(
      model.store.open(
        path,
        text,
        @domain.content_revision(text),
        @workbench.NoteEdit,
      ),
    )
    model.layout.groups[0].open(path, @workbench.NoteEdit, false)
  }
  model.history.visit({ path: "notes/a.md", offset: 0, })
  model.history.visit({ path: "notes/b.md", offset: 0, })
  model.layout.groups[0].active = 1
  let (back, _) = update(model, BackRequested, services)
  assert_eq(back.active_path(), "notes/a.md")
  let (forward, _) = update(back, ForwardRequested, services)
  assert_eq(forward.active_path(), "notes/b.md")
}

///|
test "tab navigation wraps within the active group" {
  let model = navigation_test_model()
  let services = @services.AppServices::unavailable()
  for path in ["notes/a.md", "notes/b.md"] {
    let text = "# " + path
    ignore(
      model.store.open(
        path,
        text,
        @domain.content_revision(text),
        @workbench.NoteEdit,
      ),
    )
    model.layout.groups[0].open(path, @workbench.NoteEdit, false)
  }
  model.layout.groups[0].active = 0
  let (next, _) = update(model, NextTabRequested, services)
  assert_eq(next.active_path(), "notes/b.md")
  let (wrapped, _) = update(next, NextTabRequested, services)
  assert_eq(wrapped.active_path(), "notes/a.md")
  let (previous, _) = update(wrapped, PrevTabRequested, services)
  assert_eq(previous.active_path(), "notes/b.md")
}

///|
test "palette selection opens a file and runs a command" {
  let model = navigation_test_model()
  let services = @services.AppServices::unavailable()
  let text = "# A"
  model.index.upsert(
    @index.extract_markdown("notes/a.md", text, @domain.content_revision(text)),
  )
  ignore(
    model.store.open(
      "notes/a.md",
      text,
      @domain.content_revision(text),
      @workbench.NoteEdit,
    ),
  )
  model.layout.groups[0].open("notes/a.md", @workbench.NoteEdit, false)
  model.palette_open = true
  model.palette_mode = PaletteMode::Files
  let (opened, _) = update(model, PaletteRunSelected, services)
  assert_false(opened.palette_open)
  assert_eq(opened.active_path(), "notes/a.md")
  let command_model = navigation_test_model()
  command_model.palette_open = true
  command_model.palette_mode = PaletteMode::Commands
  command_model.palette_query = "切换源码"
  let (ran, _) = update(command_model, PaletteRunSelected, services)
  assert_true(ran.note_source_mode)
  let reading_model = navigation_test_model()
  ignore(
    reading_model.store.open(
      "notes/a.md",
      "# A",
      @domain.content_revision("# A"),
      @workbench.NoteEdit,
    ),
  )
  reading_model.layout.groups[0].open("notes/a.md", @workbench.NoteEdit, false)
  let (reading, _) = update(reading_model, ToggleReadMode, services)
  assert_true(active_view(reading) is @workbench.NoteRead)
  assert_false(reading.note_source_mode)
  let (source_again, _) = update(reading, ToggleSourceMode, services)
  assert_true(active_view(source_again) is @workbench.NoteEdit)
  assert_true(source_again.note_source_mode)
  let (reading_again, _) = update(source_again, ToggleReadMode, services)
  assert_true(active_view(reading_again) is @workbench.NoteRead)
  assert_false(reading_again.note_source_mode)
  assert_false(ran.palette_open)
}

///|
test "search tag fills the query and filters the index" {
  let model = navigation_test_model()
  let services = @services.AppServices::unavailable()
  let text = "---\ntags: [架构]\n---\n# A\n\n#架构"
  model.index.upsert(
    @index.extract_markdown("notes/a.md", text, @domain.content_revision(text)),
  )
  let (next, _) = update(model, SearchTag("架构"), services)
  assert_eq(next.search_query, "tag:架构")
  assert_eq(next.search_results.length(), 1)
}

///|
test "activating a tab in the other split group focuses that pane" {
  let model = navigation_test_model()
  let services = @services.AppServices::unavailable()
  for path in ["notes/a.md", "notes/b.md"] {
    let text = "# " + path
    ignore(
      model.store.open(
        path,
        text,
        @domain.content_revision(text),
        @workbench.NoteEdit,
      ),
    )
  }
  model.layout.groups[0].open("notes/a.md", @workbench.NoteEdit, true)
  model.layout = model.layout.split()
  model.layout.groups[1].open("notes/b.md", @workbench.NoteEdit, false)
  assert_eq(model.layout.active_group, 1)
  let (next, _) = update(model, ActivateTabInGroup(0, "notes/a.md"), services)
  assert_eq(next.layout.active_group, 0)
  assert_eq(next.active_path(), "notes/a.md")
  assert_eq(next.status, "已打开 notes/a.md")
}

///|
test "a click in the body of a background split pane focuses it" {
  let model = navigation_test_model()
  let services = @services.AppServices::unavailable()
  model.layout.groups[0].open("notes/a.md", @workbench.NoteEdit, true)
  model.layout = model.layout.split()
  model.layout.groups[1].open("notes/b.md", @workbench.NoteEdit, false)
  assert_eq(model.layout.active_group, 1)
  let (focused, _) = update(model, FocusGroup(0), services)
  assert_eq(focused.layout.active_group, 0)
  assert_eq(focused.active_path(), "notes/a.md")
  // Clicking the already active pane and out-of-range indexes stay quiet.
  let (same, _) = update(focused, FocusGroup(0), services)
  assert_eq(same.layout.active_group, 0)
  let (ignored, _) = update(focused, FocusGroup(7), services)
  assert_eq(ignored.layout.active_group, 0)
  assert_eq(ignored.active_path(), "notes/a.md")
}

///|
test "a link click in a background pane focuses it before navigating" {
  let model = navigation_test_model()
  let services = @services.AppServices::unavailable()
  let quoted = "# B\n\n参见 [[notes/a|A]]。\n"
  for path in ["notes/a.md", "notes/b.md"] {
    let text = if path == "notes/b.md" { quoted } else { "# A\n" }
    ignore(
      model.store.open(
        path,
        text,
        @domain.content_revision(text),
        @workbench.NoteEdit,
      ),
    )
    model.index.upsert(
      @index.extract_markdown(path, text, @domain.content_revision(text)),
    )
  }
  model.layout.groups[0].open("notes/a.md", @workbench.NoteEdit, true)
  model.layout = model.layout.split()
  model.layout.groups[1].open("notes/b.md", @workbench.NoteEdit, false)
  assert_eq(model.layout.active_group, 1)
  let (next, _) = update(
    model,
    LinkTargetClickedInGroup(0, "notes/b.md", "notes/a.md"),
    services,
  )
  assert_eq(next.layout.active_group, 0)
  assert_eq(next.layout.groups[0].active_tab().unwrap().path, "notes/a.md")
  // The pane the reader clicked stops being a read-only preview.
  assert_eq(next.active_path(), "notes/a.md")
  assert_eq(next.layout.groups[1].active_tab().unwrap().path, "notes/b.md")
}

///|
test "reading mode is per pane and survives reopening and restart" {
  let model = navigation_test_model()
  let services = @services.AppServices::unavailable()
  for path in ["notes/a.md", "notes/b.md"] {
    let text = "# " + path
    ignore(
      model.store.open(
        path,
        text,
        @domain.content_revision(text),
        @workbench.NoteEdit,
      ),
    )
  }
  model.layout.groups[0].open("notes/a.md", @workbench.NoteEdit, true)
  model.layout = model.layout.split()
  model.layout.groups[1].open("notes/b.md", @workbench.NoteEdit, false)
  assert_eq(model.layout.active_group, 1)
  let (right_read, _) = update(model, ToggleReadMode, services)
  assert_true(active_view(right_read) is @workbench.NoteRead)
  assert_true(right_read.layout.groups[0].tabs[0].view is @workbench.NoteEdit)
  let encoded = @workbench.layout_to_json_string(right_read.layout)
  assert_true(encoded.contains("note-read"))
  let restored = @workbench.layout_from_json_string(encoded).unwrap()
  assert_true(restored.groups[1].tabs[1].view is @workbench.NoteRead)
  // Clicking the same file in the sidebar again keeps the pane reading.
  let (reopened, _) = update(
    right_read,
    OpenLocation("notes/b.md", 0),
    services,
  )
  assert_true(active_view(reopened) is @workbench.NoteRead)
  assert_eq(reopened.layout.active_group, 1)
}

///|
test "focus mode hides columns without rewriting the saved layout" {
  let model = navigation_test_model()
  let services = @services.AppServices::unavailable()
  assert_false(model.focus_mode)
  assert_true(model.layout.show_left)
  assert_true(model.layout.show_right)
  let (focused, _) = update(model, ToggleFocusMode, services)
  assert_true(focused.focus_mode)
  // Transient: the saved layout keeps the user's column choices, so the next
  // launch still opens the workspace they configured.
  assert_true(focused.layout.show_left)
  assert_true(focused.layout.show_right)
  assert_eq(
    focused.status,
    "专注模式：文件栏与检查器已隐藏，⌘⇧D 退出。",
  )
  let mut focus_label = ""
  for command in app_commands(focused) {
    if command.id == "focus-mode" {
      focus_label = command.label
    }
  }
  assert_eq(focus_label, "退出专注模式")
  let (restored, _) = update(focused, ToggleFocusMode, services)
  assert_false(restored.focus_mode)
  assert_eq(restored.status, "已退出专注模式。")
  assert_true(restored.layout.show_left)
}

///|
test "inspector visibility toggles and reopens from inspector commands" {
  let model = navigation_test_model()
  let services = @services.AppServices::unavailable()
  assert_true(model.layout.show_right)
  let command = find_app_command(app_commands(model), "toggle-inspector")
  match command {
    Some(command) => assert_eq(command.shortcut.unwrap().display(), "⌘⌥I")
    None => assert_true(false)
  }
  let (hidden, _) = update(model, ToggleInspector, services)
  assert_false(hidden.layout.show_right)
  assert_eq(hidden.status, "检查器已隐藏，⌘⌥I 恢复。")
  let (shown, _) = update(hidden, ToggleInspector, services)
  assert_true(shown.layout.show_right)
  assert_eq(shown.status, "已显示检查器。")
  let (hidden_again, _) = update(shown, ToggleInspector, services)
  assert_false(hidden_again.layout.show_right)
  // A palette command that selects an inspector page must reveal the panel.
  let (revealed, _) = update(
    hidden_again,
    SetInspectorTab(InspectorTab::Trash),
    services,
  )
  assert_true(revealed.layout.show_right)
  assert_true(revealed.inspector_tab is Trash)
  assert_eq(revealed.status, "已显示检查器。")
  // The AI rail button is a second path back to a hidden inspector.
  let (ai_revealed, _) = update(hidden_again, ToggleAiPanel, services)
  assert_true(ai_revealed.layout.show_right)
  assert_true(ai_revealed.inspector_tab is Ai)
  assert_eq(ai_revealed.status, "已显示检查器。")
}

///|
test "column commands leave focus mode before revealing panels" {
  let services = @services.AppServices::unavailable()
  let model = navigation_test_model()
  let (focused, _) = update(model, ToggleFocusMode, services)
  assert_true(focused.focus_mode)
  let (restored, _) = update(focused, ToggleInspector, services)
  assert_false(restored.focus_mode)
  assert_true(restored.layout.show_right)
  assert_eq(restored.status, "已退出专注模式，检查器已显示。")
  // A palette page command must leave focus too, otherwise the status claims
  // the inspector is visible while focus mode still hides the column.
  let model2 = navigation_test_model()
  model2.layout.show_right = false
  let (focused2, _) = update(model2, ToggleFocusMode, services)
  let (revealed, _) = update(
    focused2,
    SetInspectorTab(InspectorTab::Links),
    services,
  )
  assert_false(revealed.focus_mode)
  assert_true(revealed.layout.show_right)
  assert_true(revealed.inspector_tab is Links)
  assert_eq(revealed.status, "已退出专注模式，检查器已显示。")
  // The AI rail entry also leaves focus and opens directly on AI.
  let model3 = navigation_test_model()
  model3.layout.show_right = false
  model3.inspector_tab = InspectorTab::Links
  let (focused3, _) = update(model3, ToggleFocusMode, services)
  let (ai, _) = update(focused3, ToggleAiPanel, services)
  assert_false(ai.focus_mode)
  assert_true(ai.layout.show_right)
  assert_true(ai.inspector_tab is Ai)
  assert_eq(ai.status, "已退出专注模式，检查器已显示。")
  // The file column follows the same rule: an explicit column command is a
  // request to see the column, not to flip a flag hidden by focus mode.
  let model4 = navigation_test_model()
  let (focused4, _) = update(model4, ToggleFocusMode, services)
  let (sidebar, _) = update(focused4, ToggleSidebar, services)
  assert_false(sidebar.focus_mode)
  assert_true(sidebar.layout.show_left)
  assert_eq(sidebar.status, "已退出专注模式，文件栏已显示。")
}

///|
test "closing a split merges both groups' tabs" {
  let model = navigation_test_model()
  let services = @services.AppServices::unavailable()
  model.layout.groups[0].open("notes/a.md", @workbench.NoteEdit, true)
  model.layout = model.layout.split()
  model.layout.groups[1].open("notes/b.md", @workbench.NoteEdit, false)
  let (next, _) = update(model, CloseSplitRequested, services)
  assert_eq(next.layout.groups.length(), 1)
  assert_eq(next.layout.groups[0].tabs.length(), 2)
  assert_eq(next.active_path(), "notes/a.md")
}
