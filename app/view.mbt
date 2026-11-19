///|
fn rgb(r : Int32, g : Int32, b : Int32) -> @core.Color {
  @core.Color::rgba(
    r=r.to_double() / 255.0,
    g=g.to_double() / 255.0,
    b=b.to_double() / 255.0,
    a=1.0,
  )
}

///|
let ui_background : @core.Color = rgb(243, 241, 235)

///|
let ui_surface : @core.Color = rgb(255, 255, 255)

///|
let ui_surface_alt : @core.Color = rgb(248, 246, 241)

///|

///|
let ui_text : @core.Color = rgb(36, 34, 31)

///|
let ui_muted : @core.Color = rgb(122, 116, 106)

///|
let ui_faint : @core.Color = rgb(158, 151, 140)

///|
let ui_accent : @core.Color = rgb(45, 106, 90)

///|
let ui_accent_soft : @core.Color = rgb(222, 237, 231)

///|
let ui_border : @core.Color = rgb(224, 218, 208)

///|
let ui_danger : @core.Color = rgb(176, 64, 55)

///|
let ui_code_bg : @core.Color = rgb(251, 250, 246)

///|
/// Window background used by the macOS transparent-titlebar host so the native
/// titlebar and the app canvas share one color.
pub fn window_background_color() -> @core.Color {
  ui_background
}

///|
fn ui_font(size : Double) -> @core.FontSpec {
  @core.FontSpec::new(families=@core.FontFamilyStack::system_ui(), size~)
}

///|
fn serif_font(size : Double) -> @core.FontSpec {
  @core.FontSpec::new(families=@core.FontFamilyStack::serif(), size~)
}

///|
fn mono_font(size : Double) -> @core.FontSpec {
  @core.FontSpec::new(families=@core.FontFamilyStack::monospace(), size~)
}

///|
fn label(text : String, size : Double, color : @core.Color) -> @core.View[Msg] {
  let width = (text.length().to_double() * size * 0.62 + 12.0).max(20.0)
  @views.text(text, role=Body, width~, height=size + 6.0, align=TextStart)
  .font(ui_font(size))
  .foreground(color)
}

///|
fn section_label(text : String) -> @core.View[Msg] {
  @views.text(text, role=Caption, width=200.0, height=18.0, align=TextStart)
  .font(ui_font(11.0))
  .foreground(ui_muted)
}

///|
fn icon_button(glyph : String, message : Msg, active : Bool) -> @core.View[Msg] {
  @views.button(
    glyph,
    on_click=message,
    variant=if active { Tonal } else { Outline },
    width=34.0,
    height=30.0,
  )
}

///|
fn tree_icon(row : TreeRow, open : Bool) -> String {
  if row.is_dir {
    if open {
      "▾"
    } else {
      "▸"
    }
  } else {
    match @domain.classify_path(row.path) {
      @domain.Markdown => "¶"
      @domain.Code => "‹›"
      @domain.Image => "▧"
      _ => "·"
    }
  }
}

///|
fn tree_row_view(
  model : AppModel,
  row : TreeRow,
  width : Double,
) -> @core.View[Msg] {
  let indent = 8.0 + row.depth.to_double() * 14.0
  let open = model.expanded.contains(row.path)
  let active = model.active_path() == row.path
  let content = @views.row(
    [
      @views.text(
        tree_icon(row, open),
        role=Caption,
        width=18.0,
        height=20.0,
        align=TextCenter,
      )
      .font(mono_font(11.0))
      .foreground(if active { ui_accent } else { ui_muted }),
      @views.text(
        row.label,
        role=Body,
        width=(width - indent - 30.0).max(80.0),
        height=20.0,
        align=TextStart,
      )
      .font(ui_font(13.0))
      .foreground(if active { ui_accent } else { ui_text }),
    ],
    spacing=4.0,
    align=Center,
  ).frame(width=(278.0 - indent * 2.0).max(120.0), height=20.0)
  let action = if row.is_dir {
    ToggleDir(row.path)
  } else {
    SelectFile(row.path)
  }
  @views.container(
    @views.padding_xy(content, horizontal=indent, vertical=3.0),
    width~,
    height=26.0,
    background=if active { ui_accent_soft } else { ui_surface },
    corner_radius=5.0,
    padding=0.0,
  )
  .on_tap(action)
  .on_file_drop((paths, _) => {
    let folder = if row.is_dir { row.path } else { parent_folder_of(row.path) }
    ImportFilesRequested(paths, folder)
  })
}

///|
fn tree_list(
  model : AppModel,
  width : Double,
  height : Double,
) -> @core.View[Msg] {
  let rows : Array[@core.View[Msg]] = []
  for row in model.tree_rows {
    rows.push(tree_row_view(model, row, width))
  }
  if rows.length() == 0 && model.tree_error == "" {
    rows.push(
      @views.padding(
        @views.text(
          "此目录暂无可见文件。",
          role=Caption,
          width=(width - 40.0).max(120.0),
          height=20.0,
        )
        .font(ui_font(12.0))
        .foreground(ui_faint),
        10.0,
      ),
    )
  }
  @views.scroll_view(
    @views.column(rows, spacing=1.0, justify=@style.Start),
    width~,
    height~,
    shows_indicator=true,
  )
}

///|
fn search_results(
  model : AppModel,
  width : Double,
  height : Double,
) -> @core.View[Msg] {
  let rows : Array[@core.View[Msg]] = []
  for hit in model.search_results {
    let subtitle = if hit.line > 0 {
      hit.path + " : " + hit.line.to_string()
    } else {
      hit.path
    }
    let view = @views.column(
      [
        @views.text(
          hit.title,
          role=Body,
          width=250.0,
          height=18.0,
          align=TextStart,
        )
        .font(ui_font(13.0))
        .foreground(ui_text),
        @views.text(
          subtitle,
          role=Caption,
          width=250.0,
          height=16.0,
          align=TextStart,
        )
        .font(ui_font(11.0))
        .foreground(ui_muted),
        @views.text(
          hit.snippet,
          role=Caption,
          width=250.0,
          height=30.0,
          align=TextStart,
        )
        .font(ui_font(11.0))
        .foreground(ui_faint),
      ],
      spacing=1.0,
    )
    rows.push(
      @views.container(
        @views.padding_xy(view, horizontal=8.0, vertical=6.0),
        width~,
        background=ui_surface,
        corner_radius=6.0,
        padding=0.0,
      ).on_tap(OpenLocation(hit.path, hit.offset)),
    )
  }
  if rows.length() == 0 && model.search_query != "" {
    rows.push(
      @views.padding(
        @views.text(
          "没有匹配结果。",
          role=Caption,
          width=(width - 40.0).max(120.0),
          height=20.0,
        )
        .font(ui_font(12.0))
        .foreground(ui_faint),
        10.0,
      ),
    )
  }
  @views.scroll_view(
    @views.column(rows, spacing=4.0, justify=@style.Start),
    width~,
    height~,
  )
}

