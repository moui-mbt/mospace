///|
/// Relabel the process before AppKit builds the menu bar, so the application
/// menu reads "MoSpace" instead of the executable's `macos.exe`.
extern "C" fn mospace_install_process_name() -> Unit = "mospace_install_process_name"

///|
/// AppKit titles the application menu from the executable name, not from
/// `NSProcessInfo`, so the bar needs an explicit rename after it is installed.
/// The flag localizes the standard About/Services/Hide/Quit entries too.
extern "C" fn mospace_rename_application_menu(english : Int32) -> Unit = "mospace_rename_application_menu"

///|
/// App settings load asynchronously, but AppKit replaces pre-launch menus
/// during launch completion. Read the persisted interface language before
/// building the startup table so a relaunch in English starts with an English
/// menu bar and working command shortcuts instead of a Chinese bar that is
/// replaced moments later.
extern "C" fn mospace_saved_language_is_english() -> Int32 = "mospace_saved_language_is_english"

///|
/// The app's menu table carries only labels, so infer the selected language
/// from a localized top-level title. The order is stable and at least one of
/// these bar menus is always present.
fn app_menus_are_english(menus : Array[@services.ApplicationMenu]) -> Bool {
  for menu in menus {
    if menu.title == "File" ||
      menu.title == "Edit" ||
      menu.title == "View" ||
      menu.title == "Window" {
      return true
    }
  }
  false
}

