///|
/// A terminal colour. `-1` is the terminal's default, `0..255` is the indexed
/// ANSI/xterm palette, and values above `TRUE_COLOR_BASE` carry packed RGB.
pub const DEFAULT_TERMINAL_COLOR : Int32 = -1

///|
pub const TRUE_COLOR_BASE : Int32 = 0x01000000

///|
/// The visible attributes of one terminal cell. Colours are stored as palette
/// indices so the app can resolve them against the current light/dark theme.
pub(all) struct TerminalStyle {
  fg : Int32
  bg : Int32
  bold : Bool
  italic : Bool
  underline : Bool
  inverse : Bool
}

///|
pub fn TerminalStyle::default() -> TerminalStyle {
  {
    fg: DEFAULT_TERMINAL_COLOR,
    bg: DEFAULT_TERMINAL_COLOR,
    bold: false,
    italic: false,
    underline: false,
    inverse: false,
  }
}

///|
fn TerminalStyle::same(self : TerminalStyle, other : TerminalStyle) -> Bool {
  self.fg == other.fg &&
  self.bg == other.bg &&
  self.bold == other.bold &&
  self.italic == other.italic &&
  self.underline == other.underline &&
  self.inverse == other.inverse
}

///|
/// A horizontally contiguous run of characters sharing one style.
pub(all) struct TerminalRun {
  text : String
  style : TerminalStyle
}

///|
/// One display row. `wrapped` records that the row ended because the next
/// character did not fit, not because the program wrote a newline; a future
/// reflow can join wrapped rows without inserting a break.
pub(all) struct TerminalLine {
  runs : Array[TerminalRun]
  wrapped : Bool
}

///|
priv struct ScreenCell {
  ch : Char
  width : Int32
  style : TerminalStyle
}

///|
priv enum ParserMode {
  Ground
  Escape
  Csi
  Charset
  Osc
  OscEscape
}

///|
priv struct SavedCursor {
  row : Int32
  col : Int32
  pen : TerminalStyle
}

///|
/// A small VT100-style screen. It is not a full xterm replacement: it covers
/// the parts interactive shells and CLI tools actually paint — SGR colours,
/// cursor movement, erase, scroll regions, insert/delete, alternate screen and
/// wrapping — and keeps the rows that scroll off the top as scrollback.
///
/// The app owns one of these and feeds raw PTY bytes into it. Rendering reads
/// styled lines, so colours and full-screen redraws survive instead of being
/// flattened into plain text.
pub(all) struct TerminalScreen {
  priv mut cols : Int32
  priv mut rows : Int32
  priv mut cells : Array[Array[ScreenCell]]
  priv mut row_wrapped : Array[Bool]
  priv mut scrollback : Array[TerminalLine]
  priv mut cursor_row : Int32
  priv mut cursor_col : Int32
  priv mut cursor_visible : Bool
  priv mut pen : TerminalStyle
  priv mut wrap_pending : Bool
  priv mut autowrap : Bool
  priv mut scroll_top : Int32
  priv mut scroll_bottom : Int32
  priv mut max_lines : Int32
  priv mut parser_mode : ParserMode
  priv mut csi_params : String
  priv mut saved : SavedCursor
  priv mut alt_screen : Bool
  priv mut alt_saved_cells : Array[Array[ScreenCell]]
  priv mut alt_saved_wrapped : Array[Bool]
  priv mut alt_cursor_row : Int32
  priv mut alt_cursor_col : Int32
  priv mut pending : Bytes
}

///|
fn terminal_blank_cell() -> ScreenCell {
  { ch: ' ', width: 1, style: TerminalStyle::default(), }
}

///|
fn terminal_blank_row(cols : Int32) -> Array[ScreenCell] {
  let row : Array[ScreenCell] = []
  for _ in 0..<cols {
    row.push(terminal_blank_cell())
  }
  row
}

///|
fn terminal_repeat_bool(value : Bool, count : Int32) -> Array[Bool] {
  let values : Array[Bool] = []
  for _ in 0..<count {
    values.push(value)
  }
  values
}

///|
fn terminal_grid_crop_width(
  cells : Array[Array[ScreenCell]],
  cols : Int32,
) -> Unit {
  for row_index in 0..<cells.length() {
    let row = cells[row_index]
    if cols < row.length() {
      let kept : Array[ScreenCell] = []
      for index in 0..<cols {
        kept.push(row[index])
      }
      if kept.length() > 0 && kept[cols - 1].width == 0 {
        kept[cols - 1] = terminal_blank_cell()
      }
      cells[row_index] = kept
    } else if cols > row.length() {
      let missing = cols - row.length()
      for _ in 0..<missing {
        row.push(terminal_blank_cell())
      }
    }
  }
}

///|
fn terminal_grid_take_rows(
  cells : Array[Array[ScreenCell]],
  wrapped : Array[Bool],
  start : Int32,
) -> (Array[Array[ScreenCell]], Array[Bool]) {
  let kept_cells : Array[Array[ScreenCell]] = []
  let kept_wrapped : Array[Bool] = []
  for index in start..<cells.length() {
    kept_cells.push(cells[index])
    kept_wrapped.push(wrapped[index])
  }
  (kept_cells, kept_wrapped)
}

