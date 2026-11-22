///|
test "screen prints text and advances rows on newline" {
  let screen = TerminalScreen::new(cols=20, rows=4)
  screen.feed(@utf8.encode("hello\r\nworld"))
  assert_eq(screen.row_text(0), "hello")
  assert_eq(screen.row_text(1), "world")
  assert_eq(screen.cursor_line(), 1)
}

///|
test "screen wraps at the column count and marks the row" {
  let screen = TerminalScreen::new(cols=8, rows=3)
  screen.feed(@utf8.encode("abcdefghi"))
  assert_eq(screen.row_text(0), "abcdefgh")
  assert_eq(screen.row_text(1), "i")
  assert_true(screen.line_at(0).wrapped)
  assert_false(screen.line_at(1).wrapped)
}

///|
test "screen keeps SGR colour runs instead of flattening them" {
  let screen = TerminalScreen::new(cols=30, rows=3)
  screen.feed(@utf8.encode("\u{1b}[31mred\u{1b}[0m plain"))
  let line = screen.line_at(0)
  assert_eq(line.runs.length(), 2)
  assert_eq(line.runs[0].text, "red")
  assert_eq(line.runs[0].style.fg, 1)
  assert_eq(line.runs[1].text, " plain")
  assert_eq(line.runs[1].style.fg, DEFAULT_TERMINAL_COLOR)
}

///|
test "screen supports 256-colour and truecolour SGR" {
  let screen = TerminalScreen::new(cols=30, rows=3)
  screen.feed(@utf8.encode("\u{1b}[38;5;196mred\u{1b}[38;2;255;0;128mrgb"))
  let line = screen.line_at(0)
  assert_eq(line.runs[0].style.fg, 196)
  assert_eq(line.runs[1].style.fg, TRUE_COLOR_BASE | 0xFF0080)
}

///|
test "screen places the cursor from CSI H and CSI A/B/C/D" {
  let screen = TerminalScreen::new(cols=20, rows=5)
  screen.feed(@utf8.encode("\u{1b}[2;3Habc"))
  assert_eq(screen.row_text(1), "  abc")
  assert_eq(screen.cursor_line(), 1)
  assert_eq(screen.cursor_col(), 5)
  screen.feed(@utf8.encode("\u{1b}[1A\u{1b}[1Gxy"))
  assert_eq(screen.row_text(0), "xy")
  assert_eq(screen.cursor_line(), 0)
}

///|
test "carriage return overwrites from column zero" {
  let screen = TerminalScreen::new(cols=20, rows=3)
  screen.feed(@utf8.encode("working...\rdone"))
  assert_eq(screen.row_text(0), "doneing...")
}

///|
test "erase line and erase display clear cells" {
  let screen = TerminalScreen::new(cols=10, rows=3)
  screen.feed(@utf8.encode("abc\rdone\u{1b}[K"))
  assert_eq(screen.row_text(0), "done")
  screen.feed(@utf8.encode("\u{1b}[2J"))
  assert_eq(screen.row_text(0), "")
  assert_eq(screen.row_text(1), "")
}

///|
test "scrollback keeps lines that leave the top of the screen" {
  let screen = TerminalScreen::new(cols=10, rows=3)
  screen.feed(@utf8.encode("1\r\n2\r\n3\r\n4\r\n"))
  assert_eq(screen.scrollback_count(), 2)
  assert_eq(screen.row_text(0), "1")
  assert_eq(screen.row_text(1), "2")
  assert_eq(screen.row_text(2), "3")
  assert_eq(screen.row_text(3), "4")
}

///|
test "resizing width crops rows and resizing height moves top rows to scrollback" {
  let screen = TerminalScreen::new(cols=12, rows=4)
  screen.feed(@utf8.encode("123456789012\r\n2\r\n3\r\n4"))
  screen.resize(8, 3)
  assert_eq(screen.cols(), 8)
  assert_eq(screen.rows(), 3)
  assert_eq(screen.row_text(0), "12345678")
  assert_true(screen.scrollback_count() >= 1)
  assert_eq(screen.row_text(screen.scrollback_count()), "2")
}

///|
test "alternate screen restores the shell screen on exit" {
  let screen = TerminalScreen::new(cols=20, rows=3)
  screen.feed(@utf8.encode("shell"))
  screen.feed(@utf8.encode("\u{1b}[?1049hALT"))
  assert_eq(screen.row_text(0), "ALT")
  screen.feed(@utf8.encode("\u{1b}[?1049l"))
  assert_eq(screen.row_text(0), "shell")
}

