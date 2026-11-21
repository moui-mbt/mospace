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
  // 13 * 1.45 = 18.85 per row, and 220 - 30 - 6 - 24 = 160 points of viewport.
  model.terminal_transcript.push_line("$ /bin/bash")
  assert_eq(terminal_bottom_offset(model), 0.0)
  for index in 0..<20 {
    model.terminal_transcript.push_line("row " + index.to_string())
  }
  let expected = 21.0 * 18.85 - 160.0
  assert_true((terminal_bottom_offset(model) - expected).abs() < 0.001)
}

///|
/// The host reports a typed character twice: as a keyboard event carrying
/// `text` and as an IME commit. Only the commit path may reach the PTY, or the
/// shell echoes every command doubled (`ls` → `lsls`).
test "printable keys defer to the text input stream" {
  assert_eq(
    terminal_key_bytes(@core.KeyboardEvent::new(key="l", text=Some("l"))),
    "",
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
}

///|
/// The text stream, not the key stream, owns printable characters. Composition
/// previews stay out of the PTY until the input method commits them.
test "only committed text reaches the PTY" {
  assert_eq(terminal_text_input(@core.TextInputEvent::InsertText("ls")), "ls")
  assert_eq(
    terminal_text_input(@core.TextInputEvent::CompositionEnd("你好")),
    "你好",
  )
  assert_eq(terminal_text_input(@core.TextInputEvent::CompositionStart), "")
}