///|
pub fn TerminalScreen::new(
  cols~ : Int32 = 100,
  rows~ : Int32 = 30,
  max_lines~ : Int32 = 2_000,
) -> TerminalScreen {
  let cols = cols.max(8).min(400)
  let rows = rows.max(2).min(200)
  let cells : Array[Array[ScreenCell]] = []
  for _ in 0..<rows {
    cells.push(terminal_blank_row(cols))
  }
  {
    cols,
    rows,
    cells,
    row_wrapped: terminal_repeat_bool(false, rows),
    scrollback: [],
    cursor_row: 0,
    cursor_col: 0,
    cursor_visible: true,
    pen: TerminalStyle::default(),
    wrap_pending: false,
    autowrap: true,
    scroll_top: 0,
    scroll_bottom: rows - 1,
    max_lines: max_lines.max(100),
    parser_mode: Ground,
    csi_params: "",
    saved: { row: 0, col: 0, pen: TerminalStyle::default(), },
    alt_screen: false,
    alt_saved_cells: [],
    alt_saved_wrapped: [],
    alt_cursor_row: 0,
    alt_cursor_col: 0,
    pending: Bytes::make(0, b'\x00'),
  }
}

///|
pub fn TerminalScreen::cols(self : TerminalScreen) -> Int32 {
  self.cols
}

///|
pub fn TerminalScreen::rows(self : TerminalScreen) -> Int32 {
  self.rows
}

///|
/// Rows available through `line_at`: scrollback plus the live screen.
pub fn TerminalScreen::line_count(self : TerminalScreen) -> Int32 {
  self.scrollback.length() + self.rows
}

///|
pub fn TerminalScreen::scrollback_count(self : TerminalScreen) -> Int32 {
  self.scrollback.length()
}

///|
/// The live screen cursor as an absolute row index, so the renderer can place
/// the caret after slicing the scroll window.
pub fn TerminalScreen::cursor_line(self : TerminalScreen) -> Int32 {
  self.scrollback.length() + self.cursor_row
}

///|
pub fn TerminalScreen::cursor_col(self : TerminalScreen) -> Int32 {
  self.cursor_col.min(self.cols - 1).max(0)
}

///|
pub fn TerminalScreen::cursor_visible(self : TerminalScreen) -> Bool {
  self.cursor_visible
}

///|
fn terminal_is_wide(ch : Char) -> Bool {
  let code = ch.to_int()
  (code >= 0x1100 && code <= 0x115F) ||
  (code >= 0x2E80 && code <= 0x303E) ||
  (code >= 0x3040 && code <= 0xA4CF) ||
  (code >= 0xAC00 && code <= 0xD7A3) ||
  (code >= 0xF900 && code <= 0xFAFF) ||
  (code >= 0xFE30 && code <= 0xFE6F) ||
  (code >= 0xFF00 && code <= 0xFF60) ||
  (code >= 0xFFE0 && code <= 0xFFE6) ||
  (code >= 0x1F300 && code <= 0x1F64F) ||
  (code >= 0x1F900 && code <= 0x1F9FF) ||
  (code >= 0x20000 && code <= 0x3FFFD)
}

///|
/// Display width in terminal cells. Combining marks are treated as zero-width
/// and kept out of the grid; CJK and the common emoji ranges take two cells.
fn terminal_char_width(ch : Char) -> Int32 {
  let code = ch.to_int()
  if code < 0x20 || code == 0x7F {
    0
  } else if (code >= 0x0300 && code <= 0x036F) ||
    (code >= 0x1AB0 && code <= 0x1AFF) ||
    (code >= 0x1DC0 && code <= 0x1DFF) ||
    (code >= 0x20D0 && code <= 0x20FF) ||
    (code >= 0xFE20 && code <= 0xFE2F) {
    0
  } else if terminal_is_wide(ch) {
    2
  } else {
    1
  }
}

///|
/// Width of `text` in terminal cells, using the same rules the parser applies
/// when it places characters. The view uses this to position colour runs.
pub fn terminal_text_cells(text : String) -> Int32 {
  let mut cells = 0
  for ch in text {
    cells = cells + terminal_char_width(ch)
  }
  cells
}

///|

///|
fn terminal_style_is_plain(style : TerminalStyle) -> Bool {
  style.fg == DEFAULT_TERMINAL_COLOR &&
  style.bg == DEFAULT_TERMINAL_COLOR &&
  !style.bold &&
  !style.italic &&
  !style.underline &&
  !style.inverse
}

///|
/// Convert a fixed-width screen row into runs, trimming trailing cells that
/// carry no glyph and no background. Trimming is what lets an 80-column shell
/// draw a short status line without an 80-cell background band.
fn terminal_compact_row(
  cells : Array[ScreenCell],
  wrapped : Bool,
) -> TerminalLine {
  let mut end = cells.length() - 1
  while end >= 0 {
    let cell = cells[end]
    if cell.ch == ' ' && cell.width > 0 && terminal_style_is_plain(cell.style) {
      end = end - 1
      continue
    }
    if cell.width == 0 {
      end = end - 1
      continue
    }
    break
  }
  let runs : Array[TerminalRun] = []
  if end >= 0 {
    let mut run_style = cells[0].style
    let mut run_text = StringBuilder::StringBuilder(capacity=end.to_int() + 1)
    for index in 0..<(end + 1) {
      let cell = cells[index]
      if cell.width == 0 {
        // Continuation cell of a wide glyph; the lead cell already emitted it.
        continue
      }
      if !cell.style.same(run_style) {
        runs.push({ text: run_text.to_string(), style: run_style, })
        run_text = StringBuilder::StringBuilder(capacity=end.to_int() + 1)
        run_style = cell.style
      }
      run_text.write_char(cell.ch)
    }
    runs.push({ text: run_text.to_string(), style: run_style, })
  }
  { runs, wrapped, }
}

