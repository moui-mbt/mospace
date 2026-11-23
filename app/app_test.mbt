///|
fn test_model() -> @app.AppModel {
  let queue : @aqueue.Queue[@app.Job] = @aqueue.Queue::Queue(kind=Unbounded)
  @app.AppModel::new("/tmp/mospace-test", queue)
}

///|
fn remote_listing(
  path : String,
  entries : Array[@remote.Entry],
) -> @remote.Listing {
  { path, parent: @remote.parent_path(path), entries, }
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
}

///|
test "layout presets and pane focus are applied through the update loop" {
  let model = test_model()
  let services = @services.AppServices::unavailable()
  let (grid, _) = @app.update(
    model,
    ApplyLayoutPreset(@workbench.Grid),
    services,
  )
  assert_eq(grid.layout.groups.length(), 4)
  assert_eq(grid.layout.panes.leaf_count(), 4)
  assert_eq(grid.layout.panes.document_order(), [0, 1, 2, 3])
  assert_true(grid.status.contains("四宫格"))
  let (previous, _) = @app.update(grid, FocusPaneStep(-1), services)
  assert_eq(previous.layout.active_group, 2)
  assert_true(previous.status.contains("文档分区"))
  // Clicking a document in the active group must pull focus back from a
  // terminal pane; the group index alone did not change in that case.
  previous.layout = previous.layout.open_terminal()
  assert_true(
    previous.layout.panes.leaf_kind(previous.layout.active_pane)
    is Some(@workbench.Terminal),
  )
  let (refocused, _) = @app.update(previous, FocusGroup(0), services)
  assert_true(
    refocused.layout.panes.leaf_kind(refocused.layout.active_pane)
    is Some(@workbench.Document(0)),
  )
}

///|
test "dragging a pane grip docks it from the rendered pane frames" {
  let model = test_model()
  let services = @services.AppServices::unavailable()
  let (grid, _) = @app.update(
    model,
    ApplyLayoutPreset(@workbench.Grid),
    services,
  )
  // A view pass records the resolved split frames. The drag hit-test consumes
  // exactly these window points, so the test exercises the real pipeline.
  ignore(@app.root(grid, 1280.0, 800.0))
  assert_eq(grid.pane_bounds.length(), 4)
  let source = grid.layout.panes.find_document(0).unwrap()
  let target = grid.layout.panes.find_document(2).unwrap()
  let mut source_bounds : @app.PaneBounds? = None
  let mut target_bounds : @app.PaneBounds? = None
  for bounds in grid.pane_bounds {
    if bounds.pane == source {
      source_bounds = Some(bounds)
    }
    if bounds.pane == target {
      target_bounds = Some(bounds)
    }
  }
  let from = source_bounds.unwrap()
  let to = target_bounds.unwrap()
  let start = @core.Point::new(
    x=from.x + from.width / 2.0,
    y=from.y + from.height / 2.0,
  )
  let (started, _) = @app.update(
    grid,
    PaneDrag(source, @core.DragGesturePhase::Started, start),
    services,
  )
  assert_true(started.pane_drag is Some(_))
  let over_edge = @core.Point::new(x=to.x + 2.0, y=to.y + to.height / 2.0)
  let (moved, _) = @app.update(
    started,
    PaneDrag(source, @core.DragGesturePhase::Changed, over_edge),
    services,
  )
  assert_true(
    moved.pane_drag is Some(drag) &&
    drag.target == target &&
    drag.zone == @workbench.PaneDropZone::Left,
  )
  let (dropped, _) = @app.update(
    moved,
    PaneDrag(source, @core.DragGesturePhase::Ended, over_edge),
    services,
  )
  assert_true(dropped.pane_drag is None)
  assert_eq(dropped.layout.panes.document_order(), [1, 0, 2, 3])
  assert_true(dropped.status.contains("左侧"))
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
    truncated: false,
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
  assert_eq(found.note_find_matches.length(), 2)
  assert_eq(found.note_sel_start, 2)
  assert_eq(found.note_sel_end, 4)
  let first_start = found.note_sel_start
  let (next, _) = @app.update(found, NoteFindNext, services)
  assert_true(next.note_sel_start > first_start)
  let (prev, _) = @app.update(next, NoteFindPrev, services)
  assert_eq(prev.note_sel_start, 2)
}

