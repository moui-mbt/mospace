///|
/// How a reference was written at the source location.
#derive(Eq, Debug, ToJson)
pub(all) enum LinkKind {
  Wiki
  Markdown
  External
  Anchor
  CodeRange
}

///|
#derive(Eq, Debug, ToJson)
pub(all) enum LinkStatus {
  Resolved
  Ambiguous
  Missing
  External
  Invalid
}

///|
pub fn LinkStatus::label(self : LinkStatus) -> String {
  match self {
    Resolved => "resolved"
    Ambiguous => "ambiguous"
    Missing => "missing"
    External => "external"
    Invalid => "invalid"
  }
}

///|
/// One reference extracted from a source file. Offsets are UTF-16 code-unit
/// offsets into the document text, exactly like the editor session's ranges.
#derive(Eq, Debug, ToJson)
pub(all) struct LinkOccurrence {
  source : String
  kind : LinkKind
  target : String
  fragment : String
  label : String
  span_from : Int32
  span_to : Int32
  /// Destination-only range inside the link syntax, used by reference-update
  /// transactions. `-1` means the reference form is not safely editable
  /// (for example a reference-style link resolved through a definition).
  dest_from : Int32
  dest_to : Int32
}

///|
pub fn LinkOccurrence::new(
  source~ : String,
  kind~ : LinkKind,
  target~ : String,
  fragment~ : String,
  label~ : String,
  span_from~ : Int32,
  span_to~ : Int32,
  dest_from~ : Int32 = -1,
  dest_to~ : Int32 = -1,
) -> LinkOccurrence {
  {
    source,
    kind,
    target,
    fragment,
    label,
    span_from,
    span_to,
    dest_from,
    dest_to,
  }
}

///|
/// Whether a reference-update transaction can rewrite this occurrence without
/// reconstructing the whole link.
pub fn LinkOccurrence::is_editable(self : LinkOccurrence) -> Bool {
  self.dest_from >= 0 && self.dest_to >= self.dest_from
}

///|
fn find_forward(
  chars : Array[Char],
  pattern : String,
  start : Int32,
  limit : Int32,
) -> Int32 {
  let pat = pattern.to_array()
  if pat.length() == 0 {
    return start
  }
  let mut i = start
  while i + pat.length() <= limit {
    let mut matched = true
    for j in 0..<pat.length() {
      if chars[i + j] != pat[j] {
        matched = false
        break
      }
    }
    if matched {
      return i
    }
    i = i + 1
  }
  -1
}

///|
/// Locate the destination portion of an inline Markdown link or wiki link.
///
/// Returns `(from, to)` covering only the destination text, so a rename can
/// preserve the label, title and surrounding formatting. Reference-style links
/// return `(-1, -1)` because their destination lives in a definition elsewhere.
pub fn link_destination_range(
  source : String,
  span_from : Int32,
  span_to : Int32,
  kind : LinkKind,
) -> (Int32, Int32) {
  if span_from < 0 || span_to > source.length() || span_from >= span_to {
    return (-1, -1)
  }
  let chars = source.to_array()
  if kind == Wiki {
    let open = find_forward(chars, "[[", span_from, span_to)
    if open < 0 {
      return (-1, -1)
    }
    let mut end = -1
    let mut bar = -1
    let mut i = open + 2
    while i + 1 < span_to {
      if chars[i] == ']' && chars[i + 1] == ']' {
        end = i
        break
      }
      if chars[i] == '|' && bar < 0 {
        bar = i
      }
      i = i + 1
    }
    if end < 0 {
      return (-1, -1)
    }
    let dest_end = if bar >= 0 && bar < end { bar } else { end }
    (open + 2, dest_end)
  } else if kind == Markdown {
    let open = find_forward(chars, "](", span_from, span_to)
    if open < 0 {
      return (-1, -1)
    }
    let start = open + 2
    // Balanced parentheses, with backslash escapes.
    let mut depth = 1
    let mut i = start
    let mut end = -1
    while i < span_to {
      let ch = chars[i]
      if ch == '\\' {
        i = i + 2
        continue
      }
      if ch == '(' {
        depth = depth + 1
      } else if ch == ')' {
        depth = depth - 1
        if depth == 0 {
          end = i
          break
        }
      }
      i = i + 1
    }
    if end < 0 {
      return (-1, -1)
    }
    let mut dest_start = start
    let mut dest_end = end
    while dest_start < dest_end &&
          (chars[dest_start] == ' ' || chars[dest_start] == '\t') {
      dest_start = dest_start + 1
    }
    while dest_end > dest_start &&
          (chars[dest_end - 1] == ' ' || chars[dest_end - 1] == '\t') {
      dest_end = dest_end - 1
    }
    if dest_start < dest_end && chars[dest_start] == '<' {
      dest_start = dest_start + 1
      if dest_end > dest_start && chars[dest_end - 1] == '>' {
        dest_end = dest_end - 1
      }
    } else {
      // Cut an optional title at the first unescaped whitespace.
      let mut j = dest_start
      while j < dest_end {
        if chars[j] == '\\' {
          j = j + 2
          continue
        }
        if chars[j] == ' ' || chars[j] == '\t' {
          dest_end = j
          break
        }
        j = j + 1
      }
    }
    (dest_start, dest_end)
  } else {
    (-1, -1)
  }
}