///|
/// One display row by absolute index. The live screen is converted on demand,
/// so a long scrollback is never materialised as rows the viewport cannot see.
pub fn TerminalScreen::line_at(
  self : TerminalScreen,
  index : Int32,
) -> TerminalLine {
  if index < 0 || index >= self.line_count() {
    return { runs: [], wrapped: false, }
  }
  let scroll_count = self.scrollback.length()
  if index < scroll_count {
    self.scrollback[index]
  } else {
    let row = index - scroll_count
    terminal_compact_row(self.cells[row], self.row_wrapped[row])
  }
}

///|
/// Plain text for tests and the empty-state checks.
pub fn TerminalScreen::row_text(self : TerminalScreen, index : Int32) -> String {
  let line = self.line_at(index)
  let output = StringBuilder::StringBuilder()
  for run in line.runs {
    output.write_string(run.text)
  }
  output.to_string()
}

///|
/// Whether the screen and scrollback hold no printable or styled cells. Used
/// for the pre-session hint before the shell paints its first prompt.
pub fn TerminalScreen::is_empty(self : TerminalScreen) -> Bool {
  if self.scrollback.length() > 0 {
    return false
  }
  for row in self.cells {
    for cell in row {
      if cell.ch != ' ' || !terminal_style_is_plain(cell.style) {
        return false
      }
    }
  }
  true
}

///|
pub fn TerminalScreen::text_rows(self : TerminalScreen) -> Array[String] {
  let rows : Array[String] = []
  for index in 0..<self.line_count() {
    rows.push(self.row_text(index))
  }
  rows
}

///|
fn terminal_line_has_content(line : TerminalLine) -> Bool {
  for run in line.runs {
    if run.text != "" {
      return true
    }
  }
  false
}

///|
fn TerminalScreen::push_scrollback(
  self : TerminalScreen,
  line : TerminalLine,
) -> Unit {
  self.scrollback.push(line)
  let overflow = self.scrollback.length() - self.max_lines
  if overflow > 0 {
    let kept : Array[TerminalLine] = []
    for index in overflow..<self.scrollback.length() {
      kept.push(self.scrollback[index])
    }
    self.scrollback = kept
  }
}

///|
fn TerminalScreen::trim_scrollback(self : TerminalScreen) -> Unit {
  let overflow = self.scrollback.length() - self.max_lines
  if overflow > 0 {
    let kept : Array[TerminalLine] = []
    for index in overflow..<self.scrollback.length() {
      kept.push(self.scrollback[index])
    }
    self.scrollback = kept
  }
}

///|
pub fn TerminalScreen::set_max_lines(
  self : TerminalScreen,
  max_lines : Int32,
) -> Unit {
  self.max_lines = max_lines.max(100)
  self.trim_scrollback()
}

///|
fn TerminalScreen::scroll_up(self : TerminalScreen, count : Int32) -> Unit {
  let top = self.scroll_top.max(0).min(self.rows - 1)
  let bottom = self.scroll_bottom.max(top).min(self.rows - 1)
  let count = count.max(1).min(bottom - top + 1)
  for _ in 0..<count {
    // Only a full-screen scroll contributes to history. A partial scroll
    // region (used by full-screen programs) discards the line it pushes out.
    if top == 0 && bottom == self.rows - 1 && !self.alt_screen {
      self.push_scrollback(
        terminal_compact_row(self.cells[0], self.row_wrapped[0]),
      )
    }
    let mut row = top
    while row < bottom {
      self.cells[row] = self.cells[row + 1]
      self.row_wrapped[row] = self.row_wrapped[row + 1]
      row = row + 1
    }
    self.cells[bottom] = terminal_blank_row(self.cols)
    self.row_wrapped[bottom] = false
  }
}

///|
fn TerminalScreen::scroll_down(self : TerminalScreen, count : Int32) -> Unit {
  let top = self.scroll_top.max(0).min(self.rows - 1)
  let bottom = self.scroll_bottom.max(top).min(self.rows - 1)
  let count = count.max(1).min(bottom - top + 1)
  for _ in 0..<count {
    let mut row = bottom
    while row > top {
      self.cells[row] = self.cells[row - 1]
      self.row_wrapped[row] = self.row_wrapped[row - 1]
      row = row - 1
    }
    self.cells[top] = terminal_blank_row(self.cols)
    self.row_wrapped[top] = false
  }
}

///|
fn TerminalScreen::advance_line(self : TerminalScreen) -> Unit {
  self.row_wrapped[self.cursor_row] = false
  self.wrap_pending = false
  if self.cursor_row == self.scroll_bottom {
    self.scroll_up(1)
  } else if self.cursor_row < self.rows - 1 {
    self.cursor_row = self.cursor_row + 1
  }
}