///|
fn workspace_label(root : String) -> String {
  let chars = root.to_array()
  let mut end = chars.length()
  while end > 0 && (chars[end - 1] == '/' || chars[end - 1] == '\\') {
    end = end - 1
  }
  let mut start = end
  while start > 0 && chars[start - 1] != '/' && chars[start - 1] != '\\' {
    start = start - 1
  }
  if end > start {
    String::from_array(chars[start:end])
  } else {
    "工作空间"
  }
}

///|
fn entry_glyph(entry : @filesystem.DirectoryEntry) -> String {
  if entry.is_dir {
    "▤"
  } else {
    match entry.kind {
      @domain.Markdown => "¶"
      @domain.Code => "‹›"
      @domain.Image => "▧"
      _ => "·"
    }
  }
}

///|
fn entry_icon_color(entry : @filesystem.DirectoryEntry) -> @core.Color {
  if entry.is_dir {
    ui_muted
  } else {
    match entry.kind {
      @domain.Markdown => ui_accent
      @domain.Code => rgb(47, 95, 168)
      @domain.Image => rgb(180, 101, 42)
      _ => ui_muted
    }
  }
}

///|
fn entry_kind_label(entry : @filesystem.DirectoryEntry) -> String {
  if entry.is_dir {
    "文件夹"
  } else {
    match entry.kind {
      @domain.Markdown => "笔记"
      @domain.Code => "代码"
      @domain.Image => "图片"
      _ => "文件"
    }
  }
}

///|
fn short_label(text : String, limit : Int32) -> String {
  if text.length() <= limit {
    text
  } else if limit <= 1 {
    "…"
  } else {
    text[:limit - 1].to_owned() + "…"
  }
}

///|
fn file_view_button(mode : FileViewMode, active : Bool) -> @core.View[Msg] {
  let glyph = if mode is List { "☰" } else { "▦" }
  @views.container(
    @views.text(glyph, role=Caption, width=24.0, height=20.0, align=TextCenter)
    .font(ui_font(12.0))
    .foreground(if active { ui_accent } else { ui_muted }),
    width=26.0,
    height=26.0,
    background=if active { ui_accent_soft } else { ui_surface_alt },
    corner_radius=4.0,
    padding=0.0,
  )
  .on_tap(SetFileViewMode(mode))
  .accessibility_label(
    if mode is List {
      "文件列表视图"
    } else {
      "文件图标视图"
    },
  )
}

///|
fn file_grid_panel(
  model : AppModel,
  width : Double,
  height : Double,
) -> @core.View[Msg] {
  let folder = model.grid_folder
  let entries = model.tree_children.get(folder).unwrap_or([])
  let folder_label = if folder == "" {
    workspace_label(model.root)
  } else {
    folder
  }
  let header = @views.row(
    [
      @views.button(
        "‹",
        on_click=GridFolderUp,
        variant=Outline,
        width=26.0,
        height=26.0,
      ).disabled(disabled=folder == ""),
      @views.text(
        folder_label,
        role=Caption,
        width=(width - 36.0).max(80.0),
        height=18.0,
        align=TextStart,
      )
      .font(mono_font(10.0))
      .foreground(ui_muted),
    ],
    spacing=4.0,
    align=Center,
  ).frame(width=(width - 4.0).max(80.0), height=28.0)
  let cards : Array[@core.View[Msg]] = []
  for entry in entries {
    let active = model.active_path() == entry.path
    let target_folder = if entry.is_dir {
      entry.path
    } else {
      parent_folder_of(entry.path)
    }
    let card_content = @views.column(
      [
        @views.text(
          entry_glyph(entry),
          role=Title,
          width=(width / 2.0 - 16.0).max(48.0),
          height=34.0,
          align=TextCenter,
        )
        .font(if entry.is_dir { ui_font(24.0) } else { mono_font(20.0) })
        .foreground(if active { ui_accent } else { entry_icon_color(entry) }),
        @views.text(
          short_label(entry.name, 20),
          role=Caption,
          width=(width / 2.0 - 14.0).max(48.0),
          height=24.0,
          align=TextCenter,
        )
        .font(ui_font(10.0))
        .foreground(if active { ui_accent } else { ui_text }),
        @views.text(
          entry_kind_label(entry),
          role=Caption,
          width=(width / 2.0 - 16.0).max(48.0),
          height=16.0,
          align=TextCenter,
        )
        .font(ui_font(9.5))
        .foreground(ui_faint),
      ],
      spacing=1.0,
      align=Center,
    )
    let card = @views.container(
        card_content,
        width=(width / 2.0 - 4.0).max(60.0),
        height=92.0,
        background=if active { ui_accent_soft } else { ui_surface_alt },
        corner_radius=8.0,
        border=if active {
          Some(
            @core.BorderStyle::new(
              brush=@core.Brush::solid(ui_accent),
              width=1.0,
            ),
          )
        } else {
          None
        },
        padding=6.0,
      )
      .on_tap(
        if entry.is_dir {
          GridFolderChanged(entry.path)
        } else {
          SelectFile(entry.path)
        },
      )
      .on_file_drop((paths, _) => ImportFilesRequested(paths, target_folder))
    cards.push(card)
  }
  let body = if cards.length() == 0 {
    @views.center(
      @views.column(
        [
          @views.text(
            "此文件夹为空",
            role=Body,
            width=220.0,
            height=22.0,
            align=TextCenter,
          )
          .font(ui_font(12.0))
          .foreground(ui_muted),
          @views.text(
            "拖入文件，或点击上方「导入」。",
            role=Caption,
            width=240.0,
            height=20.0,
            align=TextCenter,
          )
          .font(ui_font(10.5))
          .foreground(ui_faint),
        ],
        spacing=6.0,
        align=Center,
      ),
      width~,
      height=(height - 54.0).max(120.0),
    )
  } else {
    @views.scroll_view(
      @views.column(
        [
          @views.grid(cards, columns=2, row_spacing=6.0, column_spacing=6.0),
          @views.padding(
            @views.text(
              "拖入文件即可导入到当前文件夹",
              role=Caption,
              width=230.0,
              height=20.0,
              align=TextCenter,
            )
            .font(ui_font(9.5))
            .foreground(ui_faint),
            8.0,
          ),
        ],
        spacing=8.0,
        align=Center,
      ),
      width~,
      height=(height - 34.0).max(120.0),
    )
  }
  @views.column(
    [header, @views.divider(axis=Horizontal, color=ui_border, inset=0.0), body],
    spacing=5.0,
    justify=@style.Start,
  )
}

///|
fn sidebar_tab_button(
  tab : SidebarTab,
  width : Double,
  active : Bool,
) -> @core.View[Msg] {
  @views.container(
    @views.text(
      tab.label(),
      role=Caption,
      width~,
      height=20.0,
      align=TextCenter,
    )
    .font(ui_font(11.5))
    .foreground(if active { ui_accent } else { ui_muted }),
    width~,
    height=26.0,
    background=if active { ui_accent_soft } else { ui_surface_alt },
    corner_radius=5.0,
    padding=0.0,
  ).on_tap(SetSidebarTab(tab))
}

