///|
/// Split code into source lines without keeping a trailing empty line unless
/// the source actually ends with a newline.
pub fn code_line_texts(source : String) -> Array[String] {
  let lines : Array[String] = []
  let current = StringBuilder()
  for ch in source {
    if ch == '\n' {
      lines.push(current.to_string())
      current.reset()
    } else if ch != '\r' {
      current.write_char(ch)
    }
  }
  lines.push(current.to_string())
  lines
}

///|
pub fn code_line_text(source : String, line : Int32) -> String {
  let lines = code_line_texts(source)
  if line < 1 || line > lines.length() {
    ""
  } else {
    lines[line - 1]
  }
}

///|
/// Extract a 1-based inclusive line range as plain text.
pub fn code_range_text(source : String, start : Int32, end : Int32) -> String {
  let lines = code_line_texts(source)
  let low = start.min(end).max(1)
  let high = start.max(end).min(lines.length())
  if low > high {
    return ""
  }
  let selected : Array[String] = []
  for i in low..<=high {
    selected.push(lines[i - 1])
  }
  selected.join("\n")
}

///|
pub fn code_find_lines(source : String, query : String) -> Array[Int32] {
  let result : Array[Int32] = []
  if query == "" {
    return result
  }
  let needle = query.to_lower()
  let lines = code_line_texts(source)
  for i, line in lines {
    if line.to_lower().contains(needle) {
      result.push(i + 1)
    }
  }
  result
}

///|
/// Pick a highlighter language from the file extension. Unsupported languages
/// degrade to plain text instead of being highlighted as MoonBit.
pub fn code_language(path : String) -> String {
  let ext = @domain.file_extension_lower(path) catch { _ => "" }
  match ext {
    "mbt" | "mbti" | "mbtx" => "moonbit"
    "py" => "python"
    "rs" => "rust"
    "go" => "go"
    "ts" | "tsx" => "typescript"
    "js" | "jsx" => "javascript"
    "html" | "htm" => "html"
    "css" | "scss" | "sass" | "less" => "css"
    "sh" | "bash" | "zsh" => "bash"
    "yml" | "yaml" => "yaml"
    "c" | "h" => "c"
    "cc" | "cpp" | "cxx" | "hpp" => "cpp"
    "json" | "jsonc" => "json"
    _ => "plain"
  }
}
