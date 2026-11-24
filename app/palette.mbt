///|
/// File quick-open results, boosted by the recent-file list.
pub fn palette_file_results(model : AppModel) -> Array[@index.SearchHit] {
  @index.quick_open(model.index, model.palette_query, model.recent_paths, 50)
}

///|
/// Quick-open scope selected by the query's leading character. Only the Files
/// tab has prefixes; the other tabs already name their scope.
fn palette_prefix(model : AppModel) -> PalettePrefix {
  match model.palette_mode {
    Files =>
      if model.palette_query.has_prefix(":") {
        LinePrefix
      } else if model.palette_query.has_prefix("@") {
        SymbolPrefix
      } else if model.palette_query.has_prefix("~") {
        RecentPrefix
      } else {
        NoPrefix
      }
    _ => NoPrefix
  }
}

///|
/// The query without its scope character. The input keeps the prefix visible so
/// the active scope stays discoverable while typing.
fn palette_scoped_query(model : AppModel) -> String {
  match palette_prefix(model) {
    NoPrefix => model.palette_query
    _ => {
      let query = model.palette_query
      if query.length() > 1 {
        query[1:].to_owned().trim().to_owned()
      } else {
        ""
      }
    }
  }
}

///|
/// Symbol hits for the `@` scope. Headings are the note's outline, so the row
/// title is the heading text and the trailing tag carries its file and line.
fn palette_symbol_results(model : AppModel) -> Array[@index.SearchHit] {
  @index.quick_symbols(model.index, palette_scoped_query(model), 50)
}

///|
fn palette_recent_rank(model : AppModel, path : String) -> Int32 {
  let mut rank = 9999
  for index, candidate in model.recent_paths {
    if candidate == path && rank == 9999 {
      rank = index
    }
  }
  rank
}

///|
/// Recent-file hits for the `~` scope: quick-open ranking restricted to the
/// recent stack. With no residual query the rows keep the stack's own order,
/// so `~` alone reads as "most recent first".
fn palette_recent_results(model : AppModel) -> Array[@index.SearchHit] {
  let hits : Array[@index.SearchHit] = []
  if model.recent_paths.length() == 0 {
    return hits
  }
  let query = palette_scoped_query(model)
  for hit in @index.quick_open(model.index, query, model.recent_paths, 80) {
    if path_in_list(model.recent_paths, hit.path) {
      hits.push(hit)
    }
  }
  if query == "" {
    hits.sort_by((a, b) => {
      palette_recent_rank(model, a.path).compare(
        palette_recent_rank(model, b.path),
      )
    })
  }
  if hits.length() > 50 {
    hits[:50].to_owned()
  } else {
    hits
  }
}

///|
/// The result set the Files scope currently promises. `LinePrefix` returns no
/// file rows: its single row is produced by the line-number parser instead.
fn palette_scoped_results(model : AppModel) -> Array[@index.SearchHit] {
  match palette_prefix(model) {
    LinePrefix => []
    SymbolPrefix => palette_symbol_results(model)
    RecentPrefix => palette_recent_results(model)
    NoPrefix => palette_file_results(model)
  }
}

