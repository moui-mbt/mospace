///|
/// Scheme prefix used to route wiki links through the Markdown viewer.
///
/// The read-only viewer only reports standard Markdown destinations, so
/// `[[target]]` is rewritten to `[label](mospace-wiki:<encoded>)` before it
/// reaches the viewer and decoded again when the click arrives as a message.
const WIKI_SCHEME_PREFIX : String = "mospace-wiki:"

///|
fn drop_chars(text : String, count : Int32) -> String {
  let chars = text.to_array()
  if count >= chars.length() {
    return ""
  }
  String::from_array(chars[count:])
}

///|
/// Build the Markdown destination that carries a wiki target through the
/// viewer. The fragment is kept inside the percent-encoded payload so one
/// decode restores the original `target#heading` pair.
pub fn wiki_link_url(target : String, fragment : String) -> String {
  let destination = if fragment == "" {
    target
  } else {
    target + "#" + fragment
  }
  WIKI_SCHEME_PREFIX + @domain.percent_encode_path(destination)
}

///|
/// Decode a clicked destination back into a wiki target and fragment.
fn parse_wiki_link_url(url : String) -> (String, String)? {
  if !url.has_prefix(WIKI_SCHEME_PREFIX) {
    return None
  }
  let encoded = drop_chars(url, WIKI_SCHEME_PREFIX.to_array().length())
  let decoded = @domain.percent_decode(encoded)
  let (target, fragment) = @domain.split_fragment(decoded)
  Some((target.trim().to_owned(), fragment.trim().to_owned()))
}

///|
/// Detect a fenced code opener/closer at the start of a line, ignoring
/// leading indentation. Returns the three-character fence marker.
fn wiki_fence_marker(line : String) -> String {
  let chars = line.to_array()
  let mut index = 0
  while index < chars.length() {
    let ch = chars[index]
    if ch == ' ' || ch == '\t' {
      index = index + 1
    } else {
      break
    }
  }
  if index + 2 >= chars.length() {
    return ""
  }
  let marker = chars[index]
  if (marker == '`' || marker == '~') &&
    chars[index + 1] == marker &&
    chars[index + 2] == marker {
    marker.to_string() + marker.to_string() + marker.to_string()
  } else {
    ""
  }
}

///|
/// Rewrite one line of Markdown, leaving fenced code, inline code and embeds
/// untouched so the reader never sees markup where the author wrote code.
fn rewrite_wiki_links_in_line(line : String) -> String {
  let chars = line.to_array()
  let count = chars.length()
  let out = StringBuilder()
  let mut index = 0
  while index < count {
    let ch = chars[index]
    if ch == '`' {
      let mut run = 0
      while index + run < count && chars[index + run] == '`' {
        run = run + 1
      }
      let mut close = -1
      let mut cursor = index + run
      while cursor < count {
        if chars[cursor] == '`' {
          let mut closing_run = 0
          while cursor + closing_run < count &&
                chars[cursor + closing_run] == '`' {
            closing_run = closing_run + 1
          }
          if closing_run == run {
            close = cursor + closing_run
            break
          }
          cursor = cursor + closing_run
        } else {
          cursor = cursor + 1
        }
      }
      if close < 0 {
        for offset in index..<count {
          out.write_char(chars[offset])
        }
        index = count
      } else {
        for offset in index..<close {
          out.write_char(chars[offset])
        }
        index = close
      }
      continue
    }
    if ch == '[' && index + 1 < count && chars[index + 1] == '[' {
      let mut close = -1
      let mut cursor = index + 2
      while cursor + 1 < count {
        if chars[cursor] == ']' && chars[cursor + 1] == ']' {
          close = cursor
          break
        }
        cursor = cursor + 1
      }
      let embedded = index > 0 && chars[index - 1] == '!'
      if close < 0 || embedded {
        out.write_char(ch)
        index = index + 1
        continue
      }
      let body = String::from_array(chars[index + 2:close])
      let (target, fragment, label) = @domain.parse_wikilink_body(body)
      if target == "" {
        for offset in index..<(close + 2) {
          out.write_char(chars[offset])
        }
        index = close + 2
        continue
      }
      let display = if label != "" {
        label
      } else if fragment == "" {
        target
      } else {
        target + "#" + fragment
      }
      out.write_string(
        "[" + display + "](" + wiki_link_url(target, fragment) + ")",
      )
      index = close + 2
      continue
    }
    out.write_char(ch)
    index = index + 1
  }
  out.to_string()
}

///|
/// Prepare Markdown source for the read-only viewer so wiki links become
/// clickable standard links. Fenced code blocks and inline code spans are
/// preserved verbatim.
fn display_source_with_wikilinks(source : String) -> String {
  let out = StringBuilder()
  let mut fence = ""
  let mut buffer : Array[Char] = []
  let flush = (line : String) => {
    let marker = wiki_fence_marker(line)
    if fence != "" {
      out.write_string(line)
      if marker == fence {
        fence = ""
      }
    } else if marker != "" {
      fence = marker
      out.write_string(line)
    } else {
      out.write_string(rewrite_wiki_links_in_line(line))
    }
  }
  for ch in source {
    if ch == '\n' {
      flush(String::from_array(buffer))
      out.write_char('\n')
      buffer = []
    } else {
      buffer.push(ch)
    }
  }
  if buffer.length() > 0 {
    flush(String::from_array(buffer))
  }
  out.to_string()
}