///|
fn sidebar(
  model : AppModel,
  width : Double,
  height : Double,
) -> @core.View[Msg] {
  let inner = (width - 16.0).max(180.0)
  let search = @views.text_field(
    model.search_query,
    on_input=query => SearchChanged(query),
    on_submit=Some(SearchOpenFirst),
    placeholder="搜索…（path: tag: type:）",
    width=inner,
    height=32.0,
  )
  let header = @views.row(
    [
      @views.text(
        workspace_label(model.root),
        role=Body,
        width=100.0,
        height=22.0,
      )
      .font(ui_font(13.0))
      .foreground(ui_text),
      @views.spacer(min_length=4.0, weight=1.0),
      @views.button(
        "导入",
        on_click=ImportFileRequested,
        variant=Tonal,
        width=48.0,
        height=26.0,
      ),
      @views.button(
        "刷新",
        on_click=RefreshRequested,
        variant=Outline,
        width=44.0,
        height=26.0,
      ),
    ],
    spacing=4.0,
    align=Center,
  ).frame(width=inner, height=26.0)
  let tab_width = ((inner - 80.0) / 2.0).max(54.0)
  let tab_items : Array[@core.View[Msg]] = [
    sidebar_tab_button(SidebarTab::Files, tab_width, model.sidebar_tab is Files),
    sidebar_tab_button(SidebarTab::Tags, tab_width, model.sidebar_tab is Tags),
    @views.spacer(min_length=4.0, weight=1.0),
  ]
  if model.sidebar_tab is Files {
    tab_items.push(
      file_view_button(FileViewMode::List, model.file_view_mode is List),
    )
    tab_items.push(
      file_view_button(FileViewMode::Grid, model.file_view_mode is Grid),
    )
  }
  let tabs = @views.row(tab_items, spacing=6.0, align=Center).frame(
    width=262.0,
    height=26.0,
  )
  let body_height = (height - 146.0).max(120.0)
  let body = if model.search_query != "" {
    search_results(model, inner, body_height)
  } else if model.sidebar_tab is Tags {
    tag_panel(model, inner, body_height)
  } else if model.file_view_mode is Grid {
    file_grid_panel(model, inner, body_height)
  } else {
    tree_list(model, inner, body_height)
  }
  let section = if model.search_query != "" {
    "搜索结果 · " + model.search_results.length().to_string()
  } else if model.sidebar_tab is Files && model.file_view_mode is Grid {
    "图标视图"
  } else {
    model.sidebar_tab.label()
  }
  @views.container(
    @views.column(
      [
        header,
        tabs,
        search,
        @views.divider(axis=Horizontal, color=ui_border, inset=0.0),
        section_label(section),
        body,
      ],
      spacing=6.0,
      justify=@style.Start,
    ).expanded(),
    width~,
    background=ui_surface,
    padding=8.0,
  ).on_file_drop((paths, _) => {
    ImportFilesRequested(paths, default_import_folder(model))
  })
}

///|
fn activity_rail(model : AppModel) -> @core.View[Msg] {
  @views.container(
    @views.column(
      [
        @views.button(
          "⌂",
          on_click=OpenFolderRequested,
          variant=Outline,
          width=32.0,
          height=30.0,
        ).accessibility_label("打开工作空间"),
        @views.button(
          "⌕",
          on_click=PaletteOpen(PaletteMode::Files),
          variant=Outline,
          width=32.0,
          height=30.0,
        ).accessibility_label("快速打开"),
        icon_button("≡", ToggleSidebar, model.layout.show_left).accessibility_label(
          "显示或隐藏文件栏",
        ),
        @views.button(
          "◫",
          on_click=SplitRequested,
          variant=Outline,
          width=32.0,
          height=30.0,
        ).accessibility_label("拆分编辑区"),
        @views.button(
          "⟳",
          on_click=RefreshRequested,
          variant=Outline,
          width=32.0,
          height=30.0,
        ).accessibility_label("刷新工作空间"),
        @views.spacer(min_length=6.0, weight=1.0),
        icon_button("AI", ToggleAiPanel, model.inspector_tab is Ai).accessibility_label(
          "AI 助手",
        ),
      ],
      spacing=6.0,
      align=Center,
      justify=@style.Start,
    ).expanded(),
    width=46.0,
    background=ui_surface_alt,
    padding=6.0,
  )
}

///|
fn tab_strip(
  model : AppModel,
  group_index : Int32,
  width : Double,
) -> @core.View[Msg] {
  let group = model.layout.groups[group_index]
  let tab_count = group.tabs.length()
  if tab_count == 0 {
    return @views.container(
      @views.empty(),
      width~,
      height=38.0,
      background=ui_surface_alt,
      padding=4.0,
    )
  }
  let active_index = group.active.max(0).min(tab_count - 1)
  let visible_count = ((width - 8.0) / 88.0).to_int().max(1).min(tab_count)
  let start = (active_index - visible_count + 1)
    .max(0)
    .min(tab_count - visible_count)
  let end = start + visible_count
  let overflow_width = (if start > 0 { 18.0 } else { 0.0 }) +
    (if end < tab_count { 18.0 } else { 0.0 })
  let tab_width = ((
      width - 8.0 - overflow_width - (visible_count - 1).to_double() * 4.0
    ) /
    visible_count.to_double())
    .max(64.0)
    .min(156.0)
  let tabs : Array[@core.View[Msg]] = []
  if start > 0 {
    tabs.push(
      @views.container(
        @views.text(
          "‹",
          role=Caption,
          width=18.0,
          height=20.0,
          align=TextCenter,
        )
        .font(ui_font(12.0))
        .foreground(ui_muted),
        width=18.0,
        height=30.0,
        padding=0.0,
      ).on_tap(PrevTabRequested),
    )
  }
  for offset in 0..<visible_count {
    let index = start + offset
    let tab = group.tabs[index]
    let active = index == active_index
    let name = @domain.file_name(tab.path) catch { _ => tab.path }
    let dirty = match model.store.get(tab.path) {
      Some(doc) => doc.is_dirty()
      None => false
    }
    let marker = if tab.pinned { "• " } else if dirty { "● " } else { "" }
    let content = @views.row(
      [
        @views.text(
          marker + name,
          role=Caption,
          width=(tab_width - 38.0).max(30.0),
          height=20.0,
          align=TextStart,
        )
        .font(ui_font(12.0))
        .foreground(if active { ui_text } else { ui_muted }),
        @views.text("×", role=Caption, width=14.0, height=20.0)
        .font(ui_font(13.0))
        .foreground(if dirty { ui_danger } else { ui_faint })
        .on_tap(CloseTabRequested(tab.path)),
      ],
      spacing=2.0,
      align=Center,
    )
    tabs.push(
      @views.container(
        @views.padding_xy(content, horizontal=7.0, vertical=2.0),
        width=tab_width,
        height=30.0,
        background=if active { ui_surface } else { ui_surface_alt },
        corner_radius=5.0,
        border=if active {
          Some(
            @core.BorderStyle::new(
              brush=@core.Brush::solid(ui_border),
              width=1.0,
            ),
          )
        } else {
          None
        },
        padding=0.0,
      ).on_tap(ActivateTabInGroup(group_index, tab.path)),
    )
  }
  if end < tab_count {
    tabs.push(
      @views.container(
        @views.text(
          "›",
          role=Caption,
          width=18.0,
          height=20.0,
          align=TextCenter,
        )
        .font(ui_font(12.0))
        .foreground(ui_muted),
        width=18.0,
        height=30.0,
        padding=0.0,
      ).on_tap(NextTabRequested),
    )
  }
  @views.container(
    @views.row(tabs, spacing=4.0, align=Center).frame(
      width=(width - 8.0).max(40.0),
      height=30.0,
    ),
    width~,
    height=38.0,
    background=if group_index == model.layout.active_group {
      ui_surface
    } else {
      ui_surface_alt
    },
    padding=4.0,
  )
}

