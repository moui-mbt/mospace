///|
test "text decoding preserves BOM and line ending intent" {
  let lf = @filesystem.decode_text(b"hello\nworld\n")
  assert_eq(lf.text, "hello\nworld\n")
  assert_eq(lf.encoding, @filesystem.Utf8)
  assert_eq(lf.line_ending, @filesystem.Lf)

  let crlf_bytes : Bytes = [b'h', b'i', b'\r', b'\n', b'x']
  let crlf = @filesystem.decode_text(crlf_bytes)
  assert_eq(crlf.text, "hi\nx")
  assert_eq(crlf.line_ending, @filesystem.CrLf)

  let bom_bytes : Bytes = [b'\xEF', b'\xBB', b'\xBF', b'a']
  let bom = @filesystem.decode_text(bom_bytes)
  assert_eq(bom.text, "a")
  assert_eq(bom.encoding, @filesystem.Utf8Bom)
}

///|
test "invalid utf8 is rejected rather than replaced" {
  let invalid : Bytes = [b'\xFF', b'\xFE']
  try {
    ignore(@filesystem.decode_text(invalid))
    fail("expected invalid UTF-8 to be rejected")
  } catch {
    @filesystem.FsError::InvalidUtf8(_) => ()
    _ => fail("unexpected error kind")
  }
}

///|
test "encoding round trips BOM and CRLF" {
  let text = "第一行\nsecond\n"
  let bytes = @filesystem.encode_text(
    text,
    @filesystem.Utf8Bom,
    @filesystem.CrLf,
  )
  let decoded = @filesystem.decode_text(bytes)
  assert_eq(decoded.text, text)
  assert_eq(decoded.encoding, @filesystem.Utf8Bom)
  assert_eq(decoded.line_ending, @filesystem.CrLf)
}

///|
test "mixed line endings are detected and reported" {
  let (text, eol, lone_cr) = @filesystem.normalize_line_endings("a\r\nb\nc\rd")
  assert_eq(text, "a\nb\nc\nd")
  assert_eq(eol, @filesystem.Lf)
  assert_true(lone_cr)
}

///|
test "absolute path construction rejects escapes" {
  assert_eq(
    @filesystem.absolute_path("/tmp/vault", "notes/a.md"),
    "/tmp/vault/notes/a.md",
  )
  assert_eq(@filesystem.absolute_path("/tmp/vault/", ""), "/tmp/vault")
  try {
    ignore(@filesystem.absolute_path("/tmp/vault", "../secret"))
    fail("expected escape to be rejected")
  } catch {
    @filesystem.FsError::OutsideWorkspace(_) => ()
    _ => fail("unexpected error kind")
  }
  assert_eq(
    @filesystem.relative_to_root("/tmp/vault", "/tmp/vault/notes/a.md"),
    Some("notes/a.md"),
  )
  assert_eq(@filesystem.relative_to_root("/tmp/vault", "/tmp/other/a.md"), None)
}

///|
test "save decisions distinguish fresh, unchanged, and conflicting disks" {
  let rev1 = @domain.content_revision("one")
  let rev2 = @domain.content_revision("two")
  let local_rev = @domain.content_revision("local")
  assert_eq(
    @filesystem.decide_write(rev1, Some(rev1), local_rev),
    @filesystem.Proceed,
  )
  assert_eq(
    @filesystem.decide_write(rev1, Some(local_rev), local_rev),
    @filesystem.Unchanged,
  )
  assert_eq(
    @filesystem.decide_write(rev1, Some(rev2), local_rev),
    @filesystem.Conflict,
  )
  assert_eq(
    @filesystem.decide_write(@domain.Revision::zero(), None, local_rev),
    @filesystem.Proceed,
  )
  assert_eq(
    @filesystem.decide_write(rev1, None, local_rev),
    @filesystem.Conflict,
  )
}

///|
test "watcher coalesces bursts and merges outcomes" {
  let state = @filesystem.WatcherState::new()
  state.ingest({ kind: @filesystem.Modified, path: "a.md", at_ms: 0, })
  state.ingest({ kind: @filesystem.Modified, path: "a.md", at_ms: 10, })
  state.ingest({ kind: @filesystem.Created, path: "b.md", at_ms: 20, })
  assert_true(state.drain(25, 50, 500) is None)
  let batch = state.drain(80, 50, 500).unwrap()
  assert_eq(batch.changes.length(), 2)
  assert_false(batch.needs_rescan)
}

///|
test "watcher overflow requests a rescan" {
  let state = @filesystem.WatcherState::new()
  state.ingest({ kind: @filesystem.Overflow, path: "", at_ms: 0, })
  let batch = state.drain(1000, 10, 100).unwrap()
  assert_true(batch.needs_rescan)
  assert_eq(batch.changes.length(), 0)
}

///|
test "delete then create is a modification" {
  assert_eq(
    @filesystem.merge_watch_kind(@filesystem.Removed, @filesystem.Created),
    @filesystem.Modified,
  )
  assert_eq(
    @filesystem.merge_watch_kind(@filesystem.Created, @filesystem.Modified),
    @filesystem.Created,
  )
  assert_eq(
    @filesystem.merge_watch_kind(@filesystem.Created, @filesystem.Removed),
    @filesystem.Removed,
  )
}

///|
test "preview decoding trims a partial trailing glyph" {
  // 你好世 in UTF-8, cut in the middle of 世.
  let bytes : Bytes = [
    b'\xE4', b'\xBD', b'\xA0', b'\xE5', b'\xA5', b'\xBD', b'\xE4',
  ]
  let loaded = @filesystem.loaded_text_file("notes/big.md", bytes, 81L, true) catch {
    err => fail("preview decode failed: \{err}")
  }
  assert_eq(loaded.text, "你好")
  assert_eq(loaded.size, 81L)
  assert_true(loaded.truncated)
  assert_eq(loaded.encoding, @filesystem.Utf8)
  // A full read keeps strict decoding: an incomplete tail is still rejected.
  try {
    ignore(@filesystem.loaded_text_file("notes/bad.md", bytes, 7L, false))
    fail("expected strict decoding to reject the partial tail")
  } catch {
    @filesystem.FsError::InvalidUtf8(_) => ()
    _ => fail("unexpected error kind")
  }
}