///|
fn TerminalScreen::advance_wrapped_line(self : TerminalScreen) -> Unit {
  self.row_wrapped[self.cursor_row] = true
  self.wrap_pending = false
  if self.cursor_row == self.scroll_bottom {
    self.scroll_up(1)
  } else if self.cursor_row < self.rows - 1 {
    self.cursor_row = self.cursor_row + 1
  }
  self.cursor_col = 0
}

///|
fn TerminalScreen::put_char(self : TerminalScreen, ch : Char) -> Unit {
  let width = terminal_char_width(ch)
  if width == 0 {
    return
  }
  if self.wrap_pending && self.autowrap {
    self.advance_wrapped_line()
  }
  if self.cursor_col + width > self.cols {
    if self.autowrap {
      self.advance_wrapped_line()
    } else {
      self.cursor_col = (self.cols - width).max(0)
    }
  }
  let row = self.cells[self.cursor_row]
  row[self.cursor_col] = { ch, width, style: self.pen, }
  if width == 2 && self.cursor_col + 1 < self.cols {
    row[self.cursor_col + 1] = { ch: ' ', width: 0, style: self.pen, }
  }
  self.cursor_col = self.cursor_col + width
  if self.cursor_col >= self.cols {
    self.cursor_col = self.cols
    self.wrap_pending = self.autowrap
  } else {
    self.wrap_pending = false
  }
}

///|
fn TerminalScreen::carriage_return(self : TerminalScreen) -> Unit {
  self.cursor_col = 0
  self.wrap_pending = false
}

///|
fn TerminalScreen::backspace(self : TerminalScreen) -> Unit {
  if self.wrap_pending {
    self.wrap_pending = false
    return
  }
  if self.cursor_col <= 0 {
    return
  }
  self.cursor_col = self.cursor_col - 1
  while self.cursor_col > 0 &&
        self.cells[self.cursor_row][self.cursor_col].width == 0 {
    self.cursor_col = self.cursor_col - 1
  }
}

///|
fn TerminalScreen::tab(self : TerminalScreen) -> Unit {
  let stop = (self.cursor_col / 8 + 1) * 8
  self.cursor_col = stop.min(self.cols - 1).max(0)
  self.wrap_pending = false
}

///|
fn TerminalScreen::erase_cells(
  self : TerminalScreen,
  row : Int32,
  from : Int32,
  to : Int32,
) -> Unit {
  if row < 0 || row >= self.rows {
    return
  }
  let cells = self.cells[row]
  let start = from.max(0)
  let end = to.min(self.cols)
  for index in start..<end {
    cells[index] = terminal_blank_cell()
  }
}

///|
fn TerminalScreen::erase_row(
  self : TerminalScreen,
  row : Int32,
  mode : Int32,
) -> Unit {
  if mode == 0 {
    self.erase_cells(row, self.cursor_col, self.cols)
  } else if mode == 1 {
    self.erase_cells(row, 0, self.cursor_col + 1)
  } else {
    self.erase_cells(row, 0, self.cols)
  }
}

///|
fn TerminalScreen::erase_display(self : TerminalScreen, mode : Int32) -> Unit {
  if mode == 0 {
    self.erase_row(self.cursor_row, 0)
    let start = self.cursor_row + 1
    let end = self.rows
    for row in start..<end {
      self.erase_row(row, 2)
    }
  } else if mode == 1 {
    let end = self.cursor_row
    for row in 0..<end {
      self.erase_row(row, 2)
    }
    self.erase_row(self.cursor_row, 1)
  } else {
    for row in 0..<self.rows {
      self.erase_row(row, 2)
    }
    if mode == 3 {
      self.scrollback = []
    }
  }
}

///|
fn TerminalScreen::reset_pen(self : TerminalScreen) -> Unit {
  self.pen = TerminalStyle::default()
}

///|
fn terminal_true_color(r : Int32, g : Int32, b : Int32) -> Int32 {
  TRUE_COLOR_BASE |
  (r.max(0).min(255) << 16) |
  (g.max(0).min(255) << 8) |
  b.max(0).min(255)
}

///|
fn terminal_parse_int(text : StringView) -> Int32 {
  let mut value = 0
  let mut has_digit = false
  for ch in text.to_owned() {
    if ch >= '0' && ch <= '9' {
      value = value * 10 + (ch.to_int() - '0'.to_int())
      has_digit = true
    }
  }
  if has_digit {
    value
  } else {
    0
  }
}

///|
fn terminal_csi_numbers(text : String) -> Array[Int32] {
  let numbers : Array[Int32] = []
  if text == "" {
    return numbers
  }
  let mut value = 0
  let mut has_digit = false
  for ch in text {
    if ch >= '0' && ch <= '9' {
      value = value * 10 + (ch.to_int() - '0'.to_int())
      has_digit = true
    } else if ch == ';' || ch == ':' {
      numbers.push(if has_digit { value } else { 0 })
      value = 0
      has_digit = false
    }
  }
  numbers.push(if has_digit { value } else { 0 })
  numbers
}