///|
priv struct CodeRun {
  text : String
  color : @core.Color
}

///|
priv struct CodeLine {
  number : Int32
  runs : Array[CodeRun]
}

///|
fn token_color(token : @moui_richtext.CodeHighlightToken) -> @core.Color {
  match token {
    CodeKeyword => rgb(135, 60, 160)
    CodeString => rgb(47, 122, 79)
    CodeComment => rgb(138, 132, 120)
    CodeNumber => rgb(180, 101, 42)
    CodeFunction => rgb(47, 95, 168)
    CodeType => rgb(122, 91, 0)
    CodeOperator => rgb(90, 90, 90)
    CodeAnnotation => rgb(160, 82, 45)
    CodeEscape => rgb(190, 130, 40)
    CodePlain => ui_text
  }
}

///|
fn code_lines(path : String, source : String) -> Array[CodeLine] {
  let lines : Array[CodeLine] = []
  let current_runs : Array[CodeRun] = []
  let mut number = 1
  let spans = @moui_richtext.code_highlight_tokenize(
    source,
    code_language(path),
  )
  for span in spans {
    let color = token_color(span.kind)
    let parts = span.text.split("\n")
    let mut index = 0
    for part in parts {
      if index > 0 {
        lines.push({ number, runs: current_runs[:].to_owned(), })
        current_runs.clear()
        number = number + 1
      }
      if part != "" {
        current_runs.push({ text: part.to_owned(), color, })
      }
      index = index + 1
    }
  }
  lines.push({ number, runs: current_runs[:].to_owned(), })
  if source.has_suffix("\n") {
    lines.push({ number: number + 1, runs: [], })
  }
  lines
}

///|
fn code_line_view(
  line : CodeLine,
  width : Double,
  selected : Bool,
) -> @core.View[Msg] {
  let runs : Array[@core.View[Msg]] = []
  for run in line.runs {
    runs.push(
      @views.text(run.text, role=Body, width=0.0, height=19.0)
      .font(mono_font(12.5))
      .foreground(run.color),
    )
  }
  @views.container(
    @views.row(
      [
        @views.text(
          line.number.to_string(),
          role=Body,
          width=46.0,
          height=19.0,
          align=TextEnd,
        )
        .font(mono_font(11.0))
        .foreground(if selected { ui_accent } else { ui_faint }),
        @views.row(runs, spacing=0.0).frame(
          width=(width - 60.0).max(120.0),
          height=19.0,
        ),
      ],
      spacing=6.0,
      align=Center,
    ),
    width~,
    height=19.0,
    background=if selected { ui_accent_soft } else { ui_code_bg },
    padding=0.0,
  ).on_tap(CodeLineClicked(line.number))
}

///|
fn code_viewer(
  model : AppModel,
  doc : @workbench.OpenDocument,
  width : Double,
  height : Double,
) -> @core.View[Msg] {
  let lines = code_lines(doc.path, doc.draft)
  let low = if model.code_sel_start >= 1 { model.code_sel_start } else { -1 }
  let high = if model.code_sel_end >= low { model.code_sel_end } else { low }
  let list = @views.virtual_list(
    lines,
    line => line.number.to_string(),
    line => {
      code_line_view(line, width, line.number >= low && line.number <= high)
    },
    item_height=19.0,
    viewport_height=(height - 52.0).max(120.0),
    spacing=0.0,
    overscan=24,
    offset=@core.Point::new(x=0.0, y=model.code_scroll),
    on_scroll=offset => CodeScrolled(offset.y),
  )
  let compact = width < 700.0
  let header_items : Array[@core.View[Msg]] = [
    @views.text(
      doc.path,
      role=Caption,
      width=if compact { (width - 110.0).max(100.0) } else { 260.0 },
      height=22.0,
    )
    .font(mono_font(11.5))
    .foreground(ui_muted),
  ]
  if !compact {
    header_items.push(
      @views.text_field(
        model.code_query,
        on_input=value => CodeFindChanged(value),
        placeholder="查找代码",
        width=130.0,
        height=28.0,
      ),
    )
    header_items.push(
      @views.button(
        "上",
        on_click=CodeFindNext,
        variant=Outline,
        width=34.0,
        height=28.0,
      ),
    )
    header_items.push(
      @views.button(
        "复制选中",
        on_click=CodeCopySelectionRequested,
        variant=Outline,
        width=78.0,
        height=28.0,
      ),
    )
    header_items.push(
      @views.button(
        "解释选中",
        on_click=CodeExplainRequested,
        variant=Tonal,
        width=78.0,
        height=28.0,
      ),
    )
  }
  header_items.push(
    @views.button(
      "复制全文",
      on_click=ClipboardWriteRequested(doc.draft),
      variant=Outline,
      width=if compact { 70.0 } else { 78.0 },
      height=28.0,
    ),
  )
  let header = @views.row(
    header_items,
    spacing=5.0,
    align=Center,
    justify=@style.Start,
  )
  @views.container(
    @views.column(
      [
        header,
        @views.divider(axis=Horizontal, color=ui_border, inset=0.0),
        list.expanded(),
      ],
      spacing=6.0,
      justify=@style.Start,
    ).frame(width=(width - 24.0).max(200.0), height=(height - 24.0).max(160.0)),
    width~,
    height~,
    background=ui_surface,
    corner_radius=8.0,
    border=Some(
      @core.BorderStyle::new(brush=@core.Brush::solid(ui_border), width=1.0),
    ),
    padding=12.0,
  )
}

