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
test "move prompt keeps the file name and refuses its own subtree" {
  let model = prompt_test_model()
  let services = @services.AppServices::unavailable()
  let (opened, _) = update(model, MovePathRequested("notes/a.md"), services)
  assert_eq(opened.prompt_value, "notes")
  let (typed, _) = update(opened, PromptChanged("archive"), services)
  let (accepted, _) = update(typed, PromptAccept, services)
  assert_false(accepted.prompt_open)
  assert_eq(accepted.rename_source, "notes/a.md")
  assert_eq(accepted.rename_target, "archive/a.md")
  // Moving a folder inside itself is caught before the rename pipeline runs.
  assert_false(prompt_move_allowed("notes", "notes/archive/notes"))
  assert_false(prompt_move_allowed("notes", "notes"))
  assert_true(prompt_move_allowed("notes", "archive/notes"))
  let (folder_open, _) = update(model, MovePathRequested("notes"), services)
  let (into_self, _) = update(folder_open, PromptChanged("notes/sub"), services)
  let (refused, _) = update(into_self, PromptAccept, services)
  assert_true(refused.prompt_open)
  assert_true(refused.prompt_error.contains("子目录"))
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
  assert_eq(opened.prompt_value, "untitled-folder")
  let (bad, _) = update(opened, PromptChanged("a/b"), services)
  let (refused, _) = update(bad, PromptAccept, services)
  assert_true(refused.prompt_open)
  assert_true(refused.prompt_error.contains("包含"))
}