///|
test "link target click opens notes at headings and reports missing targets" {
  let root = "/tmp/mospace-app-links-" + @env.now().to_string()
  @filesystem.create_directory_sync(root, "") catch {
    _ => fail("cannot create link workspace")
  }
  @filesystem.create_directory_sync(root, "notes") catch {
    _ => fail("cannot create notes directory")
  }
  ignore(
    @filesystem.write_text_sync(
      root,
      "notes/设计.md",
      "# 设计\n\n## 保存流程\n\n正文。\n",
      @filesystem.Utf8,
      @filesystem.Lf,
      @domain.Revision::zero(),
    ) catch {
      _ => fail("cannot seed design note")
    },
  )
  ignore(
    @filesystem.write_text_sync(
      root,
      "notes/引用.md",
      "参见 [[设计#保存流程]]。\n",
      @filesystem.Utf8,
      @filesystem.Lf,
      @domain.Revision::zero(),
    ) catch {
      _ => fail("cannot seed quote note")
    },
  )
  let queue : @aqueue.Queue[@app.Job] = @aqueue.Queue::Queue(kind=Unbounded)
  let model = @app.AppModel::new(root, queue)
  model.index_workspace()
  let services = @services.AppServices::unavailable()
  let (opened, _) = @app.update(
    model,
    LinkTargetClicked("notes/引用.md", "设计.md#保存流程"),
    services,
  )
  let group = opened.layout.groups[opened.layout.active_group]
  assert_eq(group.tabs[group.active].path, "notes/设计.md")
  // A small note finishes its guarded read inline, so the pending target is
  // applied before update returns instead of waiting for a later FileLoaded.
  assert_true(opened.pending_location is None)
  let record = opened.index.get("notes/设计.md").unwrap()
  let heading = record.headings[1].from
  assert_eq(opened.note_sel_start, heading)
  assert_eq(opened.note_sel_end, heading)
  let active_before = group.active
  let (missing, _) = @app.update(
    opened,
    LinkTargetClicked("notes/引用.md", "notes/不存在.md"),
    services,
  )
  assert_eq(
    missing.layout.groups[missing.layout.active_group].active,
    active_before,
  )
  assert_true(missing.status.contains("链接目标不存在"))
  let (wiki_opened, _) = @app.update(
    opened,
    LinkTargetClicked(
      "notes/引用.md",
      @moui_richtext.MarkdownWikiLinkOptions::new("mospace-wiki:").resolve(
        "设计#保存流程",
      ),
    ),
    services,
  )
  let wiki_group = wiki_opened.layout.groups[wiki_opened.layout.active_group]
  assert_eq(wiki_group.tabs[wiki_group.active].path, "notes/设计.md")
  // The target document is already open, so the wiki link jumps in place.
  assert_true(wiki_opened.pending_location is None)
  assert_eq(wiki_opened.note_sel_start, heading)
}

///|
test "editor link click reports ambiguous wiki names without navigating" {
  let root = "/tmp/mospace-app-ambiguous-" + @env.now().to_string()
  @filesystem.create_directory_sync(root, "") catch {
    _ => fail("cannot create ambiguity workspace")
  }
  @filesystem.create_directory_sync(root, "notes") catch {
    _ => fail("cannot create notes directory")
  }
  @filesystem.create_directory_sync(root, "a") catch {
    _ => fail("cannot create first folder")
  }
  @filesystem.create_directory_sync(root, "b") catch {
    _ => fail("cannot create second folder")
  }
  ignore(
    @filesystem.write_text_sync(
      root,
      "notes/多义.md",
      "参见 [[同名]]。\n",
      @filesystem.Utf8,
      @filesystem.Lf,
      @domain.Revision::zero(),
    ) catch {
      _ => fail("cannot seed source note")
    },
  )
  ignore(
    @filesystem.write_text_sync(
      root,
      "a/同名.md",
      "# A\n",
      @filesystem.Utf8,
      @filesystem.Lf,
      @domain.Revision::zero(),
    ) catch {
      _ => fail("cannot seed first target")
    },
  )
  ignore(
    @filesystem.write_text_sync(
      root,
      "b/同名.md",
      "# B\n",
      @filesystem.Utf8,
      @filesystem.Lf,
      @domain.Revision::zero(),
    ) catch {
      _ => fail("cannot seed second target")
    },
  )
  let queue : @aqueue.Queue[@app.Job] = @aqueue.Queue::Queue(kind=Unbounded)
  let model = @app.AppModel::new(root, queue)
  model.index_workspace()
  let occurrences = model.index.get("notes/多义.md").unwrap().links
  assert_eq(occurrences.length(), 1)
  let occurrence = occurrences[0]
  let services = @services.AppServices::unavailable()
  let (ambiguous, _) = @app.update(
    model,
    LinkAtOffsetClicked("notes/多义.md", occurrence.span_from),
    services,
  )
  assert_true(ambiguous.status.contains("链接有多个匹配"))
  let active = ambiguous.layout.groups[ambiguous.layout.active_group].active
  let (plain, _) = @app.update(
    ambiguous,
    LinkAtOffsetClicked("notes/多义.md", occurrence.span_to + 20),
    services,
  )
  assert_eq(plain.layout.groups[plain.layout.active_group].active, active)
  assert_eq(plain.status, ambiguous.status)
}