///|
fn note_editor(
  model : AppModel,
  doc : @workbench.OpenDocument,
  width : Double,
  height : Double,
) -> @core.View[Msg] {
  let path = doc.path
  let session = match model.note_sessions.get(path) {
    Some(session) => session
    None => @moui_richtext.MarkdownDocumentSession::new(doc.draft)
  }
  let has_selection = model.note_sel_start >= 0 &&
    model.note_sel_end > model.note_sel_start
  let selection : @moui_richtext.MarkdownEditorSelection = {
    caret: model.note_sel_end.max(0),
    selection: if has_selection {
      Some(
        @core.TextRange::new(start=model.note_sel_start, end=model.note_sel_end),
      )
    } else {
      None
    },
  }
  let matches = if model.note_find_offsets.length() == 0 {
    "0"
  } else {
    (model.note_find_index + 1).to_string() +
    "/" +
    model.note_find_offsets.length().to_string()
  }
  let compact = width < 620.0
  let toolbar_items : Array[@core.View[Msg]] = []
  if !compact {
    toolbar_items.push(
      @views.text_field(
        model.note_find,
        on_input=value => NoteFindChanged(value),
        placeholder="在笔记中查找",
        width=150.0,
        height=28.0,
      ),
    )
    toolbar_items.push(
      @views.button(
        "上",
        on_click=NoteFindPrev,
        variant=Outline,
        width=34.0,
        height=28.0,
      ),
    )
    toolbar_items.push(
      @views.button(
        "下",
        on_click=NoteFindNext,
        variant=Outline,
        width=34.0,
        height=28.0,
      ),
    )
    toolbar_items.push(label(matches, 11.0, ui_muted))
  }
  toolbar_items.push(@views.spacer(min_length=4.0, weight=1.0))
  toolbar_items.push(
    @views.button(
      "撤销",
      on_click=UndoRequested,
      variant=Outline,
      width=if compact { 48.0 } else { 54.0 },
      height=28.0,
    ),
  )
  toolbar_items.push(
    @views.button(
      "重做",
      on_click=RedoRequested,
      variant=Outline,
      width=if compact { 48.0 } else { 54.0 },
      height=28.0,
    ),
  )
  toolbar_items.push(
    @views.button(
      if model.note_source_mode {
        "预览"
      } else {
        "源码"
      },
      on_click=ToggleSourceMode,
      variant=Outline,
      width=if compact { 52.0 } else { 58.0 },
      height=28.0,
    ),
  )
  let toolbar = @views.row(
    toolbar_items,
    spacing=4.0,
    align=Center,
    justify=@style.Start,
  )
  let inner_width = (width - 72.0).max(240.0)
  let editor_height = (height - 58.0).max(160.0)
  let editor = @moui_richtext.controlled_markdown_session_editor(
    session~,
    selection~,
    on_transaction=transaction => NoteTransaction(path, transaction),
    placeholder="开始记录…",
    size=@core.Size::new(width=inner_width, height=editor_height),
    font=ui_font(14.5),
    foreground=ui_text,
    placeholder_color=ui_faint,
    background=@core.Brush::solid(ui_surface),
    cursor_color=ui_accent,
    corner_radius=0.0,
    source_mode=model.note_source_mode,
    on_selection_change=Some((caret, range) => {
      match range {
        Some(value) => NoteSelectionChanged(value.start, value.end)
        None => NoteSelectionChanged(caret, caret)
      }
    }),
    scroll_request=model.note_scroll_request,
    visible_viewport_height=editor_height,
    visible_overscan=320.0,
    key=Some("note:" + path),
  )
  @views.container(
    @views.column(
      [
        toolbar,
        @views.divider(axis=Horizontal, color=ui_border, inset=0.0),
        @views.row(
          [
            @views.spacer(min_length=0.0, weight=1.0),
            editor.frame(width=inner_width, height=editor_height),
            @views.spacer(min_length=0.0, weight=1.0),
          ],
          spacing=0.0,
          justify=@style.Start,
        ).expanded(),
      ],
      spacing=8.0,
      justify=@style.Start,
    ).frame(width=(width - 32.0).max(200.0), height=(height - 32.0).max(160.0)),
    width~,
    height~,
    background=ui_surface,
    corner_radius=8.0,
    border=Some(
      @core.BorderStyle::new(brush=@core.Brush::solid(ui_border), width=1.0),
    ),
    padding=16.0,
  )
}

///|
fn ai_panel(
  model : AppModel,
  width : Double,
  height : Double,
) -> @core.View[Msg] {
  let compact = width < 340.0
  let sources : Array[@core.View[Msg]] = []
  for snippet in model.ai.sources {
    sources.push(
      @views.text(
        snippet.id + "  " + snippet.path,
        role=Caption,
        width~,
        height=18.0,
        align=TextStart,
      )
      .font(ui_font(11.0))
      .foreground(ui_muted)
      .on_tap(OpenLocation(snippet.path, snippet.from)),
    )
  }
  let ask_row = @views.row(
    [
      @views.button(
        "提问",
        on_click=AiAsk,
        variant=Primary,
        width=64.0,
        height=28.0,
      ),
      @views.button(
        "取消",
        on_click=AiCancel,
        variant=Outline,
        width=56.0,
        height=28.0,
      ),
    ],
    spacing=4.0,
    align=Center,
    justify=@style.Start,
  )
  let insert_row = @views.row(
    [
      @views.button(
        "插入笔记",
        on_click=AiInsertRequested,
        variant=Tonal,
        width=80.0,
        height=28.0,
      ),
      @views.button(
        "替换选区",
        on_click=AiReplaceSelectionRequested,
        variant=Outline,
        width=80.0,
        height=28.0,
      ),
    ],
    spacing=4.0,
    align=Center,
    justify=@style.Start,
  )
  let link_row = @views.row(
    [
      @views.button(
        "整理选区",
        on_click=AiOrganizeRequested,
        variant=Outline,
        width=88.0,
        height=28.0,
      ),
      @views.button(
        "建议链接",
        on_click=AiSuggestLinksRequested,
        variant=Outline,
        width=88.0,
        height=28.0,
      ),
    ],
    spacing=4.0,
    align=Center,
    justify=@style.Start,
  )
  let action_rows : Array[@core.View[Msg]] = if compact {
    [ask_row, insert_row, link_row]
  } else {
    [
      @views.row(
        [ask_row, insert_row],
        spacing=4.0,
        align=Center,
        justify=@style.Start,
      ),
      link_row,
    ]
  }
  let answer_height = (height - (if compact { 400.0 } else { 360.0 })).max(
    100.0,
  )
  let column_items : Array[@core.View[Msg]] = [
    @views.text_area(
      model.ai.question,
      on_input=question => AiQuestionChanged(question),
      placeholder="基于当前工作空间提问…",
      lines=3,
      width~,
      line_height=20.0,
    ),
  ]
  for row in action_rows {
    column_items.push(row)
  }
  column_items.push(
    @views.text(
      model.ai.status,
      role=Caption,
      width~,
      height=36.0,
      align=TextStart,
    )
    .font(ui_font(11.0))
    .foreground(if model.status_error { ui_danger } else { ui_muted }),
  )
  column_items.push(
    @views.scroll_view(
      @views.column(
        [
          @views.text(
            model.ai.answer,
            role=Body,
            width=(width - 8.0).max(100.0),
            align=TextStart,
          )
          .font(ui_font(13.0))
          .foreground(ui_text),
          @views.spacer(min_length=6.0),
          @views.column(sources, spacing=2.0),
        ],
        spacing=4.0,
      ),
      width~,
      height=answer_height,
    ),
  )
  column_items.push(@views.divider(axis=Horizontal, color=ui_border, inset=0.0))
  column_items.push(section_label("模型配置（仅本次会话）"))
  column_items.push(
    @views.text_field(
      model.provider.endpoint,
      on_input=value => ProviderEndpointChanged(value),
      placeholder="https://api.example.com/v1",
      width~,
      height=26.0,
    ),
  )
  column_items.push(
    @views.text_field(
      model.provider.model,
      on_input=value => ProviderModelChanged(value),
      placeholder="模型名称",
      width~,
      height=26.0,
    ),
  )
  column_items.push(
    @views.text_field(
      model.provider.api_key,
      on_input=value => ProviderKeyChanged(value),
      placeholder="API key（不写入工作空间）",
      width~,
      height=26.0,
    ),
  )
  @views.column(column_items, spacing=6.0, justify=@style.Start).expanded()
}