///|
fn TerminalScreen::apply_sgr(
  self : TerminalScreen,
  params : Array[Int32],
) -> Unit {
  if params.length() == 0 {
    self.reset_pen()
    return
  }
  let mut index = 0
  while index < params.length() {
    let code = params[index]
    if code == 0 {
      self.reset_pen()
    } else if code == 1 {
      self.pen = { ..self.pen, bold: true, }
    } else if code == 2 {
      self.pen = { ..self.pen, bold: true, }
    } else if code == 3 {
      self.pen = { ..self.pen, italic: true, }
    } else if code == 4 {
      self.pen = { ..self.pen, underline: true, }
    } else if code == 7 {
      self.pen = { ..self.pen, inverse: true, }
    } else if code == 22 {
      self.pen = { ..self.pen, bold: false, }
    } else if code == 23 {
      self.pen = { ..self.pen, italic: false, }
    } else if code == 24 {
      self.pen = { ..self.pen, underline: false, }
    } else if code == 27 {
      self.pen = { ..self.pen, inverse: false, }
    } else if code >= 30 && code <= 37 {
      self.pen = { ..self.pen, fg: code - 30, }
    } else if code == 39 {
      self.pen = { ..self.pen, fg: DEFAULT_TERMINAL_COLOR, }
    } else if code >= 40 && code <= 47 {
      self.pen = { ..self.pen, bg: code - 40, }
    } else if code == 49 {
      self.pen = { ..self.pen, bg: DEFAULT_TERMINAL_COLOR, }
    } else if code >= 90 && code <= 97 {
      self.pen = { ..self.pen, fg: 8 + code - 90, }
    } else if code >= 100 && code <= 107 {
      self.pen = { ..self.pen, bg: 8 + code - 100, }
    } else if code == 38 || code == 48 {
      let target = if code == 38 { "fg" } else { "bg" }
      if index + 1 < params.length() {
        let mode = params[index + 1]
        if mode == 5 && index + 2 < params.length() {
          let color = params[index + 2]
          if target == "fg" {
            self.pen = { ..self.pen, fg: color, }
          } else {
            self.pen = { ..self.pen, bg: color, }
          }
          index = index + 2
        } else if mode == 2 && index + 4 < params.length() {
          let color = terminal_true_color(
            params[index + 2],
            params[index + 3],
            params[index + 4],
          )
          if target == "fg" {
            self.pen = { ..self.pen, fg: color, }
          } else {
            self.pen = { ..self.pen, bg: color, }
          }
          index = index + 4
        } else {
          index = index + 1
        }
      }
    }
    index = index + 1
  }
}

///|
/// SGR has two extended-colour forms: `38;2;r;g;b` and the ISO colon form
/// `38:2:<colorspace>:r:g:b`. The plain number splitter loses which separator
/// was used, so colon sequences are applied token by token here.
fn TerminalScreen::apply_sgr_text(self : TerminalScreen, text : String) -> Unit {
  let mut colon = false
  for ch in text {
    if ch == ':' {
      colon = true
    }
  }
  if !colon {
    self.apply_sgr(terminal_csi_numbers(text))
    return
  }
  for token in text.split(";") {
    let parts : Array[StringView] = []
    for part in token.split(":") {
      parts.push(part)
    }
    if parts.length() <= 1 {
      self.apply_sgr(terminal_csi_numbers(token.to_owned()))
      continue
    }
    let code = terminal_parse_int(parts[0])
    if code == 38 || code == 48 {
      let mode = terminal_parse_int(parts[1])
      if mode == 5 && parts.length() >= 3 {
        let color = terminal_parse_int(parts[parts.length() - 1])
        if code == 38 {
          self.pen = { ..self.pen, fg: color, }
        } else {
          self.pen = { ..self.pen, bg: color, }
        }
      } else if mode == 2 && parts.length() >= 5 {
        let last = parts.length() - 1
        let color = terminal_true_color(
          terminal_parse_int(parts[last - 2]),
          terminal_parse_int(parts[last - 1]),
          terminal_parse_int(parts[last]),
        )
        if code == 38 {
          self.pen = { ..self.pen, fg: color, }
        } else {
          self.pen = { ..self.pen, bg: color, }
        }
      }
    } else if code == 4 {
      // 4:3 is a styled underline; the renderer has one solid underline.
      self.pen = { ..self.pen, underline: true, }
    } else {
      self.apply_sgr([code])
    }
  }
}

///|
fn TerminalScreen::set_cursor(
  self : TerminalScreen,
  row : Int32,
  col : Int32,
) -> Unit {
  self.cursor_row = row.max(0).min(self.rows - 1)
  self.cursor_col = col.max(0).min(self.cols - 1)
  self.wrap_pending = false
}

///|
fn TerminalScreen::move_cursor(
  self : TerminalScreen,
  row_delta : Int32,
  col_delta : Int32,
) -> Unit {
  self.set_cursor(self.cursor_row + row_delta, self.cursor_col + col_delta)
}

///|
fn TerminalScreen::save_cursor(self : TerminalScreen) -> Unit {
  self.saved = { row: self.cursor_row, col: self.cursor_col, pen: self.pen, }
}

///|
fn TerminalScreen::restore_cursor(self : TerminalScreen) -> Unit {
  self.set_cursor(self.saved.row, self.saved.col)
  self.pen = self.saved.pen
}

