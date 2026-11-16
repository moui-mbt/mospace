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
  @views.text(text, role=Body, width~, height=size + 6.0)
  .font(ui_font(size))
  .foreground(color)
}

///|
fn section_label(text : String) -> @core.View[Msg] {
  @views.text(text, role=Caption, width=200.0, height=18.0)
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
fn tree_row_view(model : AppModel, row : TreeRow) -> @core.View[Msg] {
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
        width=(250.0 - indent).max(80.0),
        height=20.0,
      )
      .font(ui_font(13.0))
      .foreground(if active { ui_accent } else { ui_text }),
    ],
    spacing=4.0,
    align=Center,
  )
  let action = if row.is_dir {
    ToggleDir(row.path)
  } else {
    SelectFile(row.path)
  }
  @views.container(
    @views.padding_xy(content, horizontal=indent, vertical=3.0),
    width=278.0,
    height=26.0,
    background=if active { ui_accent_soft } else { ui_surface },
    corner_radius=5.0,
    padding=0.0,
  ).on_tap(action)
}

///|
fn tree_list(model : AppModel, height : Double) -> @core.View[Msg] {
  let rows : Array[@core.View[Msg]] = []
  for row in model.tree_rows {
    rows.push(tree_row_view(model, row))
  }
  if rows.length() == 0 && model.tree_error == "" {
    rows.push(
      @views.padding(
        @views.text(
          "此目录暂无可见文件。",
          role=Caption,
          width=230.0,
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
    width=278.0,
    height~,
    shows_indicator=true,
  )
}

///|
fn search_results(model : AppModel, height : Double) -> @core.View[Msg] {
  let items = if model.search_query != "" {
    model.search_results
  } else {
    model.quick_results
  }
  let rows : Array[@core.View[Msg]] = []
  for hit in items {
    let subtitle = if hit.line > 0 {
      hit.path + " : " + hit.line.to_string()
    } else {
      hit.path
    }
    let view = @views.column(
      [
        @views.text(hit.title, role=Body, width=250.0, height=18.0)
        .font(ui_font(13.0))
        .foreground(ui_text),
        @views.text(subtitle, role=Caption, width=250.0, height=16.0)
        .font(ui_font(11.0))
        .foreground(ui_muted),
        @views.text(hit.snippet, role=Caption, width=250.0, height=30.0)
        .font(ui_font(11.0))
        .foreground(ui_faint),
      ],
      spacing=1.0,
    )
    rows.push(
      @views.container(
        @views.padding_xy(view, horizontal=8.0, vertical=6.0),
        width=278.0,
        background=ui_surface,
        corner_radius=6.0,
        padding=0.0,
      ).on_tap(SelectFile(hit.path)),
    )
  }
  if rows.length() == 0 && model.search_query != "" {
    rows.push(
      @views.padding(
        @views.text(
          "没有匹配结果。",
          role=Caption,
          width=230.0,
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
    width=278.0,
    height~,
  )
}

///|
fn sidebar(model : AppModel, height : Double) -> @core.View[Msg] {
  let search = @views.text_field(
    model.search_query,
    on_input=query => SearchChanged(query),
    placeholder="搜索笔记、代码、标签…",
    width=262.0,
    height=32.0,
  )
  let header = @views.row(
    [
      @views.text("资源", role=Body, width=96.0, height=22.0)
      .font(ui_font(13.0))
      .foreground(ui_text),
      @views.spacer(min_length=4.0, weight=1.0),
      @views.button(
        "刷新",
        on_click=RefreshRequested,
        variant=Outline,
        width=52.0,
        height=26.0,
      ),
    ],
    spacing=4.0,
    align=Center,
  )
  let body = if model.search_query != "" {
    search_results(model, (height - 130.0).max(120.0))
  } else {
    tree_list(model, (height - 130.0).max(120.0))
  }
  @views.container(
    @views.column(
      [
        header,
        search,
        @views.divider(axis=Horizontal, color=ui_border, inset=0.0),
        section_label(
          if model.search_query != "" {
            "搜索结果"
          } else {
            "文件"
          },
        ),
        body,
      ],
      spacing=6.0,
      justify=@style.Start,
    ).expanded(),
    width=280.0,
    background=ui_surface,
    padding=8.0,
  )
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
        ),
        @views.button(
          "◫",
          on_click=SplitRequested,
          variant=Outline,
          width=32.0,
          height=30.0,
        ),
        @views.button(
          "⟳",
          on_click=RefreshRequested,
          variant=Outline,
          width=32.0,
          height=30.0,
        ),
        @views.spacer(min_length=6.0, weight=1.0),
        icon_button("AI", ToggleAiPanel, model.layout.show_ai),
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
fn tab_strip(model : AppModel, width : Double) -> @core.View[Msg] {
  let group = model.layout.groups[model.layout.active_group]
  let tabs : Array[@core.View[Msg]] = []
  for tab in group.tabs {
    let active = group.active >= 0 && group.tabs[group.active].path == tab.path
    let name = @domain.file_name(tab.path) catch { _ => tab.path }
    let marker = if tab.pinned { "• " } else { "" }
    let content = @views.row(
      [
        @views.text(marker + name, role=Caption, width=120.0, height=20.0)
        .font(ui_font(12.0))
        .foreground(if active { ui_text } else { ui_muted }),
        @views.text("×", role=Caption, width=14.0, height=20.0)
        .font(ui_font(13.0))
        .foreground(ui_faint)
        .on_tap(CloseTabRequested(tab.path)),
      ],
      spacing=2.0,
      align=Center,
    )
    tabs.push(
      @views.container(
        @views.padding_xy(content, horizontal=8.0, vertical=2.0),
        width=156.0,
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
      ).on_tap(ActivateTab(tab.path)),
    )
  }
  @views.container(
    @views.row(tabs, spacing=4.0, align=Center),
    width~,
    height=38.0,
    background=ui_surface_alt,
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
  let header = @views.row(
    [
      @views.text(doc.path, role=Caption, width=260.0, height=22.0)
      .font(mono_font(11.5))
      .foreground(ui_muted),
      @views.text_field(
        model.code_query,
        on_input=value => CodeFindChanged(value),
        placeholder="查找代码",
        width=130.0,
        height=28.0,
      ),
      @views.button(
        "上",
        on_click=CodeFindNext,
        variant=Outline,
        width=34.0,
        height=28.0,
      ),
      @views.button(
        "复制选中",
        on_click=CodeCopySelectionRequested,
        variant=Outline,
        width=78.0,
        height=28.0,
      ),
      @views.button(
        "解释选中",
        on_click=CodeExplainRequested,
        variant=Tonal,
        width=78.0,
        height=28.0,
      ),
      @views.button(
        "复制全文",
        on_click=ClipboardWriteRequested(doc.draft),
        variant=Outline,
        width=78.0,
        height=28.0,
      ),
    ],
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
  let toolbar = @views.row(
    [
      @views.text_field(
        model.note_find,
        on_input=value => NoteFindChanged(value),
        placeholder="在笔记中查找",
        width=150.0,
        height=28.0,
      ),
      @views.button(
        "上",
        on_click=NoteFindPrev,
        variant=Outline,
        width=34.0,
        height=28.0,
      ),
      @views.button(
        "下",
        on_click=NoteFindNext,
        variant=Outline,
        width=34.0,
        height=28.0,
      ),
      label(matches, 11.0, ui_muted),
      @views.spacer(min_length=4.0, weight=1.0),
      @views.button(
        "撤销",
        on_click=UndoRequested,
        variant=Outline,
        width=54.0,
        height=28.0,
      ),
      @views.button(
        "重做",
        on_click=RedoRequested,
        variant=Outline,
        width=54.0,
        height=28.0,
      ),
      @views.button(
        if model.note_source_mode {
          "预览"
        } else {
          "源码"
        },
        on_click=ToggleSourceMode,
        variant=Outline,
        width=58.0,
        height=28.0,
      ),
    ],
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
fn backlinks_panel(model : AppModel, height : Double) -> @core.View[Msg] {
  let path = model.active_path()
  if path == "" {
    return @views.column(
      [
        section_label("上下文"),
        @views.text(
          "打开一篇笔记后显示引用与重命名操作。",
          role=Caption,
          width=280.0,
          height=40.0,
        )
        .font(ui_font(12.0))
        .foreground(ui_faint),
      ],
      spacing=8.0,
    )
  }
  let backlinks = model.index.backlinks(path)
  let rows : Array[@core.View[Msg]] = [
    section_label("重命名 / 移动"),
    @views.text("源：" + path, role=Caption, width=284.0, height=18.0)
    .font(ui_font(11.0))
    .foreground(ui_faint),
    @views.text_field(
      model.rename_target,
      on_input=value => RenameChanged(value),
      placeholder="notes/新名称.md",
      width=284.0,
      height=28.0,
    ),
    @views.row(
      [
        @views.button(
          "更新引用",
          on_click=RenameApplyRequested,
          variant=Primary,
          width=88.0,
          height=28.0,
        ),
        @views.button(
          "移到回收站",
          on_click=TrashRequested,
          variant=Outline,
          width=96.0,
          height=28.0,
        ),
      ],
      spacing=4.0,
    ),
    @views.divider(axis=Horizontal, color=ui_border, inset=0.0),
    section_label("反向链接"),
  ]
  if backlinks.length() == 0 {
    rows.push(
      @views.text(
        "暂无明确引用。",
        role=Caption,
        width=284.0,
        height=20.0,
      )
      .font(ui_font(12.0))
      .foreground(ui_faint),
    )
  }
  for backlink in backlinks {
    let context = backlink.context(model.index)
    let view = @views.column(
      [
        @views.text(backlink.title, role=Body, width=284.0, height=18.0)
        .font(ui_font(12.5))
        .foreground(ui_text),
        @views.text(context, role=Caption, width=284.0, height=40.0)
        .font(ui_font(11.0))
        .foreground(ui_muted),
      ],
      spacing=2.0,
    )
    rows.push(
      @views.container(
        @views.padding_xy(view, horizontal=8.0, vertical=6.0),
        width=300.0,
        background=ui_surface_alt,
        corner_radius=6.0,
        padding=0.0,
      ).on_tap(SelectFile(backlink.source)),
    )
  }
  let outgoing = model.index.outgoing(path)
  if outgoing.length() > 0 {
    rows.push(@views.divider(axis=Horizontal, color=ui_border, inset=0.0))
    rows.push(section_label("出链"))
    for occurrence in outgoing {
      rows.push(
        @views.text(
          occurrence.label + " → " + occurrence.target,
          role=Caption,
          width=284.0,
          height=18.0,
        )
        .font(ui_font(11.0))
        .foreground(ui_muted),
      )
    }
  }
  @views.scroll_view(
    @views.column(rows, spacing=6.0, justify=@style.Start),
    width=300.0,
    height=(height - 24.0).max(160.0),
  )
}

///|
fn ai_panel(model : AppModel, height : Double) -> @core.View[Msg] {
  let sources : Array[@core.View[Msg]] = []
  for snippet in model.ai.sources {
    sources.push(
      @views.text(
        snippet.id + "  " + snippet.path,
        role=Caption,
        width=330.0,
        height=18.0,
      )
      .font(ui_font(11.0))
      .foreground(ui_muted)
      .on_tap(SelectFile(snippet.path)),
    )
  }
  @views.column(
    [
      @views.row(
        [
          @views.text("AI 助手", role=Body, width=120.0, height=24.0)
          .font(serif_font(18.0))
          .foreground(ui_text),
          @views.spacer(min_length=4.0, weight=1.0),
          @views.button(
            "关闭",
            on_click=ToggleAiPanel,
            variant=Outline,
            width=52.0,
            height=26.0,
          ),
        ],
        spacing=4.0,
        align=Center,
      ),
      @views.text_area(
        model.ai.question,
        on_input=question => AiQuestionChanged(question),
        placeholder="基于当前工作空间提问…",
        lines=3,
        width=340.0,
        line_height=20.0,
      ),
      @views.row(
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
      ),
      @views.row(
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
      ),
      @views.text(model.ai.status, role=Caption, width=340.0, height=36.0)
      .font(ui_font(11.0))
      .foreground(if model.status_error { ui_danger } else { ui_muted }),
      @views.scroll_view(
        @views.column(
          [
            @views.text(model.ai.answer, role=Body, width=332.0)
            .font(ui_font(13.0))
            .foreground(ui_text),
            @views.spacer(min_length=6.0),
            @views.column(sources, spacing=2.0),
          ],
          spacing=4.0,
        ),
        width=340.0,
        height=(height - 360.0).max(120.0),
      ),
      @views.divider(axis=Horizontal, color=ui_border, inset=0.0),
      section_label("模型配置（仅本次会话）"),
      @views.text_field(
        model.provider.endpoint,
        on_input=value => ProviderEndpointChanged(value),
        placeholder="https://api.example.com/v1",
        width=340.0,
        height=26.0,
      ),
      @views.text_field(
        model.provider.model,
        on_input=value => ProviderModelChanged(value),
        placeholder="模型名称",
        width=340.0,
        height=26.0,
      ),
      @views.text_field(
        model.provider.api_key,
        on_input=value => ProviderKeyChanged(value),
        placeholder="API key（不写入工作空间）",
        width=340.0,
        height=26.0,
      ),
    ],
    spacing=6.0,
    justify=@style.Start,
  ).expanded()
}

///|
fn inspector(model : AppModel, height : Double) -> @core.View[Msg] {
  let content = if model.layout.show_ai {
    ai_panel(model, height)
  } else {
    backlinks_panel(model, height)
  }
  @views.container(
    content,
    width=if model.layout.show_ai { 380.0 } else { 324.0 },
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
  ignore(model)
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
        @views.row([open_button, new_button], spacing=8.0),
        @views.spacer(min_length=8.0),
        @views.text(
          "⌘P 快速打开    ⌘⇧F 全库搜索    ⌘S 保存",
          role=Caption,
          width=420.0,
          height=20.0,
          align=TextCenter,
        )
        .font(mono_font(11.0))
        .foreground(ui_faint),
      ],
      spacing=10.0,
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
  @views.container(
    @views.row(
      [
        @views.spacer(min_length=72.0, weight=0.0),
        @views.text("MoSpace", role=Title, width=110.0, height=26.0)
        .font(serif_font(19.0))
        .foreground(ui_text),
        @views.text(model.root, role=Caption, width=320.0, height=20.0)
        .font(mono_font(10.5))
        .foreground(ui_muted),
        @views.spacer(min_length=12.0, weight=1.0),
        @views.button(
          "新建笔记",
          on_click=NewNoteRequested,
          variant=Tonal,
          width=88.0,
          height=30.0,
        ),
        @views.button(
          "保存",
          on_click=SaveRequested(model.active_path()),
          variant=Outline,
          width=64.0,
          height=30.0,
        ),
        @views.button(
          "打开目录",
          on_click=OpenFolderRequested,
          variant=Primary,
          width=90.0,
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
          width=(width * 0.45).max(180.0),
          height=18.0,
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
        @views.spacer(min_length=8.0, weight=1.0),
        @views.text(
          "索引 " + model.index.documents().length().to_string(),
          role=Caption,
          width=72.0,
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
          width=118.0,
          height=18.0,
        )
        .font(ui_font(10.5))
        .foreground(ui_muted),
      ],
      spacing=8.0,
      align=Center,
    ),
    width~,
    height=26.0,
    background=ui_surface_alt,
    padding=6.0,
  )
}

///|
pub fn root(
  model : AppModel,
  viewport_width : Double,
  viewport_height : Double,
) -> @core.View[Msg] {
  let main_height = (viewport_height - 48.0 - 26.0 - 1.0).max(240.0)
  let right_width = if model.layout.show_ai { 380.0 } else { 324.0 }
  let center_width = (viewport_width - 46.0 - 280.0 - right_width).max(320.0)
  let main = @views.row(
    [
      activity_rail(model),
      sidebar(model, main_height),
      @views.column(
        [
          tab_strip(model, center_width),
          editor_area(
            model,
            center_width - 32.0,
            (main_height - 38.0 - 24.0).max(200.0),
          ).expanded(),
        ],
        spacing=0.0,
        justify=@style.Start,
      ).expanded(),
      inspector(model, main_height),
    ],
    spacing=0.0,
    align=@style.Stretch,
  ).frame(width=viewport_width, height=main_height)
  let content = @views.column(
    [
      app_bar(model, viewport_width).frame(height=48.0),
      @views.divider(axis=Horizontal, color=ui_border, inset=0.0),
      main,
      status_bar(model, viewport_width).frame(height=26.0),
    ],
    spacing=0.0,
  ).frame(width=viewport_width, height=viewport_height)
  let background = @views.container(
    @views.empty(),
    width=viewport_width,
    height=viewport_height,
    background=ui_background,
    padding=0.0,
  )
  @views.stack([background, content]).theme(@views.desktop_light_theme())
}