///|
/// Resolve the `:` scope against the active document. Separated from the update
/// handler so the jump target can be asserted without building a runtime.
fn palette_line_target(model : AppModel) -> (String, Int32)? {
  match palette_line_number(palette_scoped_query(model)) {
    Some(line) => {
      let path = model.active_path()
      match model.store.get(path) {
        Some(_) => Some((path, line))
        None => None
      }
    }
    None => None
  }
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
/// Layout presets are few and well named, so substring matching on the label,
/// description and bilingual keywords is enough and stays predictable.
pub fn palette_layout_results(
  model : AppModel,
) -> Array[@workbench.LayoutPreset] {
  let query = model.palette_query.trim().to_lower()
  let results : Array[@workbench.LayoutPreset] = []
  for preset in @workbench.LayoutPreset::all() {
    if query == "" ||
      preset.label().to_lower().contains(query) ||
      preset.description().to_lower().contains(query) ||
      preset.keywords().to_lower().contains(query) {
      results.push(preset)
    }
  }
  results
}

///|
fn palette_line_number(query : String) -> Int32? {
  let trimmed = query.trim()
  if trimmed == "" {
    return None
  }
  let chars = trimmed.to_array()
  let mut value = 0
  for ch in chars {
    if ch < '0' || ch > '9' {
      return None
    }
    value = value * 10 + (ch.to_int() - '0'.to_int())
    if value > 1_000_000 {
      return None
    }
  }
  if value <= 0 {
    None
  } else {
    Some(value)
  }
}

///|
fn palette_line_start_offset(text : String, line : Int32) -> Int32 {
  let chars = text.to_array()
  let mut offset = 0
  let mut current = 1
  while offset < chars.length() && current < line {
    if chars[offset] == '\n' {
      current = current + 1
    }
    offset = offset + 1
  }
  offset
}

///|
pub fn palette_result_count(model : AppModel) -> Int32 {
  match model.palette_mode {
    Files =>
      match palette_prefix(model) {
        LinePrefix =>
          match palette_line_number(palette_scoped_query(model)) {
            Some(_) => 1
            None => 0
          }
        _ => palette_scoped_results(model).length()
      }
    Commands => palette_command_results(model).length()
    Search => palette_search_results(model).length()
    Layout => palette_layout_results(model).length()
    Line =>
      match palette_line_number(model.palette_query) {
        Some(_) => 1
        None => 0
      }
    Folders => palette_folder_results(model).length()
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
/// How many rows stay visible before the list windows around the selection.
/// Command rows are single-line, so one more fits in the same dialog height as
/// a two-line file row.
fn palette_visible_rows(mode : PaletteMode) -> Int32 {
  match mode {
    Commands => 7
    _ => 6
  }
}

///|
/// Row heights in the palette list: file and search rows carry a title plus a
/// path (search rows add a snippet line), command rows are single-line, and
/// layout rows pair a miniature diagram with a title and description.
fn palette_row_height(mode : PaletteMode) -> Double {
  match mode {
    Commands => 38.0
    Search => 52.0
    Files => 46.0
    Layout => 46.0
    Line => 38.0
    Folders => 38.0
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
  let visible = palette_visible_rows(model.palette_mode)
  if count <= visible {
    { start: 0, count: count.max(0), }
  } else {
    let start = (model.palette_index - visible / 2).max(0).min(count - visible)
    { start, count: visible, }
  }
}

///|
/// The list height tracks the visible row count, so a short result set does not
/// leave a dead block of white below the dialog. The empty state uses its own
/// taller placeholder.
fn palette_list_height(model : AppModel) -> Double {
  let visible = palette_window(model).count
  if visible <= 0 {
    104.0
  } else {
    visible.to_double() * palette_row_height(model.palette_mode) +
    (visible - 1).to_double() * 2.0
  }
}

///|
fn palette_mode_shortcut(mode : PaletteMode) -> String {
  match mode {
    Files => "⌘P"
    Commands => "⌘⇧P"
    Search => "⌘⇧F"
    Layout => "⌘⇧L"
    Line => "⌘G"
    Folders => ""
  }
}

///|
fn palette_kind_label(path : String, language : @domain.Language) -> String {
  match @domain.classify_path(path) {
    @domain.Markdown => tr(language, "笔记", "Note")
    @domain.Code => tr(language, "代码", "Code")
    @domain.Image => tr(language, "图片", "Image")
    _ => tr(language, "文件", "File")
  }
}

///|
/// One Lucide glyph per command group keeps the command list scannable and
/// shares the same icon vocabulary as the file tree and tabs.
fn palette_group_icon(group : String) -> String {
  match group {
    "导航" => "compass"
    "文件" => "file-text"
    "视图" => "panel-left"
    "编辑" => "pencil"
    "AI" => "zap"
    _ => "more-horizontal"
  }
}

///|
/// Palette input field: the surrounding row paints the frame, so the field
/// itself stays transparent and only owns the caret, text and placeholder.
fn palette_text_style() -> @style.TextFieldStyle {
  let clear = @core.Brush::solid(@core.Color::rgba(r=0.0, g=0.0, b=0.0, a=0.0))
  let normal = @views.new_control_state_style(
    foreground=ui_text(),
    background=clear,
    radius=0.0,
  )
  let focused = @views.new_control_state_style(
    foreground=ui_text(),
    background=clear,
    radius=0.0,
  )
  let disabled = @views.new_control_state_style(
    foreground=ui_faint(),
    background=clear,
    radius=0.0,
  )
  @style.TextFieldStyle::new(
    normal~,
    focused~,
    disabled~,
    placeholder_color=ui_faint(),
    cursor_color=ui_accent(),
    font=ui_font(13.0),
  )
}

///|
fn palette_row(
  index : Int32,
  selected : Bool,
  hovered : Bool,
  height : Double,
  content : @core.View[Msg],
  label~ : String,
) -> @core.View[Msg] {
  let key = "palette:" + index.to_string()
  let bar = @views.container(
    @views.empty(),
    width=2.0,
    height=(height - 18.0).max(8.0),
    background=if selected { ui_accent() } else { ui_transparent() },
    corner_radius=1.0,
    padding=0.0,
  )
  let base = @views.container(
    @views.row(
      [bar, @views.padding_xy(content, horizontal=9.0, vertical=5.0)],
      spacing=6.0,
      align=Center,
    ),
    width=608.0,
    height~,
    background=if selected {
      ui_accent_soft()
    } else if hovered {
      ui_hover()
    } else {
      ui_transparent()
    },
    corner_radius=6.0,
    padding=0.0,
  )
  action_control(
    base,
    PaletteActivateIndex(index),
    label,
    key~,
    selected=Some(selected),
    radius=6.0,
  )
  .on_hover(inside => RowHover(key, inside))
  .cursor(@core.CursorStyle::Icon(@core.CursorIcon::CursorPointer))
}

///|
/// A snippet arrives as raw page text: it can hold newlines, markdown markers,
/// and up to ~140 characters. Palette rows are a single 540pt line with no
/// wrapping and no ellipsis, so clip it by estimated width instead of by char
/// count, and drop the markers that read as noise at 11pt.
fn palette_snippet(text : String) -> String {
  fit_text(text, fit_budget(540.0, 11.0), clean=true)
}

///|
/// Detail-line paths get the same treatment: mono paths routinely outrun the
/// 470pt column, and a clipped path beats one that bleeds into the line number.
fn palette_path_label(path : String) -> String {
  fit_text(path, fit_budget(470.0, 10.0), clean=false)
}

///|
/// The single affordance row shared by the Line tab and the `:` prefix. The
/// message is a placeholder: activation re-reads the parsed line, so the row
/// never has to carry state.
fn palette_line_row(model : AppModel, line : Int32) -> @core.View[Msg] {
  let label = match model.settings.language {
    @domain.Zh => "跳转到第 " + line.to_string() + " 行"
    @domain.En => "Go to line " + line.to_string()
  }
  let command : AppCommand = {
    id: "line-jump",
    label,
    group: "导航",
    shortcut: None,
    message: JumpToOffset(0),
  }
  palette_command_row(
    command,
    0,
    true,
    model.hover_key == "palette:0",
    language=model.settings.language,
  )
}

///|
fn palette_hit_tag(hit : @index.SearchHit) -> String {
  let base = file_name_of(hit.path)
  if hit.line > 0 {
    base + ":" + hit.line.to_string()
  } else {
    base
  }
}

///|
fn palette_hit_row(
  hit : @index.SearchHit,
  index : Int32,
  selected : Bool,
  hovered : Bool,
  search_mode~ : Bool,
  language~ : @domain.Language = @domain.Zh,
) -> @core.View[Msg] {
  // Two notes that share a heading are indistinguishable by title alone, so
  // search rows trade the kind column for the file name plus line.
  let trailing = if search_mode {
    @views.text(
      fit_text(palette_hit_tag(hit), fit_budget(200.0, 10.0), clean=false),
      role=Caption,
      width=200.0,
      height=18.0,
      align=TextEnd,
    )
    .font(mono_font(10.0))
    .foreground(ui_faint())
  } else {
    @views.text(
      palette_kind_label(hit.path, language),
      role=Caption,
      width=40.0,
      height=18.0,
      align=TextEnd,
    )
    .font(ui_font(10.5))
    .foreground(ui_accent())
  }
  let title_line = @views.row(
    [
      @views.container(
        app_icon(
          path_icon(hit.path),
          12.0,
          if selected {
            ui_accent()
          } else {
            ui_faint()
          },
          hit.path,
        ),
        width=18.0,
        height=18.0,
        background=ui_transparent(),
        padding=0.0,
      ),
      @views.text(
        fit_text(
          hit.title,
          if search_mode {
            fit_budget(346.0, 13.0)
          } else {
            fit_budget(444.0, 13.0)
          },
          clean=false,
        ),
        role=Body,
        width=if search_mode { 346.0 } else { 444.0 },
        height=18.0,
        align=TextStart,
      )
      .font(ui_font(13.0))
      .foreground(ui_text()),
      @views.spacer(min_length=8.0, weight=1.0),
      trailing,
    ],
    spacing=6.0,
    align=Center,
  )
  let snippet = if search_mode { palette_snippet(hit.snippet) } else { "" }
  let detail_line = if snippet != "" {
    @views.text(
      snippet,
      role=Caption,
      width=540.0,
      height=18.0,
      align=TextStart,
    )
    .font(ui_font(11.0))
    .foreground(ui_muted())
  } else {
    @views.row(
      [
        @views.text(
          palette_path_label(hit.path),
          role=Caption,
          width=470.0,
          height=16.0,
          align=TextStart,
        )
        .font(mono_font(10.0))
        .foreground(ui_faint()),
        @views.spacer(min_length=6.0, weight=1.0),
        @views.text(
          if hit.line > 0 {
            "L" + hit.line.to_string()
          } else {
            ""
          },
          role=Caption,
          width=48.0,
          height=16.0,
          align=TextEnd,
        )
        .font(mono_font(9.5))
        .foreground(ui_accent()),
      ],
      spacing=6.0,
      align=Center,
    )
  }
  let content = @views.column(
    [title_line, detail_line],
    spacing=2.0,
    justify=@style.Start,
  )
  palette_row(
    index,
    selected,
    hovered,
    palette_row_height(if search_mode { Search } else { Files }),
    content,
    label=hit.title +
      tr(language, "，", ", ") +
      hit.path +
      (if hit.line > 0 {
        tr(language, "，第 ", ", line ") +
        hit.line.to_string() +
        tr(language, " 行", "")
      } else {
        ""
      }),
  )
}

///|
fn palette_command_row(
  command : AppCommand,
  index : Int32,
  selected : Bool,
  hovered : Bool,
  language~ : @domain.Language = @domain.Zh,
) -> @core.View[Msg] {
  let shortcut = match command.shortcut {
    Some(spec) => spec.display()
    None => ""
  }
  let label = command_display_label(command, language)
  let group = command_display_group(command, language)
  let content = @views.row(
    [
      @views.container(
        app_icon(
          palette_group_icon(command.group),
          12.0,
          if selected {
            ui_accent()
          } else {
            ui_faint()
          },
          group,
        ),
        width=18.0,
        height=18.0,
        background=ui_transparent(),
        padding=0.0,
      ),
      @views.text(label, role=Body, width=356.0, height=20.0, align=TextStart)
      .font(ui_font(13.0))
      .foreground(ui_text()),
      @views.spacer(min_length=8.0, weight=1.0),
      @views.text(group, role=Caption, width=64.0, height=18.0, align=TextEnd)
      .font(ui_font(10.5))
      .foreground(ui_muted()),
      @views.text(
        shortcut,
        role=Caption,
        width=92.0,
        height=18.0,
        align=TextEnd,
      )
      .font(mono_font(9.5))
      .foreground(ui_faint()),
    ],
    spacing=8.0,
    align=Center,
  )
  palette_row(
    index,
    selected,
    hovered,
    38.0,
    content,
    label=label +
      tr(language, "，", ", ") +
      group +
      (if shortcut == "" {
        ""
      } else {
        tr(language, "，快捷键 ", ", shortcut ") + shortcut
      }),
  )
}

///|
/// A miniature of the arrangement, drawn with the same proportions as the
/// real panes. Accent tiles mark the terminal so the two terminal presets read
/// differently from the plain two-column split.
fn layout_preview_tile(
  width : Double,
  height : Double,
  terminal : Bool,
) -> @core.View[Msg] {
  @views.container(
    @views.empty(),
    width~,
    height~,
    background=if terminal { ui_accent() } else { ui_border() },
    corner_radius=2.0,
    padding=0.0,
  )
}

///|
fn layout_preview(preset : @workbench.LayoutPreset) -> @core.View[Msg] {
  let inner = match preset {
    @workbench.Single => layout_preview_tile(28.0, 18.0, false)
    @workbench.Columns =>
      @views.row(
        [
          layout_preview_tile(13.0, 18.0, false),
          layout_preview_tile(13.0, 18.0, false),
        ],
        spacing=2.0,
        align=@style.Stretch,
      )
    @workbench.Rows =>
      @views.column(
        [
          layout_preview_tile(28.0, 8.0, false),
          layout_preview_tile(28.0, 8.0, false),
        ],
        spacing=2.0,
      )
    @workbench.Grid =>
      @views.row(
        [
          @views.column(
            [
              layout_preview_tile(13.0, 8.0, false),
              layout_preview_tile(13.0, 8.0, false),
            ],
            spacing=2.0,
          ),
          @views.column(
            [
              layout_preview_tile(13.0, 8.0, false),
              layout_preview_tile(13.0, 8.0, false),
            ],
            spacing=2.0,
          ),
        ],
        spacing=2.0,
        align=@style.Stretch,
      )
    @workbench.TerminalRight =>
      @views.row(
        [
          layout_preview_tile(18.0, 18.0, false),
          layout_preview_tile(8.0, 18.0, true),
        ],
        spacing=2.0,
        align=@style.Stretch,
      )
    @workbench.TerminalBottom =>
      @views.column(
        [
          layout_preview_tile(28.0, 12.0, false),
          layout_preview_tile(28.0, 4.0, true),
        ],
        spacing=2.0,
      )
  }
  @views.container(
    inner,
    width=34.0,
    height=24.0,
    background=ui_surface_alt(),
    corner_radius=5.0,
    border=Some(
      @core.BorderStyle::new(
        brush=@core.Brush::solid(ui_border_soft()),
        width=1.0,
      ),
    ),
    padding=3.0,
  )
}

///|
fn palette_layout_row(
  preset : @workbench.LayoutPreset,
  index : Int32,
  selected : Bool,
  hovered : Bool,
  language~ : @domain.Language = @domain.Zh,
) -> @core.View[Msg] {
  let title = preset.display_label(language)
  let detail = preset.display_description(language)
  let content = @views.row(
    [
      layout_preview(preset),
      @views.column(
        [
          @views.text(
            title,
            role=Body,
            width=420.0,
            height=18.0,
            align=TextStart,
          )
          .font(ui_font(13.0))
          .foreground(ui_text()),
          @views.text(
            detail,
            role=Caption,
            width=460.0,
            height=16.0,
            align=TextStart,
          )
          .font(ui_font(10.5))
          .foreground(ui_muted()),
        ],
        spacing=1.0,
        align=@style.Start,
      ),
      @views.spacer(min_length=8.0, weight=1.0),
      @views.text(
        tr(language, "应用", "Apply"),
        role=Caption,
        width=40.0,
        height=18.0,
        align=TextEnd,
      )
      .font(ui_font(10.5))
      .foreground(if selected { ui_accent() } else { ui_faint() }),
    ],
    spacing=10.0,
    align=Center,
  )
  palette_row(
    index,
    selected,
    hovered,
    palette_row_height(PaletteMode::Layout),
    content,
    label=title + tr(language, "，", ", ") + detail,
  )
}

///|
fn palette_tab_key(mode : PaletteMode) -> String {
  match mode {
    Files => "palette:tab:files"
    Commands => "palette:tab:commands"
    Search => "palette:tab:search"
    Layout => "palette:tab:layout"
    Line => "palette:tab:line"
    Folders => "palette:tab:folders"
  }
}

///|
fn palette_tab_hovered(model : AppModel, mode : PaletteMode) -> Bool {
  model.hover_key == palette_tab_key(mode)
}

///|
fn palette_tab(
  mode : PaletteMode,
  width : Double,
  active : Bool,
  hovered : Bool,
  language~ : @domain.Language = @domain.Zh,
) -> @core.View[Msg] {
  let title = mode.display_label(language)
  let base = @views.container(
    @views.text(title, role=Caption, width~, height=20.0, align=TextCenter)
    .font(ui_font(11.5))
    .foreground(if active { ui_accent() } else { ui_muted() }),
    width~,
    height=26.0,
    background=if active {
      ui_surface()
    } else if hovered {
      ui_hover()
    } else {
      ui_transparent()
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
    PaletteModeChanged(mode),
    title,
    key=palette_tab_key(mode),
    role=@core.SemanticsRole::Tab,
    selected=Some(active),
    radius=5.0,
  ).on_hover(inside => RowHover(palette_tab_key(mode), inside))
}

///|
fn palette_tabs(model : AppModel) -> @core.View[Msg] {
  let active = model.palette_mode
  @views.container(
    @views.row(
      [
        palette_tab(
          PaletteMode::Files,
          70.0,
          active is Files,
          palette_tab_hovered(model, PaletteMode::Files),
          language=model.settings.language,
        ),
        palette_tab(
          PaletteMode::Commands,
          70.0,
          active is Commands,
          palette_tab_hovered(model, PaletteMode::Commands),
          language=model.settings.language,
        ),
        palette_tab(
          PaletteMode::Search,
          70.0,
          active is Search,
          palette_tab_hovered(model, PaletteMode::Search),
          language=model.settings.language,
        ),
        palette_tab(
          PaletteMode::Layout,
          70.0,
          active is Layout,
          palette_tab_hovered(model, PaletteMode::Layout),
          language=model.settings.language,
        ),
      ],
      spacing=2.0,
      align=Center,
    ),
    width=292.0,
    height=32.0,
    background=ui_surface_alt(),
    corner_radius=7.0,
    padding=3.0,
  )
}

///|
/// Folder mode has no tab of its own, so the tab row would show four inactive
/// tabs and explain nothing. It gets a caption that names the file being moved.
fn palette_move_header(model : AppModel) -> @core.View[Msg] {
  let name = if model.move_source == "" {
    ""
  } else {
    @domain.file_name(model.move_source) catch {
      _ => model.move_source
    }
  }
  @views.container(
    @views.row(
      [
        @views.text(
          trm(model, "移动 ", "Move ") +
          name +
          trm(model, " 到哪个文件夹？", " — choose a folder"),
          role=Caption,
          width=280.0,
          height=20.0,
          align=TextStart,
        )
        .font(ui_font(11.5))
        .foreground(ui_muted()),
      ],
      spacing=0.0,
      align=Center,
    ),
    width=292.0,
    height=32.0,
    background=ui_surface_alt(),
    corner_radius=7.0,
    padding=3.0,
  )
}

///|
fn palette_empty_row(
  title : String,
  hint : String,
  glyph : String,
) -> @core.View[Msg] {
  @views.container(
    @views.column(
      [
        @views.container(
          @views.text(
            glyph,
            role=Caption,
            width=34.0,
            height=34.0,
            align=TextCenter,
          )
          .font(serif_font(18.0))
          .foreground(ui_faint()),
          width=34.0,
          height=34.0,
          background=ui_surface_alt(),
          corner_radius=17.0,
          padding=0.0,
        ),
        @views.text(
          title,
          role=Caption,
          width=520.0,
          height=20.0,
          align=TextCenter,
        )
        .font(ui_font(12.5))
        .foreground(ui_muted()),
        @views.text(
          hint,
          role=Caption,
          width=520.0,
          height=18.0,
          align=TextCenter,
        )
        .font(ui_font(11.0))
        .foreground(ui_faint()),
      ],
      spacing=6.0,
      align=Center,
    ),
    width=608.0,
    height=104.0,
    padding=6.0,
  )
}

///|
/// Directories the move picker can offer. The tree knows the folders it has
/// already displayed; indexed document parents add nested folders the user
/// never expanded. The subfolders of the moved folder are removed up front, so
/// an invalid destination cannot be picked at all.
fn palette_folder_results(model : AppModel) -> Array[String] {
  let folders : Array[String] = [""]
  for row in model.tree_rows {
    if row.is_dir && !path_in_list(folders, row.path) {
      folders.push(row.path)
    }
  }
  for doc in model.index.documents() {
    let parent = @domain.parent_rel(doc.path) catch { _ => "" }
    if parent != "" {
      let parts = parent.split("/")
      let current = StringBuilder()
      for part in parts {
        if part == "" {
          continue
        }
        if current.to_string() != "" {
          current.write_char('/')
        }
        current.write_string(part.to_owned())
        let path = current.to_string()
        if !path_in_list(folders, path) {
          folders.push(path)
        }
      }
    }
  }
  let source = model.move_source
  let name = if source == "" {
    ""
  } else {
    @domain.file_name(source) catch {
      _ => source
    }
  }
  let query = model.palette_query.trim().to_lower()
  let results : Array[String] = []
  for folder in folders {
    let target = prompt_join(folder, name)
    if (source == "" || prompt_move_allowed(source, target)) &&
      (query == "" || folder.to_lower().contains(query)) {
      results.push(folder)
    }
  }
  results.sort_by((a, b) => a.compare(b))
  results
}

///|
fn palette_folder_row(
  model : AppModel,
  folder : String,
  index : Int32,
  selected : Bool,
  hovered : Bool,
) -> @core.View[Msg] {
  let label_path = if folder == "" { "/" } else { folder }
  let title = if folder == "" {
    trm(model, "工作空间根目录", "Workspace root")
  } else {
    @domain.file_name(folder) catch {
      _ => folder
    }
  }
  let content = @views.row(
    [
      @views.container(
        app_icon(
          "folder",
          13.0,
          if selected {
            ui_accent()
          } else {
            ui_faint()
          },
          label_path,
        ),
        width=20.0,
        height=20.0,
        background=ui_transparent(),
        padding=0.0,
      ),
      @views.text(
        fit_text(title, fit_budget(180.0, 12.5), clean=false),
        role=Body,
        width=180.0,
        height=18.0,
        align=TextStart,
      )
      .font(ui_font(12.5))
      .foreground(ui_text()),
      @views.spacer(min_length=8.0, weight=1.0),
      @views.text(
        label_path,
        role=Caption,
        width=340.0,
        height=18.0,
        align=TextEnd,
      )
      .font(mono_font(10.5))
      .foreground(ui_faint()),
    ],
    spacing=8.0,
    align=Center,
  )
  palette_row(
    index,
    selected,
    hovered,
    palette_row_height(PaletteMode::Folders),
    content,
    label=trm(model, "移动到 ", "Move to ") + label_path,
  )
}

///|
fn palette_results_rows(model : AppModel) -> Array[@core.View[Msg]] {
  let rows : Array[@core.View[Msg]] = []
  let window = palette_window(model)
  let start = window.start
  let count = window.count
  match model.palette_mode {
    Files =>
      match palette_prefix(model) {
        LinePrefix =>
          match palette_line_number(palette_scoped_query(model)) {
            Some(line) => rows.push(palette_line_row(model, line))
            None =>
              rows.push(
                palette_empty_row(
                  trm(model, "输入行号", "Type a line number"),
                  trm(
                    model, "例如 :12 回车跳到当前文档第 12 行。", "e.g. :12 then press Enter to jump to line 12.",
                  ),
                  "№",
                ),
              )
          }
        SymbolPrefix => {
          let hits = palette_symbol_results(model)
          if hits.length() == 0 {
            rows.push(
              palette_empty_row(
                trm(model, "没有匹配的标题", "No matching headings"),
                trm(
                  model, "输入标题关键词；只打 @ 会列出全部标题。",
                  "Type a heading keyword; a bare @ lists every heading.",
                ),
                "⌗",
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
                  model.hover_key == "palette:" + index.to_string(),
                  search_mode=true,
                  language=model.settings.language,
                ),
              )
            }
          }
        }
        RecentPrefix => {
          let hits = palette_recent_results(model)
          if hits.length() == 0 {
            rows.push(
              palette_empty_row(
                trm(model, "没有最近文件", "No recent files"),
                trm(
                  model, "打开几个文件后，~ 会按打开顺序列出它们。",
                  "Open a few files and ~ lists them in recency order.",
                ),
                "↺",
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
                  model.hover_key == "palette:" + index.to_string(),
                  search_mode=false,
                  language=model.settings.language,
                ),
              )
            }
          }
        }
        NoPrefix => {
          let hits = palette_file_results(model)
          if hits.length() == 0 {
            rows.push(
              palette_empty_row(
                trm(model, "没有匹配的文件", "No matching files"),
                trm(
                  model, "试试 :12 跳行、@标题 搜符号、~ 看最近文件。",
                  "Try :12 to jump to a line, @heading for symbols, ~ for recent files.",
                ),
                "⌕",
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
                  model.hover_key == "palette:" + index.to_string(),
                  search_mode=false,
                  language=model.settings.language,
                ),
              )
            }
          }
        }
      }
    Commands => {
      let commands = palette_command_results(model)
      if commands.length() == 0 {
        rows.push(
          palette_empty_row(
            trm(model, "没有匹配的命令", "No matching commands"),
            trm(
              model, "试试「标签」「分栏」「AI」等关键词。", "Try keywords like “tabs”, “split” or “AI”.",
            ),
            "⌘",
          ),
        )
      }
      for offset in 0..<count {
        let index = start + offset
        if index < commands.length() {
          rows.push(
            palette_command_row(
              commands[index],
              index,
              index == model.palette_index,
              model.hover_key == "palette:" + index.to_string(),
              language=model.settings.language,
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
            trm(model, "搜索整个工作空间", "Search the whole workspace"),
            trm(
              model, "支持 path:、tag:、type: 过滤，例：tag:设计 type:md",
              "Supports path:, tag: and type: filters, e.g. tag:design type:md",
            ),
            "⌕",
          ),
        )
      } else if hits.length() == 0 {
        rows.push(
          palette_empty_row(
            trm(model, "没有匹配结果", "No matching results"),
            trm(
              model, "试试更短的关键词，或切到文件模式。", "Try a shorter query, or switch to the Files tab.",
            ),
            "⌕",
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
              model.hover_key == "palette:" + index.to_string(),
              search_mode=true,
              language=model.settings.language,
            ),
          )
        }
      }
    }
    Line =>
      match palette_line_number(model.palette_query) {
        Some(line) => rows.push(palette_line_row(model, line))
        None =>
          rows.push(
            palette_empty_row(
              trm(model, "输入行号", "Type a line number"),
              trm(
                model, "例如 12，回车跳转到第 12 行。", "e.g. 12 then press Enter.",
              ),
              "№",
            ),
          )
      }
    Folders => {
      let folders = palette_folder_results(model)
      if folders.length() == 0 {
        rows.push(
          palette_empty_row(
            trm(model, "没有匹配的文件夹", "No matching folders"),
            trm(
              model, "换个关键词，或把文件移到更浅的目录。", "Try another keyword, or pick a shallower folder.",
            ),
            "▤",
          ),
        )
      }
      for offset in 0..<count {
        let index = start + offset
        if index < folders.length() {
          rows.push(
            palette_folder_row(
              model,
              folders[index],
              index,
              index == model.palette_index,
              model.hover_key == "palette:" + index.to_string(),
            ),
          )
        }
      }
    }
    Layout => {
      let presets = palette_layout_results(model)
      if presets.length() == 0 {
        rows.push(
          palette_empty_row(
            trm(model, "没有匹配的布局", "No matching layouts"),
            trm(
              model, "试试「分栏」「四格」「终端」等关键词。",
              "Try keywords like “split”, “grid” or “terminal”.",
            ),
            "▦",
          ),
        )
      }
      for offset in 0..<count {
        let index = start + offset
        if index < presets.length() {
          rows.push(
            palette_layout_row(
              presets[index],
              index,
              index == model.palette_index,
              model.hover_key == "palette:" + index.to_string(),
              language=model.settings.language,
            ),
          )
        }
      }
    }
  }
  rows
}

///|
fn palette_hint(
  keys : String,
  key_width : Double,
  label : String,
) -> @core.View[Msg] {
  @views.row(
    [
      keycap(keys, key_width),
      @views.text(label, role=Caption, width=38.0, height=18.0, align=TextStart)
      .font(ui_font(10.5))
      .foreground(ui_faint()),
    ],
    spacing=4.0,
    align=Center,
  )
}

///|
pub fn palette_view(model : AppModel) -> @core.View[Msg] {
  let count = palette_result_count(model)
  let header_scope : @core.View[Msg] = if model.palette_mode is Folders {
    palette_move_header(model)
  } else {
    palette_tabs(model)
  }
  let header = @views.row(
    [
      header_scope,
      @views.spacer(min_length=8.0, weight=1.0),
      keycap(palette_mode_shortcut(model.palette_mode), 46.0),
    ],
    spacing=6.0,
    align=Center,
  )
  let clear_button = if model.palette_query == "" {
    @views.empty()
  } else {
    action_control(
      @views.container(
        @views.text(
          "×",
          role=Caption,
          width=16.0,
          height=18.0,
          align=TextCenter,
        )
        .font(ui_font(12.0))
        .foreground(ui_faint()),
        width=18.0,
        height=20.0,
        background=ui_transparent(),
        padding=1.0,
      ),
      PaletteQueryChanged(""),
      trm(model, "清空搜索", "Clear search"),
      key="palette:clear",
      radius=5.0,
    )
  }
  let input = @views.container(
    @views.padding_xy(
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
          @views.text_field(
            model.palette_query,
            on_input=query => PaletteQueryChanged(query),
            on_submit=Some(PaletteRunSelected),
            placeholder=model.palette_mode.placeholder(model.settings.language),
            style=palette_text_style(),
            width=544.0,
            height=34.0,
          ).accessibility_label(
            trm(model, "命令面板搜索", "Command palette search"),
          ),
          clear_button,
        ],
        spacing=6.0,
        align=Center,
      ),
      horizontal=10.0,
      vertical=4.0,
    ),
    width=608.0,
    height=42.0,
    background=ui_surface(),
    corner_radius=7.0,
    border=Some(
      @core.BorderStyle::new(
        brush=@core.Brush::solid(
          if model.palette_query == "" {
            ui_border()
          } else {
            ui_accent()
          },
        ),
        width=1.0,
      ),
    ),
    padding=0.0,
  )
  let list = @views.scroll_view(
    @views.column(
      palette_results_rows(model),
      spacing=2.0,
      justify=@style.Start,
    ),
    width=608.0,
    height=palette_list_height(model),
  )
  let position = if count > 0 {
    let current = (model.palette_index + 1).min(count)
    match model.settings.language {
      @domain.Zh => "第 " + current.to_string() + " 项"
      @domain.En => current.to_string() + " of " + count.to_string()
    }
  } else {
    ""
  }
  let footer = @views.row(
    [
      count_pill(count.to_string(), count > 0),
      @views.text(
        trm(model, "项结果", "results"),
        role=Caption,
        width=52.0,
        height=18.0,
        align=TextStart,
      )
      .font(ui_font(10.5))
      .foreground(ui_faint()),
      @views.spacer(min_length=6.0, weight=1.0),
      @views.text(
        position,
        role=Caption,
        width=64.0,
        height=18.0,
        align=TextEnd,
      )
      .font(ui_font(10.5))
      .foreground(ui_muted()),
      palette_hint("↑↓", 24.0, trm(model, "选择", "Select")),
      palette_hint(
        "↵",
        20.0,
        if model.palette_mode is Layout {
          trm(model, "应用", "Apply")
        } else {
          trm(model, "打开", "Open")
        },
      ),
      palette_hint("esc", 28.0, trm(model, "关闭", "Close")),
    ],
    spacing=6.0,
    align=Center,
  )
  @views.container(
    @views.column(
      [header, input, list, footer],
      spacing=10.0,
      justify=@style.Start,
    ),
    width=640.0,
    background=ui_surface(),
    corner_radius=9.0,
    border=Some(
      @core.BorderStyle::new(brush=@core.Brush::solid(ui_border()), width=1.0),
    ),
    padding=16.0,
  ).accessibility_label(trm(model, "命令面板", "Command palette"))
}

