///|
/// "Follow the newest output" must use the transcript's real bottom: the scroll
/// container applies a requested offset verbatim instead of clamping it, so a
/// placeholder offset scrolls every row out of the viewport and the panel looks
/// empty even though the transcript has content.
test "the follow offset matches the transcript's real bottom" {
  let queue : @aqueue.Queue[Job] = @aqueue.Queue::Queue(kind=Unbounded)
  let model = AppModel::new("/tmp/mospace-test", queue)
  model.terminal_height = 220.0
  model.settings = {
    ..model.settings,
    terminal: { ..model.settings.terminal, font_size: 13.0, },
  }
  // Each pane measures its own grid; this pane is eight rows tall, and
  // 13 * 1.45 = 18.85 points per row.
  let state = model.terminal_state(3)
  state.transcript.resize(100, 8)
  state.pane_height = 8.0 * 18.85
  state.transcript.push_line("$ /bin/bash")
  assert_eq(terminal_bottom_offset(model, state), 0.0)
  for index in 0..<20 {
    state.transcript.push_line("row " + index.to_string())
  }
  // 21 written rows plus the blank cursor row; 8 visible, 14 in scrollback.
  let expected = 14.0 * 18.85
  assert_true((terminal_bottom_offset(model, state) - expected).abs() < 0.001)
}

///|
/// The terminal does not advertise an IME session, so the host reports a typed
/// printable character only as a key event. The key name carries the character
/// and must reach the PTY; the old "defer to the text stream" rule dropped every
/// letter because this surface never received an IME commit.
test "printable keys carry their character to the PTY" {
  assert_eq(
    terminal_key_bytes(@core.KeyboardEvent::new(key="l", text=Some("l"))),
    "l",
  )
  assert_eq(
    terminal_key_bytes(@core.KeyboardEvent::new(key="Enter", text=Some("\r"))),
    "\r",
  )
  assert_eq(
    terminal_key_bytes(
      @core.KeyboardEvent::new(
        key="c",
        text=Some("c"),
        modifiers=@core.KeyModifiers::new(control=true),
      ),
    ),
    "\u{03}",
  )
  assert_eq(
    terminal_key_bytes(
      @core.KeyboardEvent::new(
        key="l",
        modifiers=@core.KeyModifiers::new(meta=true),
      ),
    ),
    "",
  )
  assert_eq(
    terminal_key_bytes(
      @core.KeyboardEvent::new(
        key="l",
        modifiers=@core.KeyModifiers::new(alt=true),
      ),
    ),
    "",
  )
}

///|
/// The pane header names the shell the way VS Code's terminal tab does: the
/// last path segment, not the absolute path the session actually runs.
test "the header shows the shell's short name" {
  assert_eq(terminal_shell_name("/bin/zsh"), "zsh")
  assert_eq(terminal_shell_name("zsh"), "zsh")
  assert_eq(terminal_shell_name("/usr/local/bin/fish"), "fish")
  assert_eq(terminal_shell_name(""), "")
}

///|
/// Committed text also reaches the PTY when a host does send an IME commit.
/// Composition previews stay out until the input method commits them.
test "only committed text reaches the PTY" {
  assert_eq(terminal_text_input(@core.TextInputEvent::InsertText("ls")), "ls")
  assert_eq(
    terminal_text_input(@core.TextInputEvent::CompositionEnd("你好")),
    "你好",
  )
  assert_eq(terminal_text_input(@core.TextInputEvent::CompositionStart), "")
}

///|
/// A selection's copy text follows the shell's character grid: multi-row
/// selections keep line breaks, a blank line survives as an empty line, and
/// trailing blanks on the last line are trimmed the way a terminal copy is.
test "terminal selection copies the dragged character grid" {
  let state = TerminalPaneState::new()
  state.transcript.push_line("alpha beta")
  state.transcript.push_line("second line")
  state.transcript.push_line("")
  state.transcript.push_line("tail")
  state.sel_active = true
  state.sel_anchor_row = 0
  state.sel_anchor_col = 0
  state.sel_focus_row = 3
  state.sel_focus_col = 3
  assert_eq(terminal_selection_text(state), "alpha beta\nsecond line\n\ntail")
}

///|
/// Dragging upward flips the anchor and focus, but the copied block is still
/// expressed top-to-bottom and left-to-right.
test "a reverse terminal drag copies in reading order" {
  let state = TerminalPaneState::new()
  state.transcript.push_line("alpha beta")
  state.transcript.push_line("second line")
  state.sel_active = true
  state.sel_anchor_row = 1
  state.sel_anchor_col = 5
  state.sel_focus_row = 0
  state.sel_focus_col = 6
  assert_eq(terminal_selection_text(state), "beta\nsecond")
}

///|
/// Wide glyphs occupy two cells, so a column span that ends mid-glyph must not
/// pull a half character into the copied text.
test "terminal selection slices wide glyphs by cell" {
  let state = TerminalPaneState::new()
  state.transcript.push_line("你好ab")
  state.sel_active = true
  state.sel_anchor_row = 0
  state.sel_anchor_col = 0
  state.sel_focus_row = 0
  state.sel_focus_col = 4
  assert_eq(terminal_selection_text(state), "你好a")
}
