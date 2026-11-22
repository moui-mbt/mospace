///|
/// The tab title and the tab strip carry both `on_tap` (focus/activate) and
/// `on_drag` (move the pane). A tap recognizer that claims the pointer stream
/// at press time would swallow the drag, and the layout would look like it
/// cannot be dragged at all. This drives the real runtime with Down/Move/Up
/// over a view shaped like a tab and asserts the drag messages arrive.
test "a tab with tap and drag reports the drag gesture" {
  let messages : Array[String] = []
  let root : @core.View[String] = @views.column([
    @views.container(
      @views.text("tab"),
      width=120.0,
      height=32.0,
      background=@core.Color::rgba(r=240.0, g=240.0, b=240.0, a=255.0),
      padding=4.0,
    )
    .on_tap("tap")
    .on_drag(event => "drag:" + event.phase.label()),
  ])
  let runtime = @runtime.AppRuntime::new_view(
    root~,
    size=@core.Size::new(width=400.0, height=200.0),
    on_message=Some(message => messages.push(message)),
  )
  ignore(runtime.draw_commands())
  let start = @core.Point::new(x=60.0, y=16.0)
  runtime.dispatch_event(
    @core.Pointer(@core.PointerEvent::new(position=start, phase=@core.Down)),
  )
  runtime.dispatch_event(
    @core.Pointer(
      @core.PointerEvent::new(
        position=@core.Point::new(x=90.0, y=40.0),
        phase=@core.Move,
      ),
    ),
  )
  runtime.dispatch_event(
    @core.Pointer(
      @core.PointerEvent::new(
        position=@core.Point::new(x=180.0, y=80.0),
        phase=@core.Move,
      ),
    ),
  )
  runtime.dispatch_event(
    @core.Pointer(
      @core.PointerEvent::new(
        position=@core.Point::new(x=180.0, y=80.0),
        phase=@core.Up,
      ),
    ),
  )
  assert_true(messages.contains("drag:Started"))
  assert_true(messages.contains("drag:Ended"))
  // A click without movement still reaches the tap handler.
  messages.clear()
  runtime.dispatch_event(
    @core.Pointer(@core.PointerEvent::new(position=start, phase=@core.Down)),
  )
  runtime.dispatch_event(
    @core.Pointer(@core.PointerEvent::new(position=start, phase=@core.Up)),
  )
  assert_true(messages.contains("tap"))
}
