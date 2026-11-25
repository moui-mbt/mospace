///|
fn remote_entry_icon(entry : @remote.Entry, expanded : Bool) -> String {
  if entry.is_dir {
    if expanded {
      "folder-open"
    } else {
      "folder"
    }
  } else {
    path_icon(entry.path)
  }
}

///|
/// One visible line in the remote tree. `depth` is the nesting level used for
/// indentation; only expanded folders contribute child rows.
priv struct RemoteTreeRow {
  entry : @remote.Entry
  depth : Int32
}

///|
fn append_remote_rows(
  model : AppModel,
  entries : Array[@remote.Entry],
  depth : Int32,
  rows : Array[RemoteTreeRow],
) -> Unit {
  for entry in entries {
    rows.push({ entry, depth, })
    if entry.is_dir && model.remote_expanded.get(entry.path).unwrap_or(false) {
      match model.remote_children.get(entry.path) {
        Some(children) => append_remote_rows(model, children, depth + 1, rows)
        None => ()
      }
    }
  }
}

///|
/// Flatten the loaded tree into the rows the panel draws. Expansion is the
/// only thing that decides visibility, so a collapsed branch keeps its cached
/// children without hiding its siblings.
fn remote_visible_rows(model : AppModel) -> Array[RemoteTreeRow] {
  let rows : Array[RemoteTreeRow] = []
  append_remote_rows(
    model,
    model.remote_children.get(REMOTE_ROOT_PATH).unwrap_or([]),
    0,
    rows,
  )
  rows
}

///|
fn remote_visible_count(model : AppModel) -> Int32 {
  remote_visible_rows(model).length()
}

