///|
fn accessibility_test_model() -> AppModel {
  let queue : @aqueue.Queue[Job] = @aqueue.Queue::Queue(kind=Unbounded)
  let model = AppModel::new("/tmp/mospace-accessibility-test", queue)
  let path = "src/main.mbt"
  let text = "///|\nfn main() {\n  println(\"hello\")\n}\n///|\nfn helper() {\n  ()\n}\n"
  ignore(
    model.store.open(
      path,
      text,
      @domain.content_revision(text),
      @workbench.CodeView,
    ),
  )
  model.layout.groups[0].open(path, @workbench.CodeView, false)
  model
}

///|
fn accessibility_snapshot(
  runtime : @runtime.AppRuntime,
) -> @runtime.SemanticsSnapshot {
  match runtime.read_semantics() {
    Ok(@runtime.Full(value)) => value
    _ => abort("expected full semantics snapshot")
  }
}

///|
fn accessibility_focused_node(
  runtime : @runtime.AppRuntime,
) -> @core.SemanticsNode? {
  let snapshot = accessibility_snapshot(runtime)
  match snapshot.focused() {
    Some(id) => {
      let mut found : @core.SemanticsNode? = None
      for node in snapshot.nodes() {
        if node.node_id == id {
          found = Some(node)
        }
      }
      found
    }
    None => None
  }
}

///|
fn accessibility_index_of(values : Array[String], needle : String) -> Int32 {
  let mut found = -1
  for i, value in values {
    if value == needle && found < 0 {
      found = i
    }
  }
  found
}

///|
fn accessibility_has(
  nodes : Array[@core.SemanticsNode],
  role : @core.SemanticsRole,
  needle : String,
) -> Bool {
  nodes.any(node => node.role == role && node.label.contains(needle))
}

///|
test "workspace regions expose roles and names" {
  let model = accessibility_test_model()
  let root = root(model, 1280.0, 800.0)
  let runtime = @runtime.AppRuntime::new_view(
    root~,
    size=@core.Size::new(width=1280.0, height=800.0),
  )
  ignore(runtime.layout())
  let nodes = accessibility_snapshot(runtime).nodes()
  assert_true(
    accessibility_has(
      nodes,
      @core.SemanticsRole::Main,
      "当前文件 src/main.mbt",
    ),
  )
  assert_true(
    accessibility_has(nodes, @core.SemanticsRole::Navigation, "资源管理器"),
  )
  assert_true(
    accessibility_has(nodes, @core.SemanticsRole::Navigation, "检查器"),
  )
  assert_true(
    accessibility_has(nodes, @core.SemanticsRole::Status, "src/main.mbt"),
  )
  assert_true(
    accessibility_has(nodes, @core.SemanticsRole::Button, "搜索或跳转"),
  )
  assert_true(
    accessibility_has(
      nodes,
      @core.SemanticsRole::Button,
      "命令面板 ⌘⇧P",
    ),
  )
  assert_true(
    accessibility_has(
      nodes,
      @core.SemanticsRole::TextField,
      "在代码中查找",
    ),
  )
  assert_true(
    accessibility_has(
      nodes,
      @core.SemanticsRole::TextField,
      "搜索工作空间，支持路径、标签和类型",
    ),
  )
  assert_true(
    accessibility_has(nodes, @core.SemanticsRole::Button, "关闭 main.mbt"),
  )
  let active_tab = nodes.filter(node => {
    node.role == @core.SemanticsRole::Tab &&
    node.state.selected &&
    node.label.contains("main.mbt")
  })
  assert_eq(active_tab.length(), 1)
  // Splitters are descriptive but drag-only, so they never join the Tab cycle.
  let focusable_separators = nodes.filter(node => {
    node.role == @core.SemanticsRole::Separator && node.focus_order is Some(_)
  })
  assert_eq(focusable_separators.length(), 0)
  assert_true(
    accessibility_has(
      nodes,
      @core.SemanticsRole::Separator,
      "调整资源管理器宽度",
    ),
  )
}

