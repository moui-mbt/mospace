///|
fn test_model() -> @app.AppModel {
  let queue : @aqueue.Queue[@app.Job] = @aqueue.Queue::Queue(kind=Unbounded)
  @app.AppModel::new("/tmp/mospace-test", queue)
}

///|
test "selecting a file sets the rename source" {
  let model = test_model()
  let services = @services.AppServices::unavailable()
  let (next, _) = @app.update(model, SelectFile("notes/a.md"), services)
  assert_eq(next.rename_source, "notes/a.md")
  assert_eq(next.rename_target, "")
  let group = next.layout.groups[next.layout.active_group]
  assert_eq(group.active_tab().unwrap().path, "notes/a.md")
}

///|
test "draft changes update search without opening a document" {
  let model = test_model()
  let services = @services.AppServices::unavailable()
  ignore(
    model.store.open(
      "notes/a.md",
      "# 旧",
      @domain.content_revision("# 旧"),
      @workbench.NoteEdit,
    ),
  )
  let (next, _) = @app.update(
    model,
    DraftChanged("notes/a.md", "# 新内容"),
    services,
  )
  assert_eq(next.store.get("notes/a.md").unwrap().draft, "# 新内容")
}

///|
test "provider fields are session-only model state" {
  let model = test_model()
  let services = @services.AppServices::unavailable()
  let (next, _) = @app.update(
    model,
    ProviderEndpointChanged("http://127.0.0.1:1234/v1"),
    services,
  )
  assert_eq(next.provider.endpoint, "http://127.0.0.1:1234/v1")
  assert_false(next.provider.is_configured())
}

///|
test "layout toggles and split are reflected in the model" {
  let model = test_model()
  let services = @services.AppServices::unavailable()
  let (next, _) = @app.update(model, SplitRequested, services)
  assert_eq(next.layout.groups.length(), 2)
  let (closed, _) = @app.update(next, CloseSplitRequested, services)
  assert_eq(closed.layout.groups.length(), 1)
  let (ai, _) = @app.update(closed, ToggleAiPanel, services)
  assert_true(ai.layout.show_ai)
}

///|
test "workspace scan indexes unopened notes and backlinks" {
  let root = "/tmp/mospace-app-index-" + @env.now().to_string()
  @filesystem.create_directory_sync(root, "") catch {
    _ => fail("cannot create test workspace")
  }
  @filesystem.create_directory_sync(root, "notes") catch {
    _ => fail("cannot create notes directory")
  }
  let design_path = root + "/notes/设计.md"
  let quote_path = root + "/notes/引用.md"
  ignore(
    @filesystem.write_text_sync(
      root,
      "notes/设计.md",
      "# 设计\n\n保存流程。",
      @filesystem.Utf8,
      @filesystem.Lf,
      @domain.Revision::zero(),
    ) catch {
      _ => fail("cannot seed design")
    },
  )
  ignore(
    @filesystem.write_text_sync(
      root,
      "notes/引用.md",
      "参见 [[设计]]。",
      @filesystem.Utf8,
      @filesystem.Lf,
      @domain.Revision::zero(),
    ) catch {
      _ => fail("cannot seed quote")
    },
  )
  let queue : @aqueue.Queue[@app.Job] = @aqueue.Queue::Queue(kind=Unbounded)
  let model = @app.AppModel::new(root, queue)
  model.index_workspace()
  let backlinks = model.index.backlinks("notes/设计.md")
  assert_eq(backlinks.length(), 1)
  assert_eq(backlinks[0].source, "notes/引用.md")
  let hits = @index.search(model.index, "保存流程", 10)
  assert_eq(hits.length(), 1)
  ignore(design_path)
  ignore(quote_path)
}

///|
test "file load, draft and save messages update the workbench" {
  let model = test_model()
  let services = @services.AppServices::unavailable()
  let loaded : @filesystem.LoadedFile = {
    path: "notes/a.md",
    text: "# A",
    encoding: @filesystem.Utf8,
    line_ending: @filesystem.Lf,
    revision: @domain.content_revision("# A"),
    size: 3L,
    had_lone_cr: false,
  }
  let (opened, _) = @app.update(
    model,
    FileLoaded("notes/a.md", Ok(loaded)),
    services,
  )
  assert_eq(opened.store.get("notes/a.md").unwrap().draft, "# A")
  assert_eq(@index.search(opened.index, "A", 10).length(), 1)
  let (edited, _) = @app.update(
    opened,
    DraftChanged("notes/a.md", "# A changed"),
    services,
  )
  assert_true(edited.store.get("notes/a.md").unwrap().is_dirty())
  let saved : @filesystem.SaveResult = {
    revision: @domain.content_revision("# A changed"),
    wrote: true,
    size: 11L,
  }
  let (after, _) = @app.update(
    edited,
    FileSaved("notes/a.md", Ok(saved)),
    services,
  )
  assert_false(after.store.get("notes/a.md").unwrap().is_dirty())
  assert_eq(after.store.get("notes/a.md").unwrap().revision, saved.revision)
}

