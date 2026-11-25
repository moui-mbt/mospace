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
      @app.program(queue, root, @windows_backend.app_environment()),
    )
    .render_all(@render_skia.from_env(platform=Windows))
    .backend(@windows_backend.entry())
    .run_async_pump()
    queue.close()
  })
}
