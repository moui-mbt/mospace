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
  .foreground(ui_muted())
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
  let key = "tree:" + row.path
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
      .foreground(if active { ui_accent() } else { ui_muted() }),
      @views.text(
        row.label,
        role=Body,
        width=(width - indent - 30.0).max(80.0),
        height=20.0,
        align=TextStart,
      )
      .font(ui_font(13.0))
      .foreground(if active { ui_accent() } else { ui_text() }),
    ],
    spacing=4.0,
    align=Center,
  ).frame(width=(width - indent * 2.0).max(120.0), height=20.0)
  let action = if row.is_dir {
    ToggleDir(row.path)
  } else {
    SelectFile(row.path)
  }
  @views.container(
    @views.padding_xy(content, horizontal=indent, vertical=3.0),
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
  .on_tap(action)
  .on_hover(inside => RowHover(key, inside))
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
        .foreground(ui_faint()),
        10.0,
      ),
    )
  }
  @views.scroll_view(
    @views.column(rows, spacing=1.0, justify=@style.Start),
    width~,
    height~,
    // MoUI paints scroll indicators after the layer that owns them, so a busy
    // tree behind the settings dialog would show a stray bar over its rail.
    shows_indicator=!model.settings_open,
  )
}

///|
fn search_results(
  model : AppModel,
  width : Double,
  height : Double,
) -> @core.View[Msg] {
  let rows : Array[@core.View[Msg]] = []
  // The card is padded by 8 on each side, so text must fit inside what is
  // left; a fixed 250 overflowed as soon as the rail got narrower.
  let text_width = (width - 18.0).max(120.0)
  let budget = fit_budget(text_width, 11.0)
  for hit in model.search_results {
    let subtitle = if hit.line > 0 {
      hit.path + " : " + hit.line.to_string()
    } else {
      hit.path
    }
    let view = @views.column(
      [
        @views.text(
          fit_text(hit.title, budget, clean=false),
          role=Body,
          width=text_width,
          height=18.0,
          align=TextStart,
        )
        .font(ui_font(13.0))
        .foreground(ui_text()),
        @views.text(
          fit_text(subtitle, budget, clean=false),
          role=Caption,
          width=text_width,
          height=16.0,
          align=TextStart,
        )
        .font(ui_font(11.0))
        .foreground(ui_muted()),
        @views.text(
          fit_text(hit.snippet, budget, clean=true),
          role=Caption,
          width=text_width,
          height=16.0,
          align=TextStart,
        )
        .font(ui_font(11.0))
        .foreground(ui_faint()),
      ],
      spacing=1.0,
    )
    rows.push(
      @views.container(
        @views.padding_xy(view, horizontal=8.0, vertical=6.0),
        width~,
        background=ui_surface(),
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
        .foreground(ui_faint()),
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
    ui_muted()
  } else {
    match entry.kind {
      @domain.Markdown => ui_accent()
      @domain.Code => rgb(47, 95, 168)
      @domain.Image => rgb(180, 101, 42)
      _ => ui_muted()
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
/// MoUI sizes a button as `max(width, glyph advance + control_padding_x * 2)`,
/// and the desktop theme keeps `control_padding_x` at 12pt. A glyph-only button
/// therefore never reaches the requested 26–30pt slot: ☰ ▦ ▤ ＋ measure about
/// 33pt and ‹ › about 30pt. Reserving the width argument instead of the measured
/// box is what pushed the file-view and inspector toggles past their rows and
/// clipped their right edge at the card border.
const ICON_SLOT_WIDTH : Double = 34.0

///|
fn file_view_toggle(model : AppModel) -> @core.View[Msg] {
  let grid = model.file_view_mode is Grid
  @views.button(
    if grid {
      "☰"
    } else {
      "▦"
    },
    on_click=SetFileViewMode(
      if grid {
        FileViewMode::List
      } else {
        FileViewMode::Grid
      },
    ),
    variant=Ghost,
    style=quiet_button_style(),
    width=ICON_SLOT_WIDTH,
    height=26.0,
  ).accessibility_label(
    if grid {
      "切换文件列表视图"
    } else {
      "切换文件图标视图"
    },
  )
}

///|

///|
/// Card width for the two-column file grid. Two cells, their 6pt gutter and
/// 4pt of slack have to stay inside the panel content box: the column that
/// holds the grid is centred, so anything wider shifts the pair right and the
/// second card is shaved off at the right padding edge — the footer hint used
/// to be a fixed 230pt and did exactly that.
fn grid_cell_width(width : Double) -> Double {
  ((width - 6.0) / 2.0 - 2.0).max(56.0)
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
      .foreground(ui_muted()),
    ],
    spacing=4.0,
    align=Center,
  ).frame(width=(width - 4.0).max(80.0), height=28.0)
  let cell_width = grid_cell_width(width)
  let cards : Array[@core.View[Msg]] = []
  for entry in entries {
    let active = model.active_path() == entry.path
    let target_folder = if entry.is_dir {
      entry.path
    } else {
      parent_folder_of(entry.path)
    }
    let key = "grid:" + entry.path
    let card_content = @views.column(
      [
        @views.text(
          entry_glyph(entry),
          role=Title,
          width=(cell_width - 14.0).max(48.0),
          height=34.0,
          align=TextCenter,
        )
        .font(if entry.is_dir { ui_font(24.0) } else { mono_font(20.0) })
        .foreground(if active { ui_accent() } else { entry_icon_color(entry) }),
        @views.text(
          short_label(entry.name, 20),
          role=Caption,
          width=(cell_width - 14.0).max(48.0),
          height=24.0,
          align=TextCenter,
        )
        .font(ui_font(10.0))
        .foreground(if active { ui_accent() } else { ui_text() }),
        @views.text(
          entry_kind_label(entry),
          role=Caption,
          width=(cell_width - 14.0).max(48.0),
          height=16.0,
          align=TextCenter,
        )
        .font(ui_font(9.5))
        .foreground(ui_faint()),
      ],
      spacing=1.0,
      align=Center,
    )
    let card = @views.container(
        card_content,
        width=cell_width,
        height=92.0,
        background=if active {
          ui_accent_soft()
        } else if model.hover_key == key {
          ui_hover()
        } else {
          ui_surface_alt()
        },
        corner_radius=8.0,
        border=if active {
          Some(
            @core.BorderStyle::new(
              brush=@core.Brush::solid(ui_accent()),
              width=1.0,
            ),
          )
        } else if model.hover_key == key {
          Some(
            @core.BorderStyle::new(
              brush=@core.Brush::solid(ui_border_soft()),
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
      .on_hover(inside => RowHover(key, inside))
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
            width=(width - 20.0).max(120.0),
            height=22.0,
            align=TextCenter,
          )
          .font(ui_font(12.0))
          .foreground(ui_muted()),
          @views.text(
            "拖入文件，或点击上方「导入」。",
            role=Caption,
            width=(width - 20.0).max(120.0),
            height=20.0,
            align=TextCenter,
          )
          .font(ui_font(10.5))
          .foreground(ui_faint()),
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
              width=(width - 32.0).max(120.0),
              height=20.0,
              align=TextCenter,
            )
            .font(ui_font(9.5))
            .foreground(ui_faint()),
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
    [
      header,
      @views.divider(axis=Horizontal, color=ui_border(), inset=0.0),
      body,
    ],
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
    .foreground(if active { ui_accent() } else { ui_muted() }),
    width~,
    height=26.0,
    background=if active {
      ui_surface()
    } else {
      @core.Color::rgba(r=0.0, g=0.0, b=0.0, a=0.0)
    },
    corner_radius=5.0,
    border=if active {
      Some(
        @core.BorderStyle::new(
          brush=@core.Brush::solid(ui_border_soft()),
          width=1.0,
        ),
      )
    } else {
      None
    },
    padding=0.0,
  ).on_tap(SetSidebarTab(tab))
}

///|
/// The sidebar content box is 198pt wide at the default 960pt window: the
/// 文件/标签 track (132pt) plus a 34pt view toggle, two 6pt gaps and the 4pt
/// spacer leave 16pt of slack. Two 33pt icon buttons plus their 2pt gap instead
/// need 68pt and pushed the grid glyph 5pt past the card border — that was the
/// clipped toggle. One toggle keeps the current mode in the section label
/// (文件 / 图标视图) while the glyph names the action, and the command palette
/// entry 切换文件图标视图 remains the same command.
const SIDEBAR_VIEW_TOGGLE_MIN : Double = 166.0

///|
fn sidebar_shows_view_toggle(inner_width : Double) -> Bool {
  inner_width >= SIDEBAR_VIEW_TOGGLE_MIN
}

///|
fn sidebar_track_width(inner_width : Double) -> Double {
  if sidebar_shows_view_toggle(inner_width) {
    (inner_width - 66.0).max(112.0)
  } else {
    (inner_width - 12.0).max(108.0)
  }
}

///|
fn sidebar(
  model : AppModel,
  width : Double,
  height : Double,
) -> @core.View[Msg] {
  let inner = (width - 22.0).max(180.0)
  let search = @views.text_field(
    model.search_query,
    on_input=query => SearchChanged(query),
    on_submit=Some(SearchOpenFirst),
    placeholder="搜索…（path: tag: type:）",
    width=inner,
    height=30.0,
  )
  let header = @views.row(
    [
      @views.text(
        workspace_label(model.root),
        role=Body,
        width=(inner - 78.0).max(80.0),
        height=22.0,
      )
      .font(ui_font(12.5))
      .foreground(ui_text()),
      @views.spacer(min_length=4.0, weight=1.0),
      @views.button(
        "导入",
        on_click=ImportFileRequested,
        variant=Ghost,
        style=quiet_button_style(),
        width=40.0,
        height=26.0,
      ),
      @views.button(
        "⟳",
        on_click=RefreshRequested,
        variant=Ghost,
        style=quiet_button_style(),
        width=26.0,
        height=26.0,
      ).accessibility_label("刷新工作空间"),
    ],
    spacing=2.0,
    align=Center,
  ).frame(width=inner, height=26.0)
  let track_width = sidebar_track_width(inner)
  let segment_width = ((track_width - 8.0) / 3.0).max(36.0)
  let track = @views.container(
    @views.row(
      [
        sidebar_tab_button(
          SidebarTab::Files,
          segment_width,
          model.sidebar_tab is Files,
        ),
        sidebar_tab_button(
          SidebarTab::Tags,
          segment_width,
          model.sidebar_tab is Tags,
        ),
        sidebar_tab_button(
          SidebarTab::Remote,
          segment_width,
          model.sidebar_tab is Remote,
        ),
      ],
      spacing=2.0,
      align=Center,
    ),
    width=track_width,
    height=30.0,
    background=ui_surface_alt(),
    corner_radius=7.0,
    border=Some(
      @core.BorderStyle::new(
        brush=@core.Brush::solid(ui_border_soft()),
        width=1.0,
      ),
    ),
    padding=2.0,
  )
  let view_toggles : Array[@core.View[Msg]] = []
  if model.sidebar_tab is Files && sidebar_shows_view_toggle(inner) {
    view_toggles.push(file_view_toggle(model))
  }
  let tabs = @views.row(
    [
      track,
      @views.spacer(min_length=4.0, weight=1.0),
      @views.row(view_toggles, spacing=2.0, align=Center),
    ],
    spacing=6.0,
    align=Center,
  ).frame(width=inner, height=30.0)
  let body_height = (height - 158.0).max(120.0)
  let body = if model.search_query != "" {
    search_results(model, inner, body_height)
  } else if model.sidebar_tab is Remote {
    remote_panel(model, inner, body_height)
  } else if model.sidebar_tab is Tags {
    tag_panel(model, inner, body_height)
  } else if model.file_view_mode is Grid {
    file_grid_panel(model, inner, body_height)
  } else {
    tree_list(model, inner, body_height)
  }
  let section = if model.search_query != "" {
    "搜索结果"
  } else if model.sidebar_tab is Files && model.file_view_mode is Grid {
    "图标视图"
  } else {
    model.sidebar_tab.label()
  }
  let section_count = if model.search_query != "" {
    model.search_results.length()
  } else if model.sidebar_tab is Remote {
    model.remote_entries.length()
  } else if model.sidebar_tab is Tags {
    workspace_tags(model.index).length()
  } else if model.file_view_mode is Grid {
    model.tree_children.get(model.grid_folder).unwrap_or([]).length()
  } else {
    model.tree_rows.length()
  }
  let section_row = @views.row(
    [
      @views.container(
        @views.empty(),
        width=2.0,
        height=12.0,
        background=ui_accent(),
        corner_radius=1.0,
        padding=0.0,
      ),
      @views.text(
        section,
        role=Caption,
        width=(inner - 46.0).max(80.0),
        height=18.0,
        align=TextStart,
      )
      .font(ui_font(10.5))
      .foreground(ui_faint()),
      @views.spacer(min_length=4.0, weight=1.0),
      count_pill(section_count.to_string(), false),
    ],
    spacing=6.0,
    align=Center,
  ).frame(width=inner, height=18.0)
  @views.container(
    @views.column(
      [
        header,
        tabs,
        search,
        @views.divider(axis=Horizontal, color=ui_border_soft(), inset=0.0),
        section_row,
        body,
      ],
      spacing=6.0,
      justify=@style.Start,
    ).expanded(),
    width~,
    height~,
    background=ui_surface(),
    corner_radius=10.0,
    border=Some(
      @core.BorderStyle::new(brush=@core.Brush::solid(ui_border()), width=1.0),
    ),
    padding=10.0,
  ).on_file_drop((paths, _) => {
    ImportFilesRequested(paths, default_import_folder(model))
  })
}

///|
/// One activity-rail destination: a crisp 20pt Lucide glyph in a roomy 38pt
/// hit target, with a leading accent mark for the current location. Vector
/// icons replace the old text glyphs (`⌂`, `◫`, `▤`), whose font rendering was
/// too small and inconsistent at rail scale.
fn rail_item(
  model : AppModel,
  icon : String,
  message : Msg,
  active : Bool,
  label : String,
) -> @core.View[Msg] {
  let key = "rail:" + label
  let hovered = model.hover_key == key
  let mark = @views.container(
    @views.empty(),
    width=3.0,
    height=20.0,
    background=if active { ui_accent() } else { ui_transparent() },
    corner_radius=2.0,
    padding=0.0,
  )
  let glyph = @views.lucide_icon(
    icon,
    size=20.0,
    color=if active {
      ui_accent()
    } else if hovered {
      ui_text()
    } else {
      ui_muted()
    },
    label~,
  )
  let target = @views.container(
    @views.container(
      glyph,
      width=38.0,
      height=38.0,
      background=if active {
        ui_accent_soft()
      } else if hovered {
        ui_hover()
      } else {
        ui_transparent()
      },
      corner_radius=9.0,
      padding=0.0,
    ),
    width=41.0,
    height=41.0,
    background=ui_transparent(),
    padding=0.0,
  )
  @views.row([mark, target], spacing=0.0, align=Center)
  .on_tap(message)
  .on_hover(inside => RowHover(key, inside))
  .cursor(@core.CursorStyle::Icon(@core.CursorIcon::CursorPointer))
  .accessibility_label(label)
}

///|
fn activity_rail(model : AppModel, height : Double) -> @core.View[Msg] {
  let remote_active = model.sidebar_tab is Remote &&
    model.layout.show_left &&
    !model.focus_mode
  @views.container(
    @views.column(
      [
        // The remote connection is the first stop on the rail, mirroring the
        // leftmost activity bar placement people expect from VS Code.
        rail_item(model, "globe", RemoteToggle, remote_active, "远程连接"),
        rail_item(
          model,
          "folder-open",
          OpenFolderRequested,
          false,
          "打开工作空间",
        ),
        // A short horizontal rule separates the two rail groups; the old 1x8
        // dash read as a stray speck rather than a deliberate divider.
        @views.container(
          @views.empty(),
          width=24.0,
          height=1.0,
          background=ui_border_soft(),
          padding=0.0,
        ),
        rail_item(
          model,
          "search",
          PaletteOpen(PaletteMode::Files),
          false,
          "快速打开",
        ),
        rail_item(
          model,
          "panel-left",
          ToggleSidebar,
          model.layout.show_left,
          "显示或隐藏文件栏",
        ),
        rail_item(
          model,
          "columns-3",
          SplitRequested,
          model.layout.groups.length() > 1,
          if model.layout.groups.length() < @workbench.MAX_GROUPS {
            "新增分栏（最多 " +
            @workbench.MAX_GROUPS.to_string() +
            " 栏）"
          } else {
            "已达最大分栏数"
          },
        ),
        rail_item(
          model,
          "panel-right",
          ToggleInspector,
          model.layout.show_right,
          "显示或隐藏检查器",
        ),
        rail_item(
          model,
          "refresh-cw",
          RefreshRequested,
          false,
          "刷新工作空间",
        ),
      ],
      spacing=3.0,
      align=Center,
      justify=@style.Start,
    ).frame(width=44.0, height=(height - 8.0).max(120.0)),
    width=56.0,
    height~,
    background=ui_background(),
    padding=6.0,
  )
}

///|
fn path_glyph(path : String) -> String {
  match @domain.classify_path(path) {
    @domain.Markdown => "¶"
    @domain.Code => "‹›"
    @domain.Image => "▧"
    _ => "·"
  }
}

///|
fn tab_strip(
  model : AppModel,
  group_index : Int32,
  width : Double,
) -> @core.View[Msg] {
  let group = model.layout.groups[group_index]
  let group_active = group_index == model.layout.active_group
  let tab_count = group.tabs.length()
  let strip_background = if group_active {
    ui_surface_alt()
  } else {
    ui_background()
  }
  // Folding the inspector costs no layout space any more: the toggle lives
  // at the right end of the tab strip instead of in a separate rail. In a
  // narrow pane the tab strip gives the slot back to tabs; the activity rail
  // keeps the same toggle, so no entry point is lost.
  let show_toggle = !model.focus_mode &&
    group_index == model.layout.groups.length() - 1 &&
    width >= 420.0
  let toggle_label = if model.layout.show_right {
    "隐藏检查器"
  } else {
    "显示检查器"
  }
  let toggle_button = @views.button(
    "▤",
    on_click=ToggleInspector,
    variant=Ghost,
    style=quiet_button_style(),
    width=ICON_SLOT_WIDTH,
    height=28.0,
  ).accessibility_label(toggle_label)
  let toggle_width = if show_toggle { ICON_SLOT_WIDTH } else { 0.0 }
  if tab_count == 0 {
    let empty_items : Array[@core.View[Msg]] = [
      @views.button(
        "＋ 新建笔记",
        on_click=NewNoteRequested,
        variant=Ghost,
        style=quiet_button_style(),
        width=104.0,
        height=28.0,
      ),
    ]
    if show_toggle {
      empty_items.push(@views.spacer(min_length=0.0, weight=1.0))
      empty_items.push(toggle_button)
    }
    return @views.container(
      @views.row(empty_items, spacing=0.0, justify=@style.Start).frame(
        width=(width - 8.0).max(40.0),
        height=32.0,
      ),
      width~,
      height=40.0,
      background=strip_background,
      padding=4.0,
    )
  }
  let active_index = group.active.max(0).min(tab_count - 1)
  let add_width = ICON_SLOT_WIDTH
  // The strip is a single row inside the editor card: every control keeps its
  // exact slot and the tabs share what is left. A tab needs room for a glyph,
  // a readable name, the state marker and the close affordance; below that the
  // row silently pushes the trailing toggle past the card edge, which is what
  // clipped the inspector button in the three-column layout. The reserved
  // widths are the measured button boxes (glyph + 24pt of control padding),
  // not the 30pt arguments, otherwise the same overflow returns.
  let row_width = (width - 8.0).max(40.0)
  let mut visible_count = tab_count.min(6)
  while visible_count > 1 {
    // Worst case reserves both overflow arrows; the real count is recomputed
    // below once start/end are known.
    let gaps = (visible_count + 3).to_double() * 4.0
    let slot = (row_width - add_width - toggle_width - 60.0 - gaps) /
      visible_count.to_double()
    if slot >= 104.0 {
      break
    }
    visible_count = visible_count - 1
  }
  let start = (active_index - visible_count + 1)
    .max(0)
    .min(tab_count - visible_count)
  let end = start + visible_count
  let arrow_count = (if start > 0 { 1 } else { 0 }) +
    (if end < tab_count { 1 } else { 0 })
  // Children: tabs, optional arrows, the spacer that pins the add/toggle
  // cluster to the right edge, the add button and the optional toggle.
  let children = visible_count +
    arrow_count +
    1 +
    1 +
    (if show_toggle { 1 } else { 0 })
  let gap_width = (children - 1).to_double() * 4.0
  let overflow_width = arrow_count.to_double() * 30.0
  let tab_width = ((
      row_width - overflow_width - add_width - toggle_width - gap_width
    ) /
    visible_count.to_double())
    .max(60.0)
    .min(220.0)
  let tabs : Array[@core.View[Msg]] = []
  if start > 0 {
    tabs.push(
      @views.button(
        "‹",
        on_click=PrevTabRequested,
        variant=Ghost,
        style=quiet_button_style(),
        width=30.0,
        height=28.0,
      ).accessibility_label("上一组标签"),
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
    let glyph = path_glyph(tab.path)
    let key = "tab:" + tab.path
    let reading = tab.view is @workbench.NoteRead
    let marker = if tab.pinned {
      "·"
    } else if dirty {
      "●"
    } else if reading {
      "阅"
    } else {
      ""
    }
    let marker_color = if tab.pinned {
      ui_warning()
    } else if dirty {
      ui_danger()
    } else if reading {
      ui_accent()
    } else {
      ui_transparent()
    }
    // The name is clipped against its own slot: MoUI text neither wraps nor
    // ellipsizes, so a long note title would otherwise paint over the marker,
    // the close button and the next tab. An empty state marker costs no slot,
    // which gives the title back the eight points it would waste.
    let marker_width = if marker == "" { 0.0 } else { 12.0 }
    let name_width = (tab_width - 41.0 - marker_width).max(8.0)
    let label = fit_text(name, fit_budget(name_width - 2.0, 11.5), clean=false)
    let content = @views.row(
      [
        @views.text(
          glyph,
          role=Caption,
          width=13.0,
          height=20.0,
          align=TextCenter,
        )
        .font(mono_font(10.5))
        .foreground(if active { ui_accent() } else { ui_faint() }),
        @views.text(
          label,
          role=Caption,
          width=name_width,
          height=20.0,
          align=TextStart,
        )
        .font(ui_font(11.5))
        .foreground(if active { ui_text() } else { ui_muted() }),
        @views.spacer(min_length=0.0, weight=1.0),
        @views.text(
          marker,
          role=Caption,
          width=marker_width,
          height=20.0,
          align=TextCenter,
        )
        .font(if reading { ui_font(9.0) } else { mono_font(8.5) })
        .foreground(marker_color),
        @views.text(
          "×",
          role=Caption,
          width=14.0,
          height=20.0,
          align=TextCenter,
        )
        .font(ui_font(12.0))
        .foreground(if active { ui_muted() } else { ui_faint() })
        .on_tap(CloseTabRequested(tab.path)),
      ],
      spacing=1.5,
      align=Center,
    ).frame(width=(tab_width - 8.0).max(20.0))
    tabs.push(
      @views.container(
        @views.column(
          [
            @views.container(
              @views.empty(),
              width=(tab_width - 4.0).max(10.0),
              height=2.0,
              background=if active && group_active {
                ui_accent()
              } else {
                ui_transparent()
              },
              corner_radius=1.0,
              padding=0.0,
            ),
            @views.padding_xy(content, horizontal=4.0, vertical=3.0),
          ],
          spacing=0.0,
          align=Center,
        ),
        width=tab_width,
        height=32.0,
        background=if active {
          ui_surface()
        } else if model.hover_key == key {
          ui_hover()
        } else {
          ui_transparent()
        },
        corner_radius=6.0,
        border=if active {
          Some(
            @core.BorderStyle::new(
              brush=@core.Brush::solid(ui_border_soft()),
              width=1.0,
            ),
          )
        } else {
          None
        },
        padding=0.0,
      )
      .on_tap(ActivateTabInGroup(group_index, tab.path))
      .on_hover(inside => RowHover(key, inside)),
    )
  }
  if end < tab_count {
    tabs.push(
      @views.button(
        "›",
        on_click=NextTabRequested,
        variant=Ghost,
        style=quiet_button_style(),
        width=30.0,
        height=28.0,
      ).accessibility_label("下一组标签"),
    )
  }
  // Keep the add/toggle cluster pinned to the right edge: slack belongs to the
  // gap between the last tab and the controls, never to the trailing buttons.
  tabs.push(@views.spacer(min_length=0.0, weight=1.0))
  tabs.push(
    @views.button(
      "＋",
      on_click=NewNoteRequested,
      variant=Ghost,
      style=quiet_button_style(),
      width=add_width,
      height=28.0,
    ).accessibility_label("新建笔记"),
  )
  if show_toggle {
    tabs.push(toggle_button)
  }
  @views.container(
    @views.row(tabs, spacing=4.0, align=Center).frame(
      width=(width - 8.0).max(40.0),
      height=32.0,
    ),
    width~,
    height=40.0,
    background=strip_background,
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
    CodePlain => ui_text()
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
        .foreground(if selected { ui_accent() } else { ui_faint() }),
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
    background=if selected { ui_accent_soft() } else { ui_code_bg() },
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
  // The 编辑 entry point lives in the header, so the toolbar needs room for
  // one more button before it starts dropping the search cluster.
  let compact = width < 780.0
  let header_items : Array[@core.View[Msg]] = [
    @views.text(
      doc.path,
      role=Caption,
      width=if compact { (width - 180.0).max(90.0) } else { 200.0 },
      height=22.0,
      align=TextStart,
    )
    .font(mono_font(11.5))
    .foreground(ui_muted()),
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
  }
  if !is_remote_path(doc.path) {
    header_items.push(
      @views.button(
        "编辑",
        on_click=ToggleCodeMode,
        variant=Tonal,
        width=56.0,
        height=28.0,
      ),
    )
  } else {
    header_items.push(
      @views.text(
        "只读",
        role=Caption,
        width=32.0,
        height=28.0,
        align=TextCenter,
      )
      .font(ui_font(11.0))
      .foreground(ui_faint()),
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
        @views.divider(axis=Horizontal, color=ui_border(), inset=0.0),
        list.expanded(),
      ],
      spacing=6.0,
      justify=@style.Start,
    ).frame(width=(width - 24.0).max(200.0), height=(height - 24.0).max(160.0)),
    width~,
    height~,
    background=ui_surface(),
    corner_radius=8.0,
    border=Some(
      @core.BorderStyle::new(brush=@core.Brush::solid(ui_border()), width=1.0),
    ),
    padding=12.0,
  )
}

///|
/// Editable code surface. MoUI's `TextArea` owns the caret, selection, IME and
/// internal scrolling; the document draft stays the single source of truth, so
/// each keystroke round-trips through `DraftChanged` and the same dirty/save
/// path that notes use. ⌘S writes the draft back to the original file.
fn code_editor(
  doc : @workbench.OpenDocument,
  width : Double,
  height : Double,
) -> @core.View[Msg] {
  let inner_width = (width - 24.0).max(200.0)
  let line_height = 20.0
  let toolbar_height = 28.0
  let body_height = (height - 24.0 - toolbar_height - 6.0).max(120.0)
  let lines = (body_height / line_height).to_int().max(3)
  let dirty = doc.is_dirty()
  // Fixed chrome is two 56pt buttons, three 6pt gaps, the 4pt spacer floor
  // and the optional dirty dot; anything left goes to the path.
  let path_width = (inner_width - 150.0 - (if dirty { 10.0 } else { 0.0 })).max(
    40.0,
  )
  let toolbar_items : Array[@core.View[Msg]] = [
    @views.text(
      fit_text(doc.path, fit_budget(path_width, 11.5), clean=false),
      role=Caption,
      width=path_width,
      height=22.0,
      align=TextStart,
    )
    .font(mono_font(11.5))
    .foreground(ui_muted()),
  ]
  if dirty {
    toolbar_items.push(
      @views.text(
        "●",
        role=Caption,
        width=10.0,
        height=22.0,
        align=TextCenter,
      )
      .font(mono_font(8.5))
      .foreground(ui_danger()),
    )
  }
  toolbar_items.push(@views.spacer(min_length=4.0, weight=1.0))
  toolbar_items.push(
    @views.button(
      "保存",
      on_click=SaveRequested(doc.path),
      variant=Tonal,
      width=56.0,
      height=28.0,
    ),
  )
  toolbar_items.push(
    @views.button(
      "预览",
      on_click=ToggleCodeMode,
      variant=Outline,
      width=56.0,
      height=28.0,
    ),
  )
  let toolbar = @views.row(
    toolbar_items,
    spacing=6.0,
    align=Center,
    justify=@style.Start,
  )
  let editor = @views.container(
    @views.text_area(
      doc.draft,
      on_input=value => DraftChanged(doc.path, value),
      placeholder="在此输入代码…",
      lines~,
      variant=Plain,
      theme=code_editor_theme(12.5),
      width=(inner_width - 16.0).max(160.0),
      line_height~,
    ),
    width=inner_width,
    height=body_height,
    background=ui_code_bg(),
    corner_radius=6.0,
    padding=8.0,
  )
  @views.container(
    @views.column([toolbar, editor], spacing=6.0, justify=@style.Start).frame(
      width=inner_width,
      height=(height - 24.0).max(160.0),
    ),
    width~,
    height~,
    background=ui_surface(),
    corner_radius=8.0,
    border=Some(
      @core.BorderStyle::new(brush=@core.Brush::solid(ui_border()), width=1.0),
    ),
    padding=12.0,
  )
}

///|
/// A split pane under 206pt of content cannot hold the name and the controls
/// in one row, so `note_editor` stacks them and never reaches the card border.
fn note_header_stacks(inner_width : Double) -> Bool {
  inner_width < 206.0
}

///|
/// Name budget for a single-row note header: pay for the controls, the dirty
/// dot, the 4pt flexible spacer and one 4pt gap between every pair first.
fn note_path_budget(
  inner_width : Double,
  control_width : Double,
  children : Int32,
  dirty : Bool,
) -> Double {
  let dot = if dirty { 10.0 } else { 0.0 }
  let gaps = 4.0 * (children.to_double() - 1.0)
  (inner_width - (control_width + dot + 4.0) - gaps).max(0.0).min(138.0)
}

///|
fn note_editor(
  model : AppModel,
  doc : @workbench.OpenDocument,
  width : Double,
  height : Double,
) -> @core.View[Msg] {
  let path = doc.path
  // Reading mode is stored on the active tab, so each split pane can read one
  // note while editing another and keep that choice across restarts.
  let read_mode = match
    model.layout.groups[model.layout.active_group].active_tab() {
    Some(tab) => tab.view is @workbench.NoteRead
    None => false
  }
  let session = match model.note_sessions.get(path) {
    Some(session) => session
    None => note_session(doc.draft)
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
  let inner_width = (width - 34.0).max(120.0)
  let compact = width < 620.0
  // A 188pt split pane leaves 154pt of content, while an editing header needs
  // about 176pt of chrome plus a name. The old single row pushed 源码 past the
  // card edge and clipped it, so below 206pt the header stacks: the name keeps
  // a full row and the mode buttons move to a second row under it.
  let narrow = note_header_stacks(inner_width)
  let dense = width < 430.0
  let dirty = doc.is_dirty()
  // A stacked header only has 154pt for controls, and a MoUI button cannot be
  // thinner than its label plus 24pt of control padding, so the undo pair is
  // dropped there (⌘Z still works) and the two mode buttons stay readable.
  let show_undo = !read_mode && !narrow
  let undo_width = if dense { 32.0 } else if compact { 44.0 } else { 46.0 }
  // 阅读/源码 need two CJK glyphs at 11.5pt: 48pt clears the 47.5pt hug.
  let mode_width = if compact { 48.0 } else { 50.0 }
  let control_width = (if show_undo { 2.0 * undo_width } else { 0.0 }) +
    2.0 * mode_width
  // Path, dirty dot, flexible spacer, undo pair and two mode buttons; every
  // neighbour pair costs one 4pt gap, and the spacer itself keeps 4pt.
  let single_children = 4 +
    (if show_undo { 2 } else { 0 }) +
    (if dirty { 1 } else { 0 })
  let path_width = if narrow {
    (inner_width - (if dirty { 14.0 } else { 0.0 })).max(40.0)
  } else {
    note_path_budget(inner_width, control_width, single_children, dirty)
  }
  let name_items : Array[@core.View[Msg]] = []
  let control_items : Array[@core.View[Msg]] = []
  if narrow || path_width >= 40.0 {
    let raw = if path_width >= 96.0 { path } else { file_name_of(path) }
    name_items.push(
      @views.text(
        fit_text(raw, fit_budget(path_width, 9.5), clean=false),
        role=Caption,
        width=path_width,
        height=20.0,
        align=TextStart,
      )
      .font(mono_font(9.5))
      .foreground(ui_faint()),
    )
  }
  if dirty {
    name_items.push(
      @views.text(
        "●",
        role=Caption,
        width=10.0,
        height=20.0,
        align=TextCenter,
      )
      .font(mono_font(8.5))
      .foreground(ui_danger()),
    )
  }
  if !compact && !read_mode {
    control_items.push(
      @views.text_field(
        model.note_find,
        on_input=value => NoteFindChanged(value),
        placeholder="在笔记中查找",
        width=126.0,
        height=28.0,
      ),
    )
    control_items.push(
      @views.button(
        "‹",
        on_click=NoteFindPrev,
        variant=Ghost,
        style=quiet_button_style(),
        width=26.0,
        height=28.0,
      ).accessibility_label("上一个匹配"),
    )
    control_items.push(
      @views.button(
        "›",
        on_click=NoteFindNext,
        variant=Ghost,
        style=quiet_button_style(),
        width=26.0,
        height=28.0,
      ).accessibility_label("下一个匹配"),
    )
    control_items.push(label(matches, 10.5, ui_faint()))
  }
  // Reading mode drops edit-only chrome instead of greying it out, so the
  // toolbar stays as calm as the page.
  if show_undo {
    control_items.push(
      @views.button(
        if dense {
          "↶"
        } else {
          "撤销"
        },
        on_click=UndoRequested,
        variant=Ghost,
        style=quiet_button_style(),
        width=undo_width,
        height=28.0,
      ).accessibility_label("撤销"),
    )
    control_items.push(
      @views.button(
        if dense {
          "↷"
        } else {
          "重做"
        },
        on_click=RedoRequested,
        variant=Ghost,
        style=quiet_button_style(),
        width=undo_width,
        height=28.0,
      ).accessibility_label("重做"),
    )
  }
  control_items.push(
    @views.button(
      if read_mode {
        "编辑"
      } else {
        "阅读"
      },
      on_click=ToggleReadMode,
      variant=if read_mode { Tonal } else { Ghost },
      style=if read_mode { rail_active_style() } else { quiet_button_style() },
      width=mode_width,
      height=28.0,
    ).accessibility_label(
      if read_mode {
        "返回编辑模式"
      } else {
        "进入阅读模式"
      },
    ),
  )
  control_items.push(
    @views.button(
      if model.note_source_mode {
        "预览"
      } else {
        "源码"
      },
      on_click=ToggleSourceMode,
      variant=if model.note_source_mode { Tonal } else { Ghost },
      style=if model.note_source_mode {
        rail_active_style()
      } else {
        quiet_button_style()
      },
      width=mode_width,
      height=28.0,
    ),
  )
  // A single row keeps the name left and the controls right; once the content
  // box is narrower than that row the header stacks so nothing leaves the card.
  let toolbar = if narrow {
    @views.column(
      [
        @views.row(name_items, spacing=4.0, align=Center, justify=@style.Start).frame(
          width=inner_width,
          height=28.0,
        ),
        @views.row(control_items, spacing=4.0, align=Center, justify=@style.End).frame(
          width=inner_width,
          height=28.0,
        ),
      ],
      spacing=2.0,
      justify=@style.Start,
    ).frame(width=inner_width, height=58.0)
  } else {
    let items : Array[@core.View[Msg]] = []
    for item in name_items {
      items.push(item)
    }
    items.push(@views.spacer(min_length=4.0, weight=1.0))
    for item in control_items {
      items.push(item)
    }
    @views.row(items, spacing=4.0, align=Center, justify=@style.Start).frame(
      width=inner_width,
      height=28.0,
    )
  }
  // No wide-sheet floor here: at a 250pt split pane a 240pt sheet runs past
  // the card and the rounded clip shaves the right end of every line, and the
  // read-only preview would wrap at a different column, so focusing a pane
  // reflowed the page. The sheet is exactly the pane's content box instead.
  // 32pt card padding + 2pt border + 28pt toolbar (58pt when stacked) +
  // 1pt divider + 2×8pt gaps.
  let chrome_height = if narrow { 109.0 } else { 79.0 }
  let editor_height = (height - chrome_height).max(160.0)
  // Motty-like reading measure: a wide window keeps the text column near a
  // comfortable line length instead of stretching lines across the pane.
  // Focus mode applies the same idea to editing so a distraction-free window
  // does not turn every paragraph into a 1000pt line.
  // Reading and WYSIWYG share one measure and one type size, so switching
  // between them only changes the affordances, never the line length.
  let body_width = if model.focus_mode {
    inner_width.min(model.settings.reading_width + 80.0)
  } else {
    inner_width.min(model.settings.reading_width)
  }
  let body = if read_mode {
    markdown_pane(path, doc.draft, body_width, editor_height, "read:", 15.0)
  } else {
    @moui_richtext.controlled_markdown_session_editor(
      session~,
      selection~,
      on_transaction=transaction => NoteTransaction(path, transaction),
      on_command_click=Some(offset => LinkAtOffsetClicked(path, offset)),
      placeholder="开始记录…",
      size=@core.Size::new(width=inner_width, height=editor_height),
      font=ui_font(15.0),
      foreground=ui_text(),
      placeholder_color=ui_faint(),
      background=@core.Brush::solid(ui_surface()),
      cursor_color=ui_accent(),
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
  }
  @views.container(
    @views.column(
      [
        toolbar,
        @views.divider(axis=Horizontal, color=ui_border(), inset=0.0),
        @views.row(
          [
            @views.spacer(min_length=0.0, weight=1.0),
            body.frame(width=body_width, height=editor_height),
            @views.spacer(min_length=0.0, weight=1.0),
          ],
          spacing=0.0,
          justify=@style.Start,
        ).expanded(),
      ],
      spacing=8.0,
      justify=@style.Start,
    ).frame(width=inner_width, height=(height - 34.0).max(160.0)),
    width~,
    height~,
    background=ui_surface(),
    corner_radius=0.0,
    border=None,
    padding=16.0,
  )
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
  let inner = (width - 22.0).max(120.0)
  let body_height = (height - 69.0).max(140.0)
  let content = match model.inspector_tab {
    Links => links_panel(model, inner, body_height)
    Trash => trash_panel(model, inner, body_height)
    Outline => outline_panel(model, inner, body_height)
  }
  // A fixed-height column keeps the inspector top-aligned. `container`
  // centers a smaller child, which previously pushed the tabs into the
  // middle of an empty panel after a split closed all tabs.
  @views.container(
    @views.column(
      [
        inspector_tabs(model, inner),
        @views.divider(axis=Horizontal, color=ui_border(), inset=0.0),
        content,
      ],
      spacing=8.0,
      justify=@style.Start,
    ).frame(width=inner, height=(height - 22.0).max(140.0)),
    width~,
    height~,
    background=ui_surface(),
    corner_radius=10.0,
    border=Some(
      @core.BorderStyle::new(brush=@core.Brush::solid(ui_border()), width=1.0),
    ),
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
            .foreground(ui_text()),
            @views.text(path, role=Caption, width=260.0, height=18.0)
            .font(mono_font(10.0))
            .foreground(ui_faint()),
          ],
          spacing=8.0,
          align=Center,
        ),
        width=460.0,
        height=28.0,
        background=ui_surface(),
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
        brand_mark(52.0),
        @views.text(
          "MoSpace",
          role=Title,
          width=320.0,
          height=42.0,
          align=TextCenter,
        )
        .font(serif_font(30.0))
        .foreground(ui_text()),
        @views.text(
          "代码、笔记与知识链接，在同一个本地工作空间里。",
          role=Body,
          width=520.0,
          height=24.0,
          align=TextCenter,
        )
        .font(ui_font(14.0))
        .foreground(ui_muted()),
        @views.spacer(min_length=10.0),
        @views.row([open_button, new_button, palette_button], spacing=8.0),
        @views.spacer(min_length=8.0),
        @views.row(
          [
            shortcut_hint("⌘P", 26.0, "快速打开"),
            shortcut_hint("⌘⇧P", 42.0, "命令面板"),
            shortcut_hint("⌘⇧F", 42.0, "全库搜索"),
            shortcut_hint("⌘S", 26.0, "保存"),
          ],
          spacing=14.0,
          align=Center,
        ),
        @views.text(
          "也可以把文件直接拖入窗口导入",
          role=Caption,
          width=420.0,
          height=18.0,
          align=TextCenter,
        )
        .font(ui_font(10.5))
        .foreground(ui_faint()),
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
        .foreground(ui_faint()),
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
    background=ui_code_bg(),
    padding=0.0,
  )
}

///|
fn preview_header(path : String, width : Double) -> @core.View[Msg] {
  let tag = @views.text(
      "只读预览",
      role=Caption,
      width=56.0,
      height=18.0,
      align=TextEnd,
    )
    .font(ui_font(10.0))
    .foreground(ui_faint())
  // The row owns 4pt of spacing to the tag, a 4pt breather and the fixed 56pt
  // tag: the breadcrumb gets exactly what is left. A 960pt window with the file
  // sidebar open and a split leaves a read-only sheet ≈127pt wide, and the old
  // 80pt floor pushed this row 17pt past the card, so the rounded clip cut
  // "只读预览" in half. Narrow sheets fall back to the file name and then to the
  // tag alone — the tab strip above already names the document.
  let budget = width - 64.0
  let measured = if budget < 24.0 {
    @views.row([tag], spacing=4.0, align=Center)
  } else {
    let label = if budget >= 110.0 { path } else { file_name_of(path) }
    @views.row(
      [
        @views.text(
          fit_text(label, fit_budget(budget, 9.5), clean=false),
          role=Caption,
          width=budget,
          height=20.0,
          align=TextStart,
        )
        .font(mono_font(9.5))
        .foreground(ui_faint()),
        @views.spacer(min_length=4.0, weight=1.0),
        tag,
      ],
      spacing=4.0,
      align=Center,
    )
  }
  measured.frame(width~, height=28.0)
}

///|
/// Inactive split panes are read-only: the active pane owns selection, edit
/// transactions and undo history. Clicking anywhere in a pane — its tab strip
/// or its body — makes it active, so reading the other half of a split needs
/// no aim.

///|
/// Read-only Markdown surface shared by the split reading pane and reading
/// mode. It mirrors the editor sheet: the same 16pt frame, 28pt header, 8pt
/// gaps and 680pt measure, so a split window reads as two copies of one page.
fn markdown_pane(
  path : String,
  source : String,
  width : Double,
  height : Double,
  key_prefix : String,
  font_size : Double,
  group? : Int32,
) -> @core.View[Msg] {
  @views.scroll_view(
    @moui_richtext.markdown_viewer(
      source=display_source_with_wikilinks(source),
      size=@core.Size::new(width~, height=0.0),
      font=ui_font(font_size),
      palette=Some(rich_text_palette()),
      foreground=ui_text(),
      background=@core.Brush::solid(ui_surface()),
      on_link_click=Some(target => pane_link_message(group, path, target)),
      key=Some(key_prefix + path),
    ),
    width~,
    height~,
  )
}

///|
/// A link click inside a background pane focuses that pane before navigating,
/// so the target opens where the reader clicked instead of replacing the
/// active pane's document.
fn pane_link_message(group : Int32?, path : String, target : String) -> Msg {
  match group {
    Some(group_index) => LinkTargetClickedInGroup(group_index, path, target)
    None => LinkTargetClicked(path, target)
  }
}

///|
fn read_only_pane(
  model : AppModel,
  path : String,
  group_index : Int32,
  width : Double,
  height : Double,
) -> @core.View[Msg] {
  let doc = match model.store.get(path) {
    Some(doc) => doc
    None =>
      return @views.center(
        label("点击标签载入 " + path, 12.0, ui_faint()),
        width~,
        height~,
      )
  }
  // The preview sheet uses the same width arithmetic as the focused pane's
  // reading sheet (width - 34), so the same note wraps identically on both
  // sides of the split and focusing a pane never reflows its text.
  let inner_width = (width - 34.0).max(120.0)
  let inner_height = (height - 32.0).max(120.0)
  let body_height = (inner_height - 45.0).max(120.0)
  // Only prose honours the reading-width cap and gets centered; code and plain
  // text fill the pane so their first column stays pinned to the left edge.
  let body_width = if doc.kind is @domain.Markdown {
    inner_width.min(model.settings.reading_width)
  } else {
    inner_width
  }
  let body = if doc.kind is @domain.Markdown {
    markdown_pane(
      path,
      doc.draft,
      body_width,
      body_height,
      "preview:",
      15.0,
      group=group_index,
    )
  } else if doc.kind is @domain.Code {
    let lines = code_lines(path, doc.draft)
    @views.virtual_list(
      lines,
      line => line.number.to_string(),
      line => code_preview_line(line, body_width),
      item_height=19.0,
      viewport_height=body_height,
      spacing=0.0,
      overscan=24,
      offset=@core.Point::new(x=0.0, y=0.0),
      on_scroll=offset => CodeScrolled(offset.y),
    )
  } else if doc.kind is @domain.Image {
    @views.center(
      @views.image(path, width=body_width, height=body_height),
      width=body_width,
      height=body_height,
    )
  } else {
    @views.scroll_view(
      @views.text(
        doc.draft,
        role=Body,
        width=body_width,
        height=0.0,
        align=TextStart,
      )
      .font(mono_font(12.5))
      .foreground(ui_text()),
      width=body_width,
      height=body_height,
    )
  }
  @views.container(
    @views.column(
      [
        preview_header(path, inner_width),
        @views.divider(axis=Horizontal, color=ui_border(), inset=0.0),
        @views.row(
          [
            @views.spacer(min_length=0.0, weight=1.0),
            body.frame(width=body_width, height=body_height),
            @views.spacer(min_length=0.0, weight=1.0),
          ],
          spacing=0.0,
          justify=@style.Start,
        ).expanded(),
      ],
      spacing=8.0,
      justify=@style.Start,
    ).frame(width=inner_width, height=inner_height),
    width~,
    height~,
    background=ui_transparent(),
    corner_radius=0.0,
    border=None,
    padding=16.0,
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
    let empty_pane = @views.center(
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
          .foreground(ui_faint()),
          @views.text(
            "点击文件栏、⌘P 或下方按钮打开",
            role=Caption,
            width=260.0,
            height=20.0,
            align=TextCenter,
          )
          .font(ui_font(10.5))
          .foreground(ui_faint()),
          @views.row(actions, spacing=6.0),
        ],
        spacing=10.0,
        align=Center,
      ),
      width~,
      height~,
    )
    if group_index == model.layout.active_group {
      return empty_pane
    }
    return empty_pane.on_tap(FocusGroup(group_index))
  }
  let active = group_index == model.layout.active_group
  if active {
    editor_area(model, width, height)
  } else {
    // Every pixel of a background pane is a focus target: a plain click in the
    // body raises the pane, and link taps focus first before navigating.
    read_only_pane(model, path, group_index, width, height).on_tap(
      FocusGroup(group_index),
    )
  }
}

///|
/// Each pane is one island: the tab strip and the sheet share a rounded
/// surface, so a split window reads as two floating cards instead of a tiled
/// grid.
fn editor_card(
  model : AppModel,
  group_index : Int32,
  width : Double,
  height : Double,
) -> @core.View[Msg] {
  let inner_width = (width - 2.0).max(160.0)
  let pane_height = (height - 41.0).max(160.0)
  // The strip and the sheet are opaque, so they would paint over the card's
  // rounded corners. Clip the island's content to the inner radius instead of
  // shrinking the panes, which keeps the split geometry exact.
  @views.container(
    @views.rounded_clip(
      @views.column(
        [
          tab_strip(model, group_index, inner_width),
          @views.divider(axis=Horizontal, color=ui_border_soft(), inset=0.0),
          pane_view(model, group_index, inner_width, pane_height).expanded(),
        ],
        spacing=0.0,
        justify=@style.Start,
      ).frame(width=inner_width, height=(height - 2.0).max(160.0)),
      radius=9.0,
    ),
    width~,
    height~,
    background=ui_surface(),
    corner_radius=10.0,
    border=Some(
      @core.BorderStyle::new(brush=@core.Brush::solid(ui_border()), width=1.0),
    ),
    padding=0.0,
  )
}

///|
fn editor_workspace(
  model : AppModel,
  width : Double,
  height : Double,
) -> @core.View[Msg] {
  let count = model.layout.groups.length()
  if count < 2 {
    editor_card(model, 0, width, height).expanded()
  } else {
    let gutter = 8.0
    let available = (width - gutter * (count - 1).to_double()).max(200.0)
    let shares = model.layout.pane_shares()
    let cards : Array[@core.View[Msg]] = []
    for index in 0..<count {
      if index > 0 {
        cards.push(
          resize_handle(
            model,
            ResizeTarget::ResizeSplit(index - 1),
            width,
            height,
          ),
        )
      }
      let share = if index < shares.length() { shares[index] } else { 0.0 }
      cards.push(editor_card(model, index, available * share, height))
    }
    @views.row(cards, spacing=0.0, align=@style.Stretch).expanded()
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
  let active_view = match
    model.layout.groups[model.layout.active_group].active_tab() {
    Some(tab) => Some(tab.view)
    None => None
  }
  match doc {
    Some(doc) =>
      if is_remote_path(path) {
        // Remote documents are read-only previews regardless of their kind, so
        // even markdown opens in the source viewer instead of the note editor.
        code_viewer(model, doc, width, height)
      } else if doc.kind is @domain.Markdown {
        note_editor(model, doc, width, height)
      } else if @domain.classify_path(path) is @domain.Code {
        if active_view is Some(@workbench.CodeEdit) {
          code_editor(doc, width, height)
        } else {
          code_viewer(model, doc, width, height)
        }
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
              label(path, 14.0, ui_text()),
              @views.text(
                doc.draft,
                role=Body,
                width=(width - 32.0).max(200.0),
                height=0.0,
                align=TextStart,
              )
              .font(mono_font(12.5))
              .foreground(ui_text()),
            ],
            spacing=8.0,
          ),
          width~,
          height~,
        )
      }
    None => label("正在读取 " + path + " …", 13.0, ui_muted())
  }
}

///|
fn app_bar(model : AppModel, width : Double) -> @core.View[Msg] {
  let path = model.active_path()
  let back = @views.button(
      "‹",
      on_click=BackRequested,
      variant=Ghost,
      style=quiet_button_style(),
      width=30.0,
      height=28.0,
    )
    .disabled(disabled=!model.history.can_go_back())
    .accessibility_label("后退")
  let forward = @views.button(
      "›",
      on_click=ForwardRequested,
      variant=Ghost,
      style=quiet_button_style(),
      width=30.0,
      height=28.0,
    )
    .disabled(disabled=!model.history.can_go_forward())
    .accessibility_label("前进")
  let nav_group = @views.container(
    @views.row([back, forward], spacing=0.0, align=Center),
    width=64.0,
    height=30.0,
    background=ui_surface_alt(),
    corner_radius=7.0,
    border=Some(
      @core.BorderStyle::new(
        brush=@core.Brush::solid(ui_border_soft()),
        width=1.0,
      ),
    ),
    padding=1.0,
  )
  let search = @views.container(
    @views.row(
      [
        @views.text(
          "⌕",
          role=Caption,
          width=16.0,
          height=18.0,
          align=TextCenter,
        )
        .font(ui_font(13.0))
        .foreground(ui_faint()),
        @views.text(
          "搜索或跳转…",
          role=Caption,
          width=120.0,
          height=18.0,
        )
        .font(ui_font(11.5))
        .foreground(ui_muted()),
        @views.spacer(min_length=4.0, weight=1.0),
        keycap("⌘P", 30.0),
      ],
      spacing=6.0,
      align=Center,
    ),
    width=196.0,
    height=30.0,
    background=ui_surface_alt(),
    corner_radius=7.0,
    border=Some(
      @core.BorderStyle::new(
        brush=@core.Brush::solid(ui_border_soft()),
        width=1.0,
      ),
    ),
    padding=6.0,
  ).on_tap(PaletteOpen(PaletteMode::Files))
  let brand = @views.row(
    [
      brand_mark(24.0),
      @views.column(
        [
          @views.text("MoSpace", role=Title, width=92.0, height=21.0)
          .font(serif_font(17.0))
          .foreground(ui_text()),
          @views.text(
            workspace_label(model.root),
            role=Caption,
            width=128.0,
            height=15.0,
            align=TextStart,
          )
          .font(ui_font(10.0))
          .foreground(ui_muted()),
        ],
        spacing=0.0,
        align=@style.Start,
      ),
    ],
    spacing=9.0,
    align=Center,
  )
  @views.container(
    @views.row(
      [
        // The unified titlebar overlays this row with AppKit's traffic lights.
        // Reserve their cluster plus a full gap; 66pt left the brand mark
        // almost touching the buttons and read as one crowded block.
        @views.container(
          @views.empty(),
          width=96.0,
          height=1.0,
          background=ui_transparent(),
          padding=0.0,
        ),
        brand,
        @views.spacer(min_length=10.0, weight=1.0),
        nav_group,
        search,
        @views.container(
          @views.row(
            [
              @views.text("命令", role=Caption, width=24.0, height=18.0)
              .font(ui_font(11.5))
              .foreground(ui_muted()),
              keycap("⌘⇧P", 40.0),
            ],
            spacing=6.0,
            align=Center,
          ),
          width=88.0,
          height=30.0,
          background=ui_surface_alt(),
          corner_radius=7.0,
          border=Some(
            @core.BorderStyle::new(
              brush=@core.Brush::solid(ui_border_soft()),
              width=1.0,
            ),
          ),
          padding=6.0,
        )
        .on_tap(PaletteOpen(PaletteMode::Commands))
        .accessibility_label("命令面板 ⌘⇧P"),
        @views.container(
          @views.empty(),
          width=1.0,
          height=18.0,
          background=ui_border_soft(),
          padding=0.0,
        ),
        @views.button(
          if model.focus_mode {
            "退出专注"
          } else {
            "专注"
          },
          on_click=ToggleFocusMode,
          variant=if model.focus_mode { Outline } else { Ghost },
          style=quiet_button_style(),
          width=72.0,
          height=30.0,
        ).accessibility_label(
          if model.focus_mode {
            "退出专注模式"
          } else {
            "进入专注模式"
          },
        ),
        @views.button(
          "▤",
          on_click=TerminalToggle,
          variant=if model.terminal_open { Outline } else { Ghost },
          style=quiet_button_style(),
          width=32.0,
          height=30.0,
        ).accessibility_label("终端面板"),
        @views.button(
          "⇄",
          on_click=RemoteToggle,
          variant=if model.sidebar_tab is Remote &&
            model.layout.show_left &&
            !model.focus_mode {
            Outline
          } else {
            Ghost
          },
          style=quiet_button_style(),
          width=32.0,
          height=30.0,
        ).accessibility_label("远程文件夹"),
        @views.button(
          "⚙",
          on_click=SettingsOpen,
          variant=Ghost,
          style=quiet_button_style(),
          width=32.0,
          height=30.0,
        ).accessibility_label("设置"),
        @views.button(
          "新建",
          on_click=NewNoteRequested,
          variant=Tonal,
          width=58.0,
          height=30.0,
        ),
        @views.button(
          "保存",
          on_click=SaveRequested(path),
          variant=Outline,
          width=56.0,
          height=30.0,
        ).disabled(disabled=path == ""),
        @views.button(
          "打开目录",
          on_click=OpenFolderRequested,
          variant=Primary,
          width=84.0,
          height=30.0,
        ),
      ],
      spacing=8.0,
      align=Center,
      justify=@style.Start,
    ).frame(width=(width - 20.0).max(400.0), height=32.0),
    width~,
    height=48.0,
    background=ui_surface(),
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
  let path_width = if width * 0.28 > 320.0 {
    320.0
  } else {
    (width * 0.28).max(110.0)
  }
  let status_width = if width - path_width - 300.0 > 140.0 {
    width - path_width - 300.0
  } else {
    140.0
  }
  let dot = @views.container(
    @views.empty(),
    width=6.0,
    height=6.0,
    background=if model.status_error { ui_danger() } else { ui_accent() },
    corner_radius=3.0,
    padding=0.0,
  )
  let separator = @views.container(
    @views.empty(),
    width=1.0,
    height=12.0,
    background=ui_border(),
    padding=0.0,
  )
  let dirty_badge = if dirty {
    @views.text("● 未保存", role=Caption, width=54.0, height=18.0)
    .font(ui_font(10.0))
    .foreground(ui_danger())
  } else {
    @views.empty()
  }
  let stats = if note_stats == "" {
    @views.empty()
  } else {
    @views.row(
      [
        @views.text(
          note_stats,
          role=Caption,
          width=104.0,
          height=18.0,
          align=TextEnd,
        )
        .font(ui_font(10.0))
        .foreground(ui_faint()),
        separator,
      ],
      spacing=8.0,
      align=Center,
    )
  }
  @views.container(
    @views.row(
      [
        dot,
        @views.text(
          if path == "" {
            "未打开文件"
          } else {
            path
          },
          role=Caption,
          width=path_width,
          height=18.0,
          align=TextStart,
        )
        .font(mono_font(10.0))
        .foreground(ui_muted()),
        dirty_badge,
        separator,
        @views.text(
          model.status,
          role=Caption,
          width=status_width,
          height=18.0,
          align=TextStart,
        )
        .font(ui_font(10.5))
        .foreground(if model.status_error { ui_danger() } else { ui_muted() }),
        @views.spacer(min_length=8.0, weight=1.0),
        stats,
        @views.text(
          "索引 " + model.index.documents().length().to_string(),
          role=Caption,
          width=52.0,
          height=18.0,
          align=TextEnd,
        )
        .font(ui_font(10.0))
        .foreground(ui_faint()),
        @views.text(
          "组 " +
          (model.layout.active_group + 1).to_string() +
          "/" +
          model.layout.groups.length().to_string(),
          role=Caption,
          width=44.0,
          height=18.0,
          align=TextEnd,
        )
        .font(ui_font(10.0))
        .foreground(ui_faint()),
        @views.text(
          "标签 " + group.tabs.length().to_string(),
          role=Caption,
          width=48.0,
          height=18.0,
          align=TextEnd,
        )
        .font(ui_font(10.0))
        .foreground(ui_faint()),
      ],
      spacing=8.0,
      align=Center,
    ).frame(width=(width - 12.0).max(320.0), height=18.0),
    width~,
    height=26.0,
    background=ui_surface_alt(),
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
      background=if active { ui_accent() } else { ui_border() },
      padding=0.0,
    ),
    width=8.0,
    height~,
    background=if active { ui_accent_soft() } else { ui_background() },
    padding=0.0,
  )
  .cursor(@core.CursorStyle::Icon(@core.CursorIcon::CursorColResize))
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
  let terminal_height = if model.terminal_open {
    model.terminal_height
  } else {
    0.0
  }
  let terminal_seam = if model.terminal_open { 8.0 } else { 0.0 }
  let main_height = (viewport_height -
  48.0 -
  26.0 -
  2.0 -
  terminal_height -
  terminal_seam).max(240.0)
  let pad = 8.0
  let gutter = 8.0
  let focus = model.focus_mode
  let show_rail = !focus
  let show_left = model.layout.show_left && !focus
  let show_right = model.layout.show_right && !focus
  let rail_width = if show_rail { 56.0 } else { 0.0 }
  // The content region is paper: every column is an island card floating on it
  // with an 8pt margin, so the three surfaces share one baseline at the bottom
  // and never leave an empty band next to the status bar.
  let content_width = (viewport_width - rail_width - pad * 2.0).max(320.0)
  let card_height = (main_height - pad * 2.0).max(200.0)
  let right_panel_width = if show_right { inspector_width(model) } else { 0.0 }
  let left_desired = if show_left { model.layout.left_width } else { 0.0 }
  let left_gutter = if show_left { gutter } else { 0.0 }
  let right_gutter = if show_right { gutter } else { 0.0 }
  // Keep at least 320pt for the editor. When the window is too narrow for the
  // requested side widths, scale both columns instead of pushing the center
  // off-screen.
  let side_budget = (content_width - left_gutter - right_gutter - 320.0).max(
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
  let center_width = (content_width -
  left_width -
  left_gutter -
  right_width -
  right_gutter).max(320.0)
  // Focus mode drops the rail and both columns, then centres a single sheet
  // capped at a comfortable measure so text does not run edge to edge.
  let focus_width = content_width.min(1040.0).max(320.0)
  let cards : Array[@core.View[Msg]] = []
  if show_left {
    cards.push(sidebar(model, left_width, card_height))
    cards.push(resize_handle(model, ResizeTarget::ResizeLeft, 0.0, card_height))
  }
  if focus {
    cards.push(@views.spacer(min_length=0.0, weight=1.0))
    cards.push(
      editor_workspace(model, focus_width, card_height).frame(
        width=focus_width,
        height=card_height,
      ),
    )
    cards.push(@views.spacer(min_length=0.0, weight=1.0))
  } else {
    cards.push(editor_workspace(model, center_width, card_height))
  }
  if show_right {
    cards.push(
      resize_handle(model, ResizeTarget::ResizeRight, 0.0, card_height),
    )
    cards.push(inspector(model, right_width, card_height))
  }
  let island_row = @views.row(cards, spacing=0.0, align=@style.Stretch).frame(
    width=content_width,
    height=card_height,
  )
  let main_area = @views.container(
    island_row,
    width=viewport_width - rail_width,
    height=main_height,
    background=ui_background(),
    padding=pad,
  )
  let main_children : Array[@core.View[Msg]] = []
  if show_rail {
    main_children.push(activity_rail(model, main_height))
  }
  main_children.push(main_area)
  let main = @views.row(main_children, spacing=0.0, align=@style.Stretch).frame(
    width=viewport_width,
    height=main_height,
  )
  let content_children : Array[@core.View[Msg]] = [
    app_bar(model, viewport_width).frame(height=48.0),
    @views.divider(axis=Horizontal, color=ui_border(), inset=0.0),
    main,
  ]
  if model.terminal_open {
    content_children.push(terminal_resize_handle(model, viewport_width))
    content_children.push(
      terminal_panel(model, viewport_width, terminal_height),
    )
  }
  content_children.push(
    @views.divider(axis=Horizontal, color=ui_border(), inset=0.0),
  )
  content_children.push(status_bar(model, viewport_width).frame(height=26.0))
  let content = @views.column(content_children, spacing=0.0)
    .frame(width=viewport_width, height=viewport_height)
    .on_file_drop((paths, _) => {
      ImportFilesRequested(paths, default_import_folder(model))
    })
  let background = @views.container(
    @views.empty(),
    width=viewport_width,
    height=viewport_height,
    background=ui_background(),
    padding=0.0,
  )
  // While the palette is modal, the background subtree must not receive
  // keyboard activation (for example Enter closing the focused tab). The
  // overlay remains fully interactive; global shortcuts still dispatch.
  let base = @views.stack([background, content])
  let base = base.disabled(disabled=model.palette_open || model.settings_open)
  app_overlay_host(base, model).theme(app_theme())
}