///|
/// The single top-level modal host. The palette is modal so its background is
/// semantically hidden and Escape resolves through one dismissal layer.
pub fn app_overlay_host(
  base : @core.View[Msg],
  model : AppModel,
) -> @core.View[Msg] {
  let find_slot = find_bar_slot(model)
  let find_bar = if find_slot.narrow {
    narrow_find_bar_view(model, find_slot.width)
  } else {
    note_find_bar_view(
      model,
      width=find_slot.width,
      compact=find_slot.compact,
      tight=find_slot.tight,
    )
  }
  // An opaque panel behind the controls: without it the document text shows
  // through the gaps between fields and buttons and the bar reads as scattered
  // fragments over the page. VSCode's find widget floats on the same kind of
  // card.
  let find_panel = @views.container(
    find_bar,
    width=find_slot.width,
    height=find_slot.height,
    background=ui_surface(),
    corner_radius=8.0,
    border=Some(
      @core.BorderStyle::new(brush=@core.Brush::solid(ui_border()), width=1.0),
    ),
    padding=0.0,
  )
  let find_content = if find_slot.clip {
    // A pane below the compact row's 604pt: clip instead of letting the
    // trailing buttons paint over the neighbouring pane.
    @views.rounded_clip(find_panel, radius=8.0)
  } else {
    find_panel
  }
  let specs : Array[@views.PresentationSpec[Msg]] = [
    @views.PresentationSpec::new(
      id="mospace-tab-overflow",
      kind=@views.PresentationKind::Popover,
      content=tab_overflow_view(model),
      anchor=@views.PresentationAnchor::Viewport(model.tab_overflow_anchor),
      modality=@views.PresentationModality::NonModal,
      dismiss=@views.PresentationDismissPolicy::new(
        outside_tap=true,
        message=Some(TabOverflowClosed),
      ),
      presented=model.tab_overflow_open,
    ),
    @views.PresentationSpec::new(
      id="mospace-find",
      kind=@views.PresentationKind::Popover,
      content=find_content,
      anchor=@views.PresentationAnchor::Viewport(
        @core.Point::new(x=find_slot.x, y=find_slot.y),
      ),
      modality=@views.PresentationModality::NonModal,
      dismiss=@views.PresentationDismissPolicy::new(
        outside_tap=false,
        message=Some(NoteFindClosed),
      ),
      presented=model.note_find_open,
    ),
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
  specs.push(
    @views.PresentationSpec::new(
      id="mospace-prompt",
      kind=@views.PresentationKind::Dialog,
      content=prompt_view(model),
      modality=@views.PresentationModality::Modal,
      dismiss=@views.PresentationDismissPolicy::new(
        outside_tap=true,
        message=Some(PromptClose),
      ),
      presented=model.prompt_open,
    ),
  )
  specs.push(
    @views.PresentationSpec::new(
      id="mospace-settings",
      kind=@views.PresentationKind::Dialog,
      content=settings_view(model),
      modality=@views.PresentationModality::Modal,
      dismiss=@views.PresentationDismissPolicy::new(
        outside_tap=true,
        message=Some(SettingsClose),
      ),
      presented=model.settings_open,
    ),
  )
  @views.overlay_host(base, specs)
}