///|
async test "trash jobs list, restore and empty preserved files" {
  let root = "/tmp/mospace-app-trash-" + @env.now().to_string()
  @filesystem.create_directory_sync(root, "") catch {
    _ => fail("cannot create trash workspace")
  }
  @filesystem.create_directory_sync(root, "notes") catch {
    _ => fail("cannot create notes directory")
  }
  ignore(
    @filesystem.write_text_sync(
      root,
      "notes/草稿.md",
      "# 草稿\n",
      @filesystem.Utf8,
      @filesystem.Lf,
      @domain.Revision::zero(),
    ) catch {
      _ => fail("cannot seed trashed note")
    },
  )
  let queue : @aqueue.Queue[@app.Job] = @aqueue.Queue::Queue(kind=Unbounded)
  let model = @app.AppModel::new(root, queue)
  model.index_workspace()
  let services = @services.AppServices::unavailable()
  ignore(
    @filesystem.move_to_trash_sync(root, "notes/草稿.md", "20260101-000000") catch {
      _ => fail("cannot move note to trash")
    },
  )
  let list_msgs : Array[@app.Msg] = []
  @app.run_job(ListTrash(root~, emit=msg => list_msgs.push(msg)))
  assert_eq(list_msgs.length(), 1)
  let (listed, _) = @app.update(model, list_msgs[0], services)
  assert_eq(listed.trash_entries.length(), 1)
  let entry = listed.trash_entries[0]
  assert_eq(entry.path, "notes/草稿.md")
  assert_eq(entry.stamp, "20260101-000000")
  let restore_msgs : Array[@app.Msg] = []
  @app.run_job(RestoreTrash(root~, entry~, emit=msg => restore_msgs.push(msg)))
  assert_eq(restore_msgs.length(), 1)
  let (restored, _) = @app.update(listed, restore_msgs[0], services)
  assert_eq(restored.status, "已恢复：notes/草稿.md")
  let loaded = @filesystem.load_text_file_sync(root, "notes/草稿.md") catch {
    _ => fail("restored note should exist")
  }
  assert_eq(loaded.text, "# 草稿\n")
  assert_eq(@index.search(restored.index, "草稿", 10).length(), 1)
  let empty_list_msgs : Array[@app.Msg] = []
  @app.run_job(ListTrash(root~, emit=msg => empty_list_msgs.push(msg)))
  let (after_restore, _) = @app.update(restored, empty_list_msgs[0], services)
  assert_eq(after_restore.trash_entries.length(), 0)
  ignore(
    @filesystem.write_text_sync(
      root,
      "notes/废弃.md",
      "# 废弃\n",
      @filesystem.Utf8,
      @filesystem.Lf,
      @domain.Revision::zero(),
    ) catch {
      _ => fail("cannot seed discarded note")
    },
  )
  ignore(
    @filesystem.move_to_trash_sync(root, "notes/废弃.md", "20260102-000000") catch {
      _ => fail("cannot move discarded note to trash")
    },
  )
  let pending_msgs : Array[@app.Msg] = []
  @app.run_job(ListTrash(root~, emit=msg => pending_msgs.push(msg)))
  let (pending, _) = @app.update(after_restore, pending_msgs[0], services)
  assert_eq(pending.trash_entries.length(), 1)
  let empty_msgs : Array[@app.Msg] = []
  @app.run_job(EmptyTrash(root~, emit=msg => empty_msgs.push(msg)))
  assert_eq(empty_msgs.length(), 1)
  let (emptied, _) = @app.update(pending, empty_msgs[0], services)
  assert_eq(emptied.trash_entries.length(), 0)
  assert_eq(emptied.status, "已永久删除 1 个回收站文件。")
}