///|
test "tab traversal visits one labelled stop per control" {
  let model = accessibility_test_model()
  let root = root(model, 1280.0, 800.0)
  let runtime = @runtime.AppRuntime::new_view(
    root~,
    size=@core.Size::new(width=1280.0, height=800.0),
  )
  ignore(runtime.layout())
  let labels : Array[String] = []
  let mut first = ""
  let mut cycled = false
  for _ in 0..<120 {
    if !runtime.focus_next() {
      fail("focus_next stopped before the cycle completed")
    }
    ignore(runtime.draw_commands())
    match accessibility_focused_node(runtime) {
      Some(node) => {
        if labels.length() == 0 {
          first = node.label
        } else if node.label == first {
          cycled = true
          break
        }
        if node.label == "" {
          fail("a focus stop has no screen-reader label")
        }
        labels.push(node.label)
      }
      None => fail("a focus stop has no committed semantics node")
    }
  }
  assert_true(cycled)
  // The rail now carries five page switches instead of eleven controls, so the
  // cycle is shorter than it was; what matters is that every control still
  // holds exactly one labelled stop.
  assert_true(labels.length() >= 34)
  assert_eq(labels[0], "命令面板 ⌘⇧P")
  assert_true(labels.contains("main.mbt，当前标签"))
  assert_true(labels.contains("关闭 main.mbt"))
  assert_true(labels.contains("在代码中查找"))
  assert_true(labels.contains("main，第 2 行"))
  // Source tokens are painted text, not tab stops.
  assert_false(labels.contains("fn"))
  assert_false(labels.contains("///|"))
  assert_false(labels.contains("println"))
  // The close action belongs to its tab, before the next pane's controls.
  let tab_index = accessibility_index_of(labels, "main.mbt，当前标签")
  let close_index = accessibility_index_of(labels, "关闭 main.mbt")
  let find_index = accessibility_index_of(labels, "在代码中查找")
  assert_true(
    tab_index >= 0 && close_index > tab_index && find_index > close_index,
  )
}

///|
test "toast is a live alert with a keyboard close action" {
  let model = accessibility_test_model()
  model.status = "已打开文件 src/main.mbt"
  model.status_toast_active = true
  let root = root(model, 1280.0, 800.0)
  let runtime = @runtime.AppRuntime::new_view(
    root~,
    size=@core.Size::new(width=1280.0, height=800.0),
  )
  ignore(runtime.layout())
  let nodes = accessibility_snapshot(runtime).nodes()
  let alerts = nodes.filter(node => {
    node.role == @core.SemanticsRole::Alert &&
    node.label.contains("已打开文件 src/main.mbt") &&
    node.live == @core.SemanticsLive::Polite
  })
  assert_eq(alerts.length(), 1)
  let close = nodes.filter(node => {
    node.role == @core.SemanticsRole::Button &&
    node.label == "关闭通知" &&
    node.focus_order is Some(_)
  })
  assert_eq(close.length(), 1)
}

///|
test "loading progress and read-only banner are announced" {
  let load : FileLoad = {
    path: "assets/large.txt",
    goal: 100L,
    full_size: 1_000_000L,
    loaded: 42L,
    preview: false,
    chunks: [],
  }
  let progress = file_loading_stage(load, 800.0, 600.0)
  let runtime = @runtime.AppRuntime::new_view(
    root=progress,
    size=@core.Size::new(width=800.0, height=600.0),
  )
  ignore(runtime.layout())
  let nodes = accessibility_snapshot(runtime).nodes()
  let progress_nodes = nodes.filter(node => {
    node.role == @core.SemanticsRole::Progress &&
    node.label == "正在读取文件，42%" &&
    node.live == @core.SemanticsLive::Polite
  })
  assert_eq(progress_nodes.length(), 1)

  let banner = read_only_banner()
  let banner_runtime = @runtime.AppRuntime::new_view(
    root=banner,
    size=@core.Size::new(width=420.0, height=28.0),
  )
  ignore(banner_runtime.layout())
  let banner_nodes = accessibility_snapshot(banner_runtime).nodes()
  assert_true(
    accessibility_has(banner_nodes, @core.SemanticsRole::Alert, "只读预览"),
  )
}
