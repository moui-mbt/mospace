///|
fn prompt_test_model() -> AppModel {
  let queue : @aqueue.Queue[Job] = @aqueue.Queue::Queue(kind=Unbounded)
  AppModel::new("/tmp", queue)
}

///|
test "prompt names are one segment, never a path" {
  assert_true(prompt_valid_name("untitled.md"))
  assert_true(prompt_valid_name("笔记 2.md"))
  assert_false(prompt_valid_name(""))
  assert_false(prompt_valid_name("."))
  assert_false(prompt_valid_name(".."))
  assert_false(prompt_valid_name("a/b.md"))
  assert_false(prompt_valid_name("a\\b.md"))
}

///|
test "rename prompt edits a sibling path and hands off to the rename pipeline" {
  let model = prompt_test_model()
  let services = @services.AppServices::unavailable()
  let (opened, _) = update(model, RenamePathRequested("notes/a.md"), services)
  assert_true(opened.prompt_open)
  assert_eq(opened.prompt_kind, RenamePath)
  assert_eq(opened.prompt_value, "a.md")
  let (typed, _) = update(opened, PromptChanged("b.md"), services)
  assert_eq(typed.prompt_value, "b.md")
  let (accepted, _) = update(typed, PromptAccept, services)
  assert_false(accepted.prompt_open)
  assert_eq(accepted.rename_source, "notes/a.md")
  assert_eq(accepted.rename_target, "notes/b.md")
}

///|
test "renaming to the current name closes the prompt without touching state" {
  let model = prompt_test_model()
  let services = @services.AppServices::unavailable()
  let (opened, _) = update(model, RenamePathRequested("notes/a.md"), services)
  let (accepted, _) = update(opened, PromptAccept, services)
  assert_false(accepted.prompt_open)
  assert_eq(accepted.rename_source, "")
  assert_eq(accepted.rename_target, "")
}

///|
test "move action opens the folder picker with a filtered destination list" {
  let model = prompt_test_model()
  let services = @services.AppServices::unavailable()
  let text = "# A"
  model.index.upsert(
    @index.extract_markdown("notes/a.md", text, @domain.content_revision(text)),
  )
  model.index.upsert(
    @index.extract_markdown("docs/b.md", text, @domain.content_revision(text)),
  )
  let (opened, _) = update(model, MovePathRequested("notes/a.md"), services)
  assert_true(opened.palette_open)
  assert_true(opened.palette_mode is Folders)
  assert_eq(opened.move_source, "notes/a.md")
  let folders = palette_folder_results(opened)
  assert_true(folders.contains(""))
  assert_true(folders.contains("docs"))
  // The source folder would be a no-op move, so it is not offered.
  assert_false(folders.contains("notes"))
  let (typed, _) = update(opened, PaletteQueryChanged("do"), services)
  assert_eq(palette_folder_results(typed).length(), 1)
  assert_eq(palette_folder_results(typed)[0], "docs")
  // Reset the filter, then accept the first row (the workspace root).
  let (cleared, _) = update(typed, PaletteQueryChanged(""), services)
  // Accepting a folder hands the move to the reference-updating transaction.
  let (moved, _) = update(cleared, PaletteActivateIndex(0), services)
  assert_false(moved.palette_open)
  assert_eq(moved.move_source, "")
  assert_eq(moved.rename_source, "notes/a.md")
  assert_eq(moved.rename_target, "a.md")
}

///|
test "folder picker never offers a subfolder of the moved folder" {
  let model = prompt_test_model()
  let services = @services.AppServices::unavailable()
  let text = "# X"
  model.index.upsert(
    @index.extract_markdown(
      "notes/sub/x.md",
      text,
      @domain.content_revision(text),
    ),
  )
  let (opened, _) = update(model, MovePathRequested("notes"), services)
  assert_eq(opened.move_source, "notes")
  let folders = palette_folder_results(opened)
  assert_false(folders.contains("notes"))
  assert_false(folders.contains("notes/sub"))
  assert_false(prompt_move_allowed("notes", "notes/sub/notes"))
  // Moving a top-level folder to its own parent is a no-op, so the root row is
  // not offered and there is nothing left to pick.
  assert_false(folders.contains(""))
  assert_eq(folders.length(), 0)
}

///|
test "reveal expands the containing folder and shows the file sidebar" {
  let model = prompt_test_model()
  let services = @services.AppServices::unavailable()
  let (revealed, _) = update(model, RevealPathRequested("notes/deep"), services)
  assert_true(revealed.expanded.contains("notes"))
  assert_true(revealed.expanded.contains("notes/deep"))
  assert_true(revealed.layout.show_left)
  assert_eq(revealed.sidebar_tab, SidebarTab::Files)
}

///|
test "creating a name that already exists keeps the prompt open with an error" {
  let model = prompt_test_model()
  let services = @services.AppServices::unavailable()
  let nonce = @env.now().to_string()
  let name = "mospace-prompt-collision-" + nonce + ".md"
  ignore(@filesystem.create_empty_file_sync("/tmp", name))
  let (opened, _) = update(model, NewFileInFolderRequested(""), services)
  let (typed, _) = update(opened, PromptChanged(name), services)
  let (accepted, _) = update(typed, PromptAccept, services)
  assert_true(accepted.prompt_open)
  assert_true(accepted.prompt_error.contains("已存在"))
  // A fresh name closes the dialog and leaves the disk work to the effect.
  let (renamed, _) = update(accepted, PromptChanged("untitled-2.md"), services)
  let (ok, _) = update(renamed, PromptAccept, services)
  assert_false(ok.prompt_open)
  assert_false(ok.prompt_error != "")
  ignore(@filesystem.delete_file_sync("/tmp", name))
}

///|
test "new folder prompt defaults to a folder name and rejects separators" {
  let model = prompt_test_model()
  let services = @services.AppServices::unavailable()
  let (opened, _) = update(model, NewFolderInFolderRequested("notes"), services)
  assert_eq(opened.prompt_kind, NewFolder)
  assert_eq(opened.prompt_target, "notes")
  assert_eq(opened.prompt_value, "")
  let (bad, _) = update(opened, PromptChanged("a/b"), services)
  let (refused, _) = update(bad, PromptAccept, services)
  assert_true(refused.prompt_open)
  assert_true(refused.prompt_error.contains("包含"))
}