///|
pub fn inspector_width(model : AppModel) -> Double {
  model.layout.right_width
}

///|
fn inspector(
  model : AppModel,
  width : Double,
  height : Double,
) -> @core.View[Msg] {
  let inner = (width - 20.0).max(120.0)
  let body_height = (height - 54.0).max(140.0)
  let content = match model.inspector_tab {
    Ai => ai_panel(model, inner, body_height)
    Links => links_panel(model, inner, body_height)
    Outline => outline_panel(model, inner, body_height)
  }
  // A fixed-height column keeps the inspector top-aligned. `container`
  // centers a smaller child, which previously pushed the tabs into the
  // middle of an empty panel after a split closed all tabs.
  @views.container(
    @views.column(
      [
        inspector_tabs(model, inner),
        @views.divider(axis=Horizontal, color=ui_border, inset=0.0),
        content,
      ],
      spacing=8.0,
      justify=@style.Start,
    ).frame(width=inner, height=(height - 20.0).max(140.0)),
    width~,
    height~,
    background=ui_surface,
    padding=10.0,
  )
}

///|
fn empty_stage(
  model : AppModel,
  width : Double,
  height : Double,
) -> @core.View[Msg] {
  let open_button = @views.button(
    "打开目录",
    on_click=OpenFolderRequested,
    variant=Primary,
    width=104.0,
    height=34.0,
  )
  let new_button = @views.button(
    "新建笔记",
    on_click=NewNoteRequested,
    variant=Tonal,
    width=104.0,
    height=34.0,
  )
  let palette_button = @views.button(
    "快速打开",
    on_click=PaletteOpen(PaletteMode::Files),
    variant=Outline,
    width=104.0,
    height=34.0,
  )
  let recent_rows : Array[@core.View[Msg]] = []
  for i, path in model.recent_paths {
    if i >= 4 {
      break
    }
    let title = @domain.file_name(path) catch { _ => path }
    recent_rows.push(
      @views.container(
        @views.row(
          [
            @views.text(title, role=Body, width=180.0, height=20.0)
            .font(ui_font(12.0))
            .foreground(ui_text),
            @views.text(path, role=Caption, width=260.0, height=18.0)
            .font(mono_font(10.0))
            .foreground(ui_faint),
          ],
          spacing=8.0,
          align=Center,
        ),
        width=460.0,
        height=28.0,
        background=ui_surface,
        corner_radius=5.0,
        padding=6.0,
      ).on_tap(OpenLocation(path, 0)),
    )
  }
  let recent = if recent_rows.length() == 0 {
    @views.empty()
  } else {
    @views.column(
      [
        @views.spacer(min_length=4.0),
        section_label("最近打开"),
        @views.column(recent_rows, spacing=3.0),
      ],
      spacing=4.0,
      align=Center,
    )
  }
  @views.center(
    @views.column(
      [
        @views.text(
          "MoSpace",
          role=Title,
          width=320.0,
          height=48.0,
          align=TextCenter,
        )
        .font(serif_font(34.0))
        .foreground(ui_text),
        @views.text(
          "代码、笔记与知识链接，在同一个本地工作空间里。",
          role=Body,
          width=520.0,
          height=24.0,
          align=TextCenter,
        )
        .font(ui_font(14.0))
        .foreground(ui_muted),
        @views.spacer(min_length=10.0),
        @views.row([open_button, new_button, palette_button], spacing=8.0),
        @views.spacer(min_length=8.0),
        @views.text(
          "⌘P 快速打开    ⌘⇧P 命令面板    ⌘⇧F 全库搜索    ⌘S 保存",
          role=Caption,
          width=520.0,
          height=20.0,
          align=TextCenter,
        )
        .font(mono_font(11.0))
        .foreground(ui_faint),
        @views.text(
          "也可以把文件直接拖入窗口导入",
          role=Caption,
          width=420.0,
          height=18.0,
          align=TextCenter,
        )
        .font(ui_font(10.5))
        .foreground(ui_faint),
        recent,
      ],
      spacing=8.0,
      align=Center,
    ),
    width~,
    height~,
  )
}

///|
fn code_preview_line(line : CodeLine, width : Double) -> @core.View[Msg] {
  let runs : Array[@core.View[Msg]] = []
  for run in line.runs {
    runs.push(
      @views.text(run.text, role=Body, width=0.0, height=19.0)
      .font(mono_font(12.5))
      .foreground(run.color),
    )
  }
  @views.container(
    @views.row(
      [
        @views.text(
          line.number.to_string(),
          role=Body,
          width=46.0,
          height=19.0,
          align=TextEnd,
        )
        .font(mono_font(11.0))
        .foreground(ui_faint),
        @views.row(runs, spacing=0.0).frame(
          width=(width - 60.0).max(120.0),
          height=19.0,
        ),
      ],
      spacing=6.0,
      align=Center,
    ),
    width~,
    height=19.0,
    background=ui_code_bg,
    padding=0.0,
  )
}

///|
fn preview_header(path : String, width : Double) -> @core.View[Msg] {
  @views.container(
    @views.row(
      [
        @views.text(
          path,
          role=Caption,
          width=(width - 100.0).max(120.0),
          height=20.0,
        )
        .font(mono_font(10.5))
        .foreground(ui_muted),
        @views.spacer(min_length=4.0, weight=1.0),
        @views.text(
          "只读预览",
          role=Caption,
          width=62.0,
          height=18.0,
          align=TextEnd,
        )
        .font(ui_font(10.0))
        .foreground(ui_faint),
      ],
      spacing=4.0,
      align=Center,
    ),
    width~,
    height=30.0,
    background=ui_surface_alt,
    padding=8.0,
  )
}

