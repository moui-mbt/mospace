///|
/// A heading with its stable anchor slug and source span.
#derive(Eq, Debug, ToJson)
pub(all) struct HeadingRecord {
  level : Int32
  text : String
  slug : String
  from : Int32
  to : Int32
}

///|
/// Everything the index needs from one Markdown document. `text` is the exact
/// snapshot the record was parsed from; links carry spans into that snapshot.
#derive(Eq, Debug, ToJson)
pub(all) struct DocumentRecord {
  path : String
  revision : @domain.Revision
  title : String
  text : String
  headings : Array[HeadingRecord]
  tags : Array[String]
  aliases : Array[String]
  links : Array[@domain.LinkOccurrence]
}

///|
priv struct Extractor {
  path : String
  source : String
  definitions : Map[String, String]
  headings : Array[(Int32, String, Int32, Int32)]
  links : Array[@domain.LinkOccurrence]
}

///|
fn inline_text(inlines : Array[@markdown.Inline]) -> String {
  let out = StringBuilder()
  for inline in inlines {
    match inline {
      Text(content~, ..) => out.write_string(content)
      SoftBreak(..) => out.write_char(' ')
      HardBreak(..) => out.write_char(' ')
      Emphasis(children~, ..) => out.write_string(inline_text(children))
      Strong(children~, ..) => out.write_string(inline_text(children))
      Strikethrough(children~, ..) => out.write_string(inline_text(children))
      Code(content~, ..) => out.write_string(content)
      Directive(label~, ..) => out.write_string(label)
      WikiLink(target~, label~, ..) =>
        out.write_string(if label == "" { target } else { label })
      Link(children~, ..) => out.write_string(inline_text(children))
      RefLink(children~, ..) => out.write_string(inline_text(children))
      Autolink(url~, ..) => out.write_string(url)
      Image(alt~, ..) => out.write_string(alt)
      RefImage(alt~, ..) => out.write_string(alt)
      HtmlInline(html~, ..) => out.write_string(html)
      FootnoteReference(label~, ..) => out.write_string("[" + label + "]")
    }
  }
  out.to_string()
}

///|
fn Extractor::push_link(
  self : Extractor,
  kind : @domain.LinkKind,
  target : String,
  fragment : String,
  label : String,
  span : @markdown.Span,
) -> Unit {
  let (dest_from, dest_to) = @domain.link_destination_range(
    self.source,
    span.from,
    span.to,
    kind,
  )
  self.links.push(
    @domain.LinkOccurrence::new(
      source=self.path,
      kind~,
      target~,
      fragment~,
      label~,
      span_from=span.from,
      span_to=span.to,
      dest_from~,
      dest_to~,
    ),
  )
}

///|
fn Extractor::collect_link_url(
  self : Extractor,
  url : String,
  label : String,
  span : @markdown.Span,
) -> Unit {
  if url.has_prefix("#") {
    let fragment = url[1:].to_owned()
    self.push_link(@domain.LinkKind::Anchor, "", fragment, label, span)
  } else if @domain.is_external_url(url) {
    self.push_link(@domain.LinkKind::External, url, "", label, span)
  } else {
    let (path, fragment) = @domain.split_fragment(url)
    self.push_link(@domain.LinkKind::Markdown, path, fragment, label, span)
  }
}

///|
fn Extractor::collect_inlines(
  self : Extractor,
  inlines : Array[@markdown.Inline],
) -> Unit {
  for inline in inlines {
    match inline {
      Emphasis(children~, ..)
      | Strong(children~, ..)
      | Strikethrough(children~, ..) => self.collect_inlines(children)
      WikiLink(target~, label~, fragment~, span~) =>
        self.push_link(@domain.LinkKind::Wiki, target, fragment, label, span)
      Link(children~, url~, span~, ..) =>
        self.collect_link_url(url, inline_text(children), span)
      RefLink(children~, label~, span~, ..) =>
        match self.definitions.get(label) {
          Some(url) => self.collect_link_url(url, inline_text(children), span)
          None => ()
        }
      Image(alt~, url~, span~, ..) => self.collect_link_url(url, alt, span)
      RefImage(alt~, label~, span~, ..) =>
        match self.definitions.get(label) {
          Some(url) => self.collect_link_url(url, alt, span)
          None => ()
        }
      Text(..)
      | SoftBreak(..)
      | HardBreak(..)
      | Code(..)
      | Directive(..)
      | Autolink(..)
      | HtmlInline(..)
      | FootnoteReference(..) => ()
    }
  }
}