///|
fn TerminalScreen::enter_alt_screen(self : TerminalScreen) -> Unit {
  if self.alt_screen {
    return
  }
  self.alt_saved_cells = self.cells
  self.alt_saved_wrapped = self.row_wrapped
  self.alt_cursor_row = self.cursor_row
  self.alt_cursor_col = self.cursor_col
  self.alt_screen = true
  self.cells = []
  for _ in 0..<self.rows {
    self.cells.push(terminal_blank_row(self.cols))
  }
  self.row_wrapped = terminal_repeat_bool(false, self.rows)
  self.cursor_row = 0
  self.cursor_col = 0
  self.wrap_pending = false
  self.scroll_top = 0
  self.scroll_bottom = self.rows - 1
}

///|
fn TerminalScreen::leave_alt_screen(self : TerminalScreen) -> Unit {
  if !self.alt_screen {
    return
  }
  if self.alt_saved_cells.length() == self.rows {
    self.cells = self.alt_saved_cells
    self.row_wrapped = self.alt_saved_wrapped
    self.cursor_row = self.alt_cursor_row.max(0).min(self.rows - 1)
    self.cursor_col = self.alt_cursor_col.max(0).min(self.cols - 1)
  } else {
    self.cells = []
    for _ in 0..<self.rows {
      self.cells.push(terminal_blank_row(self.cols))
    }
    self.row_wrapped = terminal_repeat_bool(false, self.rows)
    self.cursor_row = 0
    self.cursor_col = 0
  }
  self.alt_saved_cells = []
  self.alt_saved_wrapped = []
  self.alt_screen = false
  self.wrap_pending = false
  self.scroll_top = 0
  self.scroll_bottom = self.rows - 1
}

///|
fn TerminalScreen::insert_lines(self : TerminalScreen, count : Int32) -> Unit {
  let bottom = self.scroll_bottom.max(self.cursor_row).min(self.rows - 1)
  let count = count.max(1).min(bottom - self.cursor_row + 1)
  let mut row = bottom
  while row >= self.cursor_row + count {
    self.cells[row] = self.cells[row - count]
    self.row_wrapped[row] = self.row_wrapped[row - count]
    row = row - 1
  }
  for offset in 0..<count {
    self.cells[self.cursor_row + offset] = terminal_blank_row(self.cols)
    self.row_wrapped[self.cursor_row + offset] = false
  }
}

///|
fn TerminalScreen::delete_lines(self : TerminalScreen, count : Int32) -> Unit {
  let bottom = self.scroll_bottom.max(self.cursor_row).min(self.rows - 1)
  let count = count.max(1).min(bottom - self.cursor_row + 1)
  let mut row = self.cursor_row
  while row <= bottom {
    let source = row + count
    if source <= bottom {
      self.cells[row] = self.cells[source]
      self.row_wrapped[row] = self.row_wrapped[source]
    } else {
      self.cells[row] = terminal_blank_row(self.cols)
      self.row_wrapped[row] = false
    }
    row = row + 1
  }
}

///|
fn TerminalScreen::insert_chars(self : TerminalScreen, count : Int32) -> Unit {
  let row = self.cells[self.cursor_row]
  let kept : Array[ScreenCell] = []
  for index in 0..<self.cursor_col {
    kept.push(row[index])
  }
  for _ in 0..<count {
    if kept.length() < self.cols {
      kept.push(terminal_blank_cell())
    }
  }
  let mut index = self.cursor_col
  while kept.length() < self.cols && index < self.cols {
    kept.push(row[index])
    index = index + 1
  }
  self.cells[self.cursor_row] = kept
}

///|
fn TerminalScreen::delete_chars(self : TerminalScreen, count : Int32) -> Unit {
  let row = self.cells[self.cursor_row]
  let kept : Array[ScreenCell] = []
  for index in 0..<self.cursor_col {
    kept.push(row[index])
  }
  let mut index = self.cursor_col + count.max(1)
  while index < self.cols {
    kept.push(row[index])
    index = index + 1
  }
  while kept.length() < self.cols {
    kept.push(terminal_blank_cell())
  }
  self.cells[self.cursor_row] = kept
}