///|
#derive(Eq, Debug, ToJson)
pub(all) struct ResolveResult {
  status : LinkStatus
  path : String
  fragment : String
  candidates : Array[String]
}

///|
pub fn ResolveResult::invalid() -> ResolveResult {
  { status: Invalid, path: "", fragment: "", candidates: [], }
}

///|
pub fn ResolveResult::external() -> ResolveResult {
  { status: External, path: "", fragment: "", candidates: [], }
}

///|
/// Resources visible to link resolution. `aliases` maps a frontmatter alias to
/// the resource paths declaring it.
pub(all) struct ResolveContext {
  resources : Array[String]
  aliases : Map[String, Array[String]]
}

///|
pub fn ResolveContext::new(
  resources : Array[String],
  aliases : Map[String, Array[String]],
) -> ResolveContext {
  { resources, aliases, }
}

///|
pub fn ResolveContext::empty() -> ResolveContext {
  { resources: [], aliases: Map([]), }
}

///|
fn has_uri_scheme(url : String) -> Bool {
  let chars = url.to_array()
  let mut index = 0
  while index < chars.length() {
    let ch = chars[index]
    if ch == ':' {
      if index == 1 &&
        chars[0] >= 'A' &&
        chars[0] <= 'Z' &&
        index + 1 < chars.length() &&
        (chars[index + 1] == '/' || chars[index + 1] == '\\') {
        // Windows drive path, not a scheme.
        return false
      }
      return index > 1
    }
    if !((ch >= 'a' && ch <= 'z') ||
      (ch >= 'A' && ch <= 'Z') ||
      (ch >= '0' && ch <= '9') ||
      ch == '+' ||
      ch == '-' ||
      ch == '.') {
      return false
    }
    index = index + 1
  }
  false
}

///|
/// Whether a reference points outside the workspace and must never be indexed
/// as a knowledge link.
pub fn is_external_url(url : String) -> Bool {
  url.has_prefix("//") ||
  url.has_prefix("mailto:") ||
  url.has_prefix("tel:") ||
  url.has_prefix("data:") ||
  has_uri_scheme(url)
}

///|
/// Split a destination at the first `#`. The path part keeps its original
/// escapes; callers decode before resolving.
pub fn split_fragment(url : String) -> (String, String) {
  let chars = url.to_array()
  let mut index = -1
  for i, ch in chars {
    if ch == '#' {
      index = i
      break
    }
  }
  if index < 0 {
    (url, "")
  } else {
    (String::from_array(chars[:index]), String::from_array(chars[index + 1:]))
  }
}

///|
/// Parse the inside of a `[[...]]` link. `[[target#heading|label]]`.
pub fn parse_wikilink_body(body : String) -> (String, String, String) {
  let trimmed = body.trim()
  let (before_label, label) = {
    let chars = trimmed.to_array()
    let mut bar = -1
    for i, ch in chars {
      if ch == '|' {
        bar = i
        break
      }
    }
    if bar < 0 {
      (trimmed.to_owned(), "")
    } else {
      (
        String::from_array(chars[:bar]).trim().to_owned(),
        String::from_array(chars[bar + 1:]).trim().to_owned(),
      )
    }
  }
  let (target, fragment) = split_fragment(before_label.to_string())
  (target.trim().to_owned(), fragment.trim().to_owned(), label)
}

///|
/// Render a stable canonical wiki link. The alias is omitted when it equals the
/// target; the fragment is appended when present.
pub fn format_wikilink(
  target : String,
  fragment~ : String = "",
  label~ : String = "",
) -> String {
  let mut out = "[[" + target
  if fragment != "" {
    out = out + "#" + fragment
  }
  let display = if label == "" { target } else { label }
  if display != target {
    out = out + "|" + display
  }
  out + "]]"
}

