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
  @runtime.AppRuntime::new_program(
    program~,
    size=@core.Size::new(width=1280.0, height=800.0),
  )
}
