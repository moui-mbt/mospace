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
  language~ : @domain.Language = @domain.Zh,
) -> @core.View[Msg] {
  let title = tab.display_label(language)
  let base = @views.container(
    @views.text(title, role=Caption, width~, height=20.0, align=TextCenter)
    .font(ui_font(11.5))
    .foreground(if active { ui_accent() } else { ui_muted() }),
    width~,
    height=26.0,
    background=if active { ui_surface() } else { ui_transparent() },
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
    corner_radius=5.0,
    padding=0.0,
  )
  action_control(
    base,
    SetInspectorTab(tab),
    title,
    key="inspector-tab:" + tab.label(),
    role=@core.SemanticsRole::Tab,
    selected=Some(active),
    radius=5.0,
  )
}

///|
fn inspector_tabs(model : AppModel, width : Double) -> @core.View[Msg] {
  let tab_width = ((width - 12.0) / 3.0).max(42.0)
  @views.container(
    @views.row(
      [
        inspector_tab_button(
          InspectorTab::Outline,
          tab_width,
          model.inspector_tab is Outline,
          language=model.settings.language,
        ),
        inspector_tab_button(
          InspectorTab::Links,
          tab_width,
          model.inspector_tab is Links,
          language=model.settings.language,
        ),
        inspector_tab_button(
          InspectorTab::Ai,
          tab_width,
          model.inspector_tab is Ai,
          language=model.settings.language,
        ),
      ],
      spacing=2.0,
      align=Center,
    ),
    width~,
    height=32.0,
    background=ui_surface_alt(),
    corner_radius=7.0,
    padding=3.0,
  )
}

///|
fn inspector_hint(text : String, width : Double) -> @core.View[Msg] {
  @views.text(text, role=Caption, width~, height=36.0, align=TextStart)
  .font(ui_font(11.5))
  .foreground(ui_faint())
}

///|
/// Kind of a symbol the lightweight code outline can recognise. The outline is
/// intentionally a source-order scan, not a full parser: it gives large code
/// files a navigable map without waiting for semantic analysis.
priv enum CodeOutlineKind {
  OutlineFn
  OutlineType
  OutlineValue
  OutlineTest
}

///|
priv struct CodeOutlineItem {
  label : String
  kind : CodeOutlineKind
  line : Int32
}

///|
fn code_outline_marker(kind : CodeOutlineKind) -> String {
  match kind {
    OutlineFn => "ƒ"
    OutlineType => "T"
    OutlineValue => "•"
    OutlineTest => "✓"
  }
}

///|
fn code_outline_keyword(token : String) -> CodeOutlineKind? {
  match token {
    "fn" | "function" | "def" | "func" => Some(CodeOutlineKind::OutlineFn)
    "struct"
    | "class"
    | "enum"
    | "trait"
    | "type"
    | "typealias"
    | "interface"
    | "impl"
    | "extend"
    | "mod" => Some(CodeOutlineKind::OutlineType)
    "let" | "const" | "val" | "var" => Some(CodeOutlineKind::OutlineValue)
    "test" => Some(CodeOutlineKind::OutlineTest)
    _ => None
  }
}

///|
/// Split on spaces and tabs while keeping punctuation attached. Declaration
/// labels are cleaned afterwards, which is enough for `fn foo() {` and
/// `pub(all) struct Name {` without pulling in a parser.
fn code_outline_tokens(text : String) -> Array[String] {
  let tokens : Array[String] = []
  let current = StringBuilder()
  for ch in text {
    if ch == ' ' || ch == '\t' || ch == '\r' {
      if current.to_string() != "" {
        tokens.push(current.to_string())
        current.reset()
      }
    } else {
      current.write_char(ch)
    }
  }
  if current.to_string() != "" {
    tokens.push(current.to_string())
  }
  tokens
}

///|
fn code_outline_join_tokens(
  tokens : Array[String],
  start : Int32,
  stop : String,
) -> String {
  let parts : Array[String] = []
  for i in start..<tokens.length() {
    let token = tokens[i]
    if token == stop || token == "{" {
      break
    }
    parts.push(token)
  }
  parts.join(" ")
}