///|
test "trash empty requires confirmation before deletion" {
  let model = test_model()
  let services = @services.AppServices::unavailable()
  let (empty, _) = @app.update(model, TrashEmptyRequested, services)
  assert_true(empty.status.contains("回收站已经为空"))
  model.trash_entries = [
    { stamp: "20260101-000000", path: "notes/a.md", },
    { stamp: "20260101-000001", path: "notes/b.md", },
  ]
  let (armed, _) = @app.update(empty, TrashEmptyRequested, services)
  assert_true(armed.trash_confirm_empty)
  assert_true(armed.status.contains("确认清空"))
  let (confirmed, _) = @app.update(armed, TrashEmptyRequested, services)
  assert_false(confirmed.trash_confirm_empty)
  let (done, _) = @app.update(confirmed, TrashEmptyDone(Ok(2)), services)
  assert_eq(done.trash_entries.length(), 0)
  assert_eq(done.status, "已永久删除 2 个回收站文件。")
}

///|
test "row hover follows the innermost row" {
  let model = test_model()
  let services = @services.AppServices::unavailable()
  let (tree, _) = @app.update(
    model,
    RowHover("tree:notes/a.md", true),
    services,
  )
  assert_eq(tree.hover_key, "tree:notes/a.md")
  let (tab, _) = @app.update(tree, RowHover("tab:notes/a.md", true), services)
  assert_eq(tab.hover_key, "tab:notes/a.md")
  let (child_left, _) = @app.update(
    tab,
    RowHover("tree:notes/a.md", false),
    services,
  )
  assert_eq(child_left.hover_key, "tab:notes/a.md")
  let (cleared, _) = @app.update(
    child_left,
    RowHover("tab:notes/a.md", false),
    services,
  )
  assert_eq(cleared.hover_key, "")
}

///|
test "code find steps through matches and wraps both ways" {
  let model = test_model()
  let source = "fn main {\n  let needle = 1\n}\n// needle again\n"
  ignore(
    model.store.open(
      "src/demo.mbt",
      source,
      @domain.content_revision(source),
      @workbench.CodeView,
    ),
  )
  model.layout.groups[0].open("src/demo.mbt", @workbench.CodeView, false)
  let services = @services.AppServices::unavailable()
  let (found, _) = @app.update(model, CodeFindChanged("needle"), services)
  assert_eq(found.code_find_count, 2)
  assert_eq(found.code_find_index, 1)
  assert_eq(found.code_sel_start, 2)
  let (next, _) = @app.update(found, CodeFindNext, services)
  assert_eq(next.code_find_index, 2)
  assert_eq(next.code_sel_start, 4)
  let (wrapped, _) = @app.update(next, CodeFindNext, services)
  assert_eq(wrapped.code_find_index, 1)
  assert_eq(wrapped.code_sel_start, 2)
  let (back, _) = @app.update(wrapped, CodeFindPrev, services)
  assert_eq(back.code_find_index, 2)
  assert_eq(back.code_sel_start, 4)
}

///|
test "remote save marks the draft saved and keeps the exact remote path" {
  let model = test_model()
  let services = @services.AppServices::unavailable()
  let store_path = @app.remote_store_path("me@host", "srv/app.mbt")
  let text = "fn main { }\n"
  ignore(
    model.store.open(
      store_path,
      text,
      @domain.content_revision(text),
      @workbench.CodeView,
    ),
  )
  model.remote_docs.push(store_path)
  model.remote_doc_paths[store_path] = "srv/app.mbt"
  model.remote_doc_hosts[store_path] = "me@host"
  let (edited, _) = @app.update(
    model,
    DraftChanged(store_path, "fn main { 1 }\n"),
    services,
  )
  assert_true(edited.store.get(store_path).unwrap().is_dirty())
  let (saved, _) = @app.update(
    edited,
    RemoteSaved(store_path, Ok(())),
    services,
  )
  assert_false(saved.store.get(store_path).unwrap().is_dirty())
  assert_true(saved.status.contains("me@host:srv/app.mbt"))
  // A failed write leaves the draft dirty so the next ⌘S retries it.
  ignore(
    @app.update(saved, DraftChanged(store_path, "fn main { 2 }\n"), services),
  )
  assert_true(saved.store.get(store_path).unwrap().is_dirty())
  let (failed, _) = @app.update(
    saved,
    RemoteSaved(store_path, Err("connection lost")),
    services,
  )
  assert_true(failed.store.get(store_path).unwrap().is_dirty())
  assert_true(failed.status.contains("远端保存失败"))
}

