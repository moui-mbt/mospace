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
    height=26.0,
    background=if active { ui_surface } else { ui_transparent },
    border=if active {
      Some(
        @core.BorderStyle::new(
          brush=@core.Brush::solid(ui_border_soft),
          width=1.0,
        ),
      )
    } else {
      None
    },
    corner_radius=5.0,
    padding=0.0,
  ).on_tap(SetInspectorTab(tab))
}

///|
fn inspector_tabs(model : AppModel, width : Double) -> @core.View[Msg] {
  let tab_width = ((width - 12.0) / 4.0).max(42.0)
  @views.container(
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
        inspector_tab_button(
          InspectorTab::Trash,
          tab_width,
          model.inspector_tab is Trash,
        ),
      ],
      spacing=2.0,
      align=Center,
    ),
    width~,
    height=32.0,
    background=ui_surface_alt,
    corner_radius=7.0,
    padding=3.0,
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
        @views.text(
          "大纲 · " + outline.length().to_string() + " 个标题",
          role=Caption,
          width=(width - 128.0).max(80.0),
          height=18.0,
          align=TextStart,
        )
        .font(ui_font(11.0))
        .foreground(ui_muted),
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
    let key = "outline:" + item.source_start.to_string()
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
        background=if selected {
          ui_accent_soft
        } else if model.hover_key == key {
          ui_hover
        } else {
          ui_surface
        },
        corner_radius=4.0,
        padding=0.0,
      )
      .on_tap(JumpToOffset(item.source_start))
      .on_hover(inside => RowHover(key, inside)),
    )
  }
  @views.scroll_view(
    @views.column(rows, spacing=2.0, justify=@style.Start),
    width~,
    height=(height - 28.0).max(120.0),
  )
}

///|
fn tag_row(tag : TagSummary, width : Double, hovered : Bool) -> @core.View[Msg] {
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
    background=if hovered { ui_hover } else { ui_surface },
    corner_radius=4.0,
    padding=2.0,
  )
  .on_tap(SearchTag(tag.tag))
  .on_hover(inside => RowHover("tag:" + tag.tag, inside))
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
/// One-line link row: clipped to the column so a long target stops bleeding
/// past the scroll view, with the same hover tint the tag list uses.
fn link_row(
  label : String,
  width : Double,
  color : @core.Color,
  hovered : Bool,
  key : String,
  msg : Msg,
) -> @core.View[Msg] {
  let text_width = (width - 6.0).max(60.0)
  @views.container(
    @views.text(
      fit_text(label, fit_budget(text_width, 10.5), clean=false),
      role=Caption,
      width=text_width,
      height=18.0,
      align=TextStart,
    )
    .font(ui_font(10.5))
    .foreground(color),
    width~,
    height=24.0,
    background=if hovered { ui_hover } else { ui_transparent },
    corner_radius=4.0,
    padding=3.0,
  )
  .on_tap(msg)
  .on_hover(inside => RowHover(key, inside))
}

