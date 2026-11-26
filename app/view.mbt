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
/// One open icon vocabulary for every path in the app. The file kind chooses
/// the Lucide glyph; folders are handled separately because their icon also
/// carries the open/closed state.
fn path_icon(path : String) -> String {
  match @domain.classify_path(path) {
    @domain.Markdown => "file-text"
    @domain.Code => "code"
    @domain.Image => "image"
    _ => "file"
  }
}

///|
fn tree_icon(row : TreeRow, open : Bool) -> String {
  if row.is_dir {
    if open {
      "folder-open"
    } else {
      "folder"
    }
  } else {
    path_icon(row.path)
  }
}

///|
/// A filled state dot (unsaved, activity, connection) drawn as a shape rather
/// than a text character so its size and weight stay stable across fonts.
fn status_dot(size : Double, color : @core.Color) -> @core.View[Msg] {
  @views.container(
    @views.empty(),
    width=size,
    height=size,
    background=color,
    corner_radius=size / 2.0,
    padding=0.0,
  )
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
      @views.container(
        app_icon(
          tree_icon(row, open),
          13.0,
          if active {
            ui_accent()
          } else {
            ui_muted()
          },
          row.label,
        ),
        width=16.0,
        height=20.0,
        background=ui_transparent(),
        padding=0.0,
      ),
      @views.text(
        row.label,
        role=Body,
        width=(width - indent - 28.0).max(80.0),
        height=20.0,
        align=TextStart,
      )
      .font(ui_font(13.0))
      .foreground(if active { ui_accent() } else { ui_text() }),
    ],
    spacing=5.0,
    align=Center,
  ).frame(width=(width - indent * 2.0).max(120.0), height=20.0)
  let action = if row.is_dir {
    ToggleDir(row.path)
  } else {
    SelectFile(row.path)
  }
  let kind = if row.is_dir {
    trm(model, "文件夹 ", "Folder ")
  } else {
    trm(model, "文件 ", "File ")
  }
  let expanded_text = if row.is_dir {
    if open {
      trm(model, "，已展开", ", expanded")
    } else {
      trm(model, "，已折叠", ", collapsed")
    }
  } else {
    ""
  }
  let label = kind +
    row.path +
    expanded_text +
    (if active {
      trm(model, "，当前打开", ", currently open")
    } else {
      ""
    })
  let base = @views.container(
    @views.padding_xy(content, horizontal=indent, vertical=3.0),
    width~,
    height=26.0,
    background=if active {
      ui_accent_soft()
    } else if model.tree_active == row.path || model.hover_key == key {
      // The keyboard cursor keeps a dim background where it was left, the way
      // VSCode's explorer does: the open document keeps its accent fill, and
      // the cursor row is a separate, lighter mark.
      ui_hover()
    } else {
      ui_surface()
    },
    corner_radius=5.0,
    padding=0.0,
  )
  let view = action_control(
    base,
    action,
    label,
    key~,
    role=@core.SemanticsRole::TreeItem,
    selected=Some(active),
    expanded=if row.is_dir { Some(open) } else { None },
    radius=5.0,
    on_key=Some(event => tree_nav_message(row.path, event)),
  )
  view
  .on_secondary_tap(ContextMenuOpened(ContextFile(row.path, row.is_dir)))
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
          trm(
            model, "此目录暂无可见文件。", "No visible files in this folder.",
          ),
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
  .semantics_role(@core.SemanticsRole::Tree)
  .accessibility_label(trm(model, "文件树", "File tree"))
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
    let label = if hit.line > 0 {
      hit.title +
      trm(model, "，", ", ") +
      hit.path +
      trm(model, "，第 ", ", line ") +
      hit.line.to_string() +
      trm(model, " 行", "")
    } else {
      hit.title + trm(model, "，", ", ") + hit.path
    }
    rows.push(
      action_control(
        @views.container(
          @views.padding_xy(view, horizontal=8.0, vertical=6.0),
          width~,
          background=ui_surface(),
          corner_radius=6.0,
          padding=0.0,
        ),
        OpenLocation(hit.path, hit.offset),
        label,
        key="search:" + hit.path + ":" + hit.line.to_string(),
        radius=6.0,
      ),
    )
  }
  if rows.length() == 0 && model.search_query != "" {
    rows.push(
      @views.padding(
        @views.text(
          trm(model, "没有匹配结果。", "No matching results."),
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
fn workspace_label(root : String, language : @domain.Language) -> String {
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
    tr(language, "工作空间", "Workspace")
  }
}

///|
fn entry_icon(entry : @filesystem.DirectoryEntry) -> String {
  if entry.is_dir {
    "folder"
  } else {
    path_icon(entry.path)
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
fn entry_kind_label(
  entry : @filesystem.DirectoryEntry,
  language : @domain.Language,
) -> String {
  if entry.is_dir {
    tr(language, "文件夹", "Folder")
  } else {
    match entry.kind {
      @domain.Markdown => tr(language, "笔记", "Note")
      @domain.Code => tr(language, "代码", "Code")
      @domain.Image => tr(language, "图片", "Image")
      _ => tr(language, "文件", "File")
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
/// Reserved width for a square icon slot in the tab strip and sidebar header.
/// Every consumer draws the same 34pt box, so a row of icon controls never
/// drifts past the card edge when a label would otherwise make MoUI measure a
/// wider button than its declared slot.
const ICON_SLOT_WIDTH : Double = 34.0

///|
/// The window's stacked bands. A 48pt titlebar with 30pt glyphs read as a lid
/// sitting on the app rather than as chrome, and the 56pt rail put a wide band
/// of empty gray beside every icon. Both now hold their glyphs at the status
/// bar's own weight, which hands the editor ~6pt of height and 12pt of width.
const TITLEBAR_HEIGHT : Double = 42.0

///|
const RAIL_WIDTH : Double = 44.0

///|
const RAIL_ITEM_SIZE : Double = 32.0

///|
/// The sidebar search box sits at the top of the file tree, so it has to read as
/// a field and not as a 30pt strip: at 30 the field's own 4pt vertical inset
/// leaves a 10pt caret, which is why the cursor looked like a stub. 34 gives a
/// 14pt caret and still fits the header band of a 240pt-wide sidebar.
const SEARCH_FIELD_HEIGHT : Double = 34.0

///|
/// The trash row under the tree: tall enough for a 13pt glyph and its label,
/// short enough that it never competes with the tree above it.
const TRASH_ENTRY_HEIGHT : Double = 26.0

///|
fn file_view_toggle(model : AppModel) -> @core.View[Msg] {
  let grid = model.file_view_mode is Grid
  icon_button(
    model,
    if grid {
      "list"
    } else {
      "grid-3x3"
    },
    SetFileViewMode(if grid { FileViewMode::List } else { FileViewMode::Grid }),
    if grid {
      trm(model, "切换文件列表视图", "Switch to file list view")
    } else {
      trm(model, "切换文件图标视图", "Switch to file grid view")
    },
    ICON_SLOT_WIDTH,
    26.0,
    scope="sidebar",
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
    workspace_label(model.root, model.settings.language)
  } else {
    folder
  }
  let header = @views.row(
    [
      icon_button(
        model,
        "chevron-left",
        GridFolderUp,
        trm(model, "返回上一级目录", "Back to parent folder"),
        26.0,
        26.0,
        enabled=folder != "",
        scope="file-grid",
      ),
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
        @views.container(
          app_icon(
            entry_icon(entry),
            if entry.is_dir {
              26.0
            } else {
              24.0
            },
            if active {
              ui_accent()
            } else {
              entry_icon_color(entry)
            },
            entry.name,
          ),
          width=(cell_width - 14.0).max(48.0),
          height=34.0,
          background=ui_transparent(),
          padding=0.0,
        ),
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
          entry_kind_label(entry, model.settings.language),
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
    let base = @views.container(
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
    let label = (if entry.is_dir {
        trm(model, "文件夹 ", "Folder ")
      } else {
        trm(model, "文件 ", "File ")
      }) +
      entry.name +
      (if active {
        trm(model, "，当前打开", ", currently open")
      } else {
        ""
      })
    let card = action_control(
        base,
        if entry.is_dir {
          GridFolderChanged(entry.path)
        } else {
          SelectFile(entry.path)
        },
        label,
        key~,
        role=@core.SemanticsRole::Cell,
        selected=Some(active),
        radius=8.0,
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
            trm(model, "此文件夹为空", "This folder is empty"),
            role=Body,
            width=(width - 20.0).max(120.0),
            height=22.0,
            align=TextCenter,
          )
          .font(ui_font(12.0))
          .foreground(ui_muted()),
          @views.text(
            trm(
              model, "拖入文件，或点击上方「导入」。", "Drop files here, or use Import.",
            ),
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
              trm(
                model, "拖入文件即可导入到当前文件夹", "Drop files to import them here",
              ),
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
  language~ : @domain.Language = @domain.Zh,
) -> @core.View[Msg] {
  let title = tab.display_label(language)
  let base = @views.container(
    @views.text(title, role=Caption, width~, height=20.0, align=TextCenter)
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
  )
  action_control(
    base,
    SetSidebarTab(tab),
    title,
    key="sidebar-tab:" + tab.label(),
    role=@core.SemanticsRole::Tab,
    selected=Some(active),
    radius=5.0,
  )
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
  // Remote browsing is an activity-rail destination now, the way VS Code's
  // remote explorer is: the sidebar renders it as its own view instead of a
  // third segment beside 文件/标签, and its header doubles as the view title
  // bar carrying the way back to the local tree.
  let remote_mode = model.sidebar_tab is Remote
  let search = @views.text_field(
    model.search_query,
    on_input=query => SearchChanged(query),
    on_submit=Some(SearchOpenFirst),
    placeholder=trm(
      model, "搜索…（path: tag: type:）", "Search… (path: tag: type:)",
    ),
    width=inner,
    height=SEARCH_FIELD_HEIGHT,
    style=panel_field_style(12.5),
  ).accessibility_label(
    trm(
      model, "搜索工作空间，支持路径、标签和类型", "Search the workspace by path, tag and type",
    ),
  )
  let header = if remote_mode {
    let host = if model.remote_root_host != "" {
      model.remote_root_host
    } else {
      model.remote_host
    }
    @views.row(
      [
        app_icon(
          "server",
          13.0,
          ui_muted(),
          trm(model, "远程资源管理器", "Remote explorer"),
        ),
        @views.text(
          if host == "" {
            trm(model, "远程", "Remote")
          } else {
            trm(model, "远程 · ", "Remote · ") + host
          },
          role=Body,
          width=(inner - 52.0).max(80.0),
          height=22.0,
        )
        .font(ui_font(12.0))
        .foreground(ui_text()),
        @views.spacer(min_length=4.0, weight=1.0),
        icon_button(
          model,
          "arrow-left",
          SetSidebarTab(SidebarTab::Files),
          trm(model, "返回文件列表", "Back to files"),
          26.0,
          26.0,
          scope="sidebar",
        ),
      ],
      spacing=4.0,
      align=Center,
    ).frame(width=inner, height=26.0)
  } else {
    @views.row(
      [
        @views.text(
          workspace_label(model.root, model.settings.language),
          role=Body,
          width=(inner - 78.0).max(80.0),
          height=22.0,
        )
        .font(ui_font(12.5))
        .foreground(ui_text()),
        @views.spacer(min_length=4.0, weight=1.0),
        icon_button(
          model,
          "download",
          ImportFileRequested,
          trm(model, "导入文件", "Import files"),
          28.0,
          26.0,
          scope="sidebar",
        ),
        icon_button(
          model,
          "refresh-cw",
          RefreshRequested,
          trm(model, "刷新工作空间", "Refresh workspace"),
          28.0,
          26.0,
          scope="sidebar",
        ),
      ],
      spacing=2.0,
      align=Center,
    ).frame(width=inner, height=26.0)
  }
  let track_width = sidebar_track_width(inner)
  // 文件/标签 share the track now that 远程 lives on the activity rail.
  let segment_width = ((track_width - 6.0) / 2.0).max(46.0)
  let track = @views.container(
    @views.row(
      [
        sidebar_tab_button(
          SidebarTab::Files,
          segment_width,
          model.sidebar_tab is Files,
          language=model.settings.language,
        ),
        sidebar_tab_button(
          SidebarTab::Tags,
          segment_width,
          model.sidebar_tab is Tags,
          language=model.settings.language,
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
  let body_height = (height -
  158.0 -
  (SEARCH_FIELD_HEIGHT - 30.0) -
  TRASH_ENTRY_HEIGHT -
  6.0).max(110.0)
  let body = if remote_mode {
    // The remote view is mounted below with its own height; building the
    // panel twice would flatten the tree rows twice per frame.
    @views.empty()
  } else if model.search_query != "" {
    search_results(model, inner, body_height)
  } else if model.sidebar_tab is Remote {
    remote_panel(model, inner, body_height)
  } else if model.sidebar_tab is Trash {
    trash_panel(model, inner, body_height)
  } else if model.sidebar_tab is Tags {
    tag_panel(model, inner, body_height)
  } else if model.file_view_mode is Grid {
    file_grid_panel(model, inner, body_height)
  } else {
    tree_list(model, inner, body_height)
  }
  let section = if model.search_query != "" {
    trm(model, "搜索结果", "Search results")
  } else if model.sidebar_tab is Files && model.file_view_mode is Grid {
    trm(model, "图标视图", "Grid view")
  } else {
    model.sidebar_tab.display_label(model.settings.language)
  }
  let section_count = if model.search_query != "" {
    model.search_results.length()
  } else if model.sidebar_tab is Remote {
    remote_visible_count(model)
  } else if model.sidebar_tab is Trash {
    model.trash_entries.length()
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
  // Trash sits under the tree, the same place files are deleted from, instead
  // of occupying a fourth segment the track cannot fit. The footer also
  // carries the count, so a full trash is visible without opening it.
  let trash_key = "sidebar:trash"
  let trash_active = model.sidebar_tab is Trash
  let trash_footer = action_control(
      @views.container(
        @views.row(
          [
            app_icon(
              "trash-2",
              13.0,
              if trash_active {
                ui_accent()
              } else {
                ui_muted()
              },
              trm(model, "回收站", "Trash"),
            ),
            @views.text(
              trm(model, "回收站", "Trash"),
              role=Caption,
              width=(inner - 110.0).max(60.0),
              height=18.0,
              align=TextStart,
            )
            .font(ui_font(11.0))
            .foreground(if trash_active { ui_accent() } else { ui_muted() }),
            @views.spacer(min_length=4.0, weight=1.0),
            count_pill(model.trash_entries.length().to_string(), false),
          ],
          spacing=6.0,
          align=Center,
        ),
        width=inner,
        height=TRASH_ENTRY_HEIGHT,
        background=if trash_active {
          ui_accent_soft()
        } else if model.hover_key == trash_key {
          ui_hover()
        } else {
          ui_surface_alt()
        },
        corner_radius=6.0,
        padding=6.0,
      ),
      SetSidebarTab(SidebarTab::Trash),
      trm(
        model, "回收站，删除的文件可以恢复", "Trash: deleted files can be restored",
      ),
      key=trash_key,
      radius=6.0,
      selected=Some(trash_active),
    )
    .on_hover(inside => RowHover(trash_key, inside))
    .cursor(@core.CursorStyle::Icon(@core.CursorIcon::CursorPointer))
  // The remote view drops the local chrome (tabs, search, section count and
  // the trash footer): its own host field, path row and status line already
  // describe it, and a search box that only matched local files would be a
  // trap. The header's back arrow is the way out.
  let children : Array[@core.View[Msg]] = [header]
  if remote_mode {
    children.push(
      @views.divider(axis=Horizontal, color=ui_border_soft(), inset=0.0),
    )
    children.push(remote_panel(model, inner, (height - 44.0).max(160.0)))
  } else {
    children.push(tabs)
    children.push(search)
    children.push(
      @views.divider(axis=Horizontal, color=ui_border_soft(), inset=0.0),
    )
    children.push(section_row)
    children.push(body)
    children.push(trash_footer)
  }
  @views.container(
    @views.column(children, spacing=6.0, justify=@style.Start).expanded(),
    width~,
    height~,
    background=ui_surface(),
    corner_radius=10.0,
    border=Some(
      @core.BorderStyle::new(brush=@core.Brush::solid(ui_border()), width=1.0),
    ),
    padding=10.0,
  )
  .on_file_drop((paths, _) => {
    ImportFilesRequested(paths, default_import_folder(model))
  })
  .semantics_role(@core.SemanticsRole::Navigation)
  .accessibility_label(trm(model, "资源管理器", "Explorer"))
}

///|
/// The vendored Lucide table concatenates each icon's separate `<path>`
/// elements into one path string. A path that begins with a relative `m`
/// then inherits the previous path's current point, so multi-part glyphs
/// (terminal, download, x, pencil) draw detached or outside their frame.
/// Keep corrected markup for those here and fall back to the vendored table
/// for the single-path icons, where concatenation is harmless.
let app_icon_overrides : Array[(String, String)] = [
  ("terminal", "<path d=\"M12 19h8\"/><path d=\"M4 17l6-6-6-6\"/>"),
  (
    "download", "<path d=\"M12 15V3\"/><path d=\"M21 15v4a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2v-4\"/><path d=\"M7 10l5 5 5-5\"/>",
  ),
  ("x", "<path d=\"M18 6L6 18\"/><path d=\"M6 6l12 12\"/>"),
  (
    "pencil", "<path d=\"M21.174 6.812a1 1 0 0 0-3.986-3.987L3.842 16.174a2 2 0 0 0-.5.83l-1.321 4.352a.5.5 0 0 0 .623.622l4.353-1.32a2 2 0 0 0 .83-.497z\"/><path d=\"M15 5l4 4\"/>",
  ),
  (
    "undo-2", "<path d=\"M9 14 4 9l5-5\"/><path d=\"M4 9h10.5a5.5 5.5 0 0 1 5.5 5.5a5.5 5.5 0 0 1-5.5 5.5H11\"/>",
  ),
  (
    "redo-2", "<path d=\"m15 14 5-5-5-5\"/><path d=\"M20 9H9.5A5.5 5.5 0 0 0 4 14.5A5.5 5.5 0 0 0 9.5 20H13\"/>",
  ),
]

///|
fn app_icon(
  name : String,
  size : Double,
  color : @core.Color,
  label : String,
) -> @core.View[Msg] {
  for pair in app_icon_overrides {
    if pair.0 == name {
      return @views.icon_svg(
        "<svg viewBox=\"0 0 24 24\">" + pair.1 + "</svg>",
        size~,
        color~,
        label~,
      )
    }
  }
  @views.lucide_icon(name, size~, color~, label~)
}

///|
/// Hover and tooltip key for one icon control. The label alone is not unique:
/// the titlebar and the tab strip both carry "New note", and two split panes
/// carry their own "Copy all". Two controls sharing a key share one hover
/// state, so hovering either one popped both tooltips and lit both buttons.
/// The scope names the region (titlebar, tabs:<group>, doc:<path>,
/// terminal:<pane>), which keeps every control on screen distinct.
fn icon_key(scope : String, label : String) -> String {
  "icon:" + scope + ":" + label
}

///|
/// A square icon control for titlebar, tab strips and the terminal header.
/// Lucide vectors hold their weight at 14–18pt far better than text glyphs,
/// and a real hover wash makes icon-only chrome feel clickable rather than
/// decorative. The accessibility label carries the full verb.
fn icon_button(
  model : AppModel,
  icon : String,
  message : Msg,
  label : String,
  width : Double,
  height : Double,
  enabled~ : Bool = true,
  focusable~ : Bool = true,
  scope~ : String = "",
) -> @core.View[Msg] {
  let key = icon_key(scope, label)
  let hovered = model.hover_key == key
  let glyph = app_icon(
    icon,
    (height - 8.0).max(12.0),
    if hovered {
      ui_text()
    } else {
      ui_muted()
    },
    label,
  )
  let base = @views.container(
    glyph,
    width~,
    height~,
    background=if hovered { ui_hover() } else { ui_transparent() },
    corner_radius=6.0,
    padding=0.0,
  )
  // Terminal chrome sits inside the terminal's keyboard surface. A focusable
  // play/stop button would become the key target after a click, so the first
  // typed character went to the button instead of the shell. Non-focusable tap
  // controls keep pointer activation while leaving focus on the surface; they
  // still expose a Button role and label so a screen reader can activate them.
  let view = if focusable {
    action_control(base, message, label, key~, radius=6.0, disabled=!enabled)
  } else {
    let control = base
      .on_tap_with_frame((_, _) => message)
      .semantics_role(@core.SemanticsRole::Button)
      .accessibility_label(label)
    if enabled {
      control
    } else {
      control.disabled(disabled=true)
    }
  }
  let view = view
    .on_hover(inside => RowHover(key, inside))
    .cursor(@core.CursorStyle::Icon(@core.CursorIcon::CursorPointer))
  // Icon-only chrome has no visible verb, so the hover hint is the only way
  // to learn what a 28pt glyph does before clicking it.
  chrome_tooltip(view, label, hovered)
}

///|
/// Hover hint with the app's own chip colors; MoUI's default Overlay token is
/// a light glass that leaves the hint unreadable on dark panes.
fn chrome_tooltip(
  view : @core.View[Msg],
  message : String,
  visible : Bool,
) -> @core.View[Msg] {
  @views.tooltip(view, message, visible~, theme=tooltip_theme())
}

///|
/// Selected variant of `icon_button`: accent glyph on a soft accent wash.
fn icon_button_active(
  model : AppModel,
  icon : String,
  message : Msg,
  label : String,
  width : Double,
  height : Double,
  scope~ : String = "",
) -> @core.View[Msg] {
  let key = icon_key(scope, label)
  let hovered = model.hover_key == key
  let glyph = app_icon(icon, (height - 8.0).max(12.0), ui_accent(), label)
  let base = @views.container(
    glyph,
    width~,
    height~,
    background=if hovered { ui_accent_soft_hover() } else { ui_accent_soft() },
    corner_radius=6.0,
    padding=0.0,
  )
  let view = action_control(
      base,
      message,
      label,
      key~,
      radius=6.0,
      selected=Some(true),
    )
    .on_hover(inside => RowHover(key, inside))
    .cursor(@core.CursorStyle::Icon(@core.CursorIcon::CursorPointer))
  chrome_tooltip(view, label, hovered)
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
    height=16.0,
    background=if active { ui_accent() } else { ui_transparent() },
    corner_radius=2.0,
    padding=0.0,
  )
  let glyph = app_icon(
    icon,
    16.0,
    if active {
      ui_accent()
    } else if hovered {
      ui_text()
    } else {
      ui_muted()
    },
    label,
  )
  let target = @views.container(
    @views.container(
      glyph,
      width=30.0,
      height=30.0,
      background=if active {
        ui_accent_soft()
      } else if hovered {
        ui_hover()
      } else {
        ui_transparent()
      },
      corner_radius=8.0,
      padding=0.0,
    ),
    width=RAIL_ITEM_SIZE,
    height=RAIL_ITEM_SIZE,
    background=ui_transparent(),
    padding=0.0,
  )
  let view = action_control(
      @views.row([mark, target], spacing=0.0, align=Center),
      message,
      label,
      key~,
      radius=9.0,
      selected=Some(active),
    )
    .on_hover(inside => RowHover(key, inside))
    .cursor(@core.CursorStyle::Icon(@core.CursorIcon::CursorPointer))
  chrome_tooltip(view, label, hovered)
}

///|
fn activity_rail(model : AppModel, height : Double) -> @core.View[Msg] {
  @views.container(
    @views.column(
      [
        rail_item(
          model,
          "folder-open",
          OpenFolderRequested,
          false,
          trm(model, "打开工作空间", "Open Workspace"),
        ),
        // A short horizontal rule separates the two rail groups; the old 1x8
        // dash read as a stray speck rather than a deliberate divider.
        @views.container(
          @views.empty(),
          width=20.0,
          height=1.0,
          background=ui_border_soft(),
          padding=0.0,
        ),
        rail_item(
          model,
          "search",
          PaletteOpen(PaletteMode::Files),
          false,
          trm(model, "快速打开", "Quick Open"),
        ),
        // The remote entry lives on the rail, the way VS Code's remote explorer
        // does: one destination that swaps the sidebar over to the ssh tree
        // instead of a segment competing with 文件/标签.
        rail_item(
          model,
          "server",
          RemoteToggle,
          model.sidebar_tab is Remote && model.layout.show_left,
          trm(model, "远程资源管理器", "Remote explorer"),
        ),
        rail_item(
          model,
          "panel-left",
          ToggleSidebar,
          model.layout.show_left,
          trm(
            model, "显示或隐藏文件栏", "Show or hide the file sidebar",
          ),
        ),
        rail_item(
          model,
          "panel-right",
          ToggleInspector,
          model.layout.show_right,
          trm(model, "显示或隐藏检查器", "Show or hide the inspector"),
        ),
        rail_item(
          model,
          "refresh-cw",
          RefreshRequested,
          false,
          trm(model, "刷新工作空间", "Refresh workspace"),
        ),
      ],
      spacing=3.0,
      align=Center,
      justify=@style.Start,
    ).frame(width=RAIL_ITEM_SIZE, height=(height - 8.0).max(120.0)),
    width=RAIL_WIDTH,
    height~,
    background=ui_background(),
    padding=6.0,
  )
}

///|
/// A six-dot grip in the document tab strip and the terminal header. Dragging
/// it hands the pane to the layout update, which hit-tests the pointer against
/// the frames recorded by this render pass. A plain tap still focuses the pane.
fn pane_grip(model : AppModel, pane_id : Int32) -> @core.View[Msg] {
  let dragging = match model.pane_drag {
    Some(drag) => drag.source == pane_id
    None => false
  }
  let key = "pane-grip:" + pane_id.to_string()
  let hovered = model.hover_key == key
  let dot_color = if dragging || hovered { ui_accent() } else { ui_faint() }
  let dot = @views.container(
    @views.empty(),
    width=2.6,
    height=2.6,
    background=dot_color,
    corner_radius=1.3,
    padding=0.0,
  )
  let rows : Array[@core.View[Msg]] = [
    @views.row([dot, dot], spacing=3.0, align=Center),
    @views.row([dot, dot], spacing=3.0, align=Center),
    @views.row([dot, dot], spacing=3.0, align=Center),
  ]
  @views.container(
    @views.column(rows, spacing=2.4, align=Center),
    width=20.0,
    height=26.0,
    background=if dragging {
      ui_accent_soft()
    } else if hovered {
      ui_hover()
    } else {
      ui_transparent()
    },
    corner_radius=5.0,
    padding=0.0,
  )
  .on_drag(event => PaneDrag(pane_id, event.phase, event.position))
  // A grip is a pointer affordance, not a text control. Making its tap
  // focusable turned the grip into the key target after a click, so typing in a
  // freshly focused terminal pane was delivered to the grip instead of the PTY.
  .on_tap_with_frame((_, _) => FocusPane(pane_id))
  .on_hover(inside => RowHover(key, inside))
  .cursor(
    @core.CursorStyle::Icon(
      if dragging {
        @core.CursorIcon::CursorGrabbing
      } else {
        @core.CursorIcon::CursorGrab
      },
    ),
  )
  .accessibility_label(trm(model, "拖动分区", "Drag pane"))
}

///|
/// The live drop preview: tint the half of the target that the pane will split
/// toward, outline the target and show the resulting placement in the centre.
/// A centre drop swaps the two pane views, so it tints the whole target.
fn pane_drop_preview(
  zone : @workbench.PaneDropZone,
  width : Double,
  height : Double,
  language~ : @domain.Language = @domain.Zh,
) -> @core.View[Msg] {
  let half_width = (width * 0.5).max(60.0)
  let half_height = (height * 0.5).max(60.0)
  let wash = ui_accent_soft()
  let band = match zone {
    @workbench.PaneDropZone::Left =>
      @views.row(
        [
          @views.container(
            @views.empty(),
            width=half_width,
            height~,
            background=wash,
            padding=0.0,
          ),
          @views.spacer(min_length=0.0, weight=1.0),
        ],
        spacing=0.0,
        align=@style.Stretch,
      ).frame(width~, height~)
    @workbench.PaneDropZone::Right =>
      @views.row(
        [
          @views.spacer(min_length=0.0, weight=1.0),
          @views.container(
            @views.empty(),
            width=half_width,
            height~,
            background=wash,
            padding=0.0,
          ),
        ],
        spacing=0.0,
        align=@style.Stretch,
      ).frame(width~, height~)
    @workbench.PaneDropZone::Up =>
      @views.column(
        [
          @views.container(
            @views.empty(),
            width~,
            height=half_height,
            background=wash,
            padding=0.0,
          ),
          @views.spacer(min_length=0.0, weight=1.0),
        ],
        spacing=0.0,
      ).frame(width~, height~)
    @workbench.PaneDropZone::Down =>
      @views.column(
        [
          @views.spacer(min_length=0.0, weight=1.0),
          @views.container(
            @views.empty(),
            width~,
            height=half_height,
            background=wash,
            padding=0.0,
          ),
        ],
        spacing=0.0,
      ).frame(width~, height~)
    @workbench.PaneDropZone::Center =>
      @views.container(
        @views.empty(),
        width~,
        height~,
        background=wash,
        padding=0.0,
      )
  }
  let label = match zone {
    @workbench.PaneDropZone::Left => tr(language, "放到左侧", "Place left")
    @workbench.PaneDropZone::Right =>
      tr(language, "放到右侧", "Place right")
    @workbench.PaneDropZone::Up => tr(language, "放到上方", "Place above")
    @workbench.PaneDropZone::Down => tr(language, "放到下方", "Place below")
    @workbench.PaneDropZone::Center =>
      tr(language, "交换位置", "Swap panes")
  }
  let badge = @views.container(
    @views.text(label, role=Caption, width=96.0, height=18.0, align=TextCenter)
    .font(ui_font(11.0))
    .foreground(ui_accent()),
    width=112.0,
    height=30.0,
    background=ui_surface(),
    corner_radius=8.0,
    border=Some(
      @core.BorderStyle::new(brush=@core.Brush::solid(ui_accent()), width=1.0),
    ),
    padding=6.0,
  )
  let centred = @views.column(
    [
      @views.spacer(min_length=0.0, weight=1.0),
      @views.row(
        [
          @views.spacer(min_length=0.0, weight=1.0),
          badge,
          @views.spacer(min_length=0.0, weight=1.0),
        ],
        spacing=0.0,
        justify=@style.Center,
      ).frame(width~, height=30.0),
      @views.spacer(min_length=0.0, weight=1.0),
    ],
    spacing=0.0,
  ).frame(width~, height~)
  @views.container(
    @views.stack([band, centred]),
    width~,
    height~,
    background=ui_transparent(),
    corner_radius=10.0,
    border=Some(
      @core.BorderStyle::new(brush=@core.Brush::solid(ui_accent()), width=2.0),
    ),
    padding=0.0,
  )
}

///|
/// The name shown while a pane is dragged: the active tab for a document pane,
/// "终端分区" for a shell. It reuses the same `@domain.file_name` the tab strip
/// paints, so the ghost always matches what the user grabbed.
fn pane_drag_label(model : AppModel, pane_id : Int32) -> String {
  match model.layout.panes.node(pane_id) {
    Some(@workbench.Leaf(leaf)) =>
      match leaf.kind {
        @workbench.Document(group_index) =>
          if group_index >= 0 && group_index < model.layout.groups.length() {
            match model.layout.groups[group_index].active_tab() {
              Some(tab) => @domain.file_name(tab.path) catch { _ => tab.path }
              None => trm(model, "文档分区", "Document pane")
            }
          } else {
            trm(model, "文档分区", "Document pane")
          }
        @workbench.Terminal => trm(model, "终端分区", "Terminal pane")
      }
    _ => trm(model, "分区", "Pane")
  }
}

///|
/// A chip under the pointer while a pane drag is in flight. Without it the
/// pane only reacts when it is already over a drop target, so a drag looks
/// inert for the first half of the gesture. The chip follows the pointer and
/// names the action the release will perform.
fn pane_drag_ghost(
  model : AppModel,
  drag : PaneDrag,
  width : Double,
  height : Double,
) -> @core.View[Msg] {
  let zone_label = if drag.target < 0 {
    trm(model, "拖到分区边缘", "Drag to edge")
  } else {
    match drag.zone {
      @workbench.PaneDropZone::Left =>
        trm(model, "拆分到左侧", "Split left")
      @workbench.PaneDropZone::Right =>
        trm(model, "拆分到右侧", "Split right")
      @workbench.PaneDropZone::Up =>
        trm(model, "拆分到上方", "Split above")
      @workbench.PaneDropZone::Down =>
        trm(model, "拆分到下方", "Split below")
      @workbench.PaneDropZone::Center =>
        trm(model, "交换位置", "Swap panes")
    }
  }
  let title = pane_drag_label(model, drag.source)
  let chip = @views.container(
    @views.row(
      [
        app_icon(
          "move",
          13.0,
          ui_accent(),
          trm(model, "移动分区", "Move pane"),
        ),
        @views.text(
          title,
          role=Caption,
          width=104.0,
          height=16.0,
          align=TextStart,
        )
        .font(ui_font(11.0))
        .foreground(ui_text()),
        @views.text(
          zone_label,
          role=Caption,
          width=76.0,
          height=16.0,
          align=TextStart,
        )
        .font(ui_font(10.5))
        .foreground(ui_muted()),
      ],
      spacing=6.0,
      align=Center,
    ),
    width=218.0,
    height=28.0,
    background=ui_surface(),
    corner_radius=7.0,
    border=Some(
      @core.BorderStyle::new(brush=@core.Brush::solid(ui_accent()), width=1.0),
    ),
    padding=6.0,
  )
  // Keep the chip fully inside the window even when the pointer is against an
  // edge; the offset clears the cursor so the target preview stays visible.
  // Explicit leading spacers pin the chip: a padded wrapper would be centred
  // by the full-window container and drift away from the pointer.
  let left = (drag.position.x + 14.0).max(0.0).min((width - 230.0).max(0.0))
  let top = (drag.position.y - 36.0).max(0.0).min((height - 36.0).max(0.0))
  @views.column(
    [
      @views.spacer(min_length=top, weight=0.0),
      @views.row(
        [
          @views.spacer(min_length=left, weight=0.0),
          chip,
          @views.spacer(min_length=0.0, weight=1.0),
        ],
        spacing=0.0,
      ).frame(width~),
      @views.spacer(min_length=0.0, weight=1.0),
    ],
    spacing=0.0,
  ).frame(width~, height~)
}

///|
/// A chip under the pointer while a tab drag is in flight. It names both the
/// tab and the drop outcome (a slot number, a merge, or an edge split) so the
/// gesture is readable before release.
fn tab_drag_ghost(
  drag : TabDrag,
  width : Double,
  height : Double,
  language~ : @domain.Language = @domain.Zh,
) -> @core.View[Msg] {
  let label = if !drag.outside {
    tr(
      language,
      "第 " + (drag.index + 1).to_string() + " 位",
      "Slot " + (drag.index + 1).to_string(),
    )
  } else if drag.target_pane < 0 {
    tr(language, "拖到分区边缘", "Drag to edge")
  } else {
    match drag.zone {
      @workbench.PaneDropZone::Left =>
        tr(language, "拆分到左侧", "Split left")
      @workbench.PaneDropZone::Right =>
        tr(language, "拆分到右侧", "Split right")
      @workbench.PaneDropZone::Up =>
        tr(language, "拆分到上方", "Split above")
      @workbench.PaneDropZone::Down =>
        tr(language, "拆分到下方", "Split below")
      @workbench.PaneDropZone::Center =>
        tr(language, "移到该分区", "Move to pane")
    }
  }
  let name = @domain.file_name(drag.path) catch { _ => drag.path }
  let chip = @views.container(
    @views.row(
      [
        app_icon(
          "move",
          13.0,
          ui_accent(),
          tr(language, "移动标签", "Move tab"),
        ),
        @views.text(
          fit_text(name, fit_budget(102.0, 11.0), clean=false),
          role=Caption,
          width=104.0,
          height=16.0,
          align=TextStart,
        )
        .font(ui_font(11.0))
        .foreground(ui_text()),
        @views.text(
          label,
          role=Caption,
          width=76.0,
          height=16.0,
          align=TextStart,
        )
        .font(ui_font(10.5))
        .foreground(ui_muted()),
      ],
      spacing=6.0,
      align=Center,
    ),
    width=218.0,
    height=28.0,
    background=ui_surface(),
    corner_radius=7.0,
    border=Some(
      @core.BorderStyle::new(brush=@core.Brush::solid(ui_accent()), width=1.0),
    ),
    padding=6.0,
  )
  let left = (drag.position.x + 14.0).max(0.0).min((width - 230.0).max(0.0))
  let top = (drag.position.y - 36.0).max(0.0).min((height - 36.0).max(0.0))
  @views.column(
    [
      @views.spacer(min_length=top, weight=0.0),
      @views.row(
        [
          @views.spacer(min_length=left, weight=0.0),
          chip,
          @views.spacer(min_length=0.0, weight=1.0),
        ],
        spacing=0.0,
      ).frame(width~),
      @views.spacer(min_length=0.0, weight=1.0),
    ],
    spacing=0.0,
  ).frame(width~, height~)
}

///|
fn tab_strip(
  model : AppModel,
  group_index : Int32,
  pane_id : Int32,
  width : Double,
) -> @core.View[Msg] {
  let group = model.layout.groups[group_index]
  let group_active = group_index == model.layout.active_group
  // Split view renders one strip per document group; two strips would
  // otherwise share one hover state for "Next tab group" and "New note".
  let scope = "tabs:" + group_index.to_string()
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
    trm(model, "隐藏检查器", "Hide inspector")
  } else {
    trm(model, "显示检查器", "Show inspector")
  }
  let toggle_button = if model.layout.show_right {
    icon_button_active(
      model,
      "panel-right",
      ToggleInspector,
      toggle_label,
      ICON_SLOT_WIDTH,
      28.0,
      scope~,
    )
  } else {
    icon_button(
      model,
      "panel-right",
      ToggleInspector,
      toggle_label,
      ICON_SLOT_WIDTH,
      28.0,
      scope~,
    )
  }
  let toggle_width = if show_toggle { ICON_SLOT_WIDTH } else { 0.0 }
  let show_grip = model.layout.panes.leaf_count() > 1
  let grip_width = if show_grip { 20.0 } else { 0.0 }
  if tab_count == 0 {
    let empty_items : Array[@core.View[Msg]] = []
    if show_grip {
      empty_items.push(pane_grip(model, pane_id))
    }
    empty_items.push(
      @views.button(
        trm(model, "＋ 新建笔记", "＋ New Note"),
        on_click=NewNoteRequested,
        variant=Ghost,
        style=quiet_button_style(),
        width=104.0,
        height=28.0,
      ),
    )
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
      .on_tap_with_frame((_, _) => FocusGroup(group_index))
      .focusable(focusable=false)
      .semantics_role(@core.SemanticsRole::Group)
      .on_drag(event => PaneDrag(pane_id, event.phase, event.position))
  }
  let active_index = group.active.max(0).min(tab_count - 1)
  let add_width = ICON_SLOT_WIDTH
  // Pane frames are recorded in window coordinates; the hidden-tab picker
  // anchors below the strip's trailing edge, and the tab bounds below reuse the
  // same origin.
  let mut pane_x = 0.0
  let mut pane_y = 0.0
  let mut pane_width = (width - 8.0).max(40.0)
  for bounds in model.pane_bounds {
    if bounds.pane == pane_id {
      pane_x = bounds.x
      pane_y = bounds.y
      pane_width = bounds.width
    }
  }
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
    // Worst case reserves both overflow arrows and the hidden-tab picker; the
    // real count is recomputed below once start/end are known. The grip is one
    // more fixed slot.
    let gaps = (visible_count + 4 + (if show_grip { 1 } else { 0 })).to_double() *
      4.0
    let slot = (row_width - add_width - toggle_width - grip_width - 60.0 - gaps) /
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
  // The picker appears exactly when a tab sits outside the visible window. Its
  // slot is reserved up front — in the width loop above and in the gap budget
  // below — so opening the dropdown never reflows the strip.
  let overflow_picker = start > 0 || end < tab_count
  let picker_count = if overflow_picker { 1 } else { 0 }
  let arrow_count = (if start > 0 { 1 } else { 0 }) +
    (if end < tab_count { 1 } else { 0 })
  // Children: tabs, arrows and picker, the spacer that pins the add/toggle
  // cluster to the right edge, the add button and the optional toggle.
  let children = visible_count +
    arrow_count +
    picker_count +
    1 +
    1 +
    (if show_toggle { 1 } else { 0 }) +
    (if show_grip { 1 } else { 0 })
  let gap_width = (children - 1).to_double() * 4.0
  let overflow_width = (arrow_count + picker_count).to_double() * 30.0
  let tab_width = ((
      row_width -
      grip_width -
      overflow_width -
      add_width -
      toggle_width -
      gap_width
    ) /
    visible_count.to_double())
    .max(60.0)
    .min(220.0)
  let tabs : Array[@core.View[Msg]] = []
  if show_grip {
    tabs.push(pane_grip(model, pane_id))
  }
  if start > 0 {
    tabs.push(
      icon_button(
        model,
        "chevron-left",
        PrevTabRequested,
        trm(model, "上一组标签", "Previous tab group"),
        30.0,
        28.0,
        scope~,
      ),
    )
  }
  for offset in 0..<visible_count {
    let index = start + offset
    let tab = group.tabs[index]
    let active = index == active_index
    // The strip is a fixed top band; record each visible slot so a tab drag can
    // resolve a drop index against the tab the pointer is actually over.
    model.tab_bounds.push({
      group: group_index,
      index,
      path: tab.path,
      x: pane_x +
      4.0 +
      (if show_grip { 24.0 } else { 0.0 }) +
      (if start > 0 { 34.0 } else { 0.0 }) +
      offset.to_double() * (tab_width + 4.0),
      y: pane_y + 4.0,
      width: tab_width,
      height: 32.0,
    })
    let name = @domain.file_name(tab.path) catch { _ => tab.path }
    let dirty = match model.store.get(tab.path) {
      Some(doc) => doc.is_dirty()
      None => false
    }
    let key = "tab:" + tab.path
    let reading = tab.view is @workbench.NoteRead
    let pin_width = if tab.pinned { 11.0 } else { 0.0 }
    let state_width = if dirty { 8.0 } else if reading { 11.0 } else { 0.0 }
    // Pin and unsaved/reading are independent facts. Keep both slots so
    // pinning a tab cannot hide that it still has unsaved changes.
    let marker_gap = if pin_width > 0.0 && state_width > 0.0 {
      2.0
    } else {
      0.0
    }
    let marker_width = pin_width + state_width + marker_gap
    // Tab state is a vector too: a pin and an eye are recognisable at a glance,
    // while the unsaved state stays a conventional filled dot (drawn as a
    // circle rather than a text glyph). An empty marker costs no slot.
    let marker_views : Array[@core.View[Msg]] = []
    if tab.pinned {
      marker_views.push(
        @views.container(
          app_icon(
            "map-pin",
            10.0,
            ui_warning(),
            trm(model, "已固定", "Pinned"),
          ),
          width=pin_width,
          height=20.0,
          background=ui_transparent(),
          padding=0.0,
        ),
      )
    }
    if dirty {
      marker_views.push(
        @views.container(
          status_dot(6.0, ui_danger()),
          width=state_width,
          height=20.0,
          background=ui_transparent(),
          padding=0.0,
        ),
      )
    } else if reading {
      marker_views.push(
        @views.container(
          app_icon(
            "eye",
            11.0,
            ui_accent(),
            trm(model, "阅读视图", "Reading view"),
          ),
          width=state_width,
          height=20.0,
          background=ui_transparent(),
          padding=0.0,
        ),
      )
    }
    let marker_view : @core.View[Msg] = if marker_views.length() > 0 {
      @views.row(marker_views, spacing=marker_gap, align=Center).frame(
        width=marker_width,
        height=20.0,
      )
    } else {
      @views.empty()
    }
    let name_width = (tab_width - 42.0 - marker_width).max(8.0)
    let label = fit_text(name, fit_budget(name_width - 2.0, 11.5), clean=false)
    let content = @views.row(
      [
        @views.container(
          app_icon(
            path_icon(tab.path),
            11.5,
            if active {
              ui_accent()
            } else {
              ui_faint()
            },
            name,
          ),
          width=14.0,
          height=20.0,
          background=ui_transparent(),
          padding=0.0,
        ),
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
        marker_view,
        action_control(
          @views.container(
            app_icon(
              "x",
              10.0,
              if active {
                ui_muted()
              } else {
                ui_faint()
              },
              trm(model, "关闭 ", "Close ") + name,
            ),
            width=14.0,
            height=20.0,
            background=ui_transparent(),
            padding=0.0,
          ),
          CloseTabRequested(tab.path),
          trm(model, "关闭 ", "Close ") + name,
          key="tab-close:" + tab.path,
          radius=4.0,
        ),
      ],
      spacing=1.5,
      align=Center,
    ).frame(width=(tab_width - 8.0).max(20.0))
    let tab_view = @views.container(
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
      .on_tap_with_frame((_, _) => ActivateTabInGroup(group_index, tab.path))
      .on_secondary_tap(ContextMenuOpened(ContextTab(group_index, tab.path)))
      // A tab title is the drag handle: the drag can reorder the strip or move
      // the tab into another pane, so it must not fall through to pane dragging.
      .on_drag(event => {
        TabDrag(group_index, tab.path, event.phase, event.position)
      })
      // Middle-click closes a tab, matching the browser and editor convention.
      // Other buttons stay transparent; `on_pointer` never owns the press.
      .on_pointer((event, _frame) => {
        if event.button == 2 && event.phase == @core.Down {
          CloseTabRequested(tab.path)
        } else {
          Noop
        }
      })
      .on_hover(inside => RowHover(key, inside))
      .semantics_role(@core.SemanticsRole::Tab)
      .semantics_selected(selected=active)
      .accessibility_label(
        name +
        (if tab.pinned { trm(model, "，已固定", ", pinned") } else { "" }) +
        (if dirty {
          trm(model, "，有未保存修改", ", has unsaved changes")
        } else if reading {
          trm(model, "，阅读视图", ", reading view")
        } else {
          ""
        }) +
        (if active {
          trm(model, "，当前标签", ", current tab")
        } else {
          ""
        }),
      )
    // The frame owns Tab focus and the focus ring; the tab itself keeps the
    // pointer gesture so drag-to-reorder still sees the whole strip slot.
    let tab_view = focus_frame(
      tab_view,
      ActivateTabInGroup(group_index, tab.path),
      key="tab-focus:" + tab.path,
      radius=6.0,
    )
    // Names are clipped to their slot; hover reveals the full path so two
    // README.md tabs from different folders stay distinguishable.
    tabs.push(chrome_tooltip(tab_view, tab.path, model.hover_key == key))
  }
  if end < tab_count {
    tabs.push(
      icon_button(
        model,
        "chevron-right",
        NextTabRequested,
        trm(model, "下一组标签", "Next tab group"),
        30.0,
        28.0,
        scope~,
      ),
    )
  }
  if overflow_picker {
    // The dropdown sits after the page arrows: the arrows step one tab at a
    // time, the picker jumps straight to any tab the pane folded away.
    let anchor = @core.Point::new(
      x=(pane_x + pane_width - 268.0).max(pane_x + 8.0),
      y=pane_y + 44.0,
    )
    tabs.push(
      icon_button(
        model,
        "chevron-down",
        TabOverflowOpened(group_index, anchor),
        trm(model, "全部标签", "All tabs"),
        30.0,
        28.0,
        scope~,
      ),
    )
  }
  // Keep the add/toggle cluster pinned to the right edge: slack belongs to the
  // gap between the last tab and the controls, never to the trailing buttons.
  tabs.push(@views.spacer(min_length=0.0, weight=1.0))
  tabs.push(
    icon_button(
      model,
      "plus",
      NewNoteRequested,
      trm(model, "新建笔记", "New note"),
      add_width,
      28.0,
      scope~,
    ),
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
  .on_tap_with_frame((_, _) => FocusGroup(group_index))
  .focusable(focusable=false)
  .semantics_role(@core.SemanticsRole::Group)
  .on_drag(event => PaneDrag(pane_id, event.phase, event.position))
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
/// Tokenized lines for at most a few recently viewed sources. Scrolling,
/// selecting, find navigation and resizing a pane all rebuild the viewer; the
/// highlight pass over a large file is far more expensive than the digest
/// that tells us the draft has not changed. The cache is process-local and
/// bounded, so opening many files cannot retain every tokenized draft.
priv struct CodeCacheEntry {
  digest : UInt64
  lines : Array[CodeLine]
}

///|
const CODE_CACHE_LIMIT : Int32 = 4

///|
let code_line_cache : Ref[Map[String, CodeCacheEntry]] = Ref(Map([]))

///|
fn code_cache_digest(source : String) -> UInt64 {
  let mut hash = 0xcbf29ce484222325UL
  hash = (hash ^ source.length().to_uint64()) * 0x100000001b3UL
  for character in source {
    hash = (hash ^ character.to_int().to_uint64()) * 0x100000001b3UL
  }
  hash
}

///|
fn cached_code_lines(path : String, source : String) -> Array[CodeLine] {
  let digest = code_cache_digest(source)
  let cache = code_line_cache.val
  match cache.get(path) {
    Some(entry) if entry.digest == digest => entry.lines
    _ => {
      let lines = code_lines(path, source)
      if cache.length() >= CODE_CACHE_LIMIT && cache.get(path) is None {
        cache.clear()
      }
      cache.set(path, { digest, lines, })
      lines
    }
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
  // The tokenizer keeps newlines inside spans and the split above already
  // materializes the following line; a source that ends in a newline can
  // therefore gain one phantom row. Match the source's exact line count so
  // the viewer and editor agree on gutter numbers and caret offsets.
  let expected = code_line_texts(source).length()
  while lines.length() > expected {
    ignore(lines.pop())
  }
  while lines.length() < expected {
    number = number + 1
    lines.push({ number, runs: [], })
  }
  lines
}

///|
/// One case-insensitive find hit on a rendered line. Offsets are character
/// indices into the line, matching the editor's caret units.
priv struct CodeMatchRange {
  start : Int32
  end : Int32
}

///|
fn code_match_ranges(text : String, query : String) -> Array[CodeMatchRange] {
  let result : Array[CodeMatchRange] = []
  if query == "" {
    return result
  }
  let haystack = text.to_lower().to_array()
  let needle = query.to_lower().to_array()
  let needle_length = needle.length()
  if needle_length == 0 || needle_length > haystack.length() {
    return result
  }
  let mut index = 0
  while index + needle_length <= haystack.length() {
    let mut matched = true
    for offset in 0..<needle_length {
      if haystack[index + offset] != needle[offset] {
        matched = false
        break
      }
    }
    if matched {
      result.push({ start: index, end: index + needle_length, })
      index = index + needle_length
    } else {
      index = index + 1
    }
  }
  result
}

///|
fn code_edit_line_text(line : CodeLine) -> String {
  let builder = StringBuilder()
  for run in line.runs {
    builder.write_string(run.text)
  }
  builder.to_string()
}

///|
/// Right-aligned line number plus a two-space gutter separator. The lane is
/// measured from this text, so the padding also reserves the gutter width and
/// keeps every code column aligned.
fn code_edit_line_prefix(number : Int32, digits : Int32) -> String {
  let text = number.to_string()
  let mut pad = digits - text.to_array().length()
  let mut prefix = ""
  while pad > 0 {
    prefix = prefix + " "
    pad = pad - 1
  }
  prefix + text + "  "
}

///|
fn code_edit_run_piece(
  text : String,
  source_start : Int32,
  color : @core.Color,
  matched : Bool,
) -> @moui_richtext.RichTextRun {
  let length = text.to_array().length()
  @moui_richtext.RichTextRun::new(
    text~,
    font=Some(mono_font(12.5)),
    color=Some(color),
    background=if matched {
      Some(@core.Brush::solid(ui_accent_soft_hover()))
    } else {
      None
    },
    source_range=Some({ start: source_start, end: source_start + length, }),
  )
}

///|
/// Split one syntax run around find hits so a hit spanning token boundaries is
/// still highlighted in both halves. Source ranges stay absolute, which is what
/// keeps click, caret and selection mapping exact in the rich editor.
fn code_edit_run_pieces(
  run : CodeRun,
  run_start : Int32,
  matches : Array[CodeMatchRange],
) -> Array[@moui_richtext.RichTextRun] {
  let pieces : Array[@moui_richtext.RichTextRun] = []
  let chars = run.text.to_array()
  let length = chars.length()
  let run_end = run_start + length
  let mut cursor = 0
  for range in matches {
    if range.end <= run_start || range.start >= run_end {
      continue
    }
    let start = (range.start - run_start).max(0)
    let end = (range.end - run_start).min(length)
    if end <= cursor {
      continue
    }
    if start > cursor {
      pieces.push(
        code_edit_run_piece(
          String::from_array(chars[cursor:start]),
          run_start + cursor,
          run.color,
          false,
        ),
      )
    }
    if end > start {
      pieces.push(
        code_edit_run_piece(
          String::from_array(chars[start:end]),
          run_start + start,
          run.color,
          true,
        ),
      )
    }
    cursor = end
  }
  if cursor < length {
    pieces.push(
      code_edit_run_piece(
        String::from_array(chars[cursor:length]),
        run_start + cursor,
        run.color,
        false,
      ),
    )
  }
  pieces
}

///|
/// Build the editor's rich projection: one block per source line, each with a
/// line-number prefix lane and syntax-colored runs. Blocks carry both source
/// and content ranges, so the editor can map pointer/caret offsets back into
/// the document instead of relying on the unsafe plain-text fallback.
fn code_edit_document(
  path : String,
  source : String,
  query : String,
  low : Int32,
  high : Int32,
) -> @moui_richtext.RichTextDocument {
  let lines = cached_code_lines(path, source)
  let blocks : Array[@moui_richtext.RichTextBlock] = []
  let digits = lines.length().to_string().to_array().length()
  let mut offset = 0
  for line in lines {
    let line_text = code_edit_line_text(line)
    let matches = code_match_ranges(line_text, query)
    let selected = low >= 1 && line.number >= low && line.number <= high
    let runs : Array[@moui_richtext.RichTextRun] = []
    let mut run_start = offset
    for run in line.runs {
      let pieces = code_edit_run_pieces(run, run_start, matches)
      for piece in pieces {
        runs.push(piece)
      }
      run_start = run_start + run.text.to_array().length()
    }
    let content_end = offset + line_text.to_array().length()
    blocks.push(
      @moui_richtext.RichTextBlock::new(
        runs~,
        prefix=code_edit_line_prefix(line.number, digits),
        font=Some(mono_font(10.5)),
        color=Some(if selected { ui_accent() } else { ui_faint() }),
        background=if selected {
          Some(@core.Brush::solid(ui_accent_soft()))
        } else {
          None
        },
        line_height=Some(CODE_LINE_HEIGHT),
        source_range=Some({ start: offset, end: content_end, }),
        content_range=Some({ start: offset, end: content_end, }),
      ),
    )
    offset = content_end + 1
  }
  @moui_richtext.RichTextDocument::new(blocks~)
}

///|
priv struct CodeEditCacheEntry {
  digest : UInt64
  query : String
  low : Int32
  high : Int32
  document : @moui_richtext.RichTextDocument
}

///|
let code_edit_cache : Ref[Map[String, CodeEditCacheEntry]] = Ref(Map([]))

///|
fn cached_code_edit_document(
  path : String,
  source : String,
  query : String,
  low : Int32,
  high : Int32,
) -> @moui_richtext.RichTextDocument {
  let digest = code_cache_digest(source)
  let cache = code_edit_cache.val
  match cache.get(path) {
    Some(entry) if entry.digest == digest &&
      entry.query == query &&
      entry.low == low &&
      entry.high == high => entry.document
    _ => {
      let document = code_edit_document(path, source, query, low, high)
      if cache.length() >= CODE_CACHE_LIMIT && cache.get(path) is None {
        cache.clear()
      }
      cache.set(path, { digest, query, low, high, document, })
      document
    }
  }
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
      @views.text(run.text, role=Body, width=0.0, height=19.0, align=TextStart)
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
        @views.row(runs, spacing=0.0, justify=@style.Start).frame(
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
  )
  // A source line is a click target, not a Tab stop: one stop per line would
  // make a 5,000-line file impossible to traverse. Keeping it pointer-only
  // also avoids announcing every line as a generic Button.
  .on_tap_with_frame((_, _) => CodeLineClicked(line.number))
}

///|
fn document_path_label(model : AppModel, path : String) -> String {
  if is_remote_path(path) {
    let host = match model.remote_doc_hosts.get(path) {
      Some(value) => value
      None => ""
    }
    let remote_path = match model.remote_doc_paths.get(path) {
      Some(value) => value
      None => path
    }
    remote_display_path(host, remote_path)
  } else {
    path
  }
}

///|
fn code_viewer(
  model : AppModel,
  doc : @workbench.OpenDocument,
  width : Double,
  height : Double,
) -> @core.View[Msg] {
  // Two split panes can show two documents; doc chrome keeps its own hover state.
  let scope = "doc:" + doc.path
  let lines = cached_code_lines(doc.path, doc.draft)
  let path_label = document_path_label(model, doc.path)
  let low = if model.code_sel_start >= 1 { model.code_sel_start } else { -1 }
  let high = if model.code_sel_end >= low { model.code_sel_end } else { low }
  let list = @views.virtual_list(
    lines,
    line => line.number.to_string(),
    line => {
      code_line_view(line, width, line.number >= low && line.number <= high)
    },
    item_height=CODE_LINE_HEIGHT,
    viewport_height=(height - (if doc.read_only { 88.0 } else { 52.0 })).max(
      120.0,
    ),
    spacing=0.0,
    overscan=24,
    offset=@core.Point::new(x=0.0, y=model.code_scroll),
    on_scroll=offset => CodeScrolled(offset.y),
  )
  // Icon controls make the full find cluster fit a normal editor pane. Only a
  // narrow split (under 560pt) drops search and selection copying, keeping the
  // path, edit and copy-all actions on one row.
  let compact = width < 560.0
  let header_items : Array[@core.View[Msg]] = [
    @views.text(
      path_label,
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
        placeholder=trm(model, "查找代码", "Find in code"),
        width=130.0,
        height=28.0,
      ).accessibility_label(trm(model, "在代码中查找", "Find in code")),
    )
    header_items.push(
      icon_button(
        model,
        "chevron-up",
        CodeFindPrev,
        trm(model, "上一个匹配", "Previous match"),
        28.0,
        28.0,
        scope~,
      ),
    )
    header_items.push(
      icon_button(
        model,
        "chevron-down",
        CodeFindNext,
        trm(model, "下一个匹配", "Next match"),
        28.0,
        28.0,
        scope~,
      ),
    )
    if model.code_find_count > 0 {
      header_items.push(
        label(
          model.code_find_index.to_string() +
          "/" +
          model.code_find_count.to_string(),
          10.5,
          ui_faint(),
        ),
      )
    }
    header_items.push(
      icon_button(
        model,
        "copy",
        CodeCopySelectionRequested,
        trm(model, "复制选中行", "Copy selected lines"),
        28.0,
        28.0,
        scope~,
      ),
    )
  }
  if is_remote_path(doc.path) {
    header_items.push(
      @views.text(
        trm(model, "远端", "Remote"),
        role=Caption,
        width=40.0,
        height=28.0,
        align=TextCenter,
      )
      .font(ui_font(10.5))
      .foreground(ui_faint()),
    )
  }
  if !doc.read_only {
    header_items.push(
      icon_button(
        model,
        "pencil",
        ToggleCodeMode,
        trm(model, "编辑代码", "Edit code"),
        28.0,
        28.0,
        scope~,
      ),
    )
  }
  header_items.push(
    icon_button(
      model,
      "copy",
      ClipboardWriteRequested(doc.draft),
      trm(model, "复制全文", "Copy all"),
      28.0,
      28.0,
      scope~,
    ),
  )
  let header = @views.row(
    header_items,
    spacing=5.0,
    align=Center,
    justify=@style.Start,
  )
  let items : Array[@core.View[Msg]] = []
  if doc.read_only {
    items.push(read_only_banner(language=model.settings.language))
  }
  items.push(header)
  items.push(@views.divider(axis=Horizontal, color=ui_border(), inset=0.0))
  items.push(list.expanded())
  @views.container(
    @views.column(items, spacing=6.0, justify=@style.Start).frame(
      width=(width - 24.0).max(200.0),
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
/// Editable code surface. The controlled rich-text editor owns the caret,
/// selection and IME; the app supplies the line-numbered, syntax-colored
/// document projection and the scroll window. The draft stays the single
/// source of truth, so each keystroke round-trips through `DraftChanged` and
/// the same dirty/save path that notes use. ⌘S writes the draft back to the
/// original file.
fn code_editor(
  model : AppModel,
  doc : @workbench.OpenDocument,
  width : Double,
  height : Double,
) -> @core.View[Msg] {
  // Two split panes can show two documents; doc chrome keeps its own hover state.
  let scope = "doc:" + doc.path
  let inner_width = (width - 24.0).max(200.0)
  let toolbar_height = 28.0
  let body_height = (height - 24.0 - toolbar_height - 6.0).max(120.0)
  let editor_height = (body_height - 16.0).max(120.0)
  let dirty = doc.is_dirty()
  let conflict = is_remote_path(doc.path) && model.remote_conflict == doc.path
  // The editor mirrors the read-only toolbar: the same find field, step
  // buttons, match counter and selected-line copy sit left of the save/eye
  // actions. A narrow split drops search for the same reason the viewer does.
  let compact = inner_width < 560.0
  let extra = (if dirty { 10.0 } else { 0.0 }) +
    (if conflict { 50.0 } else { 0.0 })
  let path_width = if compact {
    (inner_width - 150.0 - extra).max(40.0)
  } else {
    (inner_width - 364.0 - extra).max(80.0).min(260.0)
  }
  let toolbar_items : Array[@core.View[Msg]] = [
    @views.text(
      fit_text(
        document_path_label(model, doc.path),
        fit_budget(path_width, 11.5),
        clean=false,
      ),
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
      @views.container(
        status_dot(6.0, ui_danger()),
        width=10.0,
        height=22.0,
        background=ui_transparent(),
        padding=0.0,
      ),
    )
  }
  if conflict {
    toolbar_items.push(
      @views.text(
        trm(model, "冲突", "Conflict"),
        role=Caption,
        width=48.0,
        height=22.0,
        align=TextCenter,
      )
      .font(ui_font(10.0))
      .foreground(ui_danger()),
    )
  }
  if !compact {
    toolbar_items.push(
      @views.text_field(
        model.code_query,
        on_input=value => CodeFindChanged(value),
        placeholder=trm(model, "查找代码", "Find in code"),
        width=130.0,
        height=28.0,
      ).accessibility_label(trm(model, "在代码中查找", "Find in code")),
    )
    toolbar_items.push(
      icon_button(
        model,
        "chevron-up",
        CodeFindPrev,
        trm(model, "上一个匹配", "Previous match"),
        28.0,
        28.0,
        scope~,
      ),
    )
    toolbar_items.push(
      icon_button(
        model,
        "chevron-down",
        CodeFindNext,
        trm(model, "下一个匹配", "Next match"),
        28.0,
        28.0,
        scope~,
      ),
    )
    if model.code_find_count > 0 {
      toolbar_items.push(
        label(
          model.code_find_index.to_string() +
          "/" +
          model.code_find_count.to_string(),
          10.5,
          ui_faint(),
        ),
      )
    }
    toolbar_items.push(
      icon_button(
        model,
        "copy",
        CodeCopySelectionRequested,
        trm(model, "复制选中行", "Copy selected lines"),
        28.0,
        28.0,
        scope~,
      ),
    )
  }
  toolbar_items.push(@views.spacer(min_length=4.0, weight=1.0))
  toolbar_items.push(
    icon_button(
      model,
      "save",
      SaveRequested(doc.path),
      if conflict {
        trm(
          model, "远端已修改，⌘S 强制保存", "Remote changed; ⌘S forces save",
        )
      } else {
        trm(model, "保存代码", "Save code")
      },
      28.0,
      28.0,
      scope~,
    ),
  )
  toolbar_items.push(
    icon_button(
      model,
      "eye",
      ToggleCodeMode,
      trm(model, "代码预览", "Code preview"),
      28.0,
      28.0,
      scope~,
    ),
  )
  let toolbar = @views.row(
    toolbar_items,
    spacing=6.0,
    align=Center,
    justify=@style.Start,
  )
  let low = if model.code_sel_start >= 1 { model.code_sel_start } else { -1 }
  let high = if model.code_sel_end >= low { model.code_sel_end } else { low }
  model.code_viewport_height = editor_height
  let surface = @moui_richtext.controlled_rich_text_editor(
    value=doc.draft,
    on_input=value => DraftChanged(doc.path, value),
    placeholder=trm(model, "在此输入代码…", "Type code here…"),
    size=@core.Size::new(
      width=(inner_width - 16.0).max(160.0),
      height=editor_height,
    ),
    format=source => {
      cached_code_edit_document(doc.path, source, model.code_query, low, high)
    },
    font=mono_font(12.5),
    foreground=ui_text(),
    placeholder_color=ui_faint(),
    background=@core.Brush::solid(ui_code_bg()),
    border=Some(
      @core.BorderStyle::new(brush=@core.Brush::solid(ui_border()), width=1.0),
    ),
    focused_border=Some(
      @core.BorderStyle::new(brush=@core.Brush::solid(ui_accent()), width=1.0),
    ),
    cursor_color=ui_accent(),
    corner_radius=6.0,
    on_selection_change=Some((caret, _range) => CodeCaretChanged(caret)),
    accepts_tab_input=true,
    visible_scroll_y=model.code_scroll,
    on_scroll=Some(offset => CodeScrolled(offset)),
    visible_viewport_height=editor_height,
    visible_overscan=320.0,
    key=Some("code-edit:" + doc.path),
  )
  let editor = @views.container(
    surface,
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
  // Two split panes can show two documents; doc chrome keeps its own hover state.
  let scope = "doc:" + doc.path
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
  let inner_width = (width - 34.0).max(120.0)
  // A 188pt split pane leaves 154pt of content, while an editing header needs
  // about 176pt of chrome plus a name. The old single row pushed 源码 past the
  // card edge and clipped it, so below 206pt the header stacks: the name keeps
  // a full row and the mode buttons move to a second row under it.
  let narrow = note_header_stacks(inner_width)
  let dirty = doc.is_dirty()
  // Four 28pt controls and three 4pt gaps fit a stacked 154pt header. Only a
  // pane narrower than 140pt drops undo/redo (⌘Z/⌘⇧Z still work).
  let show_undo = !read_mode && inner_width >= 140.0
  let undo_width = 28.0
  let mode_width = 28.0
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
      @views.container(
        status_dot(6.0, ui_danger()),
        width=10.0,
        height=20.0,
        background=ui_transparent(),
        padding=0.0,
      ),
    )
  }
  // Reading mode drops edit-only chrome instead of greying it out, so the
  // toolbar stays as calm as the page.
  if show_undo {
    control_items.push(
      icon_button(
        model,
        "undo-2",
        UndoRequested,
        trm(model, "撤销", "Undo"),
        undo_width,
        28.0,
        scope~,
      ),
    )
    control_items.push(
      icon_button(
        model,
        "redo-2",
        RedoRequested,
        trm(model, "重做", "Redo"),
        undo_width,
        28.0,
        scope~,
      ),
    )
  }
  control_items.push(
    if read_mode {
      icon_button_active(
        model,
        "eye",
        ToggleReadMode,
        trm(model, "返回编辑模式", "Back to edit mode"),
        mode_width,
        28.0,
        scope~,
      )
    } else {
      icon_button(
        model,
        "eye",
        ToggleReadMode,
        trm(model, "进入阅读模式", "Enter reading mode"),
        mode_width,
        28.0,
        scope~,
      )
    },
  )
  control_items.push(
    if model.note_source_mode {
      icon_button_active(
        model,
        "file-text",
        ToggleSourceMode,
        trm(model, "切换到预览", "Switch to preview"),
        mode_width,
        28.0,
        scope~,
      )
    } else {
      icon_button(
        model,
        "file-text",
        ToggleSourceMode,
        trm(model, "切换到源码", "Switch to source"),
        mode_width,
        28.0,
        scope~,
      )
    },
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
  // Narrow split panes keep the same measure but use a smaller base size:
  // a 30pt heading in a 154pt card wraps after six characters and makes the
  // note look broken, while 12.5pt prose still reads comfortably.
  let note_font_size = if body_width < 260.0 { 12.5 } else { 15.0 }
  let body = if read_mode {
    markdown_pane(
      path,
      doc.draft,
      body_width,
      editor_height,
      "read:",
      note_font_size,
    )
  } else {
    @moui_richtext.controlled_markdown_session_editor(
      session~,
      selection~,
      on_transaction=transaction => NoteTransaction(path, transaction),
      on_command_click=Some(offset => LinkAtOffsetClicked(path, offset)),
      placeholder=trm(model, "开始记录…", "Start writing…"),
      size=@core.Size::new(width=inner_width, height=editor_height),
      font=ui_font(note_font_size),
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
    Ai => ai_panel(model, inner, body_height)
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
  .semantics_role(@core.SemanticsRole::Navigation)
  .accessibility_label(trm(model, "检查器", "Inspector"))
}

///|
fn empty_stage(
  model : AppModel,
  width : Double,
  height : Double,
) -> @core.View[Msg] {
  let open_button = @views.button(
    trm(model, "打开目录", "Open Folder"),
    on_click=OpenFolderRequested,
    variant=Primary,
    width=112.0,
    height=34.0,
  )
  let new_button = @views.button(
    trm(model, "新建笔记", "New Note"),
    on_click=NewNoteRequested,
    variant=Tonal,
    width=112.0,
    height=34.0,
  )
  let palette_button = @views.button(
    trm(model, "快速打开", "Quick Open"),
    on_click=PaletteOpen(PaletteMode::Files),
    variant=Outline,
    width=112.0,
    height=34.0,
  )
  let recent_rows : Array[@core.View[Msg]] = []
  for i, path in model.recent_paths {
    if i >= 4 {
      break
    }
    let title = @domain.file_name(path) catch { _ => path }
    let recent_key = "recent:" + path
    let recent_base = @views.container(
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
      background=if model.hover_key == recent_key {
        ui_hover()
      } else {
        ui_surface()
      },
      corner_radius=5.0,
      padding=6.0,
    )
    recent_rows.push(
      action_control(
        recent_base,
        OpenLocation(path, 0),
        trm(model, "打开最近文件 ", "Open recent file ") +
        title +
        trm(model, "，", ", ") +
        path,
        key=recent_key,
        radius=5.0,
      )
      .on_hover(inside => RowHover(recent_key, inside))
      .cursor(@core.CursorStyle::Icon(@core.CursorIcon::CursorPointer)),
    )
  }
  let recent = if recent_rows.length() == 0 {
    @views.empty()
  } else {
    @views.column(
      [
        @views.spacer(min_length=4.0),
        section_label(trm(model, "最近打开", "Recently opened")),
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
          trm(
            model, "代码、笔记与知识链接，在同一个本地工作空间里。",
            "Code, notes and knowledge links in one local workspace.",
          ),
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
            shortcut_hint(
              "⌘P",
              26.0,
              trm(model, "快速打开", "Quick Open"),
            ),
            shortcut_hint(
              "⌘⇧P",
              42.0,
              trm(model, "命令面板", "Palette"),
            ),
            shortcut_hint("⌘⇧F", 42.0, trm(model, "全库搜索", "Search")),
            shortcut_hint("⌘S", 26.0, trm(model, "保存", "Save")),
          ],
          spacing=14.0,
          align=Center,
        ),
        @views.text(
          trm(
            model, "也可以把文件直接拖入窗口导入", "You can also drag files into the window to import them",
          ),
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
      @views.text(run.text, role=Body, width=0.0, height=19.0, align=TextStart)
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
        @views.row(runs, spacing=0.0, justify=@style.Start).frame(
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
fn preview_header(
  path : String,
  width : Double,
  language~ : @domain.Language = @domain.Zh,
) -> @core.View[Msg] {
  let tag = @views.text(
      tr(language, "只读预览", "Read-only"),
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
fn note_find_status(model : AppModel) -> String {
  if !model.note_find_open || model.note_find == "" {
    return ""
  }
  let raw = @moui_markdown.markdown_find_status_label(
    model.note_find,
    model.note_find_matches,
    note_find_selection(model),
    options=model.note_find_options,
  )
  match raw {
    "Ready" => ""
    "No match" => trm(model, "无匹配", "No match")
    "Invalid regex" => trm(model, "正则无效", "Invalid regex")
    _ => raw
  }
}

///|
/// The 2pt-gap variant used when a pane cannot hold the normal compact row.
/// Only the horizontal spacing scale changes, so the bar keeps the app's
/// palette and typography.
fn find_bar_tight_theme() -> @core.Theme {
  let base = app_theme()
  base.with_spacing_scale(@core.SpacingScale::{
    xs: 2.0,
    sm: base.spacing_scale.sm,
    md: base.spacing_scale.md,
    lg: base.spacing_scale.lg,
    xl: base.spacing_scale.xl,
  })
}

///|
/// Where the find bar goes: inside the active editor pane's content box, not at
/// a fixed window coordinate. The bar is ~968pt with its Find/Replace captions
/// and ~608pt in the compact form (MoUI 0.9.0's `compact` flag), so panes
/// narrower than the full row switch to compact and still cap the bar at the
/// space that is actually there.
pub(all) struct FindBarSlot {
  x : Double
  y : Double
  width : Double
  height : Double
  compact : Bool
  /// True when the pane cannot hold the normal compact row (624pt): the bar is
  /// laid out with 2pt gaps so all controls still fit at 604pt.
  tight : Bool
  /// True when even the tight row is wider than the pane: the two-row app
  /// layout takes over instead. Only a very small split still needs the clip.
  narrow : Bool
  /// True when the pane is narrower than any complete row: paint is clipped to
  /// the slot so trailing controls cannot land on the neighbouring pane.
  clip : Bool
}

///|
fn find_bar_slot(model : AppModel) -> FindBarSlot {
  // `markdown_find_bar` lays out fixed-width children: ~1016pt with the
  // Find/Replace captions and ~624pt in the compact form (both measured with
  // the desktop theme's 8pt xs gap). Halving the gap again (2pt) drops the
  // compact row to 604pt, which is what a 1280 window with both side panels
  // actually has room for.
  let full_content_width = 1016.0
  let compact_content_width = 624.0
  let tight_compact_content_width = 604.0
  let tab_strip_height = 41.0
  let bar_gap = 6.0
  let mut pane_x = 0.0
  let mut pane_y = 0.0
  let mut pane_width = 0.0
  let mut found = false
  for bounds in model.pane_bounds {
    if bounds.pane == model.layout.active_pane {
      pane_x = bounds.x
      pane_y = bounds.y
      pane_width = bounds.width
      found = true
    }
  }
  if !found {
    // The pane renderer records frames while it builds the tree and the overlay
    // host is built after it, so only the first frame lacks bounds; fall back to
    // the cached editor origin for that one frame.
    pane_x = model.editor_origin_x
    pane_y = model.editor_origin_y
    pane_width = full_content_width + 36.0
  }
  // The full row needs 1016pt; below it the bar switches to compact, and when
  // even the 624pt compact row does not fit it tightens the gaps to 2pt.
  let compact = pane_width - 4.0 < full_content_width
  let fits_compact = compact_content_width <= pane_width - 2.0
  let tight = compact && !fits_compact
  let content_width = if compact {
    if tight {
      tight_compact_content_width
    } else {
      compact_content_width
    }
  } else {
    full_content_width
  }
  // Below the tight row's 604pt the app switches to a two-row layout whose
  // widths are computed from the pane; only an extreme split (< 400pt) still
  // clips the two-row layout.
  let narrow = pane_width - 2.0 < tight_compact_content_width
  let bar_width = if narrow {
    (pane_width - 2.0).max(96.0)
  } else {
    content_width.min((pane_width - 2.0).max(96.0))
  }
  let margin = ((pane_width - bar_width) / 2.0).min(18.0)
  // The note header is 79pt tall on one row and 109pt when it stacks; keep the
  // bar below the breadcrumb row either way.
  let header_height = if pane_width - 36.0 < 206.0 { 109.0 } else { 79.0 }
  {
    x: pane_x + pane_width - bar_width - margin,
    y: pane_y + tab_strip_height + header_height + bar_gap,
    width: bar_width,
    height: if narrow {
      72.0
    } else {
      42.0
    },
    compact,
    tight,
    narrow,
    clip: if narrow {
      bar_width < 400.0
    } else {
      bar_width < content_width
    },
  }
}

///|
fn note_find_bar_view(
  model : AppModel,
  width~ : Double,
  compact~ : Bool,
  tight~ : Bool,
) -> @core.View[Msg] {
  @moui_markdown.markdown_find_bar(
    theme=if tight { find_bar_tight_theme() } else { app_theme() },
    query=model.note_find,
    replace_text=model.note_replace,
    options=model.note_find_options,
    status_label=note_find_status(model),
    on_query_input=query => NoteFindChanged(query),
    on_replace_input=text => NoteReplaceChanged(text),
    on_submit_query=NoteFindNext,
    on_submit_replace=NoteReplaceCurrent,
    on_toggle_case_sensitive=NoteFindOptionToggled(MatchCase),
    on_toggle_whole_word=NoteFindOptionToggled(WholeWord),
    on_toggle_regex=NoteFindOptionToggled(Regex),
    on_previous=NoteFindPrev,
    on_next=NoteFindNext,
    on_replace_current=NoteReplaceCurrent,
    on_replace_all=NoteReplaceAll,
    on_close=NoteFindClosed,
    width~,
    compact~,
    find_label=trm(model, "查找", "Find"),
    replace_label=trm(model, "替换", "Replace"),
    search_placeholder=trm(model, "在笔记中查找", "Find in note"),
    replacement_placeholder=trm(model, "替换为", "Replace with"),
    replace_button_label=trm(model, "替换", "Replace"),
    replace_all_button_label=trm(model, "全部", "All"),
    match_case_tooltip=trm(model, "区分大小写", "Match case"),
    whole_word_tooltip=trm(model, "全词匹配", "Whole word"),
    regex_tooltip=trm(model, "正则表达式", "Regex"),
    previous_tooltip=trm(model, "上一个匹配", "Previous match"),
    next_tooltip=trm(model, "下一个匹配", "Next match"),
    close_tooltip=trm(model, "关闭查找", "Close find bar"),
    key_prefix="mospace-find",
  )
}

///|
/// Two-row find bar for a pane that cannot hold the single-row compact layout
/// (~604pt). The query and replace fields take the flexible width, so every
/// control stays present instead of being clipped off the right edge. This is
/// app-side chrome: MoUI's `markdown_find_bar` keeps fixed-width children, and
/// the same Msgs drive both shapes.
fn narrow_find_bar_view(model : AppModel, width : Double) -> @core.View[Msg] {
  let status_width = if width >= 360.0 { 44.0 } else { 0.0 }
  let query_width = (width - 34.0 * 3.0 - 12.0 - 44.0).max(90.0)
  let query_field = @views.text_field(
      model.note_find,
      on_input=query => NoteFindChanged(query),
      on_submit=Some(NoteFindNext),
      placeholder=trm(model, "在笔记中查找", "Find in note"),
      variant=@views.TextFieldVariant::Outline,
      theme=app_theme(),
      width=query_width,
      height=34.0,
    )
    .key("mospace-find-find-query")
    .accessibility_label(trm(model, "在笔记中查找", "Find in note"))
  let first_row = @views.row(
    [
      query_field,
      @views.text(
        note_find_status(model),
        role=Caption,
        width=status_width,
        height=34.0,
        theme=app_theme(),
      )
      .font(ui_font(11.0))
      .foreground(ui_muted()),
      icon_button(
        model,
        "chevron-left",
        NoteFindPrev,
        trm(model, "上一个匹配", "Previous match"),
        34.0,
        34.0,
      ),
      icon_button(
        model,
        "chevron-right",
        NoteFindNext,
        trm(model, "下一个匹配", "Next match"),
        34.0,
        34.0,
      ),
      icon_button(
        model,
        "x",
        NoteFindClosed,
        trm(model, "关闭查找", "Close find bar"),
        34.0,
        34.0,
      ),
    ],
    spacing=4.0,
    align=Center,
  ).frame(width~, height=34.0)
  let replace_width = (width - 34.0 * 5.0 - 16.0 - 128.0).max(90.0)
  let replace_field = @views.text_field(
      model.note_replace,
      on_input=text => NoteReplaceChanged(text),
      on_submit=Some(NoteReplaceCurrent),
      placeholder=trm(model, "替换为", "Replace with"),
      variant=@views.TextFieldVariant::Outline,
      theme=app_theme(),
      width=replace_width,
      height=34.0,
    )
    .key("mospace-find-replace-text")
    .accessibility_label(trm(model, "替换为", "Replace with"))
  let second_row = @views.row(
    [
      replace_field,
      find_option_chip(
        "Aa",
        MatchCase,
        model.note_find_options.case_sensitive,
        trm(model, "区分大小写", "Match case"),
      ),
      find_option_chip(
        "W",
        WholeWord,
        model.note_find_options.whole_word,
        trm(model, "全词匹配", "Whole word"),
      ),
      find_option_chip(
        ".*",
        Regex,
        model.note_find_options.regex,
        trm(model, "正则表达式", "Regex"),
      ),
      @views.button(
        trm(model, "替换", "Replace"),
        on_click=NoteReplaceCurrent,
        variant=Tonal,
        width=64.0,
        height=34.0,
      ),
      @views.button(
        trm(model, "全部", "All"),
        on_click=NoteReplaceAll,
        variant=Tonal,
        width=64.0,
        height=34.0,
      ),
    ],
    spacing=4.0,
    align=Center,
  ).frame(width~, height=34.0)
  @views.column([first_row, second_row], spacing=4.0).frame(width~, height=72.0)
}

///|
/// An option chip drawn with the app's own container instead of a themed
/// Button: over the note canvas a Ghost/Outline Button chip lets the document
/// text show through and the glyph disappears, while a solid app chip paints
/// above the canvas like the rest of the app chrome.
fn find_option_chip(
  glyph : String,
  option : FindOption,
  active : Bool,
  label : String,
) -> @core.View[Msg] {
  let glyph_view = @views.center(
    @views.text(glyph, role=Caption, width=34.0, height=34.0, align=TextCenter)
    .font(ui_font(11.0))
    .foreground(if active { ui_accent() } else { ui_muted() }),
    width=34.0,
    height=34.0,
  )
  let chip = @views.container(
    glyph_view,
    width=34.0,
    height=34.0,
    background=if active { ui_accent_soft() } else { ui_surface() },
    corner_radius=6.0,
    border=Some(
      @core.BorderStyle::new(
        brush=@core.Brush::solid(if active { ui_accent() } else { ui_border() }),
        width=1.0,
      ),
    ),
    padding=0.0,
  )
  action_control(
    chip,
    NoteFindOptionToggled(option),
    label,
    key="mospace-find-option-" + glyph,
    role=@core.SemanticsRole::Button,
    radius=6.0,
  )
}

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
      source~,
      size=@core.Size::new(width~, height=0.0),
      font=ui_font(font_size),
      palette=Some(rich_text_palette()),
      compact_blank_gaps=true,
      wiki_links=wiki_link_options(),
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
        label(
          trm(model, "点击标签载入 ", "Click a tab to load ") + path,
          12.0,
          ui_faint(),
        ),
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
      if body_width < 240.0 {
        12.5
      } else {
        15.0
      },
      group=group_index,
    )
  } else if doc.kind is @domain.Code {
    let lines = cached_code_lines(path, doc.draft)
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
        preview_header(path, inner_width, language=model.settings.language),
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
        trm(model, "快速打开", "Quick Open"),
        on_click=PaletteOpen(PaletteMode::Files),
        variant=Tonal,
        width=96.0,
        height=30.0,
      ),
    ]
    if model.layout.groups.length() > 1 {
      actions.push(
        @views.button(
          trm(model, "关闭分栏", "Close Split"),
          on_click=CloseSplitRequested,
          variant=Outline,
          width=96.0,
          height=30.0,
        ),
      )
    }
    let empty_pane = @views.center(
      @views.column(
        [
          @views.text(
            trm(
              model, "此栏没有打开的文档", "No document open in this pane",
            ),
            role=Caption,
            width=260.0,
            height=20.0,
            align=TextCenter,
          )
          .font(ui_font(12.0))
          .foreground(ui_faint()),
          @views.text(
            trm(
              model, "点击文件栏、⌘P 或下方按钮打开", "Pick a file, press ⌘P or use a button below",
            ),
            role=Caption,
            width=300.0,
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
    return empty_pane
      .on_tap_with_frame((_, _) => FocusGroup(group_index))
      .focusable(focusable=false)
      .semantics_role(@core.SemanticsRole::Group)
  }
  let active = group_index == model.layout.active_group
  if active {
    editor_area(model, width, height)
  } else {
    // Every pixel of a background pane is a focus target: a plain click in the
    // body raises the pane, and link taps focus first before navigating.
    read_only_pane(model, path, group_index, width, height)
    .on_tap_with_frame((_, _) => FocusGroup(group_index))
    .focusable(focusable=false)
    .semantics_role(@core.SemanticsRole::Group)
  }
}

///|
/// Each pane is one island: the tab strip and the sheet share a rounded
/// surface, so a split window reads as two floating cards instead of a tiled
/// grid.
fn editor_card(
  model : AppModel,
  group_index : Int32,
  pane_id : Int32,
  width : Double,
  height : Double,
) -> @core.View[Msg] {
  let inner_width = (width - 2.0).max(160.0)
  let pane_height = (height - 41.0).max(160.0)
  // With several islands on screen, the focused one needs a stronger edge than
  // a tab underline. Focus follows the pane, not the group: a terminal can hold
  // focus while its neighboring document stays the active tab group.
  let focused = pane_id == model.layout.active_pane &&
    model.layout.panes.leaf_count() > 1
  // The strip and the sheet are opaque, so they would paint over the card's
  // rounded corners. Clip the island's content to the inner radius instead of
  // shrinking the panes, which keeps the split geometry exact.
  @views.container(
    @views.rounded_clip(
      @views.column(
        [
          tab_strip(model, group_index, pane_id, inner_width),
          @views.divider(axis=Horizontal, color=ui_border_soft(), inset=0.0),
          pane_view(model, group_index, inner_width, pane_height)
          .expanded()
          .on_secondary_tap(ContextMenuOpened(ContextEditor(group_index))),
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
      @core.BorderStyle::new(
        brush=@core.Brush::solid(
          if focused {
            ui_accent()
          } else {
            ui_border()
          },
        ),
        width=if focused { 1.5 } else { 1.0 },
      ),
    ),
    padding=0.0,
  )
}

///|
/// A draggable seam between two children of one split. Row splits resize with
/// horizontal drags and column splits with vertical drags, so the cursor and
/// the translation axis follow the split axis instead of the window edge.
fn pane_seam(
  model : AppModel,
  node_id : Int32,
  seam : Int32,
  axis : @workbench.PaneAxis,
  reference : Double,
  length : Double,
) -> @core.View[Msg] {
  let target = ResizeTarget::ResizePane(node_id, seam)
  let active = model.hovered_resize == target || model.resize_target == target
  match axis {
    @workbench.Row =>
      @views.container(
        @views.container(
          @views.empty(),
          width=1.0,
          height=length,
          background=if active { ui_accent() } else { ui_border() },
          padding=0.0,
        ),
        width=8.0,
        height=length,
        background=if active { ui_accent_soft() } else { ui_background() },
        padding=0.0,
      )
      .cursor(@core.CursorStyle::Icon(@core.CursorIcon::CursorColResize))
      .on_hover(inside => PaneHover(target, inside))
      .on_double_tap(EqualizePane(node_id))
      .on_drag(event => {
        PaneResize(target, event.phase, event.translation.x, reference)
      })
      .focusable(focusable=false)
      .semantics_role(@core.SemanticsRole::Separator)
      .accessibility_label(
        trm(
          model, "调整左右分区宽度，双击均分", "Resize pane widths; double-click to equalize",
        ),
      )
    @workbench.Column =>
      @views.container(
        @views.container(
          @views.empty(),
          width=length,
          height=1.0,
          background=if active { ui_accent() } else { ui_border() },
          padding=0.0,
        ),
        width=length,
        height=8.0,
        background=if active { ui_accent_soft() } else { ui_background() },
        padding=0.0,
      )
      .cursor(@core.CursorStyle::Icon(@core.CursorIcon::CursorRowResize))
      .on_hover(inside => PaneHover(target, inside))
      .on_double_tap(EqualizePane(node_id))
      .on_drag(event => {
        PaneResize(target, event.phase, event.translation.y, reference)
      })
      .focusable(focusable=false)
      .semantics_role(@core.SemanticsRole::Separator)
      .accessibility_label(
        trm(
          model, "调整上下分区高度，双击均分", "Resize pane heights; double-click to equalize",
        ),
      )
  }
}

///|
/// Render one split as a row or column of child panes with seams. Children get
/// exact frame sizes from normalized shares; the seam is an 8pt hit target,
/// not a 1px line, so nesting stays easy to grab on a trackpad.
fn pane_split_view(
  model : AppModel,
  node_id : Int32,
  axis : @workbench.PaneAxis,
  children : Array[@workbench.PaneChild],
  width : Double,
  height : Double,
  origin_x : Double,
  origin_y : Double,
) -> @core.View[Msg] {
  if children.length() == 0 {
    return @views.empty().frame(width~, height~)
  }
  let seam = 8.0
  let count = children.length()
  let along = if axis is @workbench.Row {
    (width - seam * (count - 1).to_double()).max(120.0)
  } else {
    (height - seam * (count - 1).to_double()).max(120.0)
  }
  let shares = model.layout.panes.child_shares(node_id)
  let items : Array[@core.View[Msg]] = []
  let mut offset = 0.0
  for index, child in children {
    if index > 0 {
      items.push(
        pane_seam(
          model,
          node_id,
          index - 1,
          axis,
          along,
          if axis is @workbench.Row {
            height
          } else {
            width
          },
        ),
      )
      offset = offset + seam
    }
    let share = if index < shares.length() { shares[index] } else { 0.0 }
    let extent = along * share
    if axis is @workbench.Row {
      items.push(
        pane_tree_view(
          model,
          child.node,
          extent,
          height,
          origin_x + offset,
          origin_y,
        ).frame(width=extent, height~),
      )
    } else {
      items.push(
        pane_tree_view(
          model,
          child.node,
          width,
          extent,
          origin_x,
          origin_y + offset,
        ).frame(width~, height=extent),
      )
    }
    offset = offset + extent
  }
  match axis {
    @workbench.Row =>
      @views.row(items, spacing=0.0, align=@style.Stretch).expanded()
    @workbench.Column => @views.column(items, spacing=0.0).expanded()
  }
}

///|
fn pane_leaf_view(
  model : AppModel,
  pane_id : Int32,
  kind : @workbench.PaneKind,
  width : Double,
  height : Double,
  origin_x : Double,
  origin_y : Double,
) -> @core.View[Msg] {
  model.pane_bounds.push({
    pane: pane_id,
    x: origin_x,
    y: origin_y,
    width,
    height,
  })
  let base = match kind {
    @workbench.Document(group_index) =>
      if group_index < 0 || group_index >= model.layout.groups.length() {
        @views.empty().frame(width~, height~)
      } else {
        editor_card(model, group_index, pane_id, width, height)
      }
    @workbench.Terminal =>
      terminal_pane(model, pane_id, width, height).on_secondary_tap(
        ContextMenuOpened(ContextTerminal(pane_id)),
      )
  }
  match model.pane_drag {
    Some(drag) =>
      if drag.target == pane_id {
        @views.stack([
          base,
          pane_drop_preview(
            drag.zone,
            width,
            height,
            language=model.settings.language,
          ),
        ])
      } else {
        base
      }
    None =>
      match model.tab_drag {
        Some(drag) =>
          if drag.outside && drag.target_pane == pane_id {
            @views.stack([
              base,
              pane_drop_preview(
                drag.zone,
                width,
                height,
                language=model.settings.language,
              ),
            ])
          } else {
            base
          }
        None => base
      }
  }
}

///|
fn pane_tree_view(
  model : AppModel,
  node_id : Int32,
  width : Double,
  height : Double,
  origin_x : Double,
  origin_y : Double,
) -> @core.View[Msg] {
  match model.layout.panes.node(node_id) {
    Some(@workbench.Leaf(leaf)) =>
      pane_leaf_view(
        model,
        node_id,
        leaf.kind,
        width,
        height,
        origin_x,
        origin_y,
      )
    Some(@workbench.Split(axis, children)) =>
      pane_split_view(
        model, node_id, axis, children, width, height, origin_x, origin_y,
      )
    None => @views.empty().frame(width~, height~)
  }
}

///|
fn editor_workspace(
  model : AppModel,
  width : Double,
  height : Double,
  origin_x : Double,
  origin_y : Double,
) -> @core.View[Msg] {
  let panes = model.layout.panes
  let focused = if panes.valid_leaf(model.maximized_pane) {
    model.maximized_pane
  } else {
    panes.root
  }
  let path = model.active_path()
  pane_tree_view(model, focused, width, height, origin_x, origin_y)
  .expanded()
  .semantics_role(@core.SemanticsRole::Main)
  .accessibility_label(
    if path == "" {
      trm(
        model, "编辑器区域，未打开文件", "Editor area, no file open",
      )
    } else {
      trm(
        model, "编辑器区域，当前文件 ", "Editor area, current file ",
      ) +
      path
    },
  )
}

///|
/// Progress stage for a chunked read. The bar is determinate because every
/// tick advances `loaded`; a preview uses its own small goal, so the percentage
/// reflects the bytes being prepared for the read-only viewer.
fn file_loading_stage(
  load : FileLoad,
  width : Double,
  height : Double,
  language~ : @domain.Language = @domain.Zh,
) -> @core.View[Msg] {
  let percent = if load.goal <= 0L {
    100.0
  } else {
    (load.loaded.to_double() / load.goal.to_double() * 100.0)
    .max(0.0)
    .min(100.0)
  }
  let bar_width = (width.min(520.0) - 80.0).max(160.0)
  let filled = bar_width * percent / 100.0
  let bar = @views.container(
    if filled <= 0.0 {
      @views.empty()
    } else {
      @views.container(
        @views.empty().frame(width=filled, height=6.0),
        width=filled,
        height=6.0,
        background=ui_accent(),
        corner_radius=3.0,
        padding=0.0,
      )
    },
    width=bar_width,
    height=6.0,
    background=ui_surface_alt(),
    corner_radius=3.0,
    padding=0.0,
  )
  let title = if load.preview {
    tr(language, "正在读取大文件预览", "Preparing large-file preview")
  } else {
    tr(language, "正在读取文件", "Reading file")
  }
  let detail = if load.preview {
    tr(
      language,
      "文件 " +
      format_byte_size(load.full_size) +
      "，超过工作空间文本上限；将只读显示开头部分。",
      "File is " +
      format_byte_size(load.full_size) +
      ", over the workspace text limit; only the beginning will be shown read-only.",
    )
  } else {
    tr(
      language, "按块读取并保持窗口响应。", "Reading in chunks while keeping the window responsive.",
    )
  }
  let announce = title +
    tr(language, "，", ", ") +
    percent.round().to_int().to_string() +
    "%"
  @views.center(
    @views.column(
      [
        app_icon(
          if load.preview {
            "lock"
          } else {
            "file-text"
          },
          22.0,
          if load.preview {
            ui_warning()
          } else {
            ui_muted()
          },
          title,
        ),
        @views.text(
          title,
          role=Title,
          width=360.0,
          height=28.0,
          align=TextCenter,
        )
        .font(ui_font(15.0))
        .foreground(ui_text()),
        @views.text(
          load.path,
          role=Caption,
          width=460.0,
          height=20.0,
          align=TextCenter,
        )
        .font(mono_font(11.0))
        .foreground(ui_muted()),
        bar,
        @views.text(
          format_byte_size(load.loaded) +
          " / " +
          format_byte_size(load.goal) +
          "  ·  " +
          percent.round().to_int().to_string() +
          "%",
          role=Caption,
          width=360.0,
          height=18.0,
          align=TextCenter,
        )
        .font(ui_font(11.0))
        .foreground(ui_faint()),
        @views.text(
          detail,
          role=Caption,
          width=460.0,
          height=20.0,
          align=TextCenter,
        )
        .font(ui_font(11.0))
        .foreground(ui_faint()),
      ],
      spacing=8.0,
      align=Center,
    ),
    width~,
    height~,
  )
  .semantics_role(@core.SemanticsRole::Progress)
  .accessibility_label(announce)
  .semantics_live(@core.SemanticsLive::Polite, live_atomic=true)
}

///|
/// The banner stays inside the editor card, so a previewed file cannot be
/// mistaken for a normal editor: the lock, the size and the "use an external
/// editor" instruction are visible without opening the status toast.
fn read_only_banner(
  language~ : @domain.Language = @domain.Zh,
) -> @core.View[Msg] {
  @views.container(
    @views.row(
      [
        app_icon(
          "lock",
          12.0,
          ui_warning(),
          tr(language, "只读预览", "Read-only"),
        ),
        @views.text(
          tr(
            language, "只读预览 · 文件超过工作空间文本上限 · 仅显示开头部分，修改请使用外部编辑器",
            "Read-only · over text limit · beginning only; edit externally",
          ),
          role=Caption,
          width=380.0,
          height=18.0,
          align=TextStart,
        )
        .font(ui_font(10.5))
        .foreground(ui_warning()),
      ],
      spacing=6.0,
      align=Center,
      justify=@style.Start,
    ),
    width=420.0,
    height=28.0,
    background=ui_surface_alt(),
    corner_radius=5.0,
    padding=6.0,
  )
  // The path is already in the header; this banner only carries the policy.
  .frame(width=420.0, height=28.0)
  .semantics_role(@core.SemanticsRole::Alert)
  .accessibility_label(
    tr(
      language, "只读预览，文件超过工作空间文本上限，仅显示开头部分，修改请使用外部编辑器",
      "Read-only preview, over the workspace text limit, showing the beginning only; use an external editor to modify it",
    ),
  )
}

///|
/// A tab whose file failed to read: name the path, show why, and offer to close
/// the tab. Without this the pane would keep the "Reading …" placeholder
/// forever, because a failed read leaves neither a document nor an in-flight
/// load behind.
fn file_open_error_stage(
  model : AppModel,
  path : String,
  reason : String,
  width : Double,
  height : Double,
) -> @core.View[Msg] {
  let text_width = (width - 64.0).max(180.0)
  let close_button = @views.button(
    trm(model, "关闭标签", "Close Tab"),
    on_click=CloseTabRequested(path),
    variant=Tonal,
    width=112.0,
    height=32.0,
  )
  @views.center(
    @views.column(
      [
        @views.text(
          trm(model, "无法打开 ", "Cannot open ") + path,
          role=Body,
          width=text_width,
          height=24.0,
          align=TextCenter,
        )
        .font(ui_font(13.0))
        .foreground(ui_text()),
        @views.text(
          reason,
          role=Caption,
          width=text_width,
          height=20.0,
          align=TextCenter,
        )
        .font(ui_font(11.0))
        .foreground(ui_muted()),
        @views.text(
          trm(
            model, "文件可能已被移动或删除；重新打开会再次尝试读取。",
            "The file may have been moved or deleted; reopening retries the read.",
          ),
          role=Caption,
          width=text_width,
          height=20.0,
          align=TextCenter,
        )
        .font(ui_font(11.0))
        .foreground(ui_faint()),
        close_button,
      ],
      spacing=8.0,
      align=Center,
    ),
    width~,
    height~,
  )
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
      if doc.read_only {
        code_viewer(model, doc, width, height)
      } else if is_remote_path(path) {
        // Remote text opens in the source viewer, like VS Code; the edit
        // toggle switches to the same editor local code uses, and ⌘S writes
        // the draft back over `ssh`.
        if active_view is Some(@workbench.CodeEdit) {
          code_editor(model, doc, width, height)
        } else {
          code_viewer(model, doc, width, height)
        }
      } else if doc.kind is @domain.Markdown {
        note_editor(model, doc, width, height)
      } else if @domain.classify_path(path) is @domain.Code {
        if active_view is Some(@workbench.CodeEdit) {
          code_editor(model, doc, width, height)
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
    None =>
      match model.file_loads.get(path) {
        Some(load) =>
          file_loading_stage(
            load,
            width,
            height,
            language=model.settings.language,
          )
        None =>
          match model.file_open_errors.get(path) {
            Some(reason) =>
              file_open_error_stage(model, path, reason, width, height)
            None =>
              label(
                trm(model, "正在读取 ", "Reading ") +
                path +
                trm(model, " …", " …"),
                13.0,
                ui_muted(),
              )
          }
      }
  }
}

///|
fn app_bar(model : AppModel, width : Double) -> @core.View[Msg] {
  let path = model.active_path()
  // One titlebar: every control here shares this scope so none of them
  // collides with the tab strip's own "New note".
  let scope = "titlebar"
  let back = icon_button(
    model,
    "chevron-left",
    BackRequested,
    trm(model, "后退", "Back"),
    26.0,
    24.0,
    enabled=model.history.can_go_back(),
    scope~,
  )
  let forward = icon_button(
    model,
    "chevron-right",
    ForwardRequested,
    trm(model, "前进", "Forward"),
    26.0,
    24.0,
    enabled=model.history.can_go_forward(),
    scope~,
  )
  let nav_group = @views.container(
    @views.row([back, forward], spacing=0.0, align=Center),
    width=56.0,
    height=26.0,
    background=ui_surface_alt(),
    corner_radius=6.0,
    border=Some(
      @core.BorderStyle::new(
        brush=@core.Brush::solid(ui_border_soft()),
        width=1.0,
      ),
    ),
    padding=1.0,
  )
  let search_base = @views.container(
    @views.row(
      [
        app_icon("search", 13.0, ui_faint(), trm(model, "搜索", "Search")),
        @views.text(
          trm(model, "搜索或跳转…", "Search or jump…"),
          role=Caption,
          width=112.0,
          height=16.0,
        )
        .font(ui_font(11.0))
        .foreground(ui_muted()),
        @views.spacer(min_length=4.0, weight=1.0),
        keycap("⌘P", 28.0),
      ],
      spacing=6.0,
      align=Center,
    ),
    width=176.0,
    height=26.0,
    background=ui_surface_alt(),
    corner_radius=6.0,
    border=Some(
      @core.BorderStyle::new(
        brush=@core.Brush::solid(ui_border_soft()),
        width=1.0,
      ),
    ),
    padding=5.0,
  )
  let search = action_control(
    search_base,
    PaletteOpen(PaletteMode::Files),
    trm(
      model, "搜索或跳转，命令面板快捷键 ⌘P", "Search or jump; the command palette is ⌘P",
    ),
    key="titlebar:search",
    radius=6.0,
  )
  let brand = @views.row(
    [
      brand_mark(20.0),
      @views.column(
        [
          @views.text("MoSpace", role=Title, width=88.0, height=19.0)
          .font(serif_font(15.5))
          .foreground(ui_text()),
          @views.text(
            workspace_label(model.root, model.settings.language),
            role=Caption,
            width=128.0,
            height=13.0,
            align=TextStart,
          )
          .font(ui_font(9.5))
          .foreground(ui_muted()),
        ],
        spacing=0.0,
        align=@style.Start,
      ),
    ],
    spacing=8.0,
    align=Center,
  )
  let command_chip = action_control(
    @views.container(
      @views.row(
        [
          @views.text(
            trm(model, "命令", "Cmd"),
            role=Caption,
            width=24.0,
            height=16.0,
          )
          .font(ui_font(11.0))
          .foreground(ui_muted()),
          keycap("⌘⇧P", 38.0),
        ],
        spacing=5.0,
        align=Center,
      ),
      width=80.0,
      height=26.0,
      background=ui_surface_alt(),
      corner_radius=6.0,
      border=Some(
        @core.BorderStyle::new(
          brush=@core.Brush::solid(ui_border_soft()),
          width=1.0,
        ),
      ),
      padding=5.0,
    ),
    PaletteOpen(PaletteMode::Commands),
    trm(model, "命令面板 ⌘⇧P", "Command palette ⌘⇧P"),
    key="titlebar:commands",
    radius=6.0,
  )
  let titlebar_row = @views.row(
    [
      // The unified titlebar overlays this row with AppKit's traffic lights.
      // Reserve their cluster plus a full gap; 66pt left the brand mark
      // almost touching the buttons and read as one crowded block.
      @views.container(
        @views.empty(),
        width=90.0,
        height=1.0,
        background=ui_transparent(),
        padding=0.0,
      ),
      brand,
      nav_group,
      @views.spacer(min_length=10.0, weight=1.0),
      command_chip,
      @views.container(
        @views.empty(),
        width=1.0,
        height=16.0,
        background=ui_border_soft(),
        padding=0.0,
      ),
      if model.focus_mode {
        icon_button_active(
          model,
          "maximize",
          ToggleFocusMode,
          trm(model, "退出专注模式", "Exit focus mode"),
          26.0,
          26.0,
          scope~,
        )
      } else {
        icon_button(
          model,
          "maximize",
          ToggleFocusMode,
          trm(model, "进入专注模式", "Enter focus mode"),
          26.0,
          26.0,
          scope~,
        )
      },
      if model.terminal_open {
        icon_button_active(
          model,
          "terminal",
          TerminalToggle,
          trm(model, "隐藏终端", "Hide terminal"),
          26.0,
          26.0,
          scope~,
        )
      } else {
        icon_button(
          model,
          "terminal",
          TerminalToggle,
          trm(model, "打开终端", "Open terminal"),
          26.0,
          26.0,
          scope~,
        )
      },
      icon_button(
        model,
        "settings",
        SettingsOpen,
        trm(model, "设置", "Settings"),
        26.0,
        26.0,
        scope~,
      ),
      icon_button(
        model,
        "plus",
        NewNoteRequested,
        trm(model, "新建笔记", "New note"),
        26.0,
        26.0,
        scope~,
      ),
      icon_button(
        model,
        "save",
        SaveRequested(path),
        trm(model, "保存", "Save"),
        26.0,
        26.0,
        enabled=path != "",
        scope~,
      ),
      icon_button(
        model,
        "folder-open",
        OpenFolderRequested,
        trm(model, "打开目录", "Open folder"),
        26.0,
        26.0,
        scope~,
      ),
    ],
    spacing=6.0,
    align=Center,
    justify=@style.Start,
  ).frame(width=(width - 16.0).max(400.0), height=26.0)
  // The search field is centered against the window, not against whatever
  // space is left between the brand and the trailing controls. The overlay
  // spans the titlebar so `center` can use its full width; the 960pt window
  // minimum still leaves the left and right clusters clear of its 176pt box.
  let search_overlay = @views.center(
    search,
    width=(width - 16.0).max(400.0),
    height=26.0,
  )
  @views.container(
    @views.stack([titlebar_row, search_overlay]),
    width~,
    height=TITLEBAR_HEIGHT,
    background=ui_surface(),
    padding=8.0,
  )
}

///|
/// Human-readable language mode for the status bar. The highlighter works with
/// lower-case identifiers; this is the name users expect to see beside the
/// cursor position.
fn status_language(
  path : String,
  language~ : @domain.Language = @domain.Zh,
) -> String {
  if path == "" {
    return ""
  }
  let name = file_name_of(path)
  if name == "moon.pkg" || name == "moon.mod" {
    return "MoonBit"
  }
  match @domain.classify_path(path) {
    @domain.Markdown => "Markdown"
    @domain.Code =>
      match code_language(path) {
        "moonbit" => "MoonBit"
        "python" => "Python"
        "rust" => "Rust"
        "go" => "Go"
        "typescript" => "TypeScript"
        "javascript" => "JavaScript"
        "html" => "HTML"
        "css" => "CSS"
        "bash" => "Shell"
        "yaml" => "YAML"
        "c" => "C"
        "cpp" => "C++"
        "json" => "JSON"
        _ => tr(language, "代码", "Code")
      }
    @domain.Text => tr(language, "纯文本", "Plain Text")
    @domain.Image => tr(language, "图片", "Image")
    @domain.Attachment | @domain.Unknown => tr(language, "文件", "File")
    @domain.Directory => ""
  }
}

///|
fn status_encoding(path : String) -> String {
  if path != "" && @domain.is_textual(@domain.classify_path(path)) {
    "UTF-8"
  } else {
    ""
  }
}

///|
/// 1-based line and column for a character offset. Character offsets are what
/// the rich editor reports through its source ranges, so counting code points
/// keeps the status bar aligned with the caret in mixed CJK/latin files.
fn line_column_at_offset(text : String, offset : Int32) -> (Int32, Int32) {
  let chars = text.to_array()
  let limit = offset.max(0).min(chars.length())
  let mut line = 1
  let mut column = 1
  for i in 0..<limit {
    if chars[i] == '\n' {
      line = line + 1
      column = 1
    } else {
      column = column + 1
    }
  }
  (line, column)
}

///|
/// Cursor readout for the active document. The editable code sheet reports a
/// real caret; the read-only code view only knows its selected line. Notes use
/// the selection end as a caret, which is exact for an insertion point.
fn status_cursor(
  model : AppModel,
  path : String,
  view : @workbench.DocumentView,
  document : @workbench.OpenDocument?,
) -> String {
  let source = match document {
    Some(document) => document.draft
    None => return ""
  }
  match view {
    @workbench.CodeEdit =>
      if model.code_caret_path == path {
        let (line, column) = line_column_at_offset(source, model.code_caret)
        trm(model, "行 ", "Ln ") +
        line.to_string() +
        trm(model, "，列 ", ", Col ") +
        column.to_string()
      } else {
        trm(model, "行 1，列 1", "Ln 1, Col 1")
      }
    @workbench.CodeView =>
      if model.code_sel_start >= 1 {
        trm(model, "行 ", "Ln ") + model.code_sel_start.to_string()
      } else {
        ""
      }
    @workbench.NoteEdit | @workbench.NoteRead =>
      if model.note_sel_end >= 0 {
        let (line, column) = line_column_at_offset(source, model.note_sel_end)
        trm(model, "行 ", "Ln ") +
        line.to_string() +
        trm(model, "，列 ", ", Col ") +
        column.to_string()
      } else {
        ""
      }
    _ => ""
  }
}

///|
fn status_separator() -> @core.View[Msg] {
  @views.container(
    @views.empty(),
    width=1.0,
    height=12.0,
    background=ui_border(),
    padding=0.0,
  )
}

///|
fn status_bar(model : AppModel, width : Double) -> @core.View[Msg] {
  let group = model.layout.groups[model.layout.active_group]
  let path = model.active_path()
  let tab_view = match group.active_tab() {
    Some(tab) => Some(tab.view)
    None => None
  }
  let document = model.store.get(path)
  let dirty = match document {
    Some(doc) => doc.is_dirty()
    None => false
  }
  let note_stats = match model.note_sessions.get(path) {
    Some(session) if @domain.is_markdown_path(path) =>
      session.word_count.to_string() +
      trm(model, " 字 · 约 ", " words · ~") +
      session.reading_minutes.to_string() +
      trm(model, " 分钟", " min")
    _ => ""
  }
  let cursor = match tab_view {
    Some(view) => status_cursor(model, path, view, document)
    None => ""
  }
  let language = status_language(path, language=model.settings.language)
  let encoding = status_encoding(path)
  let path_width = if width * 0.28 > 320.0 {
    320.0
  } else {
    (width * 0.28).max(110.0)
  }
  let dot = status_dot(
    6.0,
    if model.status_error {
      ui_danger()
    } else {
      ui_accent()
    },
  )
  let dirty_badge = if dirty {
    @views.row(
      [
        status_dot(6.0, ui_danger()),
        @views.text(
          trm(model, "未保存", "Unsaved"),
          role=Caption,
          width=54.0,
          height=18.0,
        )
        .font(ui_font(10.0))
        .foreground(ui_danger()),
      ],
      spacing=4.0,
      align=Center,
    ).frame(width=74.0, height=18.0)
  } else {
    @views.empty()
  }
  let items : Array[@core.View[Msg]] = [
    dot,
    @views.text(
      if path == "" {
        trm(model, "未打开文件", "No file open")
      } else {
        fit_text(path, fit_budget(path_width, 10.0), clean=false)
      },
      role=Caption,
      width=path_width,
      height=18.0,
      align=TextStart,
    )
    .font(mono_font(10.0))
    .foreground(ui_muted()),
  ]
  if dirty {
    items.push(dirty_badge)
  }
  items.push(@views.spacer(min_length=8.0, weight=1.0))
  if note_stats != "" {
    items.push(
      @views.text(
        fit_text(note_stats, fit_budget(116.0, 10.0), clean=false),
        role=Caption,
        width=116.0,
        height=18.0,
        align=TextEnd,
      )
      .font(ui_font(10.0))
      .foreground(ui_faint()),
    )
    items.push(status_separator())
  }
  if cursor != "" {
    items.push(status_separator())
    items.push(
      @views.text(
        cursor,
        role=Caption,
        width=104.0,
        height=18.0,
        align=TextStart,
      )
      .font(ui_font(10.0))
      .foreground(ui_muted()),
    )
  }
  if language != "" {
    items.push(
      @views.text(
        language,
        role=Caption,
        width=64.0,
        height=18.0,
        align=TextStart,
      )
      .font(ui_font(10.0))
      .foreground(ui_faint()),
    )
  }
  if encoding != "" {
    items.push(
      @views.text(
        encoding,
        role=Caption,
        width=44.0,
        height=18.0,
        align=TextStart,
      )
      .font(ui_font(10.0))
      .foreground(ui_faint()),
    )
  }
  items.push(
    @views.text(
      trm(model, "索引 ", "Index ") +
      model.index.documents().length().to_string(),
      role=Caption,
      width=64.0,
      height=18.0,
      align=TextEnd,
    )
    .font(ui_font(10.0))
    .foreground(ui_faint()),
  )
  items.push(
    @views.text(
      trm(model, "组 ", "Group ") +
      (model.layout.active_group + 1).to_string() +
      "/" +
      model.layout.groups.length().to_string(),
      role=Caption,
      width=64.0,
      height=18.0,
      align=TextEnd,
    )
    .font(ui_font(10.0))
    .foreground(ui_faint()),
  )
  items.push(
    @views.text(
      trm(model, "标签 ", "Tabs ") + group.tabs.length().to_string(),
      role=Caption,
      width=60.0,
      height=18.0,
      align=TextEnd,
    )
    .font(ui_font(10.0))
    .foreground(ui_faint()),
  )
  let summary = if path == "" {
    trm(model, "状态栏，未打开文件", "Status bar, no file open")
  } else {
    trm(model, "状态栏，", "Status bar, ") +
    path +
    (if dirty { trm(model, "，未保存", ", unsaved") } else { "" }) +
    (if cursor != "" { trm(model, "，", ", ") + cursor } else { "" }) +
    (if language != "" { trm(model, "，", ", ") + language } else { "" })
  }
  @views.container(
    @views.row(items, spacing=8.0, align=Center).frame(
      width=(width - 12.0).max(320.0),
      height=18.0,
    ),
    width~,
    height=26.0,
    background=ui_surface_alt(),
    padding=6.0,
  )
  .semantics_role(@core.SemanticsRole::Status)
  .accessibility_label(summary)
}

///|
/// Toast for the latest action acknowledgement. It floats above the status bar
/// with a real close affordance instead of occupying a permanent column, so a
/// stale "已打开…" sentence never crowds the language and cursor readouts.
fn notice_toast(
  model : AppModel,
  viewport_width : Double,
  viewport_height : Double,
) -> @core.View[Msg] {
  let toast_width = (viewport_width * 0.42).min(520.0).max(300.0)
  let text_width = (toast_width - 68.0).max(140.0)
  let message = fit_text(
    model.status,
    fit_budget(text_width, 11.5),
    clean=false,
  )
  let dot = @views.container(
    @views.empty(),
    width=7.0,
    height=7.0,
    background=if model.status_error { ui_danger() } else { ui_accent() },
    corner_radius=4.0,
    padding=0.0,
  )
  let chip = @views.container(
      @views.padding_xy(
        @views.row(
          [
            dot,
            @views.text(
              message,
              role=Caption,
              width=text_width,
              height=20.0,
              align=TextStart,
            )
            .font(ui_font(11.5))
            .foreground(ui_text()),
            action_control(
              @views.container(
                @views.text(
                  "×",
                  role=Caption,
                  width=18.0,
                  height=20.0,
                  align=TextCenter,
                )
                .font(ui_font(13.0))
                .foreground(ui_faint()),
                width=18.0,
                height=20.0,
                background=ui_transparent(),
                padding=0.0,
              ),
              ToastDismissed,
              trm(model, "关闭通知", "Dismiss notification"),
              key="toast-close",
              radius=4.0,
            ),
          ],
          spacing=10.0,
          align=Center,
        ).frame(width=(toast_width - 24.0).max(120.0), height=20.0),
        horizontal=12.0,
        vertical=9.0,
      ),
      width=toast_width,
      height=38.0,
      background=ui_surface_alt(),
      corner_radius=9.0,
      border=Some(
        @core.BorderStyle::new(
          brush=@core.Brush::solid(
            if model.status_error {
              ui_danger()
            } else {
              ui_border_soft()
            },
          ),
          width=1.0,
        ),
      ),
      padding=0.0,
    )
    .on_tap_with_frame((_, _) => ToastDismissed)
    .focusable(focusable=false)
    .cursor(@core.CursorStyle::Icon(@core.CursorIcon::CursorPointer))
    .semantics_role(@core.SemanticsRole::Alert)
    .accessibility_label(model.status)
    .semantics_live(
      if model.status_error {
        @core.SemanticsLive::Assertive
      } else {
        @core.SemanticsLive::Polite
      },
      live_atomic=true,
    )
  let bottom_row = @views.row(
    [@views.spacer(min_length=0.0, weight=1.0), chip],
    spacing=0.0,
    align=Center,
  ).frame(width=(viewport_width - 36.0).max(320.0), height=38.0)
  @views.column(
    [
      @views.spacer(min_length=0.0, weight=1.0),
      @views.padding_edges(bottom_row, right=18.0, bottom=38.0, left=18.0),
    ],
    spacing=0.0,
  ).frame(width=viewport_width, height=viewport_height)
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
  .focusable(focusable=false)
  .semantics_role(@core.SemanticsRole::Separator)
  .accessibility_label(
    match target {
      ResizeLeft =>
        trm(model, "调整资源管理器宽度", "Resize the explorer width")
      ResizeRight =>
        trm(model, "调整检查器宽度", "Resize the inspector width")
      _ => trm(model, "调整布局宽度", "Resize the layout width")
    },
  )
}

///|
pub fn root(
  model : AppModel,
  viewport_width : Double,
  viewport_height : Double,
) -> @core.View[Msg] {
  // The terminal is a pane inside the workspace tree now, so the window has no
  // separate bottom strip: the status bar sits directly under the islands.
  let main_height = (viewport_height - TITLEBAR_HEIGHT - 26.0 - 2.0).max(240.0)
  let pad = 8.0
  let gutter = 8.0
  let focus = model.focus_mode
  let show_rail = !focus
  let show_left = model.layout.show_left && !focus
  let show_right = model.layout.show_right && !focus
  let rail_width = if show_rail { RAIL_WIDTH } else { 0.0 }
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
  // The pane renderer records leaf frames relative to this origin; the drag
  // hit-test runs in window points, so the origin is cached alongside them.
  model.editor_origin_x = rail_width +
    pad +
    (if focus {
      (content_width - focus_width).max(0.0) / 2.0
    } else {
      left_width + left_gutter
    })
  // Keep the pane headers below the native unified titlebar's drag band:
  // otherwise AppKit starts a window drag from the upper half of a tab-grip
  // before MoUI can turn the press into a pane reflow.
  model.editor_origin_y = TITLEBAR_HEIGHT + pad
  model.pane_bounds.clear()
  model.tab_bounds.clear()
  let cards : Array[@core.View[Msg]] = []
  if show_left {
    cards.push(sidebar(model, left_width, card_height))
    cards.push(resize_handle(model, ResizeTarget::ResizeLeft, 0.0, card_height))
  }
  if focus {
    cards.push(@views.spacer(min_length=0.0, weight=1.0))
    cards.push(
      editor_workspace(
        model,
        focus_width,
        card_height,
        model.editor_origin_x,
        model.editor_origin_y,
      ).frame(width=focus_width, height=card_height),
    )
    cards.push(@views.spacer(min_length=0.0, weight=1.0))
  } else {
    cards.push(
      editor_workspace(
        model,
        center_width,
        card_height,
        model.editor_origin_x,
        model.editor_origin_y,
      ),
    )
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
    app_bar(model, viewport_width).frame(height=TITLEBAR_HEIGHT),
    @views.divider(axis=Horizontal, color=ui_border(), inset=0.0),
    main,
  ]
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
  let layers : Array[@core.View[Msg]] = [background, content]
  if model.status_toast_active && model.status != "" {
    layers.push(notice_toast(model, viewport_width, viewport_height))
  }
  match model.pane_drag {
    Some(drag) =>
      layers.push(pane_drag_ghost(model, drag, viewport_width, viewport_height))
    None => ()
  }
  match model.tab_drag {
    Some(drag) =>
      layers.push(
        tab_drag_ghost(
          drag,
          viewport_width,
          viewport_height,
          language=model.settings.language,
        ),
      )
    None => ()
  }
  let base = @views.stack(layers)
  let base = base.disabled(disabled=model.palette_open || model.settings_open)
  app_overlay_host(base, model).theme(app_theme())
}