///|
test "remote connect trims and remembers the last host without losing the path" {
  let model = test_model()
  let services = @services.AppServices::unavailable()
  model.remote_host = "  me@buildbox  "
  model.remote_root_host = "me@buildbox"
  model.remote_path = "srv/app"
  let (connected, _) = @app.update(model, RemoteConnectRequested, services)
  assert_eq(connected.remote_host, "me@buildbox")
  assert_eq(connected.remote_path, "srv/app")
  assert_true(connected.remote_loading)
  assert_true(connected.remote_loading_dirs.get("srv/app").unwrap_or(false))
  assert_eq(connected.settings.remote.host, "me@buildbox")
}

///|
test "the stored remote host seeds the panel at startup" {
  let model = test_model()
  let services = @services.AppServices::unavailable()
  let settings : @domain.AppSettings = {
    ..@domain.AppSettings::default(),
    remote: { ..@domain.RemotePrefs::default(), host: "me@buildbox", },
  }
  let (restored, _) = @app.update(
    model,
    AppSettingsLoaded(Some(@domain.app_settings_to_json_string(settings))),
    services,
  )
  assert_eq(restored.remote_host, "me@buildbox")
}

///|
test "remote save reports a conflict and the next save forces the overwrite" {
  let model = test_model()
  let services = @services.AppServices::unavailable()
  let store_path = @app.remote_store_path("me@host", "srv/app.mbt")
  let text = "v1\n"
  ignore(
    model.store.open(
      store_path,
      text,
      @domain.content_revision(text),
      @workbench.CodeView,
    ),
  )
  model.remote_docs.push(store_path)
  model.remote_doc_paths[store_path] = "srv/app.mbt"
  model.remote_doc_hosts[store_path] = "me@host"
  ignore(@app.update(model, DraftChanged(store_path, "v2\n"), services))
  let (conflicted, _) = @app.update(
    model,
    RemoteSaveConflict(store_path),
    services,
  )
  assert_eq(conflicted.remote_conflict, store_path)
  assert_true(conflicted.status.contains("已在外部修改"))
  // ⌘S after the warning consumes it: this save is the deliberate overwrite.
  let (forced, _) = @app.update(conflicted, SaveRequested(store_path), services)
  assert_eq(forced.remote_conflict, "")
  assert_eq(forced.store.get(store_path).unwrap().draft, "v2\n")
  // A failed forced write keeps the draft dirty for a retry.
  let (failed, _) = @app.update(
    forced,
    RemoteSaved(store_path, Err("ssh lost")),
    services,
  )
  assert_true(failed.store.get(store_path).unwrap().is_dirty())
  assert_true(failed.status.contains("远端保存失败"))
}