///|
fn Extractor::collect_blocks(
  self : Extractor,
  blocks : Array[@markdown.Block],
) -> Unit {
  for block in blocks {
    match block {
      @markdown.Block::Heading(level~, children~, span~, ..) => {
        self.headings.push((level, inline_text(children), span.from, span.to))
        self.collect_inlines(children)
      }
      Paragraph(children~, ..) => self.collect_inlines(children)
      Blockquote(children~, ..) => self.collect_blocks(children)
      Alert(children~, ..) => self.collect_blocks(children)
      BulletList(items~, ..) | OrderedList(items~, ..) =>
        for item in items {
          self.collect_blocks(item.children)
        }
      Table(header~, rows~, ..) => {
        for cell in header {
          self.collect_inlines(cell.children)
        }
        for row in rows {
          for cell in row {
            self.collect_inlines(cell.children)
          }
        }
      }
      FootnoteDefinition(children~, ..) => self.collect_blocks(children)
      Directive(children~, ..) => self.collect_blocks(children)
      Attributed(block~, ..) => self.collect_blocks([block])
      DefinitionList(items~, ..) =>
        for item in items {
          self.collect_inlines(item.term)
          for definition in item.definitions {
            self.collect_inlines(definition)
          }
        }
      ThematicBreak(..)
      | FencedCode(..)
      | MathBlock(..)
      | IndentedCode(..)
      | HtmlBlock(..)
      | BlankLines(..) => ()
    }
  }
}

///|
fn unquote(value : String) -> String {
  let trimmed = value.trim().to_owned()
  let chars = trimmed.to_array()
  if chars.length() >= 2 {
    let first = chars[0]
    let last = chars[chars.length() - 1]
    if (first == '"' && last == '"') || (first == '\'' && last == '\'') {
      return String::from_array(chars[1:chars.length() - 1])
    }
  }
  trimmed
}

///|
/// Split a frontmatter list value such as `[a, b]` or `a, b`.
fn split_list_value(value : String) -> Array[String] {
  let mut text = value.trim().to_owned()
  let chars = text.to_array()
  if chars.length() >= 2 && chars[0] == '[' && chars[chars.length() - 1] == ']' {
    text = String::from_array(chars[1:chars.length() - 1])
  }
  let result : Array[String] = []
  let current = StringBuilder()
  for ch in text {
    if ch == ',' {
      let item = unquote(current.to_string())
      if item != "" {
        result.push(item)
      }
      current.reset()
    } else {
      current.write_char(ch)
    }
  }
  let item = unquote(current.to_string())
  if item != "" {
    result.push(item)
  }
  result
}

///|
fn frontmatter_entry(
  entries : Array[(String, String)],
  key : String,
) -> String? {
  for entry in entries {
    if entry.0.to_lower() == key {
      return Some(entry.1)
    }
  }
  None
}

///|
fn tag_punctuation(ch : Char) -> Bool {
  ch == '。' ||
  ch == '，' ||
  ch == '、' ||
  ch == '；' ||
  ch == '：' ||
  ch == '！' ||
  ch == '？' ||
  ch == '（' ||
  ch == '）' ||
  ch == '【' ||
  ch == '】' ||
  ch == '「' ||
  ch == '」' ||
  ch == '『' ||
  ch == '』' ||
  ch == '《' ||
  ch == '》' ||
  ch == '〈' ||
  ch == '〉' ||
  ch == '…' ||
  ch == '—' ||
  ch == '·' ||
  ch == '～'
}

///|
fn tag_char(ch : Char) -> Bool {
  (ch >= 'a' && ch <= 'z') ||
  (ch >= 'A' && ch <= 'Z') ||
  (ch >= '0' && ch <= '9') ||
  ch == '_' ||
  ch == '-' ||
  ch == '/' ||
  (ch.to_int() >= 0x80 && !tag_punctuation(ch))
}

