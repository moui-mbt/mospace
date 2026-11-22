///|
/// Build the MoUI application program.
///
/// `queue` is owned by the platform entry point: file, index and AI jobs are
/// pushed from synchronous UI effects and executed by a cancellable async
/// worker, so the window loop never blocks on disk or network I/O.
pub fn program(
  queue : @aqueue.Queue[Job],
  initial_root : String,
  environment : @services.AppEnvironment,
  primary_modifier~ : PrimaryModifier = Control,
) -> @runtime.AppRuntime {
  let services = environment.services()
  let model = AppModel::new(initial_root, queue)
  let program : @moui.Program[AppModel, Msg] = @moui.Program::new_with_environment(
    init=() => {
      (
        model,
        @moui.Effect::batch([
          list_dir_effect(model, ""),
          load_workspace_config_effect(model),
          app_settings_read_effect(services),
          workspace_settings_effects(model, services),
        ]),
      )
    },
    update=(current, msg) => update(current, msg, services),
    view=(current, environment) => {
      let size = environment.viewport_size()
      root(current, size.width, size.height)
    },
  ).with_commands(commands=current => {
    app_program_commands(current, primary_modifier~)
  })
  let runtime = @runtime.AppRuntime::new_program(
    program~,
    size=@core.Size::new(width=1280.0, height=800.0),
  )
  // A terminal pane has to own the keyboard the moment it starts or is
  // restored, without waiting for a click on the grid. The update loop can only
  // set a flag; focusing an element is a runtime operation, so the observer
  // consumes the flag before the next event is dispatched — which also makes
  // the very first keystroke land in the PTY.
  runtime.set_event_observer(event => {
    // A right-click menu must describe *this* press, not the previous target.
    // Clear the slot before the hit view's `ContextMenuOpened` handler runs;
    // the native menu is built after the event has been dispatched.
    match event {
      @core.Pointer(pointer) =>
        if pointer.phase is @core.PointerPhase::Down {
          model.context_target = ContextTarget::ContextNone
        }
      _ => ()
    }
    if model.terminal_focus_pending && model.terminal_focus_pane >= 0 {
      ignore(
        runtime.focus_key(
          "terminal-input-" + model.terminal_focus_pane.to_string(),
        ),
      )
      model.terminal_focus_pending = false
      model.terminal_focus_pane = -1
    }
  })
  runtime
}
