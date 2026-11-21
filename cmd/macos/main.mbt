///|
/// macOS entry point. The async worker consumes file/index/AI jobs while the
/// window pump owns the main loop.
async fn main {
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
  let window : async () -> Unit = async fn() {
    @apphost.run_app(
      "MoSpace",
      @app.program(
        queue,
        root,
        @macos_backend.app_environment(),
        // macOS: Command is the primary accelerator. Control stays free for
        // terminal bytes (Ctrl+C, Ctrl+R, Ctrl+I …) and editor bindings.
        primary_modifier=@app.PrimaryModifier::Meta,
      ),
    )
    .render_all(@render_skia.from_env(platform=MacOS))
    .backend(
      @macos_backend.entry(
        options=@macos_backend.MacosHostAppOptions::new(
          transparent_titlebar=true,
          show_after_first_present=false,
          // A unified toolbar gives the window a taller, inset titlebar whose
          // traffic lights sit in the toolbar row instead of hugging the very
          // top edge of a transparent full-size content view.
          platform_attributes=@window_core.PlatformWindowAttributes::default().with_unified_titlebar(
            true,
          ),
          window_background=Some(@app.window_background_color()),
          min_window_size=Some(@dpi.LogicalSize::LogicalSize(960.0, 600.0)),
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