///|
/// Backlink card. A heading is not unique across notes, so the source file name
/// rides on the title line to say which note actually points here.
fn backlink_card(
  backlink : @index.Backlink,
  context : String,
  span_from : Int32,
  width : Double,
  hovered : Bool,
) -> @core.View[Msg] {
  let inner = (width - 16.0).max(120.0)
  let tag_width = 96.0
  let title_width = (inner - tag_width - 8.0).max(60.0)
  let title_row = @views.row(
    [
      @views.text(
        fit_text(backlink.title, fit_budget(title_width, 12.5), clean=false),
        role=Body,
        width=title_width,
        height=18.0,
        align=TextStart,
      )
      .font(ui_font(12.5))
      .foreground(ui_text),
      @views.spacer(min_length=8.0, weight=1.0),
      @views.text(
        fit_text(
          file_name_of(backlink.source),
          fit_budget(tag_width, 9.5),
          clean=false,
        ),
        role=Caption,
        width=tag_width,
        height=16.0,
        align=TextEnd,
      )
      .font(mono_font(9.5))
      .foreground(ui_faint),
    ],
    spacing=4.0,
    align=Center,
  ).frame(width=inner, height=18.0)
  let content = @views.column(
    [
      title_row,
      @views.text(
        fit_text(context, fit_budget(inner, 10.5), clean=true),
        role=Caption,
        width=inner,
        height=16.0,
        align=TextStart,
      )
      .font(ui_font(10.5))
      .foreground(ui_muted),
    ],
    spacing=2.0,
    justify=@style.Start,
  )
  @views.container(
    @views.padding_xy(content, horizontal=8.0, vertical=5.0),
    width~,
    background=if hovered { ui_hover } else { ui_surface_alt },
    border=if hovered {
      Some(
        @core.BorderStyle::new(brush=@core.Brush::solid(ui_border), width=1.0),
      )
    } else {
      None
    },
    corner_radius=6.0,
    padding=0.0,
  )
  .on_tap(OpenLocation(backlink.source, span_from))
  .on_hover(inside => RowHover("backlink:" + backlink.source, inside))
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
    let key = "backlink:" + backlink.source
    rows.push(
      backlink_card(
        backlink,
        context,
        occurrence.span_from,
        width,
        model.hover_key == key,
      ),
    )
  }
  let outgoing = model.index.outgoing(path)
  if outgoing.length() > 0 {
    rows.push(@views.divider(axis=Horizontal, color=ui_border, inset=0.0))
    rows.push(section_label("出链 · " + outgoing.length().to_string()))
    for i, occurrence in outgoing {
      let key = "outlink:" + i.to_string()
      let text = if occurrence.label == "" {
        occurrence.target
      } else {
        occurrence.label + " → " + occurrence.target
      }
      rows.push(
        link_row(
          text,
          width,
          ui_accent,
          model.hover_key == key,
          key,
          LinkAtOffsetClicked(path, occurrence.span_from),
        ),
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
          let key = "linktag:" + tag
          rows.push(
            link_row(
              "#" + tag,
              width,
              ui_accent,
              model.hover_key == key,
              key,
              SearchTag(tag),
            ),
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
      let key = "broken:" + item.occurrence.target
      rows.push(
        link_row(
          broken_status_label(item.status) + "：" + item.occurrence.target,
          width,
          ui_danger,
          model.hover_key == key,
          key,
          LinkAtOffsetClicked(path, item.occurrence.span_from),
        ),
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
fn trash_entry_row(
  entry : @filesystem.TrashEntry,
  width : Double,
  hovered : Bool,
) -> @core.View[Msg] {
  let name_width = (width - 74.0).max(80.0)
  @views.container(
    @views.row(
      [
        @views.column(
          [
            @views.row(
              [
                @views.text(
                  path_glyph(entry.path),
                  role=Caption,
                  width=18.0,
                  height=20.0,
                  align=TextStart,
                )
                .font(mono_font(10.0))
                .foreground(ui_faint),
                @views.text(
                  entry.path,
                  role=Body,
                  width=(name_width - 20.0).max(60.0),
                  height=20.0,
                  align=TextStart,
                )
                .font(mono_font(11.0))
                .foreground(ui_text),
              ],
              spacing=2.0,
              align=Center,
            ),
            @views.text(
              "批次 " + entry.stamp,
              role=Caption,
              width=name_width,
              height=16.0,
              align=TextStart,
            )
            .font(mono_font(9.5))
            .foreground(ui_faint),
          ],
          spacing=1.0,
        ),
        @views.spacer(min_length=4.0, weight=1.0),
        @views.button(
          "恢复",
          on_click=TrashRestoreRequested(entry.stamp, entry.path),
          variant=Outline,
          width=52.0,
          height=26.0,
        ),
      ],
      spacing=4.0,
      align=Center,
    ),
    width~,
    height=46.0,
    background=if hovered { ui_hover } else { ui_surface },
    border=Some(
      @core.BorderStyle::new(
        brush=@core.Brush::solid(ui_border_soft),
        width=1.0,
      ),
    ),
    corner_radius=6.0,
    padding=4.0,
  ).on_hover(inside => {
    RowHover("trash:" + entry.stamp + ":" + entry.path, inside)
  })
}

///|
fn trash_panel(
  model : AppModel,
  width : Double,
  height : Double,
) -> @core.View[Msg] {
  let entries = model.trash_entries
  let rows : Array[@core.View[Msg]] = [
    @views.row(
      [
        section_label(
          "回收站 · " + entries.length().to_string() + " 个文件",
        ),
        @views.spacer(min_length=4.0, weight=1.0),
        @views.button(
          if model.trash_confirm_empty {
            "确认清空"
          } else {
            "清空"
          },
          on_click=TrashEmptyRequested,
          variant=Outline,
          width=if model.trash_confirm_empty { 76.0 } else { 56.0 },
          height=26.0,
        ),
      ],
      spacing=4.0,
      align=Center,
    ),
  ]
  if entries.length() == 0 {
    rows.push(
      inspector_hint(
        "回收站为空。删除的文件会保留在 .mospace/trash，随时可以恢复。",
        width,
      ),
    )
  } else {
    rows.push(
      inspector_hint(
        "恢复会放回原路径；同名文件存在时自动加 -1、-2 后缀。",
        width,
      ),
    )
    for entry in entries {
      rows.push(
        trash_entry_row(
          entry,
          width,
          model.hover_key == "trash:" + entry.stamp + ":" + entry.path,
        ),
      )
    }
  }
  @views.scroll_view(
    @views.column(rows, spacing=4.0, justify=@style.Start),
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
    rows.push(tag_row(tag, width, model.hover_key == "tag:" + tag.tag))
  }
  @views.scroll_view(
    @views.column(rows, spacing=3.0, justify=@style.Start),
    width~,
    height~,
  )
}