///|
test "remote tree expands nested folders and keeps expansion across refresh" {
  let model = test_model()
  let services = @services.AppServices::unavailable()
  model.remote_host = "me@host"
  model.remote_root_host = "me@host"
  let root = remote_listing(".", [
    @remote.Entry::new(name="notes", path="./notes", is_dir=true),
    @remote.Entry::new(name="scratch", path="./scratch", is_dir=true),
    @remote.Entry::new(name="README.md", path="./README.md", is_dir=false),
  ])
  let (loaded, _) = @app.update(model, RemoteListed(".", Ok(root)), services)
  // Folders sort before files so the tree starts with navigable branches.
  assert_eq(loaded.remote_children.get(".").unwrap()[0].name, "notes")
  assert_eq(loaded.remote_children.get(".").unwrap()[2].name, "README.md")
  assert_true(loaded.remote_children.get("./notes") is None)
  let (opened, _) = @app.update(loaded, RemoteToggleDir("./notes"), services)
  assert_true(opened.remote_expanded.get("./notes").unwrap_or(false))
  assert_eq(opened.remote_path, "./notes")
  assert_true(opened.remote_loading)
  let notes = remote_listing("./notes", [
    @remote.Entry::new(name="daily", path="./notes/daily", is_dir=true),
    @remote.Entry::new(name="todo.md", path="./notes/todo.md", is_dir=false),
  ])
  let (nested, _) = @app.update(
    opened,
    RemoteListed("./notes", Ok(notes)),
    services,
  )
  assert_false(nested.remote_loading)
  let (deeper, _) = @app.update(
    nested,
    RemoteToggleDir("./notes/daily"),
    services,
  )
  assert_true(deeper.remote_expanded.get("./notes/daily").unwrap_or(false))
  assert_eq(deeper.remote_path, "./notes/daily")
  let daily = remote_listing("./notes/daily", [
    @remote.Entry::new(
      name="2026-11-22.md",
      path="./notes/daily/2026-11-22.md",
      is_dir=false,
    ),
  ])
  let (daily_loaded, _) = @app.update(
    deeper,
    RemoteListed("./notes/daily", Ok(daily)),
    services,
  )
  // Refresh walks the root, both expanded folders and the focused folder, so
  // a slow branch never blocks the rest of the tree.
  let (refreshed, _) = @app.update(
    daily_loaded,
    RemoteConnectRequested,
    services,
  )
  assert_true(refreshed.remote_expanded.get("./notes").unwrap_or(false))
  assert_true(refreshed.remote_expanded.get("./notes/daily").unwrap_or(false))
  assert_eq(refreshed.remote_path, "./notes/daily")
  assert_true(refreshed.remote_loading_dirs.get(".").unwrap_or(false))
  assert_true(refreshed.remote_loading_dirs.get("./notes").unwrap_or(false))
  assert_true(
    refreshed.remote_loading_dirs.get("./notes/daily").unwrap_or(false),
  )
  let (root_done, _) = @app.update(
    refreshed,
    RemoteListed(".", Ok(root)),
    services,
  )
  let (notes_done, _) = @app.update(
    root_done,
    RemoteListed("./notes", Ok(notes)),
    services,
  )
  let (all_done, _) = @app.update(
    notes_done,
    RemoteListed("./notes/daily", Ok(daily)),
    services,
  )
  assert_false(all_done.remote_loading)
  // Collapsing a branch moves the breadcrumb to its parent while the cached
  // child listing remains for an instant re-expansion.
  let (collapsed, _) = @app.update(
    all_done,
    RemoteToggleDir("./notes"),
    services,
  )
  assert_false(collapsed.remote_expanded.get("./notes").unwrap_or(false))
  assert_eq(collapsed.remote_path, ".")
  assert_true(collapsed.remote_children.get("./notes") is Some(_))
  assert_true(collapsed.remote_children.get("./notes/daily") is Some(_))
  let (reopened, _) = @app.update(
    collapsed,
    RemoteToggleDir("./notes"),
    services,
  )
  assert_true(reopened.remote_expanded.get("./notes").unwrap_or(false))
  assert_true(reopened.remote_expanded.get("./notes/daily").unwrap_or(false))
  assert_false(reopened.remote_loading)
  // Collapse all keeps the cache but hides every branch.
  let (flat, _) = @app.update(reopened, RemoteCollapseAll, services)
  assert_eq(flat.remote_expanded.length(), 0)
  assert_eq(flat.remote_path, ".")
  assert_true(flat.remote_children.get("./notes") is Some(_))
}

///|
test "a failed remote subdirectory collapses and reports the error" {
  let model = test_model()
  let services = @services.AppServices::unavailable()
  model.remote_host = "me@host"
  model.remote_root_host = "me@host"
  let root = remote_listing(".", [
    @remote.Entry::new(name="notes", path="./notes", is_dir=true),
  ])
  let (loaded, _) = @app.update(model, RemoteListed(".", Ok(root)), services)
  let (opened, _) = @app.update(loaded, RemoteToggleDir("./notes"), services)
  let (failed, _) = @app.update(
    opened,
    RemoteListed("./notes", Err("permission denied")),
    services,
  )
  assert_false(failed.remote_expanded.get("./notes").unwrap_or(false))
  assert_eq(failed.remote_path, ".")
  assert_true(failed.remote_error.contains("permission denied"))
  assert_false(failed.remote_loading)
}