///|
test "code line range and find helpers" {
  let source = "fn save() {\n  write(temp)\n  rename(temp, path)\n}\n"
  let lines = @app.code_line_texts(source)
  assert_eq(lines.length(), 5)
  assert_eq(lines[0], "fn save() {")
  assert_eq(@app.code_line_text(source, 2), "  write(temp)")
  assert_eq(
    @app.code_range_text(source, 2, 3),
    "  write(temp)\n  rename(temp, path)",
  )
  assert_eq(@app.code_find_lines(source, "temp"), [2, 3])
  assert_eq(@app.code_find_lines(source, "不存在"), [])
}

///|
async test "ai worker job emits parsed answer" {
  if @env.get_env_var("MOSPACE_AI_PROBE").unwrap_or("") != "1" {
    return
  }
  let config : @ai.ProviderConfig = {
    endpoint: "http://127.0.0.1:8765",
    model: "test-model",
    api_key: "test-key",
    timeout_ms: 5000,
    max_output_tokens: 128,
  }
  let received : Array[@app.Msg] = []
  let job : @app.Job = Ai(
    config~,
    messages=[@ai.ChatMessage::user("保存流程是什么？")],
    request_id=1UL,
    emit=msg => received.push(msg),
  )
  @app.run_job(job)
  assert_eq(received.length(), 1)
  match received[0] {
    AiFinished(1UL, Ok(text)) => assert_true(text.contains("保存流程"))
    _ => fail("unexpected AI job result")
  }
}

///|
test "code language falls back to plain text" {
  assert_eq(@app.code_language("a.mbt"), "moonbit")
  assert_eq(@app.code_language("a.py"), "python")
  assert_eq(@app.code_language("a.rs"), "rust")
  assert_eq(@app.code_language("a.unknown"), "plain")
}

///|
test "note transaction updates session draft and per-document history" {
  let model = test_model()
  let services = @services.AppServices::unavailable()
  ignore(
    model.store.open(
      "a.md",
      "one",
      @domain.content_revision("one"),
      @workbench.NoteEdit,
    ),
  )
  model.layout.groups[0].open("a.md", @workbench.NoteEdit, false)
  model.note_sessions["a.md"] = @moui_richtext.MarkdownDocumentSession::new(
    "one",
  )
  let transaction = @moui_richtext.MarkdownEditTransaction::from_sources(
    "one", "one two",
  )
  let (next, _) = @app.update(
    model,
    NoteTransaction("a.md", transaction),
    services,
  )
  assert_eq(next.store.get("a.md").unwrap().draft, "one two")
  assert_eq(next.note_sessions.get("a.md").unwrap().source(), "one two")
  assert_true(next.histories.get("a.md").unwrap().can_undo())
  let (undone, _) = @app.update(next, UndoRequested, services)
  assert_eq(undone.store.get("a.md").unwrap().draft, "one")
  let (redone, _) = @app.update(undone, RedoRequested, services)
  assert_eq(redone.store.get("a.md").unwrap().draft, "one two")
}

///|
test "note find selects matches and advances" {
  let model = test_model()
  let services = @services.AppServices::unavailable()
  let text = "保存流程\n\n另一个流程"
  ignore(
    model.store.open(
      "a.md",
      text,
      @domain.content_revision(text),
      @workbench.NoteEdit,
    ),
  )
  model.layout.groups[0].open("a.md", @workbench.NoteEdit, false)
  model.note_sessions["a.md"] = @moui_richtext.MarkdownDocumentSession::new(
    text,
  )
  let (found, _) = @app.update(model, NoteFindChanged("流程"), services)
  assert_eq(found.note_find_offsets.length(), 2)
  assert_eq(found.note_sel_start, 2)
  assert_eq(found.note_sel_end, 4)
  let first_start = found.note_sel_start
  let (next, _) = @app.update(found, NoteFindNext, services)
  assert_true(next.note_sel_start > first_start)
  let (prev, _) = @app.update(next, NoteFindPrev, services)
  assert_eq(prev.note_sel_start, 2)
}