///|
fn code_outline_clean_label(text : String) -> String {
  let out = StringBuilder()
  for ch in text {
    if ch == '(' ||
      ch == '<' ||
      ch == '{' ||
      ch == '[' ||
      ch == '=' ||
      ch == ',' ||
      ch == ')' ||
      ch == ';' {
      break
    }
    if ch != '"' && ch != '\'' {
      out.write_char(ch)
    }
  }
  out.to_string().trim().to_owned()
}

///|
/// The trait name from one extension target such as
/// `@moonbitlang/core/debug.Debug::{to_repr}` or `Eq::{not_equal, equal}`.
/// The outline appends it so several extensions of the same type remain
/// distinguishable.
fn code_outline_trait_name(token : String) -> String {
  let cleaned = code_outline_clean_label(token)
  let text = if cleaned.has_suffix("::") {
    cleaned[:cleaned.length() - 2].to_owned()
  } else {
    cleaned
  }
  let chars = text.to_array()
  let mut start = 0
  for i, ch in chars {
    if ch == '/' || ch == '.' {
      start = i + 1
    }
  }
  text[start:].to_owned()
}

///|
fn code_outline_extension_label(
  tokens : Array[String],
  keyword_index : Int32,
) -> String {
  let base = code_outline_clean_label(
    code_outline_join_tokens(tokens, keyword_index + 1, "with"),
  )
  let mut with_index = -1
  let first = keyword_index + 1
  for i in first..<tokens.length() {
    if tokens[i] == "with" {
      with_index = i
      break
    }
  }
  if with_index >= 0 && with_index + 1 < tokens.length() {
    let trait_name = code_outline_trait_name(tokens[with_index + 1])
    if trait_name != "" {
      return base + " · " + trait_name
    }
  }
  base
}

///|
/// Source-order declarations for the inspector's code outline. Only top-level
/// lines are considered, so a local `let` inside a function never floods the
/// map. Comments and attributes are skipped.
fn code_outline(source : String) -> Array[CodeOutlineItem] {
  let items : Array[CodeOutlineItem] = []
  for line_index, raw in code_line_texts(source) {
    if raw == "" || raw.has_prefix(" ") || raw.has_prefix("\t") {
      continue
    }
    let text = raw.trim_end().to_owned()
    if text == "" ||
      text.has_prefix("//") ||
      text.has_prefix("/*") ||
      text.has_prefix("*") {
      continue
    }
    let tokens = code_outline_tokens(text)
    let mut keyword_index = -1
    let mut kind = CodeOutlineKind::OutlineValue
    for i, token in tokens {
      if keyword_index < 0 {
        match code_outline_keyword(token) {
          Some(found) => {
            keyword_index = i
            kind = found
          }
          None => ()
        }
      }
    }
    if keyword_index < 0 {
      continue
    }
    let keyword = tokens[keyword_index]
    let label = match kind {
      OutlineFn =>
        if keyword_index + 1 < tokens.length() {
          code_outline_clean_label(tokens[keyword_index + 1])
        } else {
          keyword
        }
      OutlineType =>
        if keyword == "extend" {
          code_outline_extension_label(tokens, keyword_index)
        } else if keyword == "impl" {
          code_outline_clean_label(
            code_outline_join_tokens(tokens, keyword_index + 1, "with"),
          )
        } else if keyword_index + 1 < tokens.length() {
          code_outline_clean_label(tokens[keyword_index + 1])
        } else {
          keyword
        }
      OutlineValue =>
        if keyword_index + 1 < tokens.length() {
          code_outline_clean_label(tokens[keyword_index + 1])
        } else {
          keyword
        }
      OutlineTest =>
        code_outline_clean_label(
          code_outline_join_tokens(tokens, keyword_index + 1, "{"),
        )
    }
    if label == "" {
      continue
    }
    items.push({ label, kind, line: line_index + 1, })
    if items.length() >= 500 {
      break
    }
  }
  items
}

///|
/// UTF-16 offset of the first character on a 1-based source line. The note
/// session and code viewer both count offsets in characters, not bytes.
fn code_offset_at_line(source : String, line : Int32) -> Int32 {
  if line <= 1 {
    return 0
  }
  let chars = source.to_array()
  let mut current = 1
  let mut offset = 0
  while offset < chars.length() {
    if current >= line {
      break
    }
    if chars[offset] == '\n' {
      current = current + 1
    }
    offset = offset + 1
  }
  offset
}

