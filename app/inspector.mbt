///|
/// Aggregate workspace tags for the sidebar tag page. Counting is
/// case-insensitive; the first spelling encountered is displayed.
pub fn workspace_tags(index : @index.SearchIndex) -> Array[TagSummary] {
  let counts : Map[String, TagSummary] = Map([])
  for record in index.documents() {
    for tag in record.tags {
      let key = tag.to_lower()
      match counts.get(key) {
        Some(summary) =>
          counts[key] = { tag: summary.tag, count: summary.count + 1, }
        None => counts[key] = { tag, count: 1, }
      }
    }
  }
  let tags : Array[TagSummary] = []
  for _, summary in counts {
    tags.push(summary)
  }
  tags.sort_by((a, b) => {
    if a.count != b.count {
      b.count.compare(a.count)
    } else {
      @domain.compare_text(a.tag, b.tag)
    }
  })
  tags
}

///|
/// Index of the heading that contains the caret. -1 means "before the first
/// heading"; an empty outline has no active row.
pub fn active_outline_index(
  items : Array[@moui_richtext.MarkdownEditorOutlineItem],
  caret : Int32,
) -> Int32 {
  let mut active = -1
  for i, item in items {
    if item.source_start <= caret {
      active = i
    }
  }
  active
}

///|
fn inspector_tab_button(
  tab : InspectorTab,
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
    height=28.0,
    background=if active { ui_accent_soft } else { ui_surface_alt },
    corner_radius=5.0,
    padding=0.0,
  ).on_tap(SetInspectorTab(tab))
}

///|
fn inspector_tabs(model : AppModel, width : Double) -> @core.View[Msg] {
  let tab_width = ((width - 12.0) / 3.0).max(60.0)
  @views.row(
    [
      inspector_tab_button(
        InspectorTab::Outline,
        tab_width,
        model.inspector_tab is Outline,
      ),
      inspector_tab_button(
        InspectorTab::Links,
        tab_width,
        model.inspector_tab is Links,
      ),
      inspector_tab_button(
        InspectorTab::Ai,
        tab_width,
        model.inspector_tab is Ai,
      ),
    ],
    spacing=6.0,
    align=Center,
  )
}

///|
fn inspector_hint(text : String, width : Double) -> @core.View[Msg] {
  @views.text(text, role=Caption, width~, height=36.0, align=TextStart)
  .font(ui_font(11.5))
  .foreground(ui_faint)
}

///|
fn outline_panel(
  model : AppModel,
  width : Double,
  height : Double,
) -> @core.View[Msg] {
  let path = model.active_path()
  if path == "" {
    return @views.column(
      [
        section_label("大纲"),
        inspector_hint(
          "打开一篇 Markdown 笔记后显示标题结构。", width,
        ),
      ],
      spacing=8.0,
    )
  }
  let session = match model.note_sessions.get(path) {
    Some(session) => session
    None =>
      return @views.column(
        [
          section_label("大纲"),
          inspector_hint("正在建立文档结构…", width),
        ],
        spacing=8.0,
      )
  }
  let outline = session.outline
  if outline.length() == 0 {
    return @views.column(
      [
        section_label("大纲"),
        inspector_hint(
          "这篇笔记还没有标题。使用 # 标题建立结构。", width,
        ),
      ],
      spacing=8.0,
    )
  }
  let active = active_outline_index(outline, model.note_sel_end.max(0))
  let rows : Array[@core.View[Msg]] = [
    @views.row(
      [
        section_label(
          "大纲 · " + outline.length().to_string() + " 个标题",
        ),
        @views.spacer(min_length=4.0, weight=1.0),
        @views.text(
          session.word_count.to_string() +
          " 字 · 约 " +
          session.reading_minutes.to_string() +
          " 分钟",
          role=Caption,
          width=120.0,
          height=18.0,
          align=TextEnd,
        )
        .font(ui_font(10.0))
        .foreground(ui_faint),
      ],
      spacing=4.0,
      align=Center,
    ),
  ]
  for i, item in outline {
    let indent = 6.0 + (item.level - 1).to_double() * 13.0
    let selected = i == active
    let marker = "H" + item.level.to_string()
    let content = @views.row(
      [
        @views.text(marker, role=Caption, width=22.0, height=20.0)
        .font(mono_font(9.5))
        .foreground(if selected { ui_accent } else { ui_faint }),
        @views.text(
          item.title,
          role=Body,
          width=(width - indent - 36.0).max(80.0),
          height=20.0,
          align=TextStart,
        )
        .font(ui_font(12.0))
        .foreground(if selected { ui_accent } else { ui_text }),
      ],
      spacing=4.0,
      align=Center,
    ).frame(width=(width - indent * 2.0).max(80.0), height=20.0)
    rows.push(
      @views.container(
        @views.padding_xy(content, horizontal=indent, vertical=2.0),
        width~,
        height=24.0,
        background=if selected { ui_accent_soft } else { ui_surface },
        corner_radius=4.0,
        padding=0.0,
      ).on_tap(JumpToOffset(item.source_start)),
    )
  }
  @views.scroll_view(
    @views.column(rows, spacing=2.0, justify=@style.Start),
    width~,
    height=(height - 28.0).max(120.0),
  )
}

