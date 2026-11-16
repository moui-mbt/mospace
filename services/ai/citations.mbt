///|
/// A retrieved source excerpt offered to the model. `id` is the only handle the
/// model may cite; the UI maps it back to a real workspace path.
#derive(Eq, Debug, ToJson)
pub(all) struct SourceSnippet {
  id : String
  path : String
  revision : @domain.Revision
  from : Int32
  to : Int32
  excerpt : String
  digest : String
}

///|
#derive(Eq, Debug, ToJson)
pub(all) struct ContextBundle {
  text : String
  included : Array[SourceSnippet]
  omitted : Int32
  estimated_tokens : Int32
}

///|
/// Build a bounded context block. Each source is wrapped with its id, path and
/// revision so the prompt can only reference supplied material. The character
/// budget is a hard limit; `estimated_tokens` is explicitly an estimate.
pub fn build_context(
  snippets : Array[SourceSnippet],
  max_chars : Int32,
) -> ContextBundle {
  let out = StringBuilder()
  let included : Array[SourceSnippet] = []
  let mut omitted = 0
  for snippet in snippets {
    let block = "<source id=\"" +
      snippet.id +
      "\" path=\"" +
      snippet.path +
      "\" revision=\"" +
      revision_label(snippet.revision) +
      "\">\n" +
      snippet.excerpt +
      "\n</source>\n"
    if out.to_string().length() + block.length() > max_chars {
      omitted = omitted + 1
    } else {
      out.write_string(block)
      included.push(snippet)
    }
  }
  let text = out.to_string()
  { text, included, omitted, estimated_tokens: text.length() / 4, }
}

///|
fn revision_label(revision : @domain.Revision) -> String {
  let Revision(value) = revision
  value.to_string()
}

///|
#derive(Eq, Debug, ToJson)
pub(all) struct CitationReport {
  cited : Array[String]
  unknown : Array[String]
  unused : Array[String]
}

///|
/// Extract `[src:ID]` markers from an answer.
pub fn extract_citations(answer : String) -> Array[String] {
  let ids : Array[String] = []
  let chars = answer.to_array()
  let marker = "src:".to_array()
  let mut i = 0
  while i + 1 < chars.length() {
    if chars[i] == '[' && i + marker.length() + 1 < chars.length() {
      let mut matched = true
      for j in 0..<marker.length() {
        if chars[i + 1 + j] != marker[j] {
          matched = false
          break
        }
      }
      if matched {
        let start = i + 1 + marker.length()
        let mut end = start
        while end < chars.length() && chars[end] != ']' {
          end = end + 1
        }
        if end < chars.length() && end > start {
          let id = String::from_array(chars[start:end]).trim().to_owned()
          if id != "" {
            let known = ids.contains(id)
            if !known {
              ids.push(id)
            }
          }
        }
        i = end
      }
    }
    i = i + 1
  }
  ids
}

///|
/// Validate citations against the exact source list supplied to the model.
/// Unknown markers are reported, not silently removed; the caller decides
/// whether to reject the answer or display a warning.
pub fn validate_citations(
  answer : String,
  allowed : Array[String],
) -> CitationReport {
  let cited = extract_citations(answer)
  let unknown : Array[String] = []
  let unused : Array[String] = []
  for id in cited {
    if !allowed.contains(id) {
      unknown.push(id)
    }
  }
  for id in allowed {
    if !cited.contains(id) {
      unused.push(id)
    }
  }
  { cited, unknown, unused, }
}

///|
/// Append a machine-readable source list to a generated note. The visible
/// links survive even when the chat session is later deleted.
pub fn render_source_appendix(snippets : Array[SourceSnippet]) -> String {
  if snippets.length() == 0 {
    return ""
  }
  let out = StringBuilder()
  out.write_string("\n\n---\n\n## 来源\n\n")
  for snippet in snippets {
    out.write_string(
      "- [" +
      snippet.path +
      "](" +
      @domain.percent_encode_path(snippet.path) +
      ") — `" +
      snippet.id +
      "`\n",
    )
  }
  out.to_string()
}
