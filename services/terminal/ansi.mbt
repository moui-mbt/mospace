///|
/// Where the ANSI filter is inside an escape sequence. The state survives
/// chunk boundaries: a chunk can end in the middle of a CSI sequence and the
/// next chunk continues it without leaking parameters into the transcript.
pub(all) enum EscapeState {
  Plain
  AfterEscape
  ControlSequence
  StringSequence
  StringSequenceEscape
}

///|
/// One byte sequence from the PTY, decoded and stripped for display.
///
/// The transcript is plain text, not a terminal screen: the GUI has no
/// character-level key events, so the panel shows the shell's output as lines
/// and takes whole command lines as input. Colour, cursor and full-screen
/// redraws are control data without a surface here, so they are removed
/// instead of being rendered as garbage.
pub(all) struct AnsiFilter {
  mut state : EscapeState
  mut pending : Bytes
}

///|
pub fn AnsiFilter::new() -> AnsiFilter {
  { state: Plain, pending: Bytes::make(0, b'\x00'), }
}

///|
/// Return the index where a trailing, still incomplete UTF-8 sequence starts.
/// A chunk boundary can split a multi-byte character; decoding the fragment
/// would produce a replacement character and then another one for the rest.
fn incomplete_tail_start(data : Bytes) -> Int32 {
  let length = data.length()
  let mut index = length - 1
  let mut steps = 0
  while index >= 0 && steps < 4 {
    let byte = data.at(index).to_int()
    if (byte & 0xC0) == 0x80 {
      // Continuation byte: keep walking back towards the leading byte.
      index = index - 1
      steps = steps + 1
      continue
    }
    let needed = if byte >= 0xF0 {
      4
    } else if byte >= 0xE0 {
      3
    } else if byte >= 0xC0 {
      2
    } else {
      1
    }
    if index + needed > length {
      return index
    }
    return length
  }
  length
}

///|
/// Remove one decoded chunk's control characters and escape sequences.
fn strip_controls(text : String, filter : AnsiFilter) -> String {
  let output = StringBuilder::StringBuilder(size_hint=text.length())
  for character in text {
    match filter.state {
      Plain =>
        if character == '\u{1b}' {
          filter.state = AfterEscape
        } else if character == '\r' ||
          character == '\u{07}' ||
          character == '\b' {
          // A carriage return rewrites the line in a real terminal; a plain
          // transcript keeps the last complete line only.
        } else if character.to_int() < 0x20 &&
          character != '\n' &&
          character != '\t' {

        } else {
          output.write_char(character)
        }
      AfterEscape =>
        if character == '[' {
          filter.state = ControlSequence
        } else if character == ']' {
          filter.state = StringSequence
        } else {
          filter.state = Plain
        }
      ControlSequence =>
        // Final byte of a CSI sequence: 0x40..0x7e. Parameters stay dropped.
        if character.to_int() >= 0x40 && character.to_int() <= 0x7e {
          filter.state = Plain
        }
      StringSequence =>
        if character == '\u{07}' {
          filter.state = Plain
        } else if character == '\u{1b}' {
          filter.state = StringSequenceEscape
        }
      StringSequenceEscape =>
        if character == '\\' {
          filter.state = Plain
        } else {
          filter.state = StringSequence
        }
    }
  }
  output.to_string()
}

///|
pub fn AnsiFilter::feed(self : AnsiFilter, data : Bytes) -> String {
  let combined = self.pending + data
  let cut = incomplete_tail_start(combined)
  let text = if cut > 0 { @utf8.decode_lossy(combined[:cut]) } else { "" }
  self.pending = if cut < combined.length() {
    Bytes::from_iter(combined[cut:].iter())
  } else {
    Bytes::make(0, b'\x00')
  }
  strip_controls(text, self)
}

///|
/// Flush the bytes held back for an incomplete UTF-8 sequence. Called when a
/// session ends so the last character of the output is not lost.
pub fn AnsiFilter::flush(self : AnsiFilter) -> String {
  if self.pending.length() == 0 {
    return ""
  }
  let text = @utf8.decode_lossy(self.pending)
  self.pending = Bytes::make(0, b'\x00')
  strip_controls(text, self)
}

///|
/// A plain-text transcript with a bounded number of lines. It owns the
/// byte-level decoding so callers only ever see displayable text.
pub(all) struct Transcript {
  priv filter : AnsiFilter
  priv mut lines : Array[String]
  priv mut partial : String
  priv mut max_lines : Int32
}

///|
pub fn Transcript::new(max_lines~ : Int32 = 2_000) -> Transcript {
  {
    filter: AnsiFilter::new(),
    lines: [],
    partial: "",
    max_lines: max_lines.max(100),
  }
}

///|
/// Change the retained line count, e.g. after the settings page edits the
/// scrollback preference. Lines beyond the new ceiling are dropped now.
pub fn Transcript::set_max_lines(self : Transcript, max_lines : Int32) -> Unit {
  self.max_lines = max_lines.max(100)
  self.trim()
}

///|
/// Feed one raw PTY chunk. Partial lines are kept until their newline
/// arrives, and the oldest lines are dropped once the ceiling is reached.
pub fn Transcript::feed(self : Transcript, data : Bytes) -> Unit {
  self.push_text(self.filter.feed(data))
}

///|
pub fn Transcript::push_text(self : Transcript, text : String) -> Unit {
  if text == "" {
    return
  }
  let mut first = true
  for part in text.split("\n") {
    if !first {
      self.lines.push(self.partial)
      self.partial = ""
    }
    first = false
    self.partial = self.partial + part.to_owned()
  }
  self.trim()
}

///|
/// Append one whole line, used for local notices such as an exit message.
pub fn Transcript::push_line(self : Transcript, text : String) -> Unit {
  self.lines.push(text)
  self.trim()
}

///|
fn Transcript::trim(self : Transcript) -> Unit {
  let overflow = self.lines.length() - self.max_lines
  if overflow > 0 {
    let kept : Array[String] = []
    for index in overflow..<self.lines.length() {
      kept.push(self.lines[index])
    }
    self.lines = kept
  }
}

///|
/// Displayable rows: every completed line plus the line still being written.
pub fn Transcript::rows(self : Transcript) -> Array[String] {
  let rows : Array[String] = []
  for line in self.lines {
    rows.push(line)
  }
  if self.partial != "" {
    rows.push(self.partial)
  }
  rows
}

///|
pub fn Transcript::line_count(self : Transcript) -> Int32 {
  self.lines.length() + (if self.partial == "" { 0 } else { 1 })
}

///|
pub fn Transcript::clear(self : Transcript) -> Unit {
  self.lines = []
  self.partial = ""
}

///|
pub fn Transcript::flush(self : Transcript) -> Unit {
  let tail = self.filter.flush()
  self.push_text(tail)
}
