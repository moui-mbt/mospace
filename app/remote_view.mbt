///|
/// The remote folder sheet: connect to a host, walk its directories, and read a
/// file without leaving the workspace. Every operation runs through the worker
/// queue, so a slow or unreachable host never blocks the window.
fn remote_sheet(model : AppModel) -> @core.View[Msg] {
  let sheet_width = 760.0
  let sheet_height = 520.0
  let inner_width = sheet_width - 48.0
  let list_width = 240.0
  let preview_width = inner_width - list_width - 12.0
  let header = @views.row(
    [
      @views.text(
        "远程文件夹",
        role=Body,
        width=140.0,
        height=26.0,
        align=TextStart,
      )
      .font(ui_font(16.0))
      .foreground(ui_text),
      @views.text(
        "通过系统 ssh 浏览远端目录（只读预览）",
        role=Caption,
        width=inner_width - 220.0,
        height=20.0,
        align=TextStart,
      )
      .font(ui_font(11.0))
      .foreground(ui_muted),
      @views.spacer(min_length=8.0, weight=1.0),
      @views.button(
        "✕",
        on_click=RemoteClose,
        variant=Outline,
        width=32.0,
        height=26.0,
      ),
    ],
    spacing=8.0,
    align=Center,
  ).frame(width=inner_width, height=30.0)
  let controls = @views.row(
    [
      @views.text_field(
        model.remote_host,
        on_input=value => RemoteHostChanged(value),
        on_submit=Some(RemoteConnectRequested),
        placeholder="user@host 或 ssh 别名",
        width=240.0,
        height=28.0,
      ),
      @views.text_field(
        model.remote_path,
        on_input=value => RemotePathChanged(value),
        on_submit=Some(RemoteConnectRequested),
        placeholder="远端路径 · 默认 .",
        width=preview_width - 216.0,
        height=28.0,
      ),
      @views.button(
        "连接",
        on_click=RemoteConnectRequested,
        variant=Primary,
        width=72.0,
        height=28.0,
      ),
      @views.button(
        "上一级",
        on_click=RemoteUpRequested,
        variant=Outline,
        width=72.0,
        height=28.0,
      ),
    ],
    spacing=8.0,
    align=Center,
  ).frame(width=inner_width, height=30.0)
  let entry_buttons : Array[@core.View[Msg]] = []
  for index in 0..<model.remote_entries.length() {
    let entry = model.remote_entries[index]
    entry_buttons.push(
      @views.button(
        (if entry.is_dir { "▸ " } else { "· " }) + entry.name,
        on_click=RemoteOpenEntry(index),
        variant=Ghost,
        width=list_width,
        height=26.0,
        label_align=TextStart,
      ),
    )
  }
  let list = if entry_buttons.length() == 0 {
    @views.text(
      if model.remote_loading {
        "正在连接…"
      } else {
        "还没有目录内容。填写主机后点「连接」。"
      },
      role=Caption,
      width=list_width - 8.0,
      height=40.0,
      align=TextStart,
      wrap=true,
    )
    .font(ui_font(11.0))
    .foreground(ui_muted)
  } else {
    @views.scroll_view(
      @views.column(entry_buttons, spacing=2.0, justify=@style.Start),
      width=list_width,
      height=sheet_height - 200.0,
      shows_indicator=true,
    )
  }
  let preview = if model.remote_file_path == "" {
    @views.text(
      "选择一个文件查看内容。",
      role=Caption,
      width=preview_width,
      height=40.0,
      align=TextStart,
      wrap=true,
    )
    .font(ui_font(11.0))
    .foreground(ui_faint)
  } else {
    @views.column(
      [
        @views.text(
          model.remote_file_path,
          role=Caption,
          width=preview_width,
          height=18.0,
          align=TextStart,
        )
        .font(mono_font(10.5))
        .foreground(ui_muted),
        @views.scroll_view(
          @views.text(
            if model.remote_file_text == "" {
              "读取中…"
            } else {
              model.remote_file_text
            },
            role=Body,
            width=preview_width,
            height=0.0,
            align=TextStart,
            wrap=true,
          )
          .font(mono_font(11.0))
          .foreground(ui_text),
          width=preview_width,
          height=sheet_height - 226.0,
          shows_indicator=true,
        ),
      ],
      spacing=4.0,
      justify=@style.Start,
    )
  }
  let body = @views.row(
    [
      list,
      @views.divider(axis=Vertical, color=ui_border_soft, inset=0.0),
      preview,
    ],
    spacing=12.0,
    align=@style.Start,
    justify=@style.Start,
  ).frame(width=inner_width, height=sheet_height - 200.0)
  let status = if model.remote_error != "" {
    model.remote_error
  } else if model.remote_loading {
    "正在连接…"
  } else {
    model.remote_entries.length().to_string() + " 个条目"
  }
  let footer = @views.row(
    [
      @views.text(
        status,
        role=Caption,
        width=inner_width - 96.0,
        height=18.0,
        align=TextStart,
        wrap=true,
      )
      .font(ui_font(11.0))
      .foreground(if model.remote_error != "" { ui_danger } else { ui_faint }),
      @views.spacer(min_length=8.0, weight=1.0),
      @views.button(
        "关闭",
        on_click=RemoteClose,
        variant=Outline,
        width=72.0,
        height=26.0,
      ),
    ],
    spacing=8.0,
    align=Center,
  ).frame(width=inner_width, height=26.0)
  @views.container(
    @views.padding(
      @views.column(
        [
          header,
          @views.divider(axis=Horizontal, color=ui_border_soft, inset=0.0),
          controls,
          body,
          @views.divider(axis=Horizontal, color=ui_border_soft, inset=0.0),
          footer,
        ],
        spacing=10.0,
        justify=@style.Start,
      ),
      16.0,
    ),
    width=sheet_width,
    height=sheet_height,
    background=ui_surface,
    corner_radius=12.0,
    border=Some(
      @core.BorderStyle::new(brush=@core.Brush::solid(ui_border), width=1.0),
    ),
  )
}
