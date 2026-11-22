///|
/// Relabel the process before AppKit builds the menu bar, so the application
/// menu reads "MoSpace" instead of the executable's `macos.exe`.
extern "C" fn mospace_install_process_name() -> Unit = "mospace_install_process_name"

///|
/// AppKit titles the application menu from the executable name, not from
/// `NSProcessInfo`, so the bar needs an explicit rename after it is installed.
extern "C" fn mospace_rename_application_menu() -> Unit = "mospace_rename_application_menu"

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
  let runtime = @app.program(
    queue,
    root,
    @macos_backend.app_environment(),
    // macOS: Command is the primary accelerator. Control stays free for
    // terminal bytes (Ctrl+C, Ctrl+R, Ctrl+I …) and editor bindings.
    primary_modifier=@app.PrimaryModifier::Meta,
  )
  // AppKit replaces menus installed before launch completion, so build the
  // table now and install it from the host's on_ready hook.
  let menus = @app.application_menus(
    primary_modifier=@app.PrimaryModifier::Meta,
  )
  let window : async () -> Unit = async fn() {
    @apphost.run_app("MoSpace", runtime)
    .render_all(@render_skia.from_env(platform=MacOS))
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
          on_ready=Some(() => {
            let install = @macos_backend.application_menu_on_ready(
              menus, runtime,
            )
            install()
            mospace_rename_application_menu()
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
  @macos_backend.run_window_with_workers(window~, workers=[
    worker, terminal_pump,
  ])
}
