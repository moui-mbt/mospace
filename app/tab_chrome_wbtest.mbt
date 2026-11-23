///|
/// A strip that cannot fit every tab: the first three stay visible, the rest
/// fold into the picker. The store is empty on purpose — this test is about the
/// chrome, not about document state.
fn tab_chrome_test_model() -> AppModel {
  let queue : @aqueue.Queue[Job] = @aqueue.Queue::Queue(kind=Unbounded)
  let model = AppModel::new("/tmp/mospace-tab-chrome", queue)
  for name in ["a.md", "b.md", "c.md", "d.md", "e.md", "f.md", "g.md"] {
    model.layout.groups[0].open(name, @workbench.NoteEdit, false)
  }
  model.pane_bounds = [
    { pane: 0, x: 100.0, y: 100.0, width: 560.0, height: 400.0, },
  ]
  model
}

///|
fn tab_chrome_nodes(view : @core.View[Msg]) -> Array[@core.SemanticsNode] {
  let runtime = @runtime.AppRuntime::new_view(
    root=view,
    size=@core.Size::new(width=560.0, height=500.0),
  )
  ignore(runtime.layout())
  match runtime.read_semantics() {
    Ok(@runtime.Full(value)) => value.nodes()
    _ => abort("expected full semantics snapshot")
  }
}

///|
fn tab_chrome_has(
  nodes : Array[@core.SemanticsNode],
  role : @core.SemanticsRole,
  label : String,
) -> Bool {
  nodes.any(node => node.role == role && node.label == label)
}

///|
test "a narrow strip keeps a close action per visible tab and folds the rest" {
  let model = tab_chrome_test_model()
  let base = tab_strip(model, 0, 0, 560.0)
  let nodes = tab_chrome_nodes(app_overlay_host(base, model).theme(app_theme()))
  // Regression for the close affordance: it is painted per visible tab and it
  // is a real focus stop, not a hover-only decoration.
  assert_true(tab_chrome_has(nodes, @core.SemanticsRole::Button, "关闭 e.md"))
  assert_true(tab_chrome_has(nodes, @core.SemanticsRole::Button, "关闭 f.md"))
  // The trailing tabs are folded, and the strip says so: the picker is the
  // second route to them besides the page arrows.
  assert_true(
    tab_chrome_has(nodes, @core.SemanticsRole::Button, "全部标签"),
  )
  assert_false(
    tab_chrome_has(nodes, @core.SemanticsRole::Button, "关闭 a.md"),
  )
}

///|
test "the hidden-tab picker lists folded tabs with their own close actions" {
  let model = tab_chrome_test_model()
  model.tab_overflow_open = true
  model.tab_overflow_group = 0
  model.tab_overflow_anchor = @core.Point::new(x=300.0, y=140.0)
  let base = tab_strip(model, 0, 0, 560.0)
  let nodes = tab_chrome_nodes(app_overlay_host(base, model).theme(app_theme()))
  // Folded tabs appear as rows, and each keeps the close action the strip
  // cannot show.
  for name in ["a.md", "b.md", "c.md", "d.md"] {
    assert_true(
      nodes.any(node => {
        node.role == @core.SemanticsRole::Tab && node.label.contains(name)
      }),
    )
    assert_true(
      tab_chrome_has(nodes, @core.SemanticsRole::Button, "关闭 " + name),
    )
  }
}

///|
test "hidden-tab picker state follows open, activate and dismiss" {
  let model = tab_chrome_test_model()
  let services = @services.AppServices::unavailable()
  let (opened, _) = update(
    model,
    TabOverflowOpened(0, @core.Point::new(x=300.0, y=140.0)),
    services,
  )
  assert_true(opened.tab_overflow_open)
  assert_eq(opened.tab_overflow_group, 0)
  assert_eq(opened.tab_overflow_anchor.x, 300.0)
  // Activating a folded tab closes the picker in the same message.
  let (activated, _) = update(opened, ActivateTabInGroup(0, "b.md"), services)
  assert_false(activated.tab_overflow_open)
  assert_eq(activated.layout.groups[0].active, 1)
  // Escape routes through the presentation dismiss policy as well.
  let (dismissed, _) = update(opened, TabOverflowClosed, services)
  assert_false(dismissed.tab_overflow_open)
  // A stale group index must not remember a picker for a missing group.
  let (invalid, _) = update(
    model,
    TabOverflowOpened(9, @core.Point::new(x=0.0, y=0.0)),
    services,
  )
  assert_false(invalid.tab_overflow_open)
}

///|
test "focus ring follows the last input source" {
  // Keyboard navigation paints the ring; a pointer press clears it, because the
  // click already shows where focus went. The runtime observer drives these two
  // calls before each event is dispatched.
  note_keyboard_input()
  assert_true(keyboard_focus_active())
  note_pointer_input()
  assert_false(keyboard_focus_active())
  note_keyboard_input()
  assert_true(keyboard_focus_active())
}
