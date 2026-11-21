///|
fn files_test_model() -> AppModel {
  let queue : @aqueue.Queue[Job] = @aqueue.Queue::Queue(kind=Unbounded)
  AppModel::new("/tmp/mospace-files-test", queue)
}

///|
test "directory entries sort folders first then names" {
  let entries : Array[@filesystem.DirectoryEntry] = [
    { path: "src/b.mbt", name: "b.mbt", is_dir: false, kind: @domain.Code, },
    { path: "notes", name: "notes", is_dir: true, kind: @domain.Directory, },
    { path: "src/a.mbt", name: "a.mbt", is_dir: false, kind: @domain.Code, },
    { path: "assets", name: "assets", is_dir: true, kind: @domain.Directory, },
  ]
  let sorted = sort_directory_entries(entries)
  assert_eq(sorted[0].path, "assets")
  assert_eq(sorted[1].path, "notes")
  assert_eq(sorted[2].path, "src/a.mbt")
  assert_eq(sorted[3].path, "src/b.mbt")
}

///|
test "grid mode starts in the active document folder" {
  let model = files_test_model()
  let services = @services.AppServices::unavailable()
  model.layout.groups[0].open("notes/a.md", @workbench.NoteEdit, false)
  let (grid, _) = update(model, SetFileViewMode(FileViewMode::Grid), services)
  assert_true(grid.file_view_mode is Grid)
  assert_eq(grid.grid_folder, "notes")
  let (up, _) = update(grid, GridFolderUp, services)
  assert_eq(up.grid_folder, "")
  let (back, _) = update(up, GridFolderChanged("notes"), services)
  assert_eq(back.grid_folder, "notes")
}

///|
test "import completion expands the folder and reports the outcome" {
  let model = files_test_model()
  let services = @services.AppServices::unavailable()
  model.file_view_mode = FileViewMode::Grid
  model.grid_folder = ""
  let outcome : @filesystem.ImportOutcome = {
    imported: ["notes/新文件.md"],
    skipped: [],
    failed: [],
  }
  let (next, _) = update(model, FilesImported("notes", outcome), services)
  assert_true(next.expanded.contains("notes"))
  assert_eq(next.grid_folder, "notes")
  assert_true(next.status.contains("已导入 1 个文件"))
}

///|
test "import failures surface as an error status" {
  let model = files_test_model()
  let services = @services.AppServices::unavailable()
  let outcome : @filesystem.ImportOutcome = {
    imported: [],
    skipped: [],
    failed: ["坏文件：read failed"],
  }
  let (next, _) = update(model, FilesImported("notes", outcome), services)
  assert_true(next.status_error)
  assert_true(next.status.contains("坏文件"))
}

///|
test "drop import copies into the target folder and refreshes state" {
  let stamp = @env.now().to_string()
  let root = "/tmp/mospace-drop-root-" + stamp
  let source = "/tmp/mospace-drop-src-" + stamp
  @filesystem.create_directory_sync(root, "") catch {
    _ => fail("cannot create drop root")
  }
  @filesystem.create_directory_sync(source, "") catch {
    _ => fail("cannot create drop source")
  }
  ignore(
    @filesystem.write_text_sync(
      source,
      "dropped.md",
      "# 拖入\n",
      @filesystem.Utf8,
      @filesystem.Lf,
      @domain.Revision::zero(),
    ) catch {
      _ => fail("cannot seed drop source")
    },
  )
  @filesystem.create_directory_sync(root, "notes") catch {
    _ => fail("cannot create notes folder")
  }
  let queue : @aqueue.Queue[Job] = @aqueue.Queue::Queue(kind=Unbounded)
  let model = AppModel::new(root, queue)
  let services = @services.AppServices::unavailable()
  let (next, _) = update(
    model,
    ImportFilesRequested([source + "/dropped.md"], "notes"),
    services,
  )
  assert_true(@filesystem.file_exists_sync(root, "notes/dropped.md"))
  assert_true(next.status.contains("已导入 1 个文件"))
  let entries = next.tree_children.get("notes").unwrap_or([])
  assert_true(entries.any(entry => entry.path == "notes/dropped.md"))
}

///|
test "pane resize drags update and clamp layout widths" {
  let model = files_test_model()
  let services = @services.AppServices::unavailable()
  let left_start = @core.DragGesturePhase::Started
  let left_changed = @core.DragGesturePhase::Changed
  let left_end = @core.DragGesturePhase::Ended
  let (started, _) = update(
    model,
    PaneResize(ResizeTarget::ResizeLeft, left_start, 0.0, 800.0),
    services,
  )
  assert_eq(started.resize_target, ResizeTarget::ResizeLeft)
  let (changed, _) = update(
    started,
    PaneResize(ResizeTarget::ResizeLeft, left_changed, 80.0, 800.0),
    services,
  )
  assert_eq(changed.layout.left_width, 340.0)
  let (ended, _) = update(
    changed,
    PaneResize(ResizeTarget::ResizeLeft, left_end, 80.0, 800.0),
    services,
  )
  assert_eq(ended.resize_target, ResizeTarget::ResizeNone)
  let (right_start, _) = update(
    model,
    PaneResize(ResizeTarget::ResizeRight, left_start, 0.0, 800.0),
    services,
  )
  let (right, _) = update(
    right_start,
    PaneResize(ResizeTarget::ResizeRight, left_changed, -60.0, 800.0),
    services,
  )
  assert_eq(right.layout.right_width, 380.0)
  let split_model = {
    let next = files_test_model()
    next.layout = next.layout.split()
    next
  }
  let (split_start, _) = update(
    split_model,
    PaneResize(ResizeTarget::ResizeSplit(0), left_start, 0.0, 1000.0),
    services,
  )
  let (split, _) = update(
    split_start,
    PaneResize(ResizeTarget::ResizeSplit(0), left_changed, 100.0, 1000.0),
    services,
  )
  let shares = split.layout.pane_shares()
  assert_eq(shares.length(), 2)
  assert_true(shares[0] > 0.59 && shares[0] < 0.61)
}