///|
fn code_outline_panel(
  model : AppModel,
  path : String,
  width : Double,
  height : Double,
) -> @core.View[Msg] {
  let doc = match model.store.get(path) {
    Some(doc) => doc
    None =>
      return @views.column(
        [
          section_label(trm(model, "大纲", "Outline")),
          inspector_hint(
            trm(model, "正在读取代码…", "Reading code…"),
            width,
          ),
        ],
        spacing=8.0,
      )
  }
  let items = code_outline(doc.draft)
  if items.length() == 0 {
    return @views.column(
      [
        section_label(trm(model, "大纲", "Outline")),
        inspector_hint(
          trm(
            model, "此文件没有可识别的声明。", "No recognizable declarations in this file.",
          ),
          width,
        ),
      ],
      spacing=8.0,
    )
  }
  let low = if model.code_sel_start >= 1 { model.code_sel_start } else { -1 }
  let high = if model.code_sel_end >= low { model.code_sel_end } else { low }
  let language = code_language(path)
  let rows : Array[@core.View[Msg]] = [
    @views.row(
      [
        @views.text(
          trm(model, "代码大纲 · ", "Code outline · ") +
          items.length().to_string() +
          trm(model, " 个符号", " symbols"),
          role=Caption,
          width=(width - 84.0).max(80.0),
          height=18.0,
          align=TextStart,
        )
        .font(ui_font(11.0))
        .foreground(ui_muted()),
        @views.spacer(min_length=4.0, weight=1.0),
        @views.text(
          if language == "plain" {
            trm(model, "文本", "Text")
          } else {
            language
          },
          role=Caption,
          width=72.0,
          height=18.0,
          align=TextEnd,
        )
        .font(mono_font(9.5))
        .foreground(ui_faint()),
      ],
      spacing=4.0,
      align=Center,
    ),
  ]
  for item in items {
    let selected = item.line >= low && item.line <= high
    let key = "code-outline:" + item.line.to_string()
    let label_width = (width - 57.0).max(80.0)
    let content = @views.row(
      [
        @views.text(
          code_outline_marker(item.kind),
          role=Caption,
          width=16.0,
          height=20.0,
          align=TextCenter,
        )
        .font(mono_font(10.5))
        .foreground(if selected { ui_accent() } else { ui_faint() }),
        @views.text(
          fit_text(item.label, fit_budget(label_width - 8.0, 11.5), clean=false),
          role=Body,
          width=label_width,
          height=20.0,
          align=TextStart,
        )
        .font(ui_font(11.5))
        .foreground(if selected { ui_accent() } else { ui_text() }),
        @views.spacer(min_length=4.0, weight=1.0),
        @views.text(
          item.line.to_string(),
          role=Caption,
          width=20.0,
          height=18.0,
          align=TextEnd,
        )
        .font(mono_font(9.5))
        .foreground(ui_faint()),
      ],
      spacing=3.0,
      align=Center,
    ).frame(width=(width - 8.0).max(80.0), height=20.0)
    let base = @views.container(
      @views.padding_xy(content, horizontal=4.0, vertical=2.0),
      width~,
      height=24.0,
      background=if selected {
        ui_accent_soft()
      } else if model.hover_key == key {
        ui_hover()
      } else {
        ui_surface()
      },
      corner_radius=4.0,
      padding=0.0,
    )
    rows.push(
      action_control(
        base,
        JumpToOffset(
          if item.line <= 1 {
            1
          } else {
            code_offset_at_line(doc.draft, item.line)
          },
        ),
        item.label +
        trm(model, "，第 ", ", line ") +
        item.line.to_string() +
        trm(model, " 行", ""),
        key~,
        selected=Some(selected),
        radius=4.0,
      ).on_hover(inside => RowHover(key, inside)),
    )
  }
  @views.scroll_view(
    @views.column(rows, spacing=2.0, justify=@style.Start),
    width~,
    height=(height - 28.0).max(120.0),
  )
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
        section_label(trm(model, "大纲", "Outline")),
        inspector_hint(
          trm(
            model, "打开一篇笔记或代码文件后显示大纲。", "Open a note or code file to see its outline.",
          ),
          width,
        ),
      ],
      spacing=8.0,
    )
  }
  let kind = @domain.classify_path(path)
  if kind is @domain.Code {
    return code_outline_panel(model, path, width, height)
  }
  if !(kind is @domain.Markdown) {
    return @views.column(
      [
        section_label(trm(model, "大纲", "Outline")),
        inspector_hint(
          trm(
            model, "此文件类型没有大纲。", "This file type has no outline.",
          ),
          width,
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
          section_label(trm(model, "大纲", "Outline")),
          inspector_hint(
            trm(
              model, "正在建立文档结构…", "Building the document outline…",
            ),
            width,
          ),
        ],
        spacing=8.0,
      )
  }
  let outline = session.outline
  if outline.length() == 0 {
    return @views.column(
      [
        section_label(trm(model, "大纲", "Outline")),
        inspector_hint(
          trm(
            model, "这篇笔记还没有标题。使用 # 标题建立结构。",
            "This note has no headings yet. Add one with # to build structure.",
          ),
          width,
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
          trm(model, "大纲 · ", "Outline · ") +
          outline.length().to_string() +
          trm(model, " 个标题", " headings"),
          role=Caption,
          width=(width - 128.0).max(80.0),
          height=18.0,
          align=TextStart,
        )
        .font(ui_font(11.0))
        .foreground(ui_muted()),
        @views.spacer(min_length=4.0, weight=1.0),
        @views.text(
          session.word_count.to_string() +
          trm(model, " 字 · 约 ", " words · ~") +
          session.reading_minutes.to_string() +
          trm(model, " 分钟", " min"),
          role=Caption,
          width=120.0,
          height=18.0,
          align=TextEnd,
        )
        .font(ui_font(10.0))
        .foreground(ui_faint()),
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
        .foreground(if selected { ui_accent() } else { ui_faint() }),
        @views.text(
          item.title,
          role=Body,
          width=(width - indent - 36.0).max(80.0),
          height=20.0,
          align=TextStart,
        )
        .font(ui_font(12.0))
        .foreground(if selected { ui_accent() } else { ui_text() }),
      ],
      spacing=4.0,
      align=Center,
    ).frame(width=(width - indent * 2.0).max(80.0), height=20.0)
    let base = @views.container(
      @views.padding_xy(content, horizontal=indent, vertical=2.0),
      width~,
      height=24.0,
      background=if selected {
        ui_accent_soft()
      } else if model.hover_key == key {
        ui_hover()
      } else {
        ui_surface()
      },
      corner_radius=4.0,
      padding=0.0,
    )
    rows.push(
      action_control(
        base,
        JumpToOffset(item.source_start),
        item.title,
        key~,
        selected=Some(selected),
        radius=4.0,
      ).on_hover(inside => RowHover(key, inside)),
    )
  }
  @views.scroll_view(
    @views.column(rows, spacing=2.0, justify=@style.Start),
    width~,
    height=(height - 28.0).max(120.0),
  )
}