///|
/// macOS entry point. The async worker consumes file/index/AI jobs while the
/// window pump owns the main loop.
async fn main {
  mospace_install_process_name()
  let queue : @aqueue.Queue[@app.Job] = @aqueue.Queue::Queue(kind=Unbounded)
  let args = @env.args()
  let root = if args.length() > 1 && args[1] != "" {
    args[1]
  } else {
    @env.current_dir().unwrap_or(".")
  }
  let worker : async () -> Unit = async fn() {
    while true {
      let next = Some(queue.get()) catch { _ => None }
      match next {
        Some(job) => @app.run_job(job)
        None => break
      }
    }
  }
  let terminal_pump : async () -> Unit = async fn() { @terminal.run_pump() }
  // The host service bridge caches the appearance it saw at launch. Rebuild
  // the environment with a live query so the Settings "follow system" mode
  // observes an appearance switch instead of only the startup scheme.
  let base_environment = @macos_backend.app_environment()
  let base_services = base_environment.services()
  // Multi-window bookkeeping is created before the services so a language
  // switch can install the new menu table on the window that owns it.
  let host = WindowHost::new()
  // The generic host adapter drops ShortcutSpec when it converts an app menu
  // table, so the menu bar would lose every shortcut glyph after an in-app
  // language switch. Install through the macOS backend's full descriptor path
  // instead: it preserves shortcuts and reconstructs the action dispatch for
  // the localized table, targeting the key window's own runtime.
  let base_menus = base_services.menus()
  let menu_services = @services.MenuServices::new(
    show_context=commands => base_menus.show_context(commands),
    install_application=menus => {
      if host.install_from_key_window(menus) {
        @services.ServiceTask::succeed(
          key="menu:application",
          label="Install application menu",
          value=(),
        )
      } else {
        @services.ServiceTask::fail(
          key="menu:application",
          label="Install application menu",
          error=@services.ServiceError::unavailable(
            "app window runtime is not ready",
          ),
        )
      }
    },
  )
  let services = @services.AppServices::new(
    files=base_services.files(),
    clipboard=base_services.clipboard(),
    urls=base_services.urls(),
    settings=base_services.settings(),
    appearance=@services.AppearanceServices::new(system_color_scheme=() => {
      @services.ServiceTask::succeed(
        key="appearance:system-color-scheme",
        label="Read system color scheme",
        value=@macos_backend.macos_system_theme(),
      )
    }),
    menus=menu_services,
    platform=base_services.platform(),
    remote_image=base_services.remote_image(),
    extensions=base_services.extensions(),
  )
  let environment = @services.AppEnvironment::new(
    services~,
    timer=base_environment.timer(),
    routes=base_environment.routes(),
    clock=base_environment.clock(),
  )
  let focus_probe : () -> Int32 = () => mospace_key_window_session_id()
  let focus_handler : (Int32) -> Unit = focused => {
    ignore(host.activate(focused))
  }
  let runtime = @app.program(
    queue,
    root,
    environment,
    // macOS: Command is the primary accelerator. Control stays free for
    // terminal bytes (Ctrl+C, Ctrl+R, Ctrl+I …) and editor bindings.
    primary_modifier=@app.PrimaryModifier::Meta,
    window_id=0,
    on_close=Some(closed => host.remove(closed)),
    window_focus_probe=Some(focus_probe),
    window_focus_handler=Some(focus_handler),
  )
  host.add(0, runtime)
  host.active_id = 0
  // AppKit replaces menus installed before launch completion, so build the
  // table now and install it from the host's on_ready hook. Use the persisted
  // language for that first table; later Settings loads and switches reinstall
  // the same table through the app's menu effect.
  let startup_language = if mospace_saved_language_is_english() != 0 {
    @domain.En
  } else {
    @domain.Zh
  }
  let menus = @app.application_menus(
    primary_modifier=@app.PrimaryModifier::Meta,
    language=startup_language,
  )
  // A command in the app layer asks the entry point for another window. The
  // queue carries the request to the host, which resolves the scene into a
  // fresh runtime; the root comes from the window that issued the command.
  let window_requests = @window_lifecycle.WindowRequestQueue::new()
  let new_window : (String) -> Unit = fn(root) {
    let id = host.queue_open(root)
    window_requests.open_window(
      title="MoSpace " + (id + 1).to_string(),
      scene=@host.WindowScene::new(scene_id="workspace"),
      metrics=@core.SurfaceMetrics::from_logical(
        size=@core.Size::new(width=1280.0, height=800.0),
      ),
    )
  }
  @app.set_new_window_handler(new_window)
  @app.set_close_window_handler(() => mospace_close_key_window() != 0)
  let scene_resolver = @window_lifecycle.WindowSceneResolver::new(resolve=request => {
    match host.take_pending_open() {
      Some((id, root)) => {
        let window_runtime = @app.program(
          queue,
          root,
          environment,
          primary_modifier=@app.PrimaryModifier::Meta,
          // Extra windows are independent views on the same workspace and
          // never overwrite the saved desktop layout.
          persist_layout=false,
          window_id=id,
          on_close=Some(closed => host.remove(closed)),
          window_focus_probe=Some(focus_probe),
          window_focus_handler=Some(focus_handler),
        )
        host.add(id, window_runtime)
        @window_lifecycle.SceneResolved(
          @window_lifecycle.WindowSceneInstance::new(
            request~,
            runtime=window_runtime,
          ),
        )
      }
      None =>
        @window_lifecycle.SceneRejected("no pending MoSpace window request")
    }
  })
  let window : async () -> Unit = async fn() {
    @apphost.run_app("MoSpace", runtime)
    .render_all(@render_skia.from_env(platform=MacOS))
    .window_requests(window_requests.requests())
    .backend(
      @macos_backend.entry(
        options=@macos_backend.MacosHostAppOptions::new(
          transparent_titlebar=true,
          show_after_first_present=false,
          // A unified toolbar gives the window a taller, inset titlebar whose
          // traffic lights sit in the toolbar row instead of hugging the very
          // top edge of a transparent full-size content view.
          // The editor's pane headers carry their own drag gestures near the
          // top of the window. Do not let AppKit move the window when those
          // presses miss the native titlebar, or a pane drag becomes a window
          // drag and the layout never reflows.
          platform_attributes=@window_core.PlatformWindowAttributes::default()
            .with_unified_titlebar(true)
            .with_movable_by_window_background(false),
          window_background=Some(@app.window_background_color()),
          min_window_size=Some(@dpi.LogicalSize::LogicalSize(960.0, 600.0)),
          scene_resolver~,
          on_ready=Some(() => {
            host.set_menus(0, menus)
            ignore(host.install(runtime, menus))
          }),
        ),
        smoke_options=@macos_backend.MacosHostSmokeOptions::new(
          first_frame_smoke_auto_exit=@env.get_env_var("MOUI_FIRST_FRAME_EXIT").unwrap_or(
              "",
            ) ==
            "1",
        ),
      ),
    )
    .run_async_pump()
  }
  let workers : Array[async () -> Unit] = [terminal_pump]
  for _ in 0..<@app.WORKER_COUNT {
    workers.push(worker)
  }
  @macos_backend.run_window_with_workers(window~, workers~)
}
