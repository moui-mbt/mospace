///|
/// File quick-open results, boosted by the recent-file list.
pub fn palette_file_results(model : AppModel) -> Array[@index.SearchHit] {
  @index.quick_open(model.index, model.palette_query, model.recent_paths, 50)
}

///|
pub fn palette_search_results(model : AppModel) -> Array[@index.SearchHit] {
  if model.palette_query.trim() == "" {
    []
  } else {
    @index.search(model.index, model.palette_query, 50)
  }
}

///|
pub fn palette_command_results(model : AppModel) -> Array[AppCommand] {
  filter_app_commands(app_commands(model), model.palette_query)
}

///|
pub fn palette_result_count(model : AppModel) -> Int32 {
  match model.palette_mode {
    Files => palette_file_results(model).length()
    Commands => palette_command_results(model).length()
    Search => palette_search_results(model).length()
  }
}

///|
/// Keep the selected row inside the current result set after a query change.
pub fn palette_clamp_index(model : AppModel) -> Unit {
  let count = palette_result_count(model)
  if count <= 0 {
    model.palette_index = 0
  } else {
    model.palette_index = model.palette_index.max(0).min(count - 1)
  }
}

///|
/// A small visible window that follows the selection. This keeps the active row
/// on screen without a list scroll controller while retaining a fixed-height
/// dialog.
pub(all) struct PaletteWindow {
  start : Int32
  count : Int32
}

///|
pub fn palette_window(model : AppModel) -> PaletteWindow {
  let count = palette_result_count(model)
  let visible = 7
  if count <= visible {
    { start: 0, count, }
  } else {
    let start = (model.palette_index - visible / 2).max(0).min(count - visible)
    { start, count: visible, }
  }
}

///|
fn palette_kind_label(path : String) -> String {
  match @domain.classify_path(path) {
    @domain.Markdown => "笔记"
    @domain.Code => "代码"
    @domain.Image => "图片"
    _ => "文件"
  }
}

///|
fn palette_row(
  index : Int32,
  selected : Bool,
  height : Double,
  content : @core.View[Msg],
) -> @core.View[Msg] {
  @views.container(
    @views.padding_xy(content, horizontal=10.0, vertical=5.0),
    width=592.0,
    height~,
    background=if selected { ui_accent_soft } else { ui_surface },
    corner_radius=5.0,
    border=if selected {
      Some(
        @core.BorderStyle::new(brush=@core.Brush::solid(ui_accent), width=1.0),
      )
    } else {
      None
    },
    padding=0.0,
  ).on_tap(PaletteActivateIndex(index))
}

///|
fn palette_hit_row(
  hit : @index.SearchHit,
  index : Int32,
  selected : Bool,
  search_mode~ : Bool,
) -> @core.View[Msg] {
  let location = if hit.line > 0 {
    hit.path + ":" + hit.line.to_string()
  } else {
    hit.path
  }
  let first_line = @views.row(
    [
      @views.text(
        hit.title,
        role=Body,
        width=360.0,
        height=18.0,
        align=TextStart,
      )
      .font(ui_font(13.0))
      .foreground(ui_text),
      @views.spacer(min_length=8.0, weight=1.0),
      @views.text(
        palette_kind_label(hit.path),
        role=Caption,
        width=40.0,
        height=18.0,
        align=TextEnd,
      )
      .font(ui_font(10.5))
      .foreground(ui_accent),
    ],
    spacing=6.0,
    align=Center,
  )
  let second_line = if search_mode && hit.snippet != "" {
    @views.text(
      hit.snippet,
      role=Caption,
      width=560.0,
      height=18.0,
      align=TextStart,
    )
    .font(ui_font(11.0))
    .foreground(ui_muted)
  } else {
    @views.text(
      location,
      role=Caption,
      width=560.0,
      height=18.0,
      align=TextStart,
    )
    .font(mono_font(10.5))
    .foreground(ui_faint)
  }
  let content = @views.column(
    [first_line, second_line],
    spacing=1.0,
    justify=@style.Start,
  )
  palette_row(index, selected, if search_mode { 52.0 } else { 44.0 }, content)
}

///|
fn palette_command_row(
  command : AppCommand,
  index : Int32,
  selected : Bool,
) -> @core.View[Msg] {
  let shortcut = match command.shortcut {
    Some(spec) => spec.display()
    None => ""
  }
  let content = @views.row(
    [
      @views.text(
        command.label,
        role=Body,
        width=360.0,
        height=20.0,
        align=TextStart,
      )
      .font(ui_font(13.0))
      .foreground(ui_text),
      @views.spacer(min_length=8.0, weight=1.0),
      @views.text(
        command.group,
        role=Caption,
        width=64.0,
        height=18.0,
        align=TextEnd,
      )
      .font(ui_font(10.5))
      .foreground(ui_muted),
      @views.text(
        shortcut,
        role=Caption,
        width=72.0,
        height=18.0,
        align=TextEnd,
      )
      .font(mono_font(10.5))
      .foreground(ui_faint),
    ],
    spacing=6.0,
    align=Center,
  )
  palette_row(index, selected, 34.0, content)
}

///|
fn palette_tab(mode : PaletteMode, active : Bool) -> @core.View[Msg] {
  @views.container(
    @views.text(
      mode.label(),
      role=Caption,
      width=78.0,
      height=20.0,
      align=TextCenter,
    )
    .font(ui_font(11.5))
    .foreground(if active { ui_accent } else { ui_muted }),
    width=78.0,
    height=28.0,
    background=if active { ui_accent_soft } else { ui_surface_alt },
    corner_radius=5.0,
    padding=0.0,
  ).on_tap(PaletteModeChanged(mode))
}

