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
  persist_layout~ : Bool = true,
  window_id~ : Int32 = 0,
  on_close~ : ((Int32) -> Unit)? = None,
  window_focus_probe~ : (() -> Int32)? = None,
  window_focus_handler~ : ((Int32) -> Unit)? = None,
) -> @runtime.AppRuntime {
  let services = environment.services()
  let model = AppModel::new(initial_root, queue, persist_layout~)
  model.window_focus_probe = window_focus_probe
  model.window_focus_handler = window_focus_handler
  // Language switches rebuild the native menu bar; it must use the same
  // accelerator the runtime table reserved (Meta on macOS, Control elsewhere).
  model.primary_modifier = primary_modifier
  let program : @moui.Program[AppModel, Msg] = @moui.Program::new_with_environment(
    init=() => {
      (
        model,
        @moui.Effect::batch([
          list_dir_effect(model, ""),
          load_workspace_config_effect(model),
          app_settings_read_effect(services),
          system_theme_effect(services),
          workspace_settings_effects(model, services),
        ]),
      )
    },
    update=(current, msg) => update(current, msg, services),
    view=(current, environment) => {
      let size = environment.viewport_size()
      root(current, size.width, size.height)
    },
    // Three transient timers share the host clock: a fast one while a status
    // toast is visible, a slow appearance probe only while the theme follows
    // the system, and a frame-rate loader only while a document is reading in
    // chunks. None runs when it has nothing to do, so an idle window is not
    // woken every frame.
    subscriptions=current => {
      let subscriptions : Array[@moui.Subscription[Msg]] = []
      match environment.timer() {
        Some(timer) => {
          if current.status_toast_active {
            subscriptions.push(
              timer.subscription(
                interval_ms=100.0,
                map=_frame => NoticeTick,
                key="app:status-toast",
                label="Status toast expiry",
              ),
            )
          }
          if current.settings.theme.mode is @domain.SystemMode {
            subscriptions.push(
              timer.subscription(
                interval_ms=500.0,
                map=_frame => SystemThemePoll,
                key="app:system-theme",
                label="System appearance",
              ),
            )
          }
          if current.file_loads.length() > 0 {
            subscriptions.push(
              timer.subscription(
                interval_ms=20.0,
                map=_frame => FileLoadTick,
                key="app:file-load",
                label="Document loading",
              ),
            )
          }
          if current.window_focus_probe is Some(_) {
            subscriptions.push(
              timer.subscription(
                interval_ms=200.0,
                map=_frame => WindowFocusTick,
                key="app:window-focus",
                label="Window focus",
              ),
            )
          }
        }
        None => ()
      }
      match subscriptions.length() {
        0 => @moui.Subscription::none()
        1 => subscriptions[0]
        _ => @moui.Subscription::batch(subscriptions)
      }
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
          // Pointer focus never paints the keyboard ring: the press already
          // says where the caret went.
          note_pointer_input()
        }
      @core.Keyboard(_) =>
        // Any key press switches the ring back on, so Tab navigation always
        // shows where focus landed.
        note_keyboard_input()
      @core.CloseRequested =>
        match on_close {
          Some(handler) => handler(window_id)
          None => ()
        }
      _ => ()
    }
    if model.prompt_focus_pending {
      // The prompt just opened; focus its field before the next event so the
      // dialog is typeable without a click.
      ignore(runtime.focus_key("prompt-input"))
      model.prompt_focus_pending = false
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
    if model.tree_focus_pending != "" {
      // The keyboard cursor moved: put the real focus on that row and keep it
      // inside the sidebar viewport, so arrow-walking never scrolls rows out of
      // sight. `Nearest` is deliberate — a one-row step should not re-center
      // the whole tree.
      let key = "tree:" + model.tree_focus_pending
      ignore(runtime.focus_key(key))
      ignore(
        runtime.scroll_to_key(key, alignment=@core.ScrollAlignment::Nearest),
      )
      model.tree_focus_pending = ""
    }
  })
  runtime
}
