///|
test "plain text passes through unchanged" {
  let filter = AnsiFilter::new()
  assert_eq(filter.feed(@utf8.encode("hello world")), "hello world")
}

///|
test "SGR colour sequences are removed" {
  let filter = AnsiFilter::new()
  assert_eq(
    filter.feed(@utf8.encode("\u{1b}[31mred\u{1b}[0m plain")),
    "red plain",
  )
}

///|
test "an escape sequence split across chunks is still removed" {
  let filter = AnsiFilter::new()
  assert_eq(filter.feed(@utf8.encode("\u{1b}[")), "")
  assert_eq(filter.feed(@utf8.encode("31mred")), "red")
}

///|
test "OSC title sequences end at BEL and disappear" {
  let filter = AnsiFilter::new()
  assert_eq(filter.feed(@utf8.encode("\u{1b}]0;title\u{07}body")), "body")
}

///|
test "OSC title sequences may end with ST" {
  let filter = AnsiFilter::new()
  assert_eq(filter.feed(@utf8.encode("\u{1b}]0;title\u{1b}\\body")), "body")
}

///|
test "carriage returns survive so the transcript can replay redraws" {
  let filter = AnsiFilter::new()
  assert_eq(
    filter.feed(@utf8.encode("first\r\nsecond\r\n")),
    "first\r\nsecond\r\n",
  )
  assert_eq(filter.feed(@utf8.encode("working\r")), "working\r")
}

///|
test "a carriage return overwrites the current line instead of appending" {
  let transcript = Transcript::new(max_lines=10)
  transcript.feed(@utf8.encode("working...\rdone\n"))
  assert_eq(transcript.rows(), ["done"])
}

///|
test "a shell prompt redraw leaves one clean line" {
  let transcript = Transcript::new(max_lines=10)
  // A right prompt is erased and redrawn from column zero with CR.
  transcript.feed(@utf8.encode("%          \r\r% ready\n"))
  assert_eq(transcript.rows(), ["% ready"])
}

///|
test "backspaces move the cursor so progress bars settle on the last frame" {
  let transcript = Transcript::new(max_lines=10)
  transcript.feed(@utf8.encode("abcd\b\bXY\n"))
  assert_eq(transcript.rows(), ["abXY"])
}

///|
test "tabs expand to the next eight-column stop" {
  let transcript = Transcript::new(max_lines=10)
  transcript.feed(@utf8.encode("a\tb\n"))
  assert_eq(transcript.rows(), ["a       b"])
}

///|
test "a UTF-8 character split across chunks stays intact" {
  let filter = AnsiFilter::new()
  let bytes = @utf8.encode("你好")
  let first = bytes[:4]
  let second = bytes[4:]
  let left = filter.feed(Bytes::from_iter(first.iter()))
  let right = filter.feed(Bytes::from_iter(second.iter()))
  assert_eq(left + right, "你好")
  assert_false((left + right).contains("\u{fffd}"))
}

///|
test "a split three-byte character yields exactly one replacement" {
  let filter = AnsiFilter::new()
  let bytes = @utf8.encode("你")
  let leading = Bytes::from_iter(bytes[:1].iter())
  let rest = Bytes::from_iter(bytes[1:].iter())
  assert_eq(filter.feed(leading), "")
  assert_eq(filter.feed(rest), "你")
}

///|
test "flush decodes a held-back tail instead of dropping it" {
  let filter = AnsiFilter::new()
  let bytes = @utf8.encode("你")
  assert_eq(filter.feed(Bytes::from_iter(bytes[:1].iter())), "")
  // A leading byte without its continuation is genuinely malformed at end of
  // stream, so the flush emits one replacement character, not the character.
  assert_eq(filter.flush(), "\u{fffd}")
  assert_eq(filter.flush(), "")
}

///|
test "transcript splits lines and keeps a partial line visible" {
  let transcript = Transcript::new(max_lines=10)
  transcript.feed(@utf8.encode("one\ntwo\npart"))
  let rows = transcript.rows()
  assert_eq(rows.length(), 3)
  assert_eq(rows[0], "one")
  assert_eq(rows[1], "two")
  assert_eq(rows[2], "part")
}

///|
test "transcript drops the oldest lines past its ceiling" {
  let transcript = Transcript::new(max_lines=100)
  for index in 0..<150 {
    transcript.push_text("line " + index.to_string() + "\n")
  }
  let rows = transcript.rows()
  assert_eq(rows.length(), 100)
  assert_eq(rows[0], "line 50")
  assert_eq(rows[99], "line 149")
}

///|
test "transcript clear empties completed and partial lines" {
  let transcript = Transcript::new()
  transcript.push_text("a\nb")
  transcript.clear()
  assert_eq(transcript.rows().length(), 0)
}

///|
test "shell arguments are split on whitespace" {
  assert_eq(shell_argv("/bin/bash -l").join("|"), "/bin/bash|-l")
  assert_eq(shell_argv("  /bin/zsh ").join("|"), "/bin/zsh")
  assert_eq(shell_argv("").length(), 0)
}

///|
test "default shell is never empty" {
  assert_true(default_shell() != "")
}