///|
fn TerminalScreen::dispatch_csi(
  self : TerminalScreen,
  code : Char,
  params_text : String,
) -> Unit {
  let numbers = terminal_csi_numbers(params_text)
  let first = if numbers.length() > 0 { numbers[0] } else { 0 }
  let count = if first == 0 { 1 } else { first }
  match code {
    'm' => self.apply_sgr_text(params_text)
    'A' => self.move_cursor(-count, 0)
    'B' => self.move_cursor(count, 0)
    'C' => self.move_cursor(0, count)
    'D' => self.move_cursor(0, -count)
    'E' => {
      self.cursor_row = (self.cursor_row + count).min(self.rows - 1)
      self.cursor_col = 0
      self.wrap_pending = false
    }
    'F' => {
      self.cursor_row = (self.cursor_row - count).max(0)
      self.cursor_col = 0
      self.wrap_pending = false
    }
    'G' => self.set_cursor(self.cursor_row, first - 1)
    'd' => self.set_cursor(first - 1, self.cursor_col)
    'e' => self.move_cursor(count, 0)
    'H' => {
      let row = if numbers.length() > 0 && numbers[0] > 0 {
        numbers[0] - 1
      } else {
        0
      }
      let col = if numbers.length() > 1 && numbers[1] > 0 {
        numbers[1] - 1
      } else {
        0
      }
      self.set_cursor(row, col)
    }
    'f' => {
      let row = if numbers.length() > 0 && numbers[0] > 0 {
        numbers[0] - 1
      } else {
        0
      }
      let col = if numbers.length() > 1 && numbers[1] > 0 {
        numbers[1] - 1
      } else {
        0
      }
      self.set_cursor(row, col)
    }
    'J' => self.erase_display(first)
    'K' => self.erase_row(self.cursor_row, first)
    'L' => self.insert_lines(count)
    'M' => self.delete_lines(count)
    'P' => self.delete_chars(count)
    '@' => self.insert_chars(count)
    'X' =>
      self.erase_cells(
        self.cursor_row,
        self.cursor_col,
        self.cursor_col + count,
      )
    'S' => self.scroll_up(count)
    'T' => self.scroll_down(count)
    's' => self.save_cursor()
    'u' => self.restore_cursor()
    'h' => self.set_private_modes(params_text, true)
    'l' => self.set_private_modes(params_text, false)
    'r' => {
      let top = if numbers.length() > 0 && numbers[0] > 0 {
        numbers[0] - 1
      } else {
        0
      }
      let bottom = if numbers.length() > 1 && numbers[1] > 0 {
        numbers[1] - 1
      } else {
        self.rows - 1
      }
      let top = top.max(0).min(self.rows - 1)
      let bottom = bottom.max(0).min(self.rows - 1)
      if top < bottom {
        self.scroll_top = top
        self.scroll_bottom = bottom
      } else {
        self.scroll_top = 0
        self.scroll_bottom = self.rows - 1
      }
      self.set_cursor(0, 0)
      self.wrap_pending = false
    }
    _ => ()
  }
}

///|
fn TerminalScreen::set_private_modes(
  self : TerminalScreen,
  params_text : String,
  enabled : Bool,
) -> Unit {
  let numbers = terminal_csi_numbers(params_text)
  for number in numbers {
    if number == 7 {
      self.autowrap = enabled
    } else if number == 25 {
      self.cursor_visible = enabled
    } else if number == 1049 || number == 47 || number == 1047 {
      if enabled {
        self.enter_alt_screen()
      } else {
        self.leave_alt_screen()
      }
    }
  }
}

///|
fn TerminalScreen::dispatch_escape(self : TerminalScreen, code : Char) -> Unit {
  match code {
    '7' => self.save_cursor()
    '8' => self.restore_cursor()
    'D' => self.advance_line()
    'E' => {
      self.advance_line()
      self.cursor_col = 0
    }
    'M' => self.scroll_down(1)
    'c' => {
      self.cells = []
      for _ in 0..<self.rows {
        self.cells.push(terminal_blank_row(self.cols))
      }
      self.row_wrapped = terminal_repeat_bool(false, self.rows)
      self.cursor_row = 0
      self.cursor_col = 0
      self.wrap_pending = false
      self.scroll_top = 0
      self.scroll_bottom = self.rows - 1
      self.reset_pen()
    }
    _ => ()
  }
}

///|
fn TerminalScreen::process_char(self : TerminalScreen, ch : Char) -> Unit {
  match self.parser_mode {
    Ground =>
      if ch == '\u{1b}' {
        self.parser_mode = Escape
      } else if ch == '\n' {
        self.advance_line()
      } else if ch == '\r' {
        self.carriage_return()
      } else if ch == '\b' {
        self.backspace()
      } else if ch == '\t' {
        self.tab()
      } else if ch == '\u{07}' {
        ()
      } else if ch.to_int() < 0x20 {
        ()
      } else {
        self.put_char(ch)
      }
    Escape =>
      if ch == '[' {
        self.parser_mode = Csi
        self.csi_params = ""
      } else if ch == ']' || ch == 'P' || ch == '^' || ch == '_' {
        self.parser_mode = Osc
      } else if ch == '(' || ch == ')' || ch == '*' || ch == '+' {
        self.parser_mode = Charset
      } else if ch == '%' || ch == '#' {
        self.parser_mode = Charset
      } else {
        self.parser_mode = Ground
        self.dispatch_escape(ch)
      }
    Csi => {
      let code = ch.to_int()
      if code >= 0x40 && code <= 0x7E {
        self.parser_mode = Ground
        self.dispatch_csi(ch, self.csi_params)
      } else if code >= 0x20 && code <= 0x3F {
        self.csi_params = self.csi_params + ch.to_string()
      } else if code < 0x20 || code > 0x7E {
        self.parser_mode = Ground
      }
    }
    Charset => self.parser_mode = Ground
    Osc =>
      if ch == '\u{07}' {
        self.parser_mode = Ground
      } else if ch == '\u{1b}' {
        self.parser_mode = OscEscape
      }
    OscEscape =>
      if ch == '\\' {
        self.parser_mode = Ground
      } else {
        self.parser_mode = Osc
      }
  }
}

