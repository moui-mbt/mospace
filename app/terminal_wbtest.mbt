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
  // 13 * 1.45 = 18.85 per row, and 220 - 30 - 34 - 40 = 116 points of viewport.
  model.terminal_transcript.push_line("$ /bin/bash")
  assert_eq(terminal_bottom_offset(model), 0.0)
  for index in 0..<20 {
    model.terminal_transcript.push_line("row " + index.to_string())
  }
  let expected = 21.0 * 18.85 - 116.0
  assert_true((terminal_bottom_offset(model) - expected).abs() < 0.001)
}
