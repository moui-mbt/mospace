///|
test "normalize relative paths across platform separators" {
  assert_eq(@domain.normalize_rel("notes/a.md"), "notes/a.md")
  assert_eq(@domain.normalize_rel("./notes//a.md"), "notes/a.md")
  assert_eq(@domain.normalize_rel("notes\\sub\\a.md"), "notes/sub/a.md")
  assert_eq(@domain.normalize_rel(""), "")
  assert_eq(@domain.normalize_rel("."), "")
  assert_eq(@domain.normalize_rel("notes/../a.md"), "a.md")
}

///|
test "normalize rejects escaping and absolute paths" {
  try {
    ignore(@domain.normalize_rel("../outside.md"))
    fail("expected escaping path to be rejected")
  } catch {
    @domain.PathError::PathError(_) => ()
    _ => fail("unexpected error kind")
  }
  try {
    ignore(@domain.normalize_rel("/etc/passwd"))
    fail("expected absolute path to be rejected")
  } catch {
    @domain.PathError::PathError(_) => ()
    _ => fail("unexpected error kind")
  }
  try {
    ignore(@domain.normalize_rel("C:\\Users\\a.md"))
    fail("expected Windows drive path to be rejected")
  } catch {
    @domain.PathError::PathError(_) => ()
    _ => fail("unexpected error kind")
  }
}

///|
test "parent, name, stem and extension" {
  assert_eq(@domain.parent_rel("notes/sub/a.md"), "notes/sub")
  assert_eq(@domain.parent_rel("a.md"), "")
  assert_eq(@domain.file_name("notes/sub/a.md"), "a.md")
  assert_eq(@domain.file_stem("notes/a.md"), "a")
  assert_eq(@domain.file_stem(".gitignore"), ".gitignore")
  assert_eq(@domain.file_extension("notes/a.md"), "md")
  assert_eq(@domain.file_extension(".gitignore"), "")
  assert_eq(@domain.file_extension_lower("Image.PNG"), "png")
  assert_true(@domain.is_markdown_path("notes/a.MD"))
  assert_false(@domain.is_markdown_path("notes/a.txt"))
}

///|
test "relative link computation" {
  assert_eq(@domain.relative_from("notes/sub", "notes/a.md"), "../a.md")
  assert_eq(@domain.relative_from("notes", "notes/sub/a.md"), "sub/a.md")
  assert_eq(@domain.relative_from("", "notes/a.md"), "notes/a.md")
  assert_eq(@domain.relative_from("notes", "notes/a.md"), "a.md")
}

///|
test "percent decoding keeps unicode and invalid escapes" {
  assert_eq(@domain.percent_decode("a%20b.md"), "a b.md")
  assert_eq(
    @domain.percent_decode("notes/%E8%AE%BE%E8%AE%A1.md"),
    "notes/设计.md",
  )
  assert_eq(@domain.percent_decode("100%.md"), "100%.md")
  assert_eq(@domain.percent_encode_path("a b#c.md"), "a%20b%23c.md")
}

///|
test "case keys detect collisions without changing paths" {
  assert_eq(
    @domain.path_case_key("Notes/API.md"),
    @domain.path_case_key("notes/api.md"),
  )
  assert_eq(@domain.normalize_rel("Notes/API.md"), "Notes/API.md")
}

///|
test "text comparison is lexicographic rather than length-first" {
  assert_true(@domain.compare_text("assets", "notes") < 0)
  assert_true(@domain.compare_text("notes", "assets") > 0)
  assert_eq(@domain.compare_text("a", "a"), 0)
  assert_true(@domain.compare_text("a", "aa") < 0)
}
