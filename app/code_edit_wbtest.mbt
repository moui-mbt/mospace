///|
test "code match ranges are case-insensitive and character-indexed" {
  let ranges = code_match_ranges("temp TEMP temp", "TEMP")
  assert_eq(ranges.length(), 3)
  assert_eq(ranges[0].start, 0)
  assert_eq(ranges[0].end, 4)
  assert_eq(ranges[1].start, 5)
  assert_eq(ranges[2].start, 10)
  let unicode = code_match_ranges("行号 行号", "行号")
  assert_eq(unicode.length(), 2)
  assert_eq(unicode[0].start, 0)
  assert_eq(unicode[1].start, 3)
  assert_eq(code_match_ranges("anything", "").length(), 0)
}

///|
test "code edit projection carries line numbers and source ranges" {
  let source = "fn a() {\n  let x = 1\n}\n"
  let document = code_edit_document("tmp/edit.mbt", source, "", -1, -1)
  assert_eq(document.blocks.length(), 4)
  let first = document.blocks[0]
  assert_eq(first.prefix, "1  ")
  assert_eq(first.content_range.unwrap().start, 0)
  assert_eq(first.content_range.unwrap().end, 8)
  let second = document.blocks[1]
  assert_eq(second.prefix, "2  ")
  assert_eq(second.content_range.unwrap().start, 9)
  assert_eq(second.content_range.unwrap().end, 20)
  let last = document.blocks[3]
  assert_eq(last.prefix, "4  ")
  assert_eq(last.content_range.unwrap().start, 23)
  assert_eq(last.content_range.unwrap().end, 23)
}

///|
test "code lines keep the source line count around a trailing newline" {
  let lines = code_lines("tmp/linecount.mbt", "fn a() {\n}\n")
  assert_eq(lines.length(), 3)
  assert_eq(lines[1].number, 2)
  assert_eq(lines[2].number, 3)
  assert_eq(lines[2].runs.length(), 0)
}

///|
test "code edit projection marks find hits inside syntax runs" {
  let document = code_edit_document(
    "tmp/find.mbt", "let temp = temp + 1\n", "temp", -1, -1,
  )
  let mut highlighted = 0
  for run in document.blocks[0].runs {
    if run.background is Some(_) {
      highlighted = highlighted + 1
      assert_eq(run.text, "temp")
    }
  }
  assert_eq(highlighted, 2)
}
