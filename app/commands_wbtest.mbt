///|
fn command_test_model() -> AppModel {
  let queue : @aqueue.Queue[Job] = @aqueue.Queue::Queue(kind=Unbounded)
  AppModel::new("/tmp/mospace-command-test", queue)
}

///|
test "command catalog ids are unique" {
  let commands = app_commands(command_test_model())
  let ids : Array[String] = []
  for command in commands {
    assert_false(ids.contains(command.id))
    ids.push(command.id)
  }
  assert_true(find_app_command(commands, "quick-open") is Some(_))
  assert_true(find_app_command(commands, "missing") is None)
}

///|
test "command filter ranks labels and handles empty queries" {
  let commands = app_commands(command_test_model())
  let all = filter_app_commands(commands, "")
  assert_eq(all.length(), commands.length())
  let tags = filter_app_commands(commands, "标签")
  assert_true(tags.any(command => command.id == "sidebar-tags"))
  let none = filter_app_commands(commands, "zzzz")
  assert_eq(none.length(), 0)
}

///|
test "shortcut labels cover primary, control and alt bindings" {
  assert_eq(primary_shortcut("p").display(), "⌘P")
  assert_eq(primary_shortcut("p", shift=true).display(), "⌘⇧P")
  assert_eq(control_shortcut("Tab", shift=true).display(), "Ctrl+Shift+Tab")
  assert_eq(alt_shortcut("ArrowLeft").display(), "Alt+←")
  assert_eq(primary_alt_shortcut("i").display(), "⌘⌥I")
}

///|
test "shifted shortcuts also register the uppercase key macOS reports" {
  let commands = app_program_commands(command_test_model())
  let focus_keys = commands
    .filter(entry => entry.command().label == "专注模式")
    .map(entry => entry.command().shortcut.unwrap().key)
  let reading_keys = commands
    .filter(entry => entry.command().label == "切换阅读模式")
    .map(entry => entry.command().shortcut.unwrap().key)
  assert_true(focus_keys.contains("d"))
  assert_true(focus_keys.contains("D"))
  assert_true(reading_keys.contains("r"))
  assert_true(reading_keys.contains("R"))
  assert_eq(shifted_key_variant("d"), Some("D"))
  assert_eq(shifted_key_variant("/"), None)
  assert_eq(shifted_key_variant("Tab"), None)
}

///|
test "program commands keep only palette navigation while it is open" {
  let model = command_test_model()
  let closed = app_program_commands(model).length()
  model.palette_open = true
  let open = app_program_commands(model).length()
  assert_true(open > 0)
  assert_true(open < closed)
}