///|
fn tag_start_boundary(ch : Char) -> Bool {
  ch == ' ' ||
  ch == '\t' ||
  ch == '(' ||
  ch == '[' ||
  ch == '{' ||
  ch == '<' ||
  ch == ',' ||
  ch == ';' ||
  ch == ':' ||
  ch == '>' ||
  ch == '，' ||
  ch == '；' ||
  ch == '：' ||
  ch == '。'
}

///|
fn all_digits(text : String) -> Bool {
  if text == "" {
    return false
  }
  for ch in text {
    if ch < '0' || ch > '9' {
      return false
    }
  }
  true
}

///|
/// Extract inline `#tag` occurrences while ignoring headings, fenced code,
/// inline code and URL fragments. Tags are returned without the leading `#`.
fn inline_tags(text : String) -> Array[String] {
  let tags : Array[String] = []
  let mut in_fence = false
  for line in text.split("\n") {
    let trimmed = line.trim_start()
    if trimmed.has_prefix("```") || trimmed.has_prefix("~~~") {
      in_fence = !in_fence
      continue
    }
    if in_fence {
      continue
    }
    let chars = line.to_array()
    let mut i = 0
    let mut in_code = false
    while i < chars.length() {
      let ch = chars[i]
      if ch == '`' {
        while i < chars.length() && chars[i] == '`' {
          i = i + 1
        }
        in_code = !in_code
        continue
      }
      if ch == '#' && !in_code {
        let boundary = i == 0 || tag_start_boundary(chars[i - 1])
        if boundary {
          let mut end = i + 1
          while end < chars.length() && tag_char(chars[end]) {
            end = end + 1
          }
          if end > i + 1 {
            let tag = String::from_array(chars[i + 1:end])
            if !all_digits(tag) {
              tags.push(tag)
            }
            i = end
            continue
          }
        }
      }
      i = i + 1
    }
  }
  tags
}

///|
fn merge_tag(tags : Array[String], tag : String) -> Unit {
  let key = tag.to_lower()
  if !tags.any(existing => existing.to_lower() == key) {
    tags.push(tag)
  }
}

///|
/// Parse one Markdown document into a searchable, linkable record.
///
/// The parser is invoked with `wikilinks=true`; the editor's display adapter
/// is deliberately not used, because it downgrades wiki links and drops the
/// fragment identity the knowledge index needs.
pub fn extract_markdown(
  path : String,
  text : String,
  revision : @domain.Revision,
) -> DocumentRecord {
  let parsed = @markdown.parse(text, wikilinks=true)
  let definitions : Map[String, String] = Map([])
  for definition in parsed.definitions {
    definitions[definition.label] = definition.url
  }
  let extractor : Extractor = {
    path,
    source: text,
    definitions,
    headings: [],
    links: [],
  }
  extractor.collect_blocks(parsed.document.children)
  let heading_texts : Array[String] = []
  for heading in extractor.headings {
    heading_texts.push(heading.1)
  }
  let slugs = @domain.heading_slugs(heading_texts)
  let headings : Array[HeadingRecord] = []
  for i, heading in extractor.headings {
    headings.push({
      level: heading.0,
      text: heading.1,
      slug: slugs[i],
      from: heading.2,
      to: heading.3,
    })
  }
  let mut title = @domain.file_stem(path) catch { _ => path }
  let mut tags : Array[String] = []
  let mut aliases : Array[String] = []
  match parsed.document.frontmatter {
    Some(frontmatter) => {
      match frontmatter_entry(frontmatter.entries, "title") {
        Some(value) => {
          let parsed_title = unquote(value)
          if parsed_title != "" {
            title = parsed_title
          }
        }
        None => ()
      }
      match frontmatter_entry(frontmatter.entries, "tags") {
        Some(value) => tags = split_list_value(value)
        None => ()
      }
      match frontmatter_entry(frontmatter.entries, "aliases") {
        Some(value) => aliases = split_list_value(value)
        None => ()
      }
    }
    None => ()
  }
  if title == (@domain.file_stem(path) catch { _ => path }) {
    for heading in headings {
      if heading.level == 1 {
        title = heading.text
        break
      }
    }
  }
  for tag in inline_tags(text) {
    merge_tag(tags, tag)
  }
  {
    path,
    revision,
    title,
    text,
    headings,
    tags,
    aliases,
    links: extractor.links,
  }
}