///|
fn tag_row(
  tag : TagSummary,
  width : Double,
  hovered : Bool,
  language~ : @domain.Language = @domain.Zh,
) -> @core.View[Msg] {
  let base = @views.container(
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
        .foreground(ui_text()),
        @views.spacer(min_length=4.0, weight=1.0),
        @views.text(
          tag.count.to_string(),
          role=Caption,
          width=24.0,
          height=18.0,
          align=TextEnd,
        )
        .font(mono_font(10.0))
        .foreground(ui_faint()),
      ],
      spacing=4.0,
      align=Center,
    ).frame(width=(width - 4.0).max(80.0), height=20.0),
    width~,
    height=24.0,
    background=if hovered { ui_hover() } else { ui_surface() },
    corner_radius=4.0,
    padding=2.0,
  )
  action_control(
    base,
    SearchTag(tag.tag),
    tr(language, "标签 #", "Tag #") +
    tag.tag +
    tr(language, "，", ", ") +
    tag.count.to_string() +
    tr(language, " 个引用", " references"),
    key="tag:" + tag.tag,
    radius=4.0,
  ).on_hover(inside => RowHover("tag:" + tag.tag, inside))
}

///|
fn broken_status_label(
  status : @domain.LinkStatus,
  language~ : @domain.Language = @domain.Zh,
) -> String {
  match status {
    @domain.Missing => tr(language, "缺失", "missing")
    @domain.Ambiguous => tr(language, "歧义", "ambiguous")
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
  let base = @views.container(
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
    background=if hovered { ui_hover() } else { ui_transparent() },
    corner_radius=4.0,
    padding=3.0,
  )
  action_control(
    base,
    msg,
    label,
    key~,
    role=@core.SemanticsRole::Link,
    radius=4.0,
  ).on_hover(inside => RowHover(key, inside))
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
  language~ : @domain.Language = @domain.Zh,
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
      .foreground(ui_text()),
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
      .foreground(ui_faint()),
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
      .foreground(ui_muted()),
    ],
    spacing=2.0,
    justify=@style.Start,
  )
  let base = @views.container(
    @views.padding_xy(content, horizontal=8.0, vertical=5.0),
    width~,
    background=if hovered { ui_hover() } else { ui_surface_alt() },
    border=if hovered {
      Some(
        @core.BorderStyle::new(brush=@core.Brush::solid(ui_border()), width=1.0),
      )
    } else {
      None
    },
    corner_radius=6.0,
    padding=0.0,
  )
  action_control(
    base,
    OpenLocation(backlink.source, span_from),
    backlink.title + tr(language, "，来自 ", ", from ") + backlink.source,
    key="backlink:" + backlink.source,
    role=@core.SemanticsRole::Link,
    radius=6.0,
  ).on_hover(inside => RowHover("backlink:" + backlink.source, inside))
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
        section_label(trm(model, "链接与标签", "Links and Tags")),
        inspector_hint(
          trm(
            model, "打开文件后显示反向链接、出链、标签与断链。",
            "Open a file to see backlinks, outgoing links, tags and broken links.",
          ),
          width,
        ),
      ],
      spacing=8.0,
    )
  }
  let rows : Array[@core.View[Msg]] = [
    section_label(trm(model, "反向链接", "Backlinks")),
  ]
  let backlinks = model.index.backlinks(path)
  if backlinks.length() == 0 {
    rows.push(
      inspector_hint(
        trm(model, "暂无明确引用。", "No explicit references."),
        width,
      ),
    )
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
        language=model.settings.language,
      ),
    )
  }
  let outgoing = model.index.outgoing(path)
  if outgoing.length() > 0 {
    rows.push(@views.divider(axis=Horizontal, color=ui_border(), inset=0.0))
    rows.push(
      section_label(
        trm(model, "出链 · ", "Outgoing · ") + outgoing.length().to_string(),
      ),
    )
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
          ui_accent(),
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
        rows.push(@views.divider(axis=Horizontal, color=ui_border(), inset=0.0))
        rows.push(
          section_label(
            trm(model, "标签 · ", "Tags · ") +
            record.tags.length().to_string(),
          ),
        )
        for tag in record.tags {
          let key = "linktag:" + tag
          rows.push(
            link_row(
              "#" + tag,
              width,
              ui_accent(),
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
    rows.push(@views.divider(axis=Horizontal, color=ui_border(), inset=0.0))
    rows.push(
      section_label(
        trm(model, "需要修复 · ", "Needs fixing · ") +
        broken.length().to_string(),
      ),
    )
    for item in broken {
      let key = "broken:" + item.occurrence.target
      rows.push(
        link_row(
          broken_status_label(item.status, language=model.settings.language) +
          trm(model, "：", ": ") +
          item.occurrence.target,
          width,
          ui_danger(),
          model.hover_key == key,
          key,
          LinkAtOffsetClicked(path, item.occurrence.span_from),
        ),
      )
    }
  }
  rows.push(@views.divider(axis=Horizontal, color=ui_border(), inset=0.0))
  rows.push(section_label(trm(model, "文档操作", "Document actions")))
  rows.push(
    @views.text(
      path,
      role=Caption,
      width=(width - 4.0).max(80.0),
      height=18.0,
      align=TextStart,
    )
    .font(mono_font(10.0))
    .foreground(ui_faint()),
  )
  rows.push(
    @views.text_field(
      model.rename_target,
      on_input=value => RenameChanged(value),
      placeholder=trm(model, "notes/新名称.md", "notes/new-name.md"),
      width~,
      height=28.0,
    ).accessibility_label(
      trm(model, "重命名目标路径", "Rename target path"),
    ),
  )
  rows.push(
    @views.row(
      [
        @views.button(
          trm(model, "更新引用并重命名", "Update & Rename"),
          on_click=RenameApplyRequested,
          variant=Primary,
          width=128.0,
          height=28.0,
        ),
        @views.button(
          trm(model, "移到回收站", "Move to Trash"),
          on_click=TrashRequested,
          variant=Outline,
          width=104.0,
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
  language~ : @domain.Language = @domain.Zh,
) -> @core.View[Msg] {
  let name_width = (width - 82.0).max(80.0)
  @views.container(
    @views.row(
      [
        @views.column(
          [
            @views.row(
              [
                @views.container(
                  app_icon(path_icon(entry.path), 11.0, ui_faint(), entry.path),
                  width=18.0,
                  height=20.0,
                  background=ui_transparent(),
                  padding=0.0,
                ),
                @views.text(
                  entry.path,
                  role=Body,
                  width=(name_width - 20.0).max(60.0),
                  height=20.0,
                  align=TextStart,
                )
                .font(mono_font(11.0))
                .foreground(ui_text()),
              ],
              spacing=2.0,
              align=Center,
            ),
            @views.text(
              tr(language, "批次 ", "Batch ") + entry.stamp,
              role=Caption,
              width=name_width,
              height=16.0,
              align=TextStart,
            )
            .font(mono_font(9.5))
            .foreground(ui_faint()),
          ],
          spacing=1.0,
        ),
        @views.spacer(min_length=4.0, weight=1.0),
        @views.button(
          tr(language, "恢复", "Restore"),
          on_click=TrashRestoreRequested(entry.stamp, entry.path),
          variant=Outline,
          width=60.0,
          height=26.0,
        ),
      ],
      spacing=4.0,
      align=Center,
    ),
    width~,
    height=46.0,
    background=if hovered { ui_hover() } else { ui_surface() },
    border=Some(
      @core.BorderStyle::new(
        brush=@core.Brush::solid(ui_border_soft()),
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
/// The AI assistant page. It shares the right column with the outline and the
/// links: asking about the current workspace, then inserting the answer into
/// the note, reads as one continuous motion. The whole page scrolls, so the
/// model fields below stay reachable in a short split pane.
fn ai_panel(
  model : AppModel,
  width : Double,
  height : Double,
) -> @core.View[Msg] {
  let busy = model.ai.busy
  let answer = model.ai.answer
  let items : Array[@core.View[Msg]] = [
    @views.row(
      [
        section_label(trm(model, "AI 助手", "AI assistant")),
        @views.spacer(min_length=4.0, weight=1.0),
        if busy {
          label(trm(model, "思考中…", "Thinking…"), 10.5, ui_accent())
        } else {
          @views.empty()
        },
      ],
      spacing=4.0,
      align=Center,
    ),
    inspector_hint(
      trm(
        model, "回答会先从当前工作空间检索资料，并附上来源。",
        "Answers are grounded in this workspace, with sources attached.",
      ),
      width,
    ),
    @views.text_area(
      model.ai.question,
      on_input=question => AiQuestionChanged(question),
      placeholder=trm(
        model, "基于当前工作空间提问…", "Ask about this workspace…",
      ),
      lines=3,
      width~,
      line_height=20.0,
    ),
    @views.row(
      [
        @views.button(
          trm(model, "提问", "Ask"),
          on_click=AiAsk,
          variant=Primary,
          width=64.0,
          height=28.0,
        ),
        @views.button(
          trm(model, "取消", "Cancel"),
          on_click=AiCancel,
          variant=Outline,
          width=56.0,
          height=28.0,
        ),
      ],
      spacing=4.0,
      align=Center,
      justify=@style.Start,
    ),
    @views.row(
      [
        @views.button(
          trm(model, "插入笔记", "Insert"),
          on_click=AiInsertRequested,
          variant=Tonal,
          width=80.0,
          height=28.0,
        ),
        @views.button(
          trm(model, "替换选区", "Replace"),
          on_click=AiReplaceSelectionRequested,
          variant=Outline,
          width=80.0,
          height=28.0,
        ),
      ],
      spacing=4.0,
      align=Center,
      justify=@style.Start,
    ),
    @views.row(
      [
        @views.button(
          trm(model, "整理选区", "Organise"),
          on_click=AiOrganizeRequested,
          variant=Outline,
          width=86.0,
          height=28.0,
        ),
        @views.button(
          trm(model, "建议链接", "Suggest links"),
          on_click=AiSuggestLinksRequested,
          variant=Outline,
          width=86.0,
          height=28.0,
        ),
      ],
      spacing=4.0,
      align=Center,
      justify=@style.Start,
    ),
    @views.text(
      model.ai.status,
      role=Caption,
      width~,
      height=30.0,
      align=TextStart,
    )
    .font(ui_font(11.0))
    .foreground(if model.status_error { ui_danger() } else { ui_muted() }),
  ]
  if answer != "" {
    items.push(
      @views.text(answer, role=Body, width~, align=TextStart)
      .font(ui_font(13.0))
      .foreground(ui_text()),
    )
  }
  if model.ai.sources.length() > 0 {
    items.push(section_label(trm(model, "来源", "Sources")))
    for snippet in model.ai.sources {
      items.push(
        @views.text(
          snippet.id + "  " + snippet.path,
          role=Caption,
          width~,
          height=20.0,
          align=TextStart,
        )
        .font(mono_font(10.5))
        .foreground(ui_muted())
        .on_tap(OpenLocation(snippet.path, snippet.from)),
      )
    }
  }
  items.push(@views.divider(axis=Horizontal, color=ui_border(), inset=0.0))
  items.push(
    section_label(
      trm(model, "模型配置（仅本次会话）", "Model (this session)"),
    ),
  )
  items.push(
    inspector_hint(
      trm(
        model, "留空则使用内置离线演示回答；填写后走所选服务。",
        "Leave empty for the built-in offline answer; fill these to use a service.",
      ),
      width,
    ),
  )
  items.push(
    @views.text_field(
      model.provider.endpoint,
      on_input=value => ProviderEndpointChanged(value),
      placeholder="https://api.example.com/v1",
      width~,
      height=28.0,
    ),
  )
  items.push(
    @views.text_field(
      model.provider.model,
      on_input=value => ProviderModelChanged(value),
      placeholder=trm(model, "模型名称", "Model name"),
      width~,
      height=28.0,
    ),
  )
  items.push(
    @views.text_field(
      model.provider.api_key,
      on_input=value => ProviderKeyChanged(value),
      placeholder=trm(
        model, "API key（不写入工作空间）", "API key (never written to the workspace)",
      ),
      width~,
      height=28.0,
    ),
  )
  @views.scroll_view(
    @views.column(items, spacing=6.0, justify=@style.Start),
    width~,
    height~,
  )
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
          trm(model, "回收站 · ", "Trash · ") +
          entries.length().to_string() +
          trm(model, " 个文件", " files"),
        ),
        @views.spacer(min_length=4.0, weight=1.0),
        @views.button(
          if model.trash_confirm_empty {
            trm(model, "确认清空", "Confirm")
          } else {
            trm(model, "清空", "Empty")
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
        trm(
          model, "回收站为空。删除的文件会保留在 .mospace/trash，随时可以恢复。",
          "Trash is empty. Deleted files stay in .mospace/trash and can be restored.",
        ),
        width,
      ),
    )
  } else {
    rows.push(
      inspector_hint(
        trm(
          model, "恢复会放回原路径；同名文件存在时自动加 -1、-2 后缀。",
          "Restore returns a file to its original path; name clashes get -1, -2 suffixes.",
        ),
        width,
      ),
    )
    for entry in entries {
      rows.push(
        trash_entry_row(
          entry,
          width,
          model.hover_key == "trash:" + entry.stamp + ":" + entry.path,
          language=model.settings.language,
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
        section_label(trm(model, "工作空间标签", "Workspace tags")),
        @views.spacer(min_length=4.0, weight=1.0),
        @views.text(
          tags.length().to_string(),
          role=Caption,
          width=36.0,
          height=18.0,
          align=TextEnd,
        )
        .font(mono_font(10.0))
        .foreground(ui_faint()),
      ],
      spacing=4.0,
      align=Center,
    ),
  ]
  if tags.length() == 0 {
    rows.push(
      inspector_hint(
        trm(
          model, "还没有标签。在笔记 frontmatter 或正文写 #标签。",
          "No tags yet. Add #tag in a note's frontmatter or body.",
        ),
        width,
      ),
    )
  }
  for tag in tags {
    rows.push(
      tag_row(
        tag,
        width,
        model.hover_key == "tag:" + tag.tag,
        language=model.settings.language,
      ),
    )
  }
  @views.scroll_view(
    @views.column(rows, spacing=3.0, justify=@style.Start),
    width~,
    height~,
  )
}
