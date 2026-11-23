///|
fn editor_test_model() -> AppModel {
  AppModel::new("/tmp/mospace-test", @aqueue.Queue::Queue(kind=Unbounded))
}

///|
fn open_editor_note(model : AppModel, path : String, text : String) -> Unit {
  ignore(
    model.store.open(
      path,
      text,
      @domain.content_revision(text),
      @workbench.NoteEdit,
    ),
  )
  model.layout.groups[0].open(path, @workbench.NoteEdit, false)
  model.note_sessions[path] = note_session(text)
}

///|
test "find bar replaces all matches and undo restores the selection" {
  let model = editor_test_model()
  let services = @services.AppServices::unavailable()
  open_editor_note(model, "a.md", "one two one")
  let (opened, _) = update(model, NoteFindOpened, services)
  let (queried, _) = update(opened, NoteFindChanged("one"), services)
  assert_eq(queried.note_find_matches.length(), 2)
  assert_eq(queried.note_sel_start, 0)
  assert_eq(queried.note_sel_end, 3)
  let (replacement, _) = update(queried, NoteReplaceChanged("1"), services)
  let (replaced, _) = update(replacement, NoteReplaceCurrent, services)
  assert_eq(replaced.store.get("a.md").unwrap().draft, "1 two one")
  let (undone, _) = update(replaced, UndoRequested, services)
  assert_eq(undone.store.get("a.md").unwrap().draft, "one two one")
  // A7: the undo entry carries the pre-edit selection, not just the text.
  assert_eq(undone.note_sel_start, 0)
  assert_eq(undone.note_sel_end, 3)
}

///|
test "replace all rewrites every match in one edit" {
  let model = editor_test_model()
  let services = @services.AppServices::unavailable()
  open_editor_note(model, "a.md", "one two one")
  let (opened, _) = update(model, NoteFindOpened, services)
  let (queried, _) = update(opened, NoteFindChanged("one"), services)
  let (replacement, _) = update(queried, NoteReplaceChanged("1"), services)
  let (replaced, _) = update(replacement, NoteReplaceAll, services)
  assert_eq(replaced.store.get("a.md").unwrap().draft, "1 two 1")
  let (undone, _) = update(replaced, UndoRequested, services)
  assert_eq(undone.store.get("a.md").unwrap().draft, "one two one")
}

///|
test "find options switch the matcher" {
  let model = editor_test_model()
  let services = @services.AppServices::unavailable()
  open_editor_note(model, "a.md", "One one")
  let (opened, _) = update(model, NoteFindOpened, services)
  let (queried, _) = update(opened, NoteFindChanged("one"), services)
  assert_eq(queried.note_find_matches.length(), 2)
  let (cased, _) = update(queried, NoteFindOptionToggled(MatchCase), services)
  assert_eq(cased.note_find_matches.length(), 1)
}

///|
test "format commands rewrite the selected range" {
  let model = editor_test_model()
  let services = @services.AppServices::unavailable()
  open_editor_note(model, "a.md", "hello")
  model.note_sel_start = 0
  model.note_sel_end = 5
  let (bold, _) = update(
    model,
    FormatCommandRequested(@moui_richtext.MarkdownEditorCommand::Bold),
    services,
  )
  assert_eq(bold.store.get("a.md").unwrap().draft, "**hello**")
  let model_b = editor_test_model()
  open_editor_note(model_b, "b.md", "hello")
  model_b.note_sel_start = 0
  model_b.note_sel_end = 5
  let (italic, _) = update(
    model_b,
    FormatCommandRequested(@moui_richtext.MarkdownEditorCommand::Italic),
    services,
  )
  assert_eq(italic.note_sessions.get("b.md").unwrap().source(), "*hello*")
}

///|
test "go to line jumps to the requested line start" {
  let model = editor_test_model()
  let services = @services.AppServices::unavailable()
  open_editor_note(model, "a.md", "alpha\nbeta\ngamma")
  let (palette, _) = update(model, PaletteOpen(Line), services)
  let (typed, _) = update(palette, PaletteQueryChanged("2"), services)
  let (jumped, _) = update(typed, PaletteActivateIndex(0), services)
  assert_eq(jumped.palette_open, false)
  assert_eq(jumped.note_sel_start, 6)
  assert_eq(jumped.note_sel_end, 6)
}