///|
/// Render a relative Markdown link. Spaces and reserved characters in the
/// destination are percent-encoded; the label stays as written.
pub fn format_markdown_link(label : String, destination : String) -> String {
  "[" + label + "](" + percent_encode_path(destination) + ")"
}

///|
/// 1-based line number of a UTF-16 offset. Used to display source positions
/// without depending on the parser.
pub fn line_at_offset(text : String, offset : Int32) -> Int32 {
  let chars = text.to_array()
  let limit = offset.max(0).min(chars.length())
  let mut line = 1
  for i in 0..<limit {
    if chars[i] == '\n' {
      line = line + 1
    }
  }
  line
}

///|
fn char_is_ascii_alnum(ch : Char) -> Bool {
  (ch >= 'a' && ch <= 'z') ||
  (ch >= 'A' && ch <= 'Z') ||
  (ch >= '0' && ch <= '9')
}

///|
fn char_is_separator(ch : Char) -> Bool {
  ch == ' ' || ch == '\t' || ch == '\n' || ch == '\r' || ch == '\u{3000}'
}

///|
/// Normalize a heading to an anchor slug.
///
/// This is MoSpace's own frozen rule. It is close to common Markdown editors
/// but is not claimed to be byte-compatible with Obsidian or GitHub in every
/// edge case. ASCII letters are lowercased, letters/digits/`-`/`_` survive,
/// runs of separators collapse to `-`, and a non-empty result is required.
pub fn heading_slug(text : String) -> String {
  let out = StringBuilder()
  let mut pending_separator = false
  let mut has_content = false
  for ch in text {
    if char_is_separator(ch) {
      pending_separator = has_content
    } else if char_is_ascii_alnum(ch) {
      if pending_separator && has_content {
        out.write_char('-')
      }
      pending_separator = false
      has_content = true
      if ch >= 'A' && ch <= 'Z' {
        out.write_char((ch.to_int() + 32).unsafe_to_char())
      } else {
        out.write_char(ch)
      }
    } else if ch == '-' || ch == '_' {
      if pending_separator && has_content {
        out.write_char('-')
      }
      pending_separator = false
      has_content = true
      out.write_char(ch)
    } else if ch.to_int() >= 0x80 {
      if pending_separator && has_content {
        out.write_char('-')
      }
      pending_separator = false
      has_content = true
      out.write_char(ch)
    } else {
      pending_separator = has_content
    }
  }
  let slug = out.to_string()
  if slug == "" {
    "section"
  } else {
    slug
  }
}

///|
/// Assign unique slugs to a document's headings. The second occurrence of a
/// slug gets `-1`, the third `-2`, and so on.
pub fn heading_slugs(headings : Array[String]) -> Array[String] {
  let counts : Map[String, Int32] = Map([])
  let result : Array[String] = []
  for heading in headings {
    let base = heading_slug(heading)
    let count = counts.get(base).unwrap_or(0)
    counts[base] = count + 1
    if count == 0 {
      result.push(base)
    } else {
      result.push(base + "-" + count.to_string())
    }
  }
  result
}

///|
/// Whether a fragment names one of the given heading slugs. A missing
/// fragment always matches the document itself.
pub fn fragment_matches(slugs : Array[String], fragment : String) -> Bool {
  if fragment == "" {
    return true
  }
  for slug in slugs {
    if slug == fragment {
      return true
    }
  }
  false
}

///|
fn candidate_exists(resources : Array[String], path : String) -> Bool {
  for resource in resources {
    if resource == path {
      return true
    }
  }
  false
}

///|
fn add_candidate(candidates : Array[String], path : String) -> Unit {
  for existing in candidates {
    if existing == path {
      return
    }
  }
  candidates.push(path)
}

