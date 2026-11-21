///|
fn remote_entry_icon(entry : @remote.Entry) -> String {
  if entry.is_dir {
    "▸"
  } else {
    match @domain.classify_path(entry.path) {
      @domain.Markdown => "¶"
      @domain.Code => "‹›"
      @domain.Image => "▧"
      _ => "·"
    }
  }
}

///|
fn remote_entry_row(
  model : AppModel,
  index : Int32,
  entry : @remote.Entry,
  width : Double,
) -> @core.View[Msg] {
  let active = model.remote_file_path == entry.path
  let key = "remote:" + entry.path
  let content = @views.row(
    [
      @views.text(
        remote_entry_icon(entry),
        role=Caption,
        width=18.0,
        height=20.0,
        align=TextCenter,
      )
      .font(mono_font(11.0))
      .foreground(if active { ui_accent() } else { ui_muted() }),
      @views.text(
        entry.name,
        role=Body,
        width=(width - 50.0).max(60.0),
        height=20.0,
        align=TextStart,
      )
      .font(ui_font(13.0))
      .foreground(if active { ui_accent() } else { ui_text() }),
    ],
    spacing=4.0,
    align=Center,
  ).frame(width=(width - 16.0).max(100.0), height=20.0)
  @views.container(
    @views.padding_xy(content, horizontal=8.0, vertical=3.0),
    width~,
    height=26.0,
    background=if active {
      ui_accent_soft()
    } else if model.hover_key == key {
      ui_hover()
    } else {
      ui_surface()
    },
    corner_radius=5.0,
    padding=0.0,
  )
  .on_tap(RemoteOpenEntry(index))
  .on_hover(inside => RowHover(key, inside))
  .accessibility_label(entry.path)
}

///|
/// The sidebar's remote page: connect to a host, walk its directories, and
/// open a file as a read-only tab. Every `ssh` call runs through the worker
/// queue, so a slow or unreachable host never blocks the window.
fn remote_panel(
  model : AppModel,
  width : Double,
  height : Double,
) -> @core.View[Msg] {
  let host_row = @views.row(
    [
      @views.text_field(
        model.remote_host,
        on_input=value => RemoteHostChanged(value),
        on_submit=Some(RemoteConnectRequested),
        placeholder="user@host 或 ssh 别名",
        width=(width - 72.0).max(80.0),
        height=28.0,
      ),
      @views.button(
        if model.remote_entries.length() == 0 && model.remote_error == "" {
          "连接"
        } else {
          "刷新"
        },
        on_click=RemoteConnectRequested,
        variant=Primary,
        width=64.0,
        height=28.0,
      ),
    ],
    spacing=8.0,
    align=Center,
  ).frame(width~, height=28.0)
  let path_row = @views.row(
    [
      @views.button(
        "←",
        on_click=RemoteUpRequested,
        variant=Ghost,
        width=24.0,
        height=26.0,
      ),
      @views.text(
        if model.remote_path == "" {
          "."
        } else {
          model.remote_path
        },
        role=Caption,
        width=(width - 60.0).max(80.0),
        height=26.0,
        align=TextStart,
      )
      .font(mono_font(10.5))
      .foreground(ui_muted()),
      @views.button(
        "⟳",
        on_click=RemoteConnectRequested,
        variant=Ghost,
        width=24.0,
        height=26.0,
      ),
    ],
    spacing=6.0,
    align=Center,
  ).frame(width~, height=26.0)
  let list_height = (height - 84.0).max(80.0)
  let rows : Array[@core.View[Msg]] = []
  for index in 0..<model.remote_entries.length() {
    rows.push(
      remote_entry_row(model, index, model.remote_entries[index], width),
    )
  }
  let list = if rows.length() == 0 {
    @views.padding(
      @views.text(
        if model.remote_loading {
          "正在连接…"
        } else if model.remote_host == "" {
          "填写 user@host 后点「连接」，远端目录会在这里列出。"
        } else {
          "此目录暂无可见文件。"
        },
        role=Caption,
        width=(width - 20.0).max(80.0),
        height=44.0,
        align=TextStart,
        wrap=true,
      )
      .font(ui_font(11.0))
      .foreground(ui_faint()),
      8.0,
    )
  } else {
    @views.scroll_view(
      @views.column(rows, spacing=1.0, justify=@style.Start),
      width~,
      height=list_height,
      shows_indicator=!model.settings_open,
    )
  }
  let status = if model.remote_error != "" {
    model.remote_error
  } else if model.remote_loading {
    "正在连接…"
  } else if model.remote_entries.length() == 0 {
    "尚未连接"
  } else {
    model.remote_entries.length().to_string() + " 个条目 · 只读预览"
  }
  let footer = @views.text(
      status,
      role=Caption,
      width~,
      height=18.0,
      align=TextStart,
    )
    .font(ui_font(11.0))
    .foreground(if model.remote_error != "" { ui_danger() } else { ui_faint() })
  // The breadcrumb only means something once a host has been reached. Before
  // that it rendered as an orphan "← ." row between the input and the hint.
  let show_path = model.remote_entries.length() > 0 ||
    model.remote_loading ||
    model.remote_path != ""
  let children : Array[@core.View[Msg]] = [host_row]
  if show_path {
    children.push(path_row)
  }
  children.push(list)
  children.push(footer)
  @views.column(children, spacing=6.0, justify=@style.Start).frame(
    width~,
    height~,
  )
}
