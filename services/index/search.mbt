///|
/// Parsed search input. Free text is combined with a small, explicit set of
/// filters; unsupported operators remain part of the text rather than silently
/// changing semantics.
#derive(Eq, Debug, ToJson)
pub(all) struct SearchQuery {
  text : String
  path_filter : String
  type_filter : String
  tags : Array[String]
}

///|
fn tokenize_query(raw : String) -> Array[String] {
  let parts : Array[String] = []
  let current = StringBuilder()
  let mut quoted = false
  for ch in raw {
    if ch == '"' {
      quoted = !quoted
    } else if (ch == ' ' || ch == '\t') && !quoted {
      if current.to_string() != "" {
        parts.push(current.to_string())
        current.reset()
      }
    } else {
      current.write_char(ch)
    }
  }
  if current.to_string() != "" {
    parts.push(current.to_string())
  }
  parts
}

///|
pub fn parse_search_query(raw : String) -> SearchQuery {
  let text_parts : Array[String] = []
  let mut path_filter = ""
  let mut type_filter = ""
  let tags : Array[String] = []
  for token in tokenize_query(raw) {
    if token.has_prefix("path:") {
      path_filter = token[5:].to_owned()
    } else if token.has_prefix("type:") {
      type_filter = token[5:].to_owned().to_lower()
    } else if token.has_prefix("tag:") {
      tags.push(token[4:].to_owned())
    } else {
      text_parts.push(token)
    }
  }
  { text: text_parts.join(" "), path_filter, type_filter, tags, }
}

///|
/// Explicit lexicographic comparison over UTF-16 code units. The core
/// `String::compare` ordering is not used here because result ordering is part
/// of the search contract and must stay independent of library changes.
fn compare_path(a : String, b : String) -> Int32 {
  let ac = a.to_array()
  let bc = b.to_array()
  let limit = ac.length().min(bc.length())
  for i in 0..<limit {
    if ac[i] < bc[i] {
      return -1
    }
    if ac[i] > bc[i] {
      return 1
    }
  }
  if ac.length() < bc.length() {
    -1
  } else if ac.length() > bc.length() {
    1
  } else {
    0
  }
}

///|
#derive(Eq, Debug, ToJson)
pub(all) struct SearchHit {
  path : String
  title : String
  snippet : String
  line : Int32
  offset : Int32
  score : Int32
  revision : @domain.Revision
}

///|
fn matches_type(record : DocumentRecord, filter : String) -> Bool {
  if filter == "" {
    return true
  }
  if filter == "note" {
    return @domain.classify_path(record.path) is @domain.Markdown
  }
  if filter == "code" {
    return @domain.classify_path(record.path) is @domain.Code
  }
  if filter == "image" {
    return @domain.classify_path(record.path) is @domain.Image
  }
  let ext = @domain.file_extension_lower(record.path) catch { _ => "" }
  let normalized = if filter.has_prefix(".") {
    filter[1:].to_owned()
  } else {
    filter
  }
  ext == normalized
}

///|
fn matches_tags(record : DocumentRecord, tags : Array[String]) -> Bool {
  for tag in tags {
    let mut found = false
    for record_tag in record.tags {
      if record_tag.to_lower() == tag.to_lower() {
        found = true
      }
    }
    if !found {
      return false
    }
  }
  true
}

///|
fn snippet_at(text : String, offset : Int32, query_len : Int32) -> String {
  let chars = text.to_array()
  let start = (offset - 50).max(0)
  let end = (offset + query_len + 90).min(chars.length())
  let out = StringBuilder()
  if start > 0 {
    out.write_char('…')
  }
  for i in start..<end {
    let ch = chars[i]
    if ch == '\n' || ch == '\r' || ch == '\t' {
      out.write_char(' ')
    } else {
      out.write_char(ch)
    }
  }
  if end < chars.length() {
    out.write_char('…')
  }
  out.to_string()
}

///|
/// Full-text search over saved and draft snapshots.
///
/// Matching is a literal, case-insensitive substring search. This is
/// deliberate for the MVP: it gives predictable Chinese search without a
/// tokenizer, and it can later be replaced by an FTS backend behind the same
/// result type.
pub fn search(
  index : SearchIndex,
  raw : String,
  limit : Int32,
) -> Array[SearchHit] {
  let query = parse_search_query(raw)
  if query.text == "" &&
    query.path_filter == "" &&
    query.type_filter == "" &&
    query.tags.length() == 0 {
    return []
  }
  let needle = query.text.to_lower()
  let hits : Array[SearchHit] = []
  for record in index.documents() {
    if query.path_filter != "" &&
      !record.path.to_lower().contains(query.path_filter.to_lower()) {
      continue
    }
    if !matches_type(record, query.type_filter) {
      continue
    }
    if !matches_tags(record, query.tags) {
      continue
    }
    let title_lower = record.title.to_lower()
    let path_lower = record.path.to_lower()
    let text_lower = record.text.to_lower()
    let mut score = 0
    let mut first_offset = -1
    let mut line = 1
    if needle != "" {
      let in_title = title_lower.find(needle)
      let in_path = path_lower.find(needle)
      let in_text = text_lower.find(needle)
      match in_title {
        Some(_) => score = score + 100
        None => ()
      }
      match in_path {
        Some(_) => score = score + 40
        None => ()
      }
      match in_text {
        Some(offset) => {
          score = score + 10
          first_offset = offset
          line = @domain.line_at_offset(record.text, offset)
        }
        None => ()
      }
      if score == 0 {
        continue
      }
    } else {
      score = 1
    }
    let snippet = if first_offset >= 0 {
      snippet_at(record.text, first_offset, needle.length())
    } else {
      record.text[:120].to_owned()
    }
    hits.push({
      path: record.path,
      title: record.title,
      snippet,
      line,
      offset: first_offset.max(0),
      score,
      revision: record.revision,
    })
  }
  hits.sort_by((a, b) => {
    if a.score != b.score {
      b.score.compare(a.score)
    } else {
      compare_path(a.path, b.path)
    }
  })
  if hits.length() > limit {
    hits[:limit].to_owned()
  } else {
    hits
  }
}

