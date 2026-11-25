///|
async fn main {
  let queue : @aqueue.Queue[@app.Job] = @aqueue.Queue::Queue(kind=Unbounded)
  let args = @env.args()
  let root = if args.length() > 1 && args[1] != "" {
    args[1]
  } else {
    @env.current_dir().unwrap_or(".")
  }
  @async.with_task_group(group => {
    for _ in 0..<@app.WORKER_COUNT {
      group.spawn_bg(async fn() {
        while true {
          let next = Some(queue.get()) catch { _ => None }
          match next {
            Some(job) => @app.run_job(job)
            None => break
          }
        }
      })
    }
    group.spawn_bg(async fn() {
      // The PTY pump is the only owner of shell children; the window sends it
      // commands and drains events on its timer subscription.
      @terminal.run_pump()
    })
    @apphost.run_app(
      "MoSpace",
      @app.program(queue, root, @linux_backend.app_environment()),
    )
    .render_all(@render_skia.from_env(platform=Linux))
    .backend(
      @linux_backend.entry(
        // Same smoke switch as the macOS entry: a first-frame auto exit lets
        // CI prove the app builds a frame without a human closing the window.
        smoke_options=@linux_backend.LinuxHostSmokeOptions::new(
          first_frame_smoke_auto_exit=@env.get_env_var("MOUI_FIRST_FRAME_EXIT").unwrap_or(
              "",
            ) ==
            "1",
        ),
      ),
    )
    .run_async_pump()
    queue.close()
  })
}