///|
/// Resolve a link target against a resource list.
///
/// `source` is the workspace path of the containing file, `target` is the
/// destination as written (without fragment), and `fragment` is the heading or
/// line-range part. Wiki targets with a directory are root-relative; bare wiki
/// names match unique file stems. Markdown destinations are relative to the
/// source directory. Duplicate matches are reported as ambiguous, never
/// silently bound to the first candidate.
pub fn resolve_link(
  source : String,
  kind : LinkKind,
  target : String,
  fragment : String,
  ctx : ResolveContext,
) -> ResolveResult {
  let raw = target.trim().to_owned()
  if raw == "" {
    if fragment != "" {
      return { status: Resolved, path: source, fragment, candidates: [], }
    }
    return ResolveResult::invalid()
  }
  if is_external_url(raw) {
    return ResolveResult::external()
  }
  if kind == Anchor {
    return { status: Resolved, path: source, fragment, candidates: [], }
  }
  let decoded = percent_decode(raw)
  let candidates : Array[String] = []
  match kind {
    Wiki => {
      let stripped = if decoded.has_prefix("/") {
        decoded[1:].to_owned()
      } else {
        decoded
      }
      let normalized = normalize_rel(stripped) catch {
        _ => return ResolveResult::invalid()
      }
      if normalized == "" {
        return ResolveResult::invalid()
      }
      let has_dir = normalized.contains("/")
      let has_ext = (file_extension(normalized) catch { _ => "" }) != ""
      if has_dir || has_ext {
        add_candidate(candidates, normalized)
        if !has_ext {
          add_candidate(candidates, normalized + ".md")
        }
        let found : Array[String] = []
        for candidate in candidates {
          if candidate_exists(ctx.resources, candidate) {
            found.push(candidate)
          }
        }
        if found.length() == 1 {
          return {
            status: Resolved,
            path: found[0],
            fragment,
            candidates: found,
          }
        } else if found.length() > 1 {
          return { status: Ambiguous, path: "", fragment, candidates: found, }
        }
        // A root-relative path that does not exist can still be a bare name
        // under a different folder. Fall through to stem matching only when
        // the target had no directory component.
        if has_dir {
          return { status: Missing, path: normalized, fragment, candidates, }
        }
      }
      let alias_paths = ctx.aliases.get(normalized)
      if alias_paths is Some(paths) {
        for path in paths {
          add_candidate(candidates, path)
        }
        if candidates.length() == 1 {
          return {
            status: Resolved,
            path: candidates[0],
            fragment,
            candidates,
          }
        } else if candidates.length() > 1 {
          return { status: Ambiguous, path: "", fragment, candidates, }
        }
      }
      let stem_matches : Array[String] = []
      for resource in ctx.resources {
        if is_textual(classify_path(resource)) {
          let stem = file_stem(resource) catch { _ => "" }
          if stem == normalized {
            add_candidate(stem_matches, resource)
          }
        }
      }
      if stem_matches.length() == 0 {
        let lowered = normalized.to_lower()
        for resource in ctx.resources {
          if is_textual(classify_path(resource)) {
            let stem = (file_stem(resource) catch { _ => "" }).to_lower()
            if stem == lowered {
              add_candidate(stem_matches, resource)
            }
          }
        }
      }
      if stem_matches.length() == 1 {
        {
          status: Resolved,
          path: stem_matches[0],
          fragment,
          candidates: stem_matches,
        }
      } else if stem_matches.length() > 1 {
        { status: Ambiguous, path: "", fragment, candidates: stem_matches, }
      } else {
        { status: Missing, path: normalized, fragment, candidates: [], }
      }
    }
    Markdown | CodeRange => {
      let source_dir = parent_rel(source) catch { _ => "" }
      let normalized = if decoded.has_prefix("/") {
        normalize_rel(decoded[1:].to_owned()) catch {
          _ => return ResolveResult::invalid()
        }
      } else {
        join_rel(source_dir, decoded) catch {
          _ => return ResolveResult::invalid()
        }
      }
      add_candidate(candidates, normalized)
      if (file_extension(normalized) catch { _ => "" }) == "" {
        add_candidate(candidates, normalized + ".md")
      }
      let found : Array[String] = []
      for candidate in candidates {
        if candidate_exists(ctx.resources, candidate) {
          found.push(candidate)
        }
      }
      if found.length() == 1 {
        { status: Resolved, path: found[0], fragment, candidates: found, }
      } else if found.length() > 1 {
        { status: Ambiguous, path: "", fragment, candidates: found, }
      } else {
        { status: Missing, path: normalized, fragment, candidates, }
      }
    }
    External => ResolveResult::external()
    Anchor => { status: Resolved, path: source, fragment, candidates: [], }
  }
}

///|
/// Resolve a reference occurrence with the standard context.
pub fn resolve_occurrence(
  occurrence : LinkOccurrence,
  ctx : ResolveContext,
) -> ResolveResult {
  resolve_link(
    occurrence.source,
    occurrence.kind,
    occurrence.target,
    occurrence.fragment,
    ctx,
  )
}