///|
fn palette_empty_row(text : String) -> @core.View[Msg] {
  @views.container(
    @views.text(text, role=Caption, width=560.0, height=20.0, align=TextStart)
    .font(ui_font(12.0))
    .foreground(ui_faint),
    width=592.0,
    height=40.0,
    padding=10.0,
  )
}

///|
fn palette_results_rows(model : AppModel) -> Array[@core.View[Msg]] {
  let rows : Array[@core.View[Msg]] = []
  let window = palette_window(model)
  let start = window.start
  let count = window.count
  match model.palette_mode {
    Files => {
      let hits = palette_file_results(model)
      if hits.length() == 0 {
        rows.push(
          palette_empty_row(
            if model.palette_query == "" {
              "输入关键词查找工作空间中的文件。"
            } else {
              "没有匹配的文件。"
            },
          ),
        )
      }
      for offset in 0..<count {
        let index = start + offset
        if index < hits.length() {
          rows.push(
            palette_hit_row(
              hits[index],
              index,
              index == model.palette_index,
              search_mode=false,
            ),
          )
        }
      }
    }
    Commands => {
      let commands = palette_command_results(model)
      if commands.length() == 0 {
        rows.push(palette_empty_row("没有匹配的命令。"))
      }
      for offset in 0..<count {
        let index = start + offset
        if index < commands.length() {
          rows.push(
            palette_command_row(
              commands[index],
              index,
              index == model.palette_index,
            ),
          )
        }
      }
    }
    Search => {
      let hits = palette_search_results(model)
      if model.palette_query.trim() == "" {
        rows.push(
          palette_empty_row(
            "输入关键词搜索全文；支持 path:、tag:、type: 过滤。",
          ),
        )
      } else if hits.length() == 0 {
        rows.push(palette_empty_row("没有匹配结果。"))
      }
      for offset in 0..<count {
        let index = start + offset
        if index < hits.length() {
          rows.push(
            palette_hit_row(
              hits[index],
              index,
              index == model.palette_index,
              search_mode=true,
            ),
          )
        }
      }
    }
  }
  rows
}

///|
pub fn palette_view(model : AppModel) -> @core.View[Msg] {
  let tabs = @views.row(
    [
      palette_tab(PaletteMode::Files, model.palette_mode is Files),
      palette_tab(PaletteMode::Commands, model.palette_mode is Commands),
      palette_tab(PaletteMode::Search, model.palette_mode is Search),
      @views.spacer(min_length=6.0, weight=1.0),
      @views.text(
        if model.palette_mode is Files {
          "⌘P"
        } else if model.palette_mode is Commands {
          "⌘⇧P"
        } else {
          "⌘⇧F"
        },
        role=Caption,
        width=54.0,
        height=18.0,
        align=TextEnd,
      )
      .font(mono_font(10.5))
      .foreground(ui_faint),
    ],
    spacing=6.0,
    align=Center,
  )
  let count = palette_result_count(model)
  let status = if count == 0 {
    ""
  } else {
    "共 " +
    count.to_string() +
    " 项 · 第 " +
    (model.palette_index + 1).min(count).to_string() +
    " 项"
  }
  @views.container(
    @views.column(
      [
        tabs,
        @views.text_field(
          model.palette_query,
          on_input=query => PaletteQueryChanged(query),
          on_submit=Some(PaletteRunSelected),
          placeholder=model.palette_mode.placeholder(),
          width=592.0,
          height=36.0,
        ),
        @views.scroll_view(
          @views.column(
            palette_results_rows(model),
            spacing=2.0,
            justify=@style.Start,
          ),
          width=592.0,
          height=350.0,
        ),
        @views.row(
          [
            @views.text(
              status,
              role=Caption,
              width=260.0,
              height=18.0,
              align=TextStart,
            )
            .font(ui_font(10.5))
            .foreground(ui_muted),
            @views.spacer(min_length=4.0, weight=1.0),
            @views.text(
              "点击输入筛选 · ↑↓ 选择 · Enter 打开 · Esc 关闭",
              role=Caption,
              width=300.0,
              height=18.0,
              align=TextEnd,
            )
            .font(ui_font(10.5))
            .foreground(ui_faint),
          ],
          spacing=4.0,
          align=Center,
        ),
      ],
      spacing=8.0,
      justify=@style.Start,
    ),
    width=620.0,
    background=ui_surface,
    corner_radius=8.0,
    border=Some(
      @core.BorderStyle::new(brush=@core.Brush::solid(ui_border), width=1.0),
    ),
    padding=14.0,
  )
}

///|
/// The single top-level modal host. The palette is modal so its background is
/// semantically hidden and Escape resolves through one dismissal layer.
pub fn app_overlay_host(
  base : @core.View[Msg],
  model : AppModel,
) -> @core.View[Msg] {
  let specs : Array[@views.PresentationSpec[Msg]] = [
    @views.PresentationSpec::new(
      id="mospace-palette",
      kind=@views.PresentationKind::Dialog,
      content=palette_view(model),
      modality=@views.PresentationModality::Modal,
      dismiss=@views.PresentationDismissPolicy::new(
        outside_tap=true,
        message=Some(PaletteClose),
      ),
      presented=model.palette_open,
    ),
  ]
  @views.overlay_host(base, specs)
}