///|
/// Feed one raw PTY chunk. Escape sequences and UTF-8 characters may straddle
/// chunks; both the parser state and the undecoded tail survive between calls.
pub fn TerminalScreen::feed(self : TerminalScreen, data : Bytes) -> Unit {
  let combined = self.pending + data
  let cut = incomplete_tail_start(combined)
  let text = if cut > 0 { @utf8.decode_lossy(combined[:cut]) } else { "" }
  self.pending = if cut < combined.length() {
    Bytes::from_iter(combined[cut:].iter())
  } else {
    Bytes::make(0, b'\x00')
  }
  for ch in text {
    self.process_char(ch)
  }
}

///|
pub fn TerminalScreen::flush(self : TerminalScreen) -> Unit {
  if self.pending.length() == 0 {
    return
  }
  let text = @utf8.decode_lossy(self.pending)
  self.pending = Bytes::make(0, b'\x00')
  for ch in text {
    self.process_char(ch)
  }
}

///|
/// Write plain text into the screen (used by local notices). Control bytes in
/// the string are processed as terminal commands, so callers can pass a line
/// ending if they need one.
pub fn TerminalScreen::write_text(self : TerminalScreen, text : String) -> Unit {
  for ch in text {
    self.process_char(ch)
  }
}

///|
/// Append one whole notice line at the current cursor, independent of whatever
/// partial line the shell had drawn.
pub fn TerminalScreen::push_line(self : TerminalScreen, text : String) -> Unit {
  if self.cursor_col > 0 || self.wrap_pending {
    self.carriage_return()
    self.advance_line()
  }
  for ch in text {
    self.put_char(ch)
  }
  self.carriage_return()
  self.advance_line()
}

///|
pub fn TerminalScreen::clear(self : TerminalScreen) -> Unit {
  self.cells = []
  for _ in 0..<self.rows {
    self.cells.push(terminal_blank_row(self.cols))
  }
  self.row_wrapped = terminal_repeat_bool(false, self.rows)
  self.scrollback = []
  self.cursor_row = 0
  self.cursor_col = 0
  self.wrap_pending = false
  self.cursor_visible = true
  self.scroll_top = 0
  self.scroll_bottom = self.rows - 1
  self.reset_pen()
}

///|
/// Resize the grid to match the pane. Width changes crop or pad each live row;
/// height changes move the top rows into scrollback so the prompt stays on the
/// bottom row, which is what a user sees when dragging a split seam.
pub fn TerminalScreen::resize(
  self : TerminalScreen,
  cols : Int32,
  rows : Int32,
) -> Unit {
  let cols = cols.max(8).min(400)
  let rows = rows.max(2).min(200)
  if cols == self.cols && rows == self.rows {
    return
  }
  let old_rows = self.rows
  terminal_grid_crop_width(self.cells, cols)
  if self.alt_screen && self.alt_saved_cells.length() > 0 {
    terminal_grid_crop_width(self.alt_saved_cells, cols)
  }
  if rows < old_rows {
    let removed = old_rows - rows
    for index in 0..<removed {
      if !self.alt_screen {
        let line = terminal_compact_row(
          self.cells[index],
          self.row_wrapped[index],
        )
        // Shrinking an empty grid must not manufacture blank history. Only
        // rows that actually carry output move into scrollback.
        if terminal_line_has_content(line) {
          self.push_scrollback(line)
        }
      } else if self.alt_saved_cells.length() == old_rows {
        let line = terminal_compact_row(
          self.alt_saved_cells[index],
          self.alt_saved_wrapped[index],
        )
        if terminal_line_has_content(line) {
          self.push_scrollback(line)
        }
      }
    }
    let (kept, kept_wrapped) = terminal_grid_take_rows(
      self.cells,
      self.row_wrapped,
      removed,
    )
    self.cells = kept
    self.row_wrapped = kept_wrapped
    self.cursor_row = (self.cursor_row - removed).max(0)
    if self.alt_screen && self.alt_saved_cells.length() == old_rows {
      let (saved, saved_wrapped) = terminal_grid_take_rows(
        self.alt_saved_cells,
        self.alt_saved_wrapped,
        removed,
      )
      self.alt_saved_cells = saved
      self.alt_saved_wrapped = saved_wrapped
      self.alt_cursor_row = (self.alt_cursor_row - removed).max(0)
    }
  } else if rows > old_rows {
    for _ in old_rows..<rows {
      self.cells.push(terminal_blank_row(cols))
      self.row_wrapped.push(false)
    }
    if self.alt_screen && self.alt_saved_cells.length() == old_rows {
      for _ in old_rows..<rows {
        self.alt_saved_cells.push(terminal_blank_row(cols))
        self.alt_saved_wrapped.push(false)
      }
    }
  }
  self.cols = cols
  self.rows = rows
  self.cursor_row = self.cursor_row.max(0).min(rows - 1)
  self.cursor_col = self.cursor_col.max(0).min(cols - 1)
  self.alt_cursor_row = self.alt_cursor_row.max(0).min(rows - 1)
  self.alt_cursor_col = self.alt_cursor_col.max(0).min(cols - 1)
  if self.cursor_col >= cols - 1 && self.wrap_pending {
    self.cursor_col = cols - 1
    self.wrap_pending = false
  }
  self.scroll_top = 0
  self.scroll_bottom = rows - 1
}
