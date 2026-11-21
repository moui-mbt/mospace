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
/// The transcript is a line-oriented text view, not a full terminal screen, so
/// colour and cursor-positioning escapes are removed instead of being rendered
/// as garbage. Carriage return, backspace and tab are kept: `Transcript` uses
/// them to replay prompt and progress redraws on the current line.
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
  let output = StringBuilder::StringBuilder(capacity=text.length())
  for character in text {
    match filter.state {
      Plain =>
        if character == '\u{1b}' {
          filter.state = AfterEscape
        } else if character == '\u{07}' {
          // BEL is a notification, not text.
        } else if character.to_int() < 0x20 &&
          character != '\n' &&
          character != '\t' &&
          character != '\r' &&
          character != '\b' {
          // Remaining C0 controls have no display representation here.
        } else {
          // Carriage return and backspace survive: shells redraw prompts and
          // progress lines with them, and dropping them concatenates every
          // redraw into one unreadable, over-indented line.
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
///
/// The current line is a small character buffer with a cursor instead of a
/// growing string: shells redraw a prompt by returning to column zero with
/// `\r` and writing over what was there, and progress bars do the same with
/// backspaces. Appending blindly would show every intermediate frame of
/// those redraws side by side.
pub(all) struct Transcript {
  priv filter : AnsiFilter
  priv mut lines : Array[String]
  priv partial : Array[String]
  priv mut cursor : Int32
  priv mut pending_return : Bool
  priv mut max_lines : Int32
}

///|
pub fn Transcript::new(max_lines~ : Int32 = 2_000) -> Transcript {
  {
    filter: AnsiFilter::new(),
    lines: [],
    partial: [],
    cursor: 0,
    pending_return: false,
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
/// Write one character at the cursor, overwriting what a previous redraw left
/// there. Appending past the end is the common case.
fn Transcript::write_char(self : Transcript, character : Char) -> Unit {
  let text = character.to_string()
  if self.cursor < self.partial.length() {
    self.partial[self.cursor] = text
  } else {
    self.partial.push(text)
  }
  self.cursor = self.cursor + 1
}

///|
/// The current line as display text. Trailing spaces are dropped: a shell
/// erases a longer prompt by writing spaces over it, and those padding cells
/// should not force the row to stay wide.
fn Transcript::partial_text(self : Transcript) -> String {
  let output = StringBuilder::StringBuilder(capacity=self.partial.length())
  for cell in self.partial {
    output.write_string(cell)
  }
  output.to_string().trim_end(chars=" ").to_owned()
}

///|
/// Finish the current line and start a new one at column zero.
fn Transcript::end_line(self : Transcript) -> Unit {
  self.lines.push(self.partial_text())
  self.partial.clear()
  self.cursor = 0
  self.pending_return = false
}

///|
pub fn Transcript::push_text(self : Transcript, text : String) -> Unit {
  if text == "" {
    return
  }
  for character in text {
    if self.pending_return && character != '\n' {
      // The previous CR began a redraw from column zero. Such a redraw is
      // normally paired with erase-to-end-of-line (CSI K), which the filter
      // has already removed, so drop the stale tail here to match what a
      // terminal shows. CRLF is exempt: the newline keeps the line as is.
      self.partial.clear()
      self.cursor = 0
      self.pending_return = false
    }
    match character {
      '\n' => self.end_line()
      // Move to column zero, without erasing yet: a line ending may follow.
      '\r' => {
        self.cursor = 0
        self.pending_return = true
      }
      '\b' => if self.cursor > 0 { self.cursor = self.cursor - 1 }
      '\t' => {
        let stop = (self.cursor / 8 + 1) * 8
        while self.cursor < stop {
          self.write_char(' ')
        }
      }
      _ => self.write_char(character)
    }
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
  let partial = self.partial_text()
  if partial != "" {
    rows.push(partial)
  }
  rows
}

///|
pub fn Transcript::line_count(self : Transcript) -> Int32 {
  self.lines.length() + (if self.partial_text() == "" { 0 } else { 1 })
}

///|
pub fn Transcript::clear(self : Transcript) -> Unit {
  self.lines = []
  self.partial.clear()
  self.cursor = 0
  self.pending_return = false
}

///|
pub fn Transcript::flush(self : Transcript) -> Unit {
  let tail = self.filter.flush()
  self.push_text(tail)
}