///|
fn fuzzy_score(query : String, path : String) -> Int32? {
  if query == "" {
    return Some(0)
  }
  let q = query.to_lower()
  let target = path.to_lower()
  let q_chars = q.to_array()
  let t_chars = target.to_array()
  let mut qi = 0
  let mut ti = 0
  let mut score = 0
  let mut last_match = -2
  while qi < q_chars.length() && ti < t_chars.length() {
    if q_chars[qi] == t_chars[ti] {
      score = score + 2
      if ti == last_match + 1 {
        score = score + 3
      }
      // Prefer matches near the end (the file name) and near a separator.
      if ti == 0 ||
        t_chars[ti - 1] == '/' ||
        t_chars[ti - 1] == '_' ||
        t_chars[ti - 1] == '-' {
        score = score + 2
      }
      last_match = ti
      qi = qi + 1
    }
    ti = ti + 1
  }
  if qi < q_chars.length() {
    None
  } else {
    // Prefer a match in the file name, then the exact prefix of the name.
    let name = (@domain.file_name(path) catch { _ => path }).to_lower()
    if name == q {
      score = score + 40
    } else if name.has_prefix(q) {
      score = score + 20
    } else if name.contains(q) {
      score = score + 10
    }
    Some(score)
  }
}

///|
/// Quick-open ranking by path. Recently opened paths receive a small boost, so
/// returning to a file does not require typing more of its name.
pub fn quick_open(
  index : SearchIndex,
  query : String,
  recent : Array[String],
  limit : Int32,
) -> Array[SearchHit] {
  let hits : Array[SearchHit] = []
  for record in index.documents() {
    match fuzzy_score(query, record.path) {
      Some(base) => {
        let mut score = base
        for i, path in recent {
          if path == record.path {
            score = score + (20 - i).max(0)
          }
        }
        hits.push({
          path: record.path,
          title: record.title,
          snippet: "",
          line: 0,
          offset: 0,
          score,
          revision: record.revision,
        })
      }
      None => ()
    }
  }
  hits.sort_by((a, b) => {
    if a.score != b.score {
      b.score.compare(a.score)
    } else {
      compare_path(a.path, b.path)
    }
  })
  if hits.length() > limit {
    hits[:limit].to_owned()
  } else {
    hits
  }
}

///|
fn line_number_at(text : String, offset : Int32) -> Int32 {
  let chars = text.to_array()
  let mut line = 1
  let mut index = 0
  let limit = offset.max(0).min(chars.length())
  while index < limit {
    if chars[index] == '\n' {
      line = line + 1
    }
    index = index + 1
  }
  line
}

///|
fn heading_marker(level : Int32) -> String {
  let out = StringBuilder()
  let mut index = 0
  while index < level {
    out.write_char('#')
    index = index + 1
  }
  out.to_string()
}

///|
/// Symbol search over note headings, for the `@` quick-open scope. Each hit
/// carries the heading's source offset and line, so accepting a symbol opens
/// the document with the heading under the caret instead of at the top of the
/// file. A note contributes every heading; the document path still takes part
/// in the score, so typing a note name narrows the list the same way quick-open
/// does.
pub fn quick_symbols(
  index : SearchIndex,
  query : String,
  limit : Int32,
) -> Array[SearchHit] {
  let hits : Array[SearchHit] = []
  for record in index.documents() {
    let path_score = fuzzy_score(query, record.path)
    for heading in record.headings {
      let title_score = fuzzy_score(query, heading.text)
      let score = match (path_score, title_score) {
        (Some(path), Some(title)) => Some(path + title + 12)
        (Some(path), None) => Some(path)
        (None, Some(title)) => Some(title + 4)
        (None, None) => None
      }
      match score {
        Some(value) =>
          hits.push({
            path: record.path,
            title: heading.text,
            snippet: heading_marker(heading.level),
            line: line_number_at(record.text, heading.from),
            offset: heading.from,
            score: value,
            revision: record.revision,
          })
        None => ()
      }
    }
  }
  hits.sort_by((a, b) => {
    if a.score != b.score {
      b.score.compare(a.score)
    } else if a.path != b.path {
      compare_path(a.path, b.path)
    } else {
      a.offset.compare(b.offset)
    }
  })
  if hits.length() > limit {
    hits[:limit].to_owned()
  } else {
    hits
  }
}