///|
fn remote_entry_row(
  model : AppModel,
  row : RemoteTreeRow,
  width : Double,
) -> @core.View[Msg] {
  let entry = row.entry
  let expanded = entry.is_dir &&
    model.remote_expanded.get(entry.path).unwrap_or(false)
  let loading = entry.is_dir &&
    model.remote_loading_dirs.get(entry.path).unwrap_or(false)
  let active = !entry.is_dir && model.remote_file_path == entry.path
  let key = "remote:" + entry.path
  let indent = row.depth.to_double() * 14.0
  let content = @views.row(
    [
      @views.spacer(min_length=indent, weight=0.0),
      @views.container(
        app_icon(
          remote_entry_icon(entry, expanded),
          13.0,
          if active {
            ui_accent()
          } else {
            ui_muted()
          },
          entry.name,
        ),
        width=16.0,
        height=20.0,
        background=ui_transparent(),
        padding=0.0,
      ),
      @views.text(
        if loading {
          entry.name + " …"
        } else {
          entry.name
        },
        role=Body,
        width=(width - 42.0 - indent).max(60.0),
        height=20.0,
        align=TextStart,
      )
      .font(ui_font(13.0))
      .foreground(if active { ui_accent() } else { ui_text() }),
    ],
    spacing=4.0,
    align=Center,
  ).frame(width=(width - 16.0).max(100.0), height=20.0)
  let base = @views.container(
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
  let kind = if entry.is_dir {
    trm(model, "远程文件夹 ", "Remote folder ")
  } else {
    trm(model, "远程文件 ", "Remote file ")
  }
  let expanded_text = if entry.is_dir {
    if expanded {
      trm(model, "，已展开", ", expanded")
    } else {
      trm(model, "，已折叠", ", collapsed")
    }
  } else {
    ""
  }
  let label = kind +
    entry.path +
    expanded_text +
    (if active {
      trm(model, "，当前打开", ", currently open")
    } else {
      ""
    })
  action_control(
    base,
    if entry.is_dir {
      RemoteToggleDir(entry.path)
    } else {
      RemoteOpenEntry(entry.path)
    },
    label,
    key~,
    role=@core.SemanticsRole::TreeItem,
    selected=Some(active),
    expanded=if entry.is_dir { Some(expanded) } else { None },
    radius=5.0,
  ).on_hover(inside => RowHover(key, inside))
}

///|
/// The sidebar's remote page: connect to a host, expand its folders, and open
/// a file as an editable tab. Saving writes the draft back over `ssh`. Every
/// call runs through the worker queue, so a slow or unreachable host never
/// blocks the window.
fn remote_panel(
  model : AppModel,
  width : Double,
  height : Double,
) -> @core.View[Msg] {
  let root_loaded = match model.remote_children.get(REMOTE_ROOT_PATH) {
    Some(_) => true
    None => false
  }
  let show_path = model.remote_root_host != ""
  let host_row = @views.row(
    [
      @views.text_field(
        model.remote_host,
        on_input=value => RemoteHostChanged(value),
        on_submit=Some(RemoteConnectRequested),
        placeholder=trm(model, "user@host 或别名", "user@host / alias"),
        width=(width - 84.0).max(96.0),
        height=34.0,
        style=panel_field_style(13.0),
      ).accessibility_label(trm(model, "远程主机", "Remote host")),
      @views.button(
        if !root_loaded && model.remote_error == "" {
          trm(model, "连接", "Connect")
        } else {
          trm(model, "刷新", "Refresh")
        },
        on_click=RemoteConnectRequested,
        variant=Primary,
        width=76.0,
        height=34.0,
      ),
    ],
    spacing=8.0,
    align=Center,
  ).frame(width~, height=34.0)
  let current = remote_display_path("", model.remote_path)
  let current_label = if current == "" { "." } else { current }
  let path_row = @views.row(
    [
      @views.button(
        trm(model, "折叠", "Collapse"),
        on_click=RemoteCollapseAll,
        variant=Ghost,
        width=58.0,
        height=26.0,
      ),
      @views.text(
        current_label,
        role=Caption,
        width=(width - 98.0).max(60.0),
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
      ).accessibility_label(
        trm(model, "刷新远程目录", "Refresh remote folder"),
      ),
    ],
    spacing=6.0,
    align=Center,
  ).frame(width~, height=26.0)
  let chrome = if show_path { 96.0 } else { 64.0 }
  let list_height = (height - chrome).max(80.0)
  let tree_rows = remote_visible_rows(model)
  let rows : Array[@core.View[Msg]] = []
  for row in tree_rows {
    rows.push(remote_entry_row(model, row, width))
  }
  let list = if rows.length() == 0 {
    @views.padding(
      @views.text(
        if model.remote_loading {
          trm(model, "正在加载远端目录…", "Loading remote folder…")
        } else if model.remote_error != "" {
          trm(
            model, "远端目录不可用，请检查主机和 ssh 配置。", "Remote folder unavailable; check the host and ssh config.",
          )
        } else if model.remote_host == "" {
          trm(
            model, "填写 user@host 后点「连接」，远端目录会在这里列出。",
            "Enter user@host and click Connect to list the remote folder here.",
          )
        } else if !root_loaded {
          trm(
            model, "点击「连接」加载远端目录。", "Click Connect to load the remote folder.",
          )
        } else {
          trm(
            model, "此目录暂无可见文件。", "No visible files in this folder.",
          )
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
    .semantics_role(@core.SemanticsRole::Tree)
    .accessibility_label(trm(model, "远程文件树", "Remote file tree"))
  }
  let status = if model.remote_error != "" {
    model.remote_error
  } else if model.remote_loading {
    trm(model, "正在加载…", "Loading…")
  } else if !root_loaded {
    trm(model, "尚未连接", "Not connected")
  } else {
    tree_rows.length().to_string() +
    trm(
      model, " 项 · 点击文件夹展开", " items · click folders to expand",
    )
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
    .semantics_role(@core.SemanticsRole::Status)
    .accessibility_label(
      trm(model, "远程状态，", "Remote status, ") + status,
    )
  let children : Array[@core.View[Msg]] = [host_row]
  if show_path {
    children.push(path_row)
  }
  children.push(list)
  children.push(footer)
  @views.column(children, spacing=6.0, justify=@style.Start)
  .frame(width~, height~)
  .semantics_role(@core.SemanticsRole::Navigation)
  .accessibility_label(trm(model, "远程资源管理器", "Remote explorer"))
}