///|
test "connecting to a different host discards the old remote tree" {
  let model = test_model()
  let services = @services.AppServices::unavailable()
  model.remote_host = "me@host"
  model.remote_root_host = "me@host"
  let root = remote_listing(".", [
    @remote.Entry::new(name="notes", path="./notes", is_dir=true),
  ])
  let (loaded, _) = @app.update(model, RemoteListed(".", Ok(root)), services)
  let (opened, _) = @app.update(loaded, RemoteToggleDir("./notes"), services)
  assert_true(opened.remote_expanded.get("./notes").unwrap_or(false))
  opened.remote_host = "  other@host  "
  let (switched, _) = @app.update(opened, RemoteConnectRequested, services)
  assert_eq(switched.remote_host, "other@host")
  assert_eq(switched.remote_root_host, "other@host")
  assert_eq(switched.remote_children.length(), 0)
  assert_eq(switched.remote_expanded.length(), 0)
  assert_eq(switched.remote_path, ".")
}

///|
test "oversized files open as a read-only preview and progress by tick" {
  let root = "/tmp/mospace-large-file-" + @env.now().to_string()
  @filesystem.create_directory_sync(root, "") catch {
    _ => fail("cannot create test workspace")
  }
  let text = "0123456789abcdef\n".repeat(640)
  ignore(
    @filesystem.write_text_sync(
      root,
      "big.txt",
      text,
      @filesystem.Utf8,
      @filesystem.Lf,
      @domain.Revision::zero(),
    ) catch {
      _ => fail("cannot seed large file")
    },
  )
  let queue : @aqueue.Queue[@app.Job] = @aqueue.Queue::Queue(kind=Unbounded)
  let model = @app.AppModel::new(root, queue)
  model.workspace_config = { ..model.workspace_config, max_text_bytes: 1_024L, }
  let services = @services.AppServices::unavailable()
  let (loading, _) = @app.update(model, SelectFile("big.txt"), services)
  assert_false(loading.store.is_open("big.txt"))
  assert_eq(loading.file_loads.length(), 1)
  let (loaded, goal, full_size, preview) = loading
    .file_load_state("big.txt")
    .unwrap()
  assert_eq(loaded, 0L)
  assert_eq(goal, 10_880L)
  assert_eq(full_size, 10_880L)
  assert_true(preview)
  // The preview is prepared over frames; each tick advances the same load.
  let mut current = loading
  let mut ticks = 0
  while current.file_loads.length() > 0 && ticks < 20 {
    let (next, _) = @app.update(current, FileLoadTick, services)
    current = next
    ticks = ticks + 1
  }
  assert_eq(ticks, 1)
  let doc = current.store.get("big.txt").unwrap()
  assert_true(doc.read_only)
  assert_true(doc.view is @workbench.CodeView)
  assert_eq(doc.saved, text)
  assert_true(current.status.contains("只读预览"))
  // A read-only preview cannot be edited or saved over its truncated source.
  let (after_draft, _) = @app.update(
    current,
    DraftChanged("big.txt", "short"),
    services,
  )
  assert_eq(after_draft.store.get("big.txt").unwrap().draft, text)
  assert_true(after_draft.status.contains("只读"))
  let (after_save, _) = @app.update(
    after_draft,
    SaveRequested("big.txt"),
    services,
  )
  assert_true(after_save.status.contains("只读"))
}

///|
test "ordinary small files still open immediately without a loader" {
  let root = "/tmp/mospace-small-file-" + @env.now().to_string()
  @filesystem.create_directory_sync(root, "") catch {
    _ => fail("cannot create test workspace")
  }
  ignore(
    @filesystem.write_text_sync(
      root,
      "small.md",
      "# 小文件\n",
      @filesystem.Utf8,
      @filesystem.Lf,
      @domain.Revision::zero(),
    ) catch {
      _ => fail("cannot seed small file")
    },
  )
  let queue : @aqueue.Queue[@app.Job] = @aqueue.Queue::Queue(kind=Unbounded)
  let model = @app.AppModel::new(root, queue)
  let services = @services.AppServices::unavailable()
  let (opened, _) = @app.update(model, SelectFile("small.md"), services)
  assert_eq(opened.file_loads.length(), 0)
  let doc = opened.store.get("small.md").unwrap()
  assert_false(doc.read_only)
  assert_true(doc.view is @workbench.NoteEdit)
  assert_eq(doc.draft, "# 小文件\n")
}
