///|
/// A backlink groups all references from one source document and exposes the
/// resolved context. Ambiguous and missing links are reported separately by
/// the resolver and are not listed as established backlinks.
#derive(Eq, Debug, ToJson)
pub(all) struct Backlink {
  source : String
  title : String
  occurrences : Array[@domain.LinkOccurrence]
}

///|
/// The workspace knowledge index.
///
/// `base` holds saved documents; `drafts` overlays in-memory editor text so
/// backlinks and search reflect unsaved edits without invalidating the saved
/// snapshot. Query results carry the revision they were computed from.
#derive(Debug)
pub(all) struct SearchIndex {
  base : Map[String, DocumentRecord]
  drafts : Map[String, DocumentRecord]
}

///|
pub fn SearchIndex::new() -> SearchIndex {
  { base: Map([]), drafts: Map([]), }
}

///|
pub fn SearchIndex::upsert(self : SearchIndex, record : DocumentRecord) -> Unit {
  self.base[record.path] = record
  ignore(self.drafts.remove(record.path))
}

///|
pub fn SearchIndex::remove(self : SearchIndex, path : String) -> Unit {
  self.base.remove(path)
  self.drafts.remove(path)
}

///|
pub fn SearchIndex::set_draft(
  self : SearchIndex,
  record : DocumentRecord,
) -> Unit {
  self.drafts[record.path] = record
}

///|
pub fn SearchIndex::clear_draft(self : SearchIndex, path : String) -> Unit {
  self.drafts.remove(path)
}

///|
pub fn SearchIndex::get(self : SearchIndex, path : String) -> DocumentRecord? {
  match self.drafts.get(path) {
    Some(record) => Some(record)
    None => self.base.get(path)
  }
}

///|
pub fn SearchIndex::documents(self : SearchIndex) -> Array[DocumentRecord] {
  let result : Array[DocumentRecord] = []
  for path, record in self.base {
    match self.drafts.get(path) {
      Some(draft) => result.push(draft)
      None => result.push(record)
    }
  }
  for path, record in self.drafts {
    if !self.base.contains(path) {
      result.push(record)
    }
  }
  result
}

///|
pub fn SearchIndex::resources(self : SearchIndex) -> Array[String] {
  let paths : Array[String] = []
  for record in self.documents() {
    paths.push(record.path)
  }
  paths
}

///|
/// Build a searchable record for a non-Markdown text resource. Code and plain
/// text participate in search and link resolution, but contribute no headings
/// or knowledge links.
pub fn extract_plain(
  path : String,
  text : String,
  revision : @domain.Revision,
) -> DocumentRecord {
  {
    path,
    revision,
    title: @domain.file_name(path) catch {
      _ => path
    },
    text,
    headings: [],
    tags: [],
    aliases: [],
    links: [],
  }
}

///|
pub fn SearchIndex::alias_map(self : SearchIndex) -> Map[String, Array[String]] {
  let aliases : Map[String, Array[String]] = Map([])
  for record in self.documents() {
    for alias_name in record.aliases {
      match aliases.get(alias_name) {
        Some(paths) => paths.push(record.path)
        None => aliases[alias_name] = [record.path]
      }
    }
  }
  aliases
}

///|
pub fn SearchIndex::resolve_context(
  self : SearchIndex,
) -> @domain.ResolveContext {
  @domain.ResolveContext::new(self.resources(), self.alias_map())
}

///|
fn context_snippet(text : String, from : Int32, to : Int32) -> String {
  let chars = text.to_array()
  // The inspector renders one line at roughly 27 CJK glyphs: keep the link in
  // the visible part instead of centering it in a window much wider than the
  // card.
  let start = (from - 16).max(0)
  let end = (to + 44).min(chars.length())
  let raw = String::from_array(chars[start:end])
  let clean = StringBuilder()
  for ch in raw {
    if ch == '\n' || ch == '\r' {
      clean.write_char(' ')
    } else {
      clean.write_char(ch)
    }
  }
  let prefix = if start > 0 { "…" } else { "" }
  let suffix = if end < chars.length() { "…" } else { "" }
  prefix + clean.to_string() + suffix
}

///|
/// All established backlinks to `target`. Sources containing only ambiguous or
/// missing references are not included.
pub fn SearchIndex::backlinks(
  self : SearchIndex,
  target : String,
) -> Array[Backlink] {
  let ctx = self.resolve_context()
  let result : Array[Backlink] = []
  for record in self.documents() {
    if record.path == target {
      continue
    }
    let matching : Array[@domain.LinkOccurrence] = []
    for occurrence in record.links {
      let resolved = @domain.resolve_occurrence(occurrence, ctx)
      if resolved.status is @domain.Resolved && resolved.path == target {
        matching.push(occurrence)
      }
    }
    if matching.length() > 0 {
      result.push({
        source: record.path,
        title: record.title,
        occurrences: matching,
      })
    }
  }
  result
}

///|
/// Render a backlink's first occurrence as a human-readable context line.
pub fn Backlink::context(self : Backlink, index : SearchIndex) -> String {
  match self.occurrences[0] {
    occurrence =>
      match index.get(self.source) {
        Some(record) =>
          context_snippet(record.text, occurrence.span_from, occurrence.span_to)
        None => ""
      }
  }
}

///|
/// Outgoing established links from one document. External URLs and
/// self-references that resolve back to `path` are excluded, so the inspector
/// lists only links that leave the note.
pub fn SearchIndex::outgoing(
  self : SearchIndex,
  path : String,
) -> Array[@domain.LinkOccurrence] {
  let ctx = self.resolve_context()
  let result : Array[@domain.LinkOccurrence] = []
  match self.get(path) {
    Some(record) =>
      for occurrence in record.links {
        if occurrence.kind is @domain.External {
          continue
        }
        let resolved = @domain.resolve_occurrence(occurrence, ctx)
        if resolved.status is @domain.Resolved && resolved.path != path {
          result.push(occurrence)
        }
      }
    None => ()
  }
  result
}

///|
/// A resolver-facing summary of broken and ambiguous references in a document.
#derive(Eq, Debug, ToJson)
pub(all) struct BrokenLink {
  occurrence : @domain.LinkOccurrence
  status : @domain.LinkStatus
  candidates : Array[String]
}

///|
pub fn SearchIndex::broken_links(
  self : SearchIndex,
  path : String,
) -> Array[BrokenLink] {
  let ctx = self.resolve_context()
  let result : Array[BrokenLink] = []
  match self.get(path) {
    Some(record) =>
      for occurrence in record.links {
        if occurrence.kind is @domain.External {
          continue
        }
        let resolved = @domain.resolve_occurrence(occurrence, ctx)
        if resolved.status is @domain.Missing ||
          resolved.status is @domain.Ambiguous {
          result.push({
            occurrence,
            status: resolved.status,
            candidates: resolved.candidates,
          })
        }
      }
    None => ()
  }
  result
}
