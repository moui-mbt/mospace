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
) -> @runtime.AppRuntime {
  let services = environment.services()
  let model = AppModel::new(initial_root, queue)
  let settings = services.settings()
  let layout_key = "mospace:layout:" + initial_root
  let program : @moui.Program[AppModel, Msg] = @moui.Program::new_with_environment(
    init=() => {
      (
        model,
        @moui.Effect::batch([
          list_dir_effect(model, ""),
          settings
          .read(layout_key)
          .effect(map=result => {
            match result {
              Success(value) => LayoutLoaded(value)
              Failure(_) => LayoutLoaded(None)
              Cancelled => LayoutLoaded(None)
            }
          }),
        ]),
      )
    },
    update=(current, msg) => update(current, msg, services),
    view=(current, environment) => {
      let size = environment.viewport_size()
      root(current, size.width, size.height)
    },
  )
  @runtime.AppRuntime::new_program(
    program~,
    size=@core.Size::new(width=1280.0, height=800.0),
  )
}