///|
/// Inactive split panes are read-only: the active pane owns selection, edit
/// transactions and undo history. Clicking a pane's tab makes it active.
fn read_only_pane(
  model : AppModel,
  path : String,
  width : Double,
  height : Double,
) -> @core.View[Msg] {
  let doc = match model.store.get(path) {
    Some(doc) => doc
    None =>
      return @views.center(
        label("点击标签载入 " + path, 12.0, ui_faint),
        width~,
        height~,
      )
  }
  let inner_width = (width - 24.0).max(160.0)
  let inner_height = (height - 58.0).max(120.0)
  let body = if doc.kind is @domain.Markdown {
    @moui_richtext.markdown_viewer(
      source=doc.draft,
      size=@core.Size::new(width=inner_width, height=inner_height),
      font=ui_font(14.0),
      foreground=ui_text,
      background=@core.Brush::solid(ui_surface),
      key=Some("preview:" + path),
    )
  } else if doc.kind is @domain.Code {
    let lines = code_lines(path, doc.draft)
    @views.virtual_list(
      lines,
      line => line.number.to_string(),
      line => code_preview_line(line, inner_width),
      item_height=19.0,
      viewport_height=inner_height,
      spacing=0.0,
      overscan=24,
      offset=@core.Point::new(x=0.0, y=0.0),
      on_scroll=offset => CodeScrolled(offset.y),
    )
  } else if doc.kind is @domain.Image {
    @views.center(
      @views.image(path, width=inner_width, height=inner_height),
      width=inner_width,
      height=inner_height,
    )
  } else {
    @views.scroll_view(
      @views.text(doc.draft, role=Body, width=inner_width, height=0.0)
      .font(mono_font(12.5))
      .foreground(ui_text),
      width=inner_width,
      height=inner_height,
    )
  }
  @views.container(
    @views.column(
      [
        preview_header(path, width),
        @views.divider(axis=Horizontal, color=ui_border, inset=0.0),
        @views.padding(body, 12.0),
      ],
      spacing=0.0,
      justify=@style.Start,
    ),
    width~,
    height~,
    background=ui_surface,
    corner_radius=8.0,
    border=Some(
      @core.BorderStyle::new(brush=@core.Brush::solid(ui_border), width=1.0),
    ),
    padding=0.0,
  )
}

///|
fn pane_view(
  model : AppModel,
  group_index : Int32,
  width : Double,
  height : Double,
) -> @core.View[Msg] {
  let group = model.layout.groups[group_index]
  let path = match group.active_tab() {
    Some(tab) => tab.path
    None => ""
  }
  if path == "" {
    let actions : Array[@core.View[Msg]] = [
      @views.button(
        "快速打开",
        on_click=PaletteOpen(PaletteMode::Files),
        variant=Tonal,
        width=88.0,
        height=30.0,
      ),
    ]
    if model.layout.groups.length() > 1 {
      actions.push(
        @views.button(
          "关闭分栏",
          on_click=CloseSplitRequested,
          variant=Outline,
          width=88.0,
          height=30.0,
        ),
      )
    }
    return @views.center(
      @views.column(
        [
          @views.text(
            "此栏没有打开的文档",
            role=Caption,
            width=220.0,
            height=20.0,
            align=TextCenter,
          )
          .font(ui_font(12.0))
          .foreground(ui_faint),
          @views.text(
            "点击文件栏、⌘P 或下方按钮打开",
            role=Caption,
            width=260.0,
            height=20.0,
            align=TextCenter,
          )
          .font(ui_font(10.5))
          .foreground(ui_faint),
          @views.row(actions, spacing=6.0),
        ],
        spacing=10.0,
        align=Center,
      ),
      width~,
      height~,
    )
  }
  if group_index == model.layout.active_group {
    editor_area(model, width, height)
  } else {
    read_only_pane(model, path, width, height)
  }
}

///|
fn editor_workspace(
  model : AppModel,
  width : Double,
  height : Double,
) -> @core.View[Msg] {
  let content_height = (height - 38.0 - 24.0).max(200.0)
  if model.layout.groups.length() < 2 {
    @views.column(
      [
        tab_strip(model, 0, width),
        pane_view(model, 0, width - 32.0, content_height).expanded(),
      ],
      spacing=0.0,
      justify=@style.Start,
    ).expanded()
  } else {
    let gutter = 6.0
    let available = (width - gutter).max(200.0)
    let left_width = available * model.layout.split_ratio
    let right_width = available - left_width
    @views.row(
      [
        @views.column(
          [
            tab_strip(model, 0, left_width),
            pane_view(model, 0, (left_width - 32.0).max(120.0), content_height).expanded(),
          ],
          spacing=0.0,
          justify=@style.Start,
        ).frame(width=left_width, height~),
        resize_handle(model, ResizeTarget::ResizeSplit, width, height),
        @views.column(
          [
            tab_strip(model, 1, right_width),
            pane_view(model, 1, (right_width - 32.0).max(120.0), content_height).expanded(),
          ],
          spacing=0.0,
          justify=@style.Start,
        ).frame(width=right_width, height~),
      ],
      spacing=0.0,
      align=@style.Stretch,
    ).expanded()
  }
}

///|
fn editor_area(
  model : AppModel,
  width : Double,
  height : Double,
) -> @core.View[Msg] {
  let path = model.active_path()
  if path == "" {
    return empty_stage(model, width, height)
  }
  let doc = model.store.get(path)
  match doc {
    Some(doc) =>
      if doc.kind is @domain.Markdown {
        note_editor(model, doc, width, height)
      } else if @domain.classify_path(path) is @domain.Code {
        code_viewer(model, doc, width, height)
      } else if doc.kind is @domain.Image {
        @views.center(
          @views.image(path, width=width * 0.8, height=height * 0.8),
          width~,
          height~,
        )
      } else {
        @views.scroll_view(
          @views.column(
            [
              label(path, 14.0, ui_text),
              @views.text(
                doc.draft,
                role=Body,
                width=(width - 32.0).max(200.0),
                height=0.0,
              )
              .font(mono_font(12.5))
              .foreground(ui_text),
            ],
            spacing=8.0,
          ),
          width~,
          height~,
        )
      }
    None => label("正在读取 " + path + " …", 13.0, ui_muted)
  }
}

///|
fn app_bar(model : AppModel, width : Double) -> @core.View[Msg] {
  let path = model.active_path()
  let back = @views.button(
      "‹",
      on_click=BackRequested,
      variant=Outline,
      width=30.0,
      height=30.0,
    )
    .disabled(disabled=!model.history.can_go_back())
    .accessibility_label("后退")
  let forward = @views.button(
      "›",
      on_click=ForwardRequested,
      variant=Outline,
      width=30.0,
      height=30.0,
    )
    .disabled(disabled=!model.history.can_go_forward())
    .accessibility_label("前进")
  let search = @views.container(
    @views.row(
      [
        @views.text("⌕", role=Caption, width=18.0, height=18.0)
        .font(ui_font(12.0))
        .foreground(ui_accent),
        @views.text(
          "搜索或跳转…",
          role=Caption,
          width=150.0,
          height=18.0,
        )
        .font(ui_font(11.5))
        .foreground(ui_muted),
        @views.spacer(min_length=4.0, weight=1.0),
        @views.text(
          "⌘P",
          role=Caption,
          width=30.0,
          height=18.0,
          align=TextEnd,
        )
        .font(mono_font(10.0))
        .foreground(ui_faint),
      ],
      spacing=4.0,
      align=Center,
    ),
    width=220.0,
    height=30.0,
    background=ui_surface_alt,
    corner_radius=6.0,
    border=Some(
      @core.BorderStyle::new(brush=@core.Brush::solid(ui_border), width=1.0),
    ),
    padding=6.0,
  ).on_tap(PaletteOpen(PaletteMode::Files))
  @views.container(
    @views.row(
      [
        @views.spacer(min_length=72.0, weight=0.0),
        @views.text("MoSpace", role=Title, width=94.0, height=26.0)
        .font(serif_font(19.0))
        .foreground(ui_text),
        @views.text(
          workspace_label(model.root),
          role=Caption,
          width=140.0,
          height=20.0,
          align=TextStart,
        )
        .font(ui_font(11.0))
        .foreground(ui_muted),
        @views.spacer(min_length=10.0, weight=1.0),
        back,
        forward,
        search,
        @views.button(
          "⌘",
          on_click=PaletteOpen(PaletteMode::Commands),
          variant=Outline,
          width=32.0,
          height=30.0,
        ),
        @views.button(
          "新建",
          on_click=NewNoteRequested,
          variant=Tonal,
          width=64.0,
          height=30.0,
        ),
        @views.button(
          "保存",
          on_click=SaveRequested(path),
          variant=Outline,
          width=58.0,
          height=30.0,
        ).disabled(disabled=path == ""),
        @views.button(
          "打开目录",
          on_click=OpenFolderRequested,
          variant=Primary,
          width=82.0,
          height=30.0,
        ),
      ],
      spacing=6.0,
      align=Center,
      justify=@style.Start,
    ).frame(width=(width - 20.0).max(400.0), height=32.0),
    width~,
    height=48.0,
    background=ui_surface,
    padding=10.0,
  )
}