///|
test "full-screen clear and cursor home match a shell clear" {
  let screen = TerminalScreen::new(cols=10, rows=3)
  screen.feed(@utf8.encode("old\r\nlines"))
  screen.feed(@utf8.encode("\u{1b}[H\u{1b}[2Jnew"))
  assert_eq(screen.row_text(0), "new")
  assert_eq(screen.row_text(1), "")
}

///|
test "wide characters occupy two cells" {
  let screen = TerminalScreen::new(cols=6, rows=2)
  screen.feed(@utf8.encode("你好"))
  assert_eq(screen.row_text(0), "你好")
  screen.feed(@utf8.encode("!"))
  assert_eq(screen.row_text(0), "你好!")
  assert_eq(screen.cursor_col(), 5)
}

///|
test "notices land on their own line" {
  let screen = TerminalScreen::new(cols=30, rows=4)
  screen.feed(@utf8.encode("prompt$ "))
  screen.push_line("● session started")
  assert_eq(screen.row_text(0), "prompt$")
  assert_eq(screen.row_text(1), "● session started")
  assert_eq(screen.cursor_line(), 2)
}

///|
test "partial scroll region scrolls only its rows and leaves no history" {
  let screen = TerminalScreen::new(cols=10, rows=5)
  screen.feed(@utf8.encode("1\r\n2\r\n3\r\n4\r\n5"))
  screen.feed(@utf8.encode("\u{1b}[2;4r"))
  screen.feed(@utf8.encode("\u{1b}[4;1H\nX"))
  assert_eq(screen.row_text(0), "1")
  assert_eq(screen.row_text(1), "3")
  assert_eq(screen.row_text(2), "4")
  assert_eq(screen.row_text(3), "X")
  assert_eq(screen.row_text(4), "5")
  assert_eq(screen.scrollback_count(), 0)
}

///|
test "insert lines stays inside the scroll region" {
  let screen = TerminalScreen::new(cols=10, rows=5)
  screen.feed(@utf8.encode("1\r\n2\r\n3\r\n4\r\n5"))
  screen.feed(@utf8.encode("\u{1b}[2;4r"))
  screen.feed(@utf8.encode("\u{1b}[2;1H\u{1b}[2L"))
  assert_eq(screen.row_text(0), "1")
  assert_eq(screen.row_text(1), "")
  assert_eq(screen.row_text(2), "")
  assert_eq(screen.row_text(3), "2")
  assert_eq(screen.row_text(4), "5")
}

///|
test "full-screen scrolling in the alternate screen leaves no history" {
  let screen = TerminalScreen::new(cols=10, rows=3)
  screen.feed(@utf8.encode("shell"))
  screen.feed(@utf8.encode("\u{1b}[?1049h"))
  screen.feed(@utf8.encode("a\r\nb\r\nc\r\nd"))
  assert_eq(screen.scrollback_count(), 0)
  screen.feed(@utf8.encode("\u{1b}[?1049l"))
  assert_eq(screen.row_text(0), "shell")
}

///|
test "alternate screen restores its main grid after a resize" {
  let screen = TerminalScreen::new(cols=10, rows=4)
  screen.feed(@utf8.encode("shell"))
  screen.feed(@utf8.encode("\u{1b}[?1049hALT"))
  screen.resize(8, 6)
  assert_eq(screen.row_text(0), "ALT")
  screen.feed(@utf8.encode("\u{1b}[?1049l"))
  assert_eq(screen.row_text(0), "shell")
  assert_eq(screen.rows(), 6)
}

///|
test "a full row wraps on the next glyph without losing the last cell" {
  let screen = TerminalScreen::new(cols=8, rows=3)
  screen.feed(@utf8.encode("abcdefgh"))
  assert_eq(screen.row_text(0), "abcdefgh")
  // The public column is display-ready: a parked cursor stays on the last
  // cell even though the internal pending-wrap column is one past it.
  assert_eq(screen.cursor_col(), 7)
  screen.feed(@utf8.encode("i"))
  assert_eq(screen.row_text(1), "i")
  assert_eq(screen.cursor_line(), 1)
  assert_eq(screen.cursor_col(), 1)
}

///|
test "screen supports colon-form extended colours and underline styles" {
  let screen = TerminalScreen::new(cols=30, rows=3)
  screen.feed(
    @utf8.encode("\u{1b}[38:2::255:0:128mrgb\u{1b}[48:5:22mbg\u{1b}[4:3munder"),
  )
  let line = screen.line_at(0)
  assert_eq(line.runs[0].style.fg, TRUE_COLOR_BASE | 0xFF0080)
  assert_eq(line.runs[1].style.bg, 22)
  assert_true(line.runs[2].style.underline)
}