///|
fn tag_row(tag : TagSummary, width : Double) -> @core.View[Msg] {
  @views.container(
    @views.row(
      [
        @views.text(
          "#" + tag.tag,
          role=Body,
          width=(width - 42.0).max(80.0),
          height=20.0,
          align=TextStart,
        )
        .font(ui_font(12.0))
        .foreground(ui_text),
        @views.spacer(min_length=4.0, weight=1.0),
        @views.text(
          tag.count.to_string(),
          role=Caption,
          width=24.0,
          height=18.0,
          align=TextEnd,
        )
        .font(mono_font(10.0))
        .foreground(ui_faint),
      ],
      spacing=4.0,
      align=Center,
    ).frame(width=(width - 4.0).max(80.0), height=20.0),
    width~,
    height=24.0,
    background=ui_surface,
    corner_radius=4.0,
    padding=2.0,
  ).on_tap(SearchTag(tag.tag))
}

///|
fn broken_status_label(status : @domain.LinkStatus) -> String {
  match status {
    @domain.Missing => "缺失"
    @domain.Ambiguous => "歧义"
    _ => status.label()
  }
}

///|
fn links_panel(
  model : AppModel,
  width : Double,
  height : Double,
) -> @core.View[Msg] {
  let path = model.active_path()
  if path == "" {
    return @views.column(
      [
        section_label("链接与标签"),
        inspector_hint(
          "打开文件后显示反向链接、出链、标签与断链。", width,
        ),
      ],
      spacing=8.0,
    )
  }
  let rows : Array[@core.View[Msg]] = [section_label("反向链接")]
  let backlinks = model.index.backlinks(path)
  if backlinks.length() == 0 {
    rows.push(inspector_hint("暂无明确引用。", width))
  }
  for backlink in backlinks {
    let context = backlink.context(model.index)
    let occurrence = backlink.occurrences[0]
    let content = @views.column(
      [
        @views.text(
          backlink.title,
          role=Body,
          width=(width - 16.0).max(80.0),
          height=18.0,
        )
        .font(ui_font(12.5))
        .foreground(ui_text),
        @views.text(
          context,
          role=Caption,
          width=(width - 16.0).max(80.0),
          height=34.0,
        )
        .font(ui_font(10.5))
        .foreground(ui_muted),
      ],
      spacing=2.0,
    )
    rows.push(
      @views.container(
        @views.padding_xy(content, horizontal=8.0, vertical=5.0),
        width~,
        background=ui_surface_alt,
        corner_radius=6.0,
        padding=0.0,
      ).on_tap(OpenLocation(backlink.source, occurrence.span_from)),
    )
  }
  let outgoing = model.index.outgoing(path)
  if outgoing.length() > 0 {
    rows.push(@views.divider(axis=Horizontal, color=ui_border, inset=0.0))
    rows.push(section_label("出链 · " + outgoing.length().to_string()))
    for occurrence in outgoing {
      rows.push(
        @views.text(
          occurrence.label + " → " + occurrence.target,
          role=Caption,
          width=(width - 4.0).max(80.0),
          height=18.0,
          align=TextStart,
        )
        .font(ui_font(10.5))
        .foreground(ui_muted),
      )
    }
  }
  match model.index.get(path) {
    Some(record) =>
      if record.tags.length() > 0 {
        rows.push(@views.divider(axis=Horizontal, color=ui_border, inset=0.0))
        rows.push(
          section_label("标签 · " + record.tags.length().to_string()),
        )
        for tag in record.tags {
          rows.push(
            @views.text(
              "#" + tag,
              role=Caption,
              width=(width - 4.0).max(80.0),
              height=18.0,
            )
            .font(ui_font(10.5))
            .foreground(ui_accent)
            .on_tap(SearchTag(tag)),
          )
        }
      }
    None => ()
  }
  let broken = model.index.broken_links(path)
  if broken.length() > 0 {
    rows.push(@views.divider(axis=Horizontal, color=ui_border, inset=0.0))
    rows.push(section_label("需要修复 · " + broken.length().to_string()))
    for item in broken {
      rows.push(
        @views.text(
          broken_status_label(item.status) + "：" + item.occurrence.target,
          role=Caption,
          width=(width - 4.0).max(80.0),
          height=18.0,
          align=TextStart,
        )
        .font(ui_font(10.5))
        .foreground(ui_danger),
      )
    }
  }
  rows.push(@views.divider(axis=Horizontal, color=ui_border, inset=0.0))
  rows.push(section_label("文档操作"))
  rows.push(
    @views.text(
      path,
      role=Caption,
      width=(width - 4.0).max(80.0),
      height=18.0,
      align=TextStart,
    )
    .font(mono_font(10.0))
    .foreground(ui_faint),
  )
  rows.push(
    @views.text_field(
      model.rename_target,
      on_input=value => RenameChanged(value),
      placeholder="notes/新名称.md",
      width~,
      height=28.0,
    ),
  )
  rows.push(
    @views.row(
      [
        @views.button(
          "更新引用并重命名",
          on_click=RenameApplyRequested,
          variant=Primary,
          width=112.0,
          height=28.0,
        ),
        @views.button(
          "移到回收站",
          on_click=TrashRequested,
          variant=Outline,
          width=92.0,
          height=28.0,
        ),
      ],
      spacing=4.0,
    ),
  )
  @views.scroll_view(
    @views.column(rows, spacing=6.0, justify=@style.Start),
    width~,
    height=(height - 24.0).max(160.0),
  )
}

///|
/// Sidebar tag page. Clicking a tag fills the search box with `tag:<name>`.
pub fn tag_panel(
  model : AppModel,
  width : Double,
  height : Double,
) -> @core.View[Msg] {
  let tags = workspace_tags(model.index)
  let rows : Array[@core.View[Msg]] = [
    @views.row(
      [
        section_label("工作空间标签"),
        @views.spacer(min_length=4.0, weight=1.0),
        @views.text(
          tags.length().to_string(),
          role=Caption,
          width=36.0,
          height=18.0,
          align=TextEnd,
        )
        .font(mono_font(10.0))
        .foreground(ui_faint),
      ],
      spacing=4.0,
      align=Center,
    ),
  ]
  if tags.length() == 0 {
    rows.push(
      inspector_hint(
        "还没有标签。在笔记 frontmatter 或正文写 #标签。", width,
      ),
    )
  }
  for tag in tags {
    rows.push(tag_row(tag, width))
  }
  @views.scroll_view(
    @views.column(rows, spacing=3.0, justify=@style.Start),
    width~,
    height~,
  )
}
