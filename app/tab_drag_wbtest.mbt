///|
/// A workspace with three tabs and the rendered frames the drag hit-test uses.
fn tab_drag_test_model() -> AppModel {
  let queue : @aqueue.Queue[Job] = @aqueue.Queue::Queue(kind=Unbounded)
  let model = AppModel::new("/tmp/mospace-tab-drag", queue)
  model.layout.groups[0].open("a.md", @workbench.NoteEdit, false)
  model.layout.groups[0].open("b.md", @workbench.NoteEdit, false)
  model.layout.groups[0].open("c.md", @workbench.NoteEdit, false)
  model.pane_bounds = [
    { pane: 0, x: 100.0, y: 100.0, width: 500.0, height: 400.0, },
  ]
  model.tab_bounds = [
    {
      group: 0,
      index: 0,
      path: "a.md",
      x: 108.0,
      y: 104.0,
      width: 120.0,
      height: 32.0,
    },
    {
      group: 0,
      index: 1,
      path: "b.md",
      x: 232.0,
      y: 104.0,
      width: 120.0,
      height: 32.0,
    },
    {
      group: 0,
      index: 2,
      path: "c.md",
      x: 356.0,
      y: 104.0,
      width: 120.0,
      height: 32.0,
    },
  ]
  model
}

///|
test "dragging a tab to the front of its strip reorders it" {
  let model = tab_drag_test_model()
  let services = @services.AppServices::unavailable()
  let start = @core.Point::new(x=400.0, y=110.0)
  let front = @core.Point::new(x=110.0, y=110.0)
  let (started, _) = update(
    model,
    TabDrag(0, "c.md", @core.DragGesturePhase::Started, start),
    services,
  )
  let (changed, _) = update(
    started,
    TabDrag(0, "c.md", @core.DragGesturePhase::Changed, front),
    services,
  )
  let drag = changed.tab_drag.unwrap()
  assert_false(drag.outside)
  assert_eq(drag.index, 0)
  let (ended, _) = update(
    changed,
    TabDrag(0, "c.md", @core.DragGesturePhase::Ended, front),
    services,
  )
  assert_eq(ended.tab_drag, None)
  assert_eq(ended.layout.groups[0].tabs.map(fn(tab) { tab.path }), [
    "c.md", "a.md", "b.md",
  ])
}

///|
test "dropping a tab on another pane edge creates a split" {
  let queue : @aqueue.Queue[Job] = @aqueue.Queue::Queue(kind=Unbounded)
  let model = AppModel::new("/tmp/mospace-tab-split", queue)
  model.layout.groups[0].open("a.md", @workbench.NoteEdit, false)
  model.layout = model.layout.split()
  model.layout.groups[0].open("b.md", @workbench.NoteEdit, false)
  model.pane_bounds = [
    { pane: 0, x: 100.0, y: 100.0, width: 500.0, height: 400.0, },
    { pane: 1, x: 600.0, y: 100.0, width: 500.0, height: 400.0, },
  ]
  model.tab_bounds = [
    {
      group: 0,
      index: 0,
      path: "a.md",
      x: 108.0,
      y: 104.0,
      width: 120.0,
      height: 32.0,
    },
    {
      group: 0,
      index: 1,
      path: "b.md",
      x: 232.0,
      y: 104.0,
      width: 120.0,
      height: 32.0,
    },
  ]
  let services = @services.AppServices::unavailable()
  let start = @core.Point::new(x=300.0, y=110.0)
  let edge = @core.Point::new(x=608.0, y=300.0)
  let (started, _) = update(
    model,
    TabDrag(0, "b.md", @core.DragGesturePhase::Started, start),
    services,
  )
  let (changed, _) = update(
    started,
    TabDrag(0, "b.md", @core.DragGesturePhase::Changed, edge),
    services,
  )
  let drag = changed.tab_drag.unwrap()
  assert_true(drag.outside)
  assert_eq(drag.target_group, 1)
  assert_true(drag.zone is @workbench.PaneDropZone::Left)
  let (ended, _) = update(
    changed,
    TabDrag(0, "b.md", @core.DragGesturePhase::Ended, edge),
    services,
  )
  assert_eq(ended.layout.groups.length(), 3)
  assert_eq(ended.layout.groups[0].tabs.map(fn(tab) { tab.path }), ["a.md"])
  assert_eq(ended.layout.groups[2].tabs.map(fn(tab) { tab.path }), ["b.md"])
  assert_eq(ended.layout.active_group, 2)
  // Dropping on the left edge docks the new group before the target pane.
  assert_eq(ended.layout.panes.document_order(), [0, 2, 1])
}

///|
test "undo-close restores the last closed tab and its reading view" {
  let queue : @aqueue.Queue[Job] = @aqueue.Queue::Queue(kind=Unbounded)
  let model = AppModel::new("/tmp/mospace-tab-undo", queue)
  ignore(
    model.store.open(
      "notes/a.md",
      "# A",
      @domain.content_revision("# A"),
      @workbench.NoteRead,
    ),
  )
  model.layout.groups[0].open("notes/a.md", @workbench.NoteRead, false)
  let services = @services.AppServices::unavailable()
  let (closed, _) = update(model, CloseTabRequested("notes/a.md"), services)
  assert_eq(closed.layout.groups[0].tabs.length(), 0)
  assert_eq(closed.closed_tabs.length(), 1)
  let (reopened, _) = update(closed, UndoCloseTabRequested, services)
  assert_eq(reopened.closed_tabs.length(), 0)
  assert_eq(reopened.layout.groups[0].tabs.length(), 1)
  assert_true(reopened.layout.groups[0].tabs[0].view is @workbench.NoteRead)
}
