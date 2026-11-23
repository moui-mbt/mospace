///|
/// Native menu clicks dispatch by exact ActionCommand equality against the
/// runtime shortcut table. Every app item therefore has to be byte-identical
/// to the ProgramCommand the catalog registers — labels, groups and modifier
/// masks included. Standard Edit items are native intents and are exempt.
test "native menu items match the runtime shortcut table" {
  let queue : @aqueue.Queue[Job] = @aqueue.Queue::Queue(kind=Unbounded)
  let model = AppModel::new("/tmp/mospace-test", queue)
  let registered = app_program_commands(model, primary_modifier=Meta).map(command => {
    command.command()
  })
  let menus = application_menus(primary_modifier=Meta)
  let mut checked = 0
  for menu in menus {
    for item in menu.items {
      match item {
        @services.MenuCommand(command) =>
          if command.intent is @views.CommandIntent::Activate {
            let mut found = false
            for candidate in registered {
              if candidate == command {
                found = true
              }
            }
            assert_true(found)
            checked = checked + 1
          }
        @services.MenuSeparator => ()
      }
    }
  }
  assert_true(checked > 20)
}

///|
/// The application menu must offer Preferences, and macOS expects it in the
/// app menu rather than in View.
test "the application menu carries the preferences item" {
  let menus = application_menus(primary_modifier=Meta)
  let mut preferences = 0
  for menu in menus {
    if menu.placement is @services.ApplicationMenuPlacement::ApplicationMenu {
      for item in menu.items {
        match item {
          @services.MenuCommand(command) =>
            if command.label == "设置" {
              preferences = preferences + 1
            }
          @services.MenuSeparator => ()
        }
      }
    }
  }
  assert_eq(preferences, 1)
}

///|
test "english native menu items match the english runtime shortcut table" {
  let queue : @aqueue.Queue[Job] = @aqueue.Queue::Queue(kind=Unbounded)
  let model = AppModel::new("/tmp/mospace-test", queue)
  model.settings = { ..model.settings, language: @domain.En, }
  let registered = app_program_commands(model, primary_modifier=Meta).map(command => {
    command.command()
  })
  let menus = application_menus(primary_modifier=Meta, language=@domain.En)
  let mut checked = 0
  for menu in menus {
    for item in menu.items {
      match item {
        @services.MenuCommand(command) =>
          if command.intent is @views.CommandIntent::Activate {
            let mut found = false
            for candidate in registered {
              if candidate == command {
                found = true
              }
            }
            assert_true(found)
            checked = checked + 1
          }
        @services.MenuSeparator => ()
      }
    }
  }
  assert_true(checked > 20)
}