///|
fn status_bar(model : AppModel, width : Double) -> @core.View[Msg] {
  let group = model.layout.groups[model.layout.active_group]
  let path = model.active_path()
  let dirty = match model.store.get(path) {
    Some(doc) => doc.is_dirty()
    None => false
  }
  let note_stats = match model.note_sessions.get(path) {
    Some(session) if @domain.is_markdown_path(path) =>
      session.word_count.to_string() +
      " 字 · 约 " +
      session.reading_minutes.to_string() +
      " 分钟"
    _ => ""
  }
  @views.container(
    @views.row(
      [
        @views.text(
          if path == "" {
            "未打开文件"
          } else {
            path
          },
          role=Caption,
          width=(width * 0.27).max(150.0),
          height=18.0,
          align=TextStart,
        )
        .font(mono_font(10.5))
        .foreground(ui_muted),
        if dirty {
          @views.text("● 未保存", role=Caption, width=64.0, height=18.0)
          .font(ui_font(10.5))
          .foreground(ui_danger)
        } else {
          @views.empty()
        },
        @views.text(
          model.status,
          role=Caption,
          width=(width * 0.30).max(160.0),
          height=18.0,
          align=TextStart,
        )
        .font(ui_font(10.5))
        .foreground(if model.status_error { ui_danger } else { ui_muted }),
        @views.spacer(min_length=8.0, weight=1.0),
        @views.text(
          note_stats,
          role=Caption,
          width=112.0,
          height=18.0,
          align=TextEnd,
        )
        .font(ui_font(10.5))
        .foreground(ui_muted),
        @views.text(
          "索引 " + model.index.documents().length().to_string(),
          role=Caption,
          width=64.0,
          height=18.0,
        )
        .font(ui_font(10.5))
        .foreground(ui_muted),
        @views.text(
          "组 " +
          (model.layout.active_group + 1).to_string() +
          "/" +
          model.layout.groups.length().to_string() +
          " · 标签 " +
          group.tabs.length().to_string(),
          role=Caption,
          width=108.0,
          height=18.0,
        )
        .font(ui_font(10.5))
        .foreground(ui_muted),
      ],
      spacing=8.0,
      align=Center,
    ).frame(width=(width - 12.0).max(320.0), height=18.0),
    width~,
    height=26.0,
    background=ui_surface_alt,
    padding=6.0,
  )
}

///|
/// A 6px draggable gutter. The 1px line stays subtle until hover; the wide
/// hit area makes resizing feel like a desktop splitter rather than a 1px
/// target.
fn resize_handle(
  model : AppModel,
  target : ResizeTarget,
  reference : Double,
  height : Double,
) -> @core.View[Msg] {
  let active = model.hovered_resize == target || model.resize_target == target
  @views.container(
    @views.container(
      @views.empty(),
      width=1.0,
      height~,
      background=if active { ui_accent } else { ui_border },
      padding=0.0,
    ),
    width=6.0,
    height~,
    background=if active { ui_accent_soft } else { ui_background },
    padding=0.0,
  )
  .on_hover(inside => PaneHover(target, inside))
  .on_drag(event => {
    PaneResize(target, event.phase, event.translation.x, reference)
  })
}

///|
pub fn root(
  model : AppModel,
  viewport_width : Double,
  viewport_height : Double,
) -> @core.View[Msg] {
  let main_height = (viewport_height - 48.0 - 26.0 - 1.0).max(240.0)
  let gutter = 8.0
  let show_left = model.layout.show_left
  let right_panel_width = inspector_width(model)
  let left_desired = if show_left { model.layout.left_width } else { 0.0 }
  let left_gutter = if show_left { gutter } else { 0.0 }
  let right_gutter = gutter
  // Keep at least 320pt for the editor. When the window is too narrow for the
  // requested side widths, scale both columns instead of pushing the center
  // off-screen.
  let side_budget = (viewport_width - 46.0 - left_gutter - right_gutter - 320.0).max(
    360.0,
  )
  let side_total = left_desired + right_panel_width
  let side_scale = if side_total > side_budget {
    side_budget / side_total
  } else {
    1.0
  }
  let left_width = left_desired * side_scale
  let right_width = right_panel_width * side_scale
  let center_width = (viewport_width -
  46.0 -
  left_width -
  left_gutter -
  right_width -
  right_gutter).max(320.0)
  let main_children : Array[@core.View[Msg]] = [activity_rail(model)]
  if show_left {
    main_children.push(sidebar(model, left_width, main_height))
    main_children.push(
      resize_handle(model, ResizeTarget::ResizeLeft, 0.0, main_height),
    )
  }
  main_children.push(editor_workspace(model, center_width, main_height))
  if right_gutter > 0.0 {
    main_children.push(
      resize_handle(model, ResizeTarget::ResizeRight, 0.0, main_height),
    )
  }
  main_children.push(inspector(model, right_width, main_height))
  let main = @views.row(main_children, spacing=0.0, align=@style.Stretch).frame(
    width=viewport_width,
    height=main_height,
  )
  let content = @views.column(
      [
        app_bar(model, viewport_width).frame(height=48.0),
        @views.divider(axis=Horizontal, color=ui_border, inset=0.0),
        main,
        status_bar(model, viewport_width).frame(height=26.0),
      ],
      spacing=0.0,
    )
    .frame(width=viewport_width, height=viewport_height)
    .on_file_drop((paths, _) => {
      ImportFilesRequested(paths, default_import_folder(model))
    })
  let background = @views.container(
    @views.empty(),
    width=viewport_width,
    height=viewport_height,
    background=ui_background,
    padding=0.0,
  )
  // While the palette is modal, the background subtree must not receive
  // keyboard activation (for example Enter closing the focused tab). The
  // overlay remains fully interactive; global shortcuts still dispatch.
  let base = @views.stack([background, content])
  let base = base.disabled(disabled=model.palette_open)
  app_overlay_host(base, model).theme(@views.desktop_light_theme())
}
