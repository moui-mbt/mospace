///|
test "workspace tags aggregate counts case-insensitively" {
  let index = @index.SearchIndex::new()
  let a = "---\ntags: [架构, Design]\n---\n# A\n\n#架构"
  let b = "---\ntags: [design]\n---\n# B\n\n#写作"
  index.upsert(
    @index.extract_markdown("notes/a.md", a, @domain.content_revision(a)),
  )
  index.upsert(
    @index.extract_markdown("notes/b.md", b, @domain.content_revision(b)),
  )
  let tags = workspace_tags(index)
  assert_eq(tags.length(), 3)
  assert_eq(tags[0].tag, "Design")
  assert_eq(tags[0].count, 2)
  let names : Array[String] = []
  for tag in tags {
    names.push(tag.tag)
  }
  assert_true(names.contains("架构"))
  assert_true(names.contains("写作"))
}

///|
test "active outline index follows the caret" {
  let items : Array[@moui_richtext.MarkdownEditorOutlineItem] = [
    { level: 1, title: "A", source_start: 0, },
    { level: 2, title: "B", source_start: 10, },
    { level: 2, title: "C", source_start: 20, },
  ]
  assert_eq(active_outline_index(items, 0), 0)
  assert_eq(active_outline_index(items, 9), 0)
  assert_eq(active_outline_index(items, 10), 1)
  assert_eq(active_outline_index(items, 100), 2)
  let empty : Array[@moui_richtext.MarkdownEditorOutlineItem] = []
  assert_eq(active_outline_index(empty, 5), -1)
}

///|
test "code outline lists top-level declarations and skips locals" {
  let source = "///|\npub fn alpha(x : Int) -> Int { x }\n\n///|\npriv struct Widget { value : Int }\n\n///|\npub enum Mode { A B }\n\n///|\nlet helper = 1\n\n///|\ntest \"alpha works\" {\n  let local = 2\n}\n\n///|\npub extend Widget with @x.Y::{to_repr}\n"
  let items = code_outline(source)
  assert_eq(items.length(), 6)
  assert_eq(items[0].label, "alpha")
  assert_eq(items[0].line, 2)
  assert_true(items[0].kind is OutlineFn)
  assert_eq(items[1].label, "Widget")
  assert_eq(items[1].line, 5)
  assert_true(items[1].kind is OutlineType)
  assert_eq(items[2].label, "Mode")
  assert_eq(items[2].line, 8)
  assert_eq(items[3].label, "helper")
  assert_eq(items[3].line, 11)
  assert_true(items[3].kind is OutlineValue)
  assert_eq(items[4].label, "alpha works")
  assert_eq(items[4].line, 14)
  assert_true(items[4].kind is OutlineTest)
  assert_eq(items[5].label, "Widget · Y")
  assert_eq(items[5].line, 19)
  assert_true(items[5].kind is OutlineType)
}

///|
test "code outline disambiguates extensions by trait" {
  let source = "pub extend Widget with @moonbitlang/core/debug.Debug::{to_repr}\npub extend Widget with @moonbitlang/core/json.ToJson::{to_json}\npub extend Widget with Eq::{not_equal, equal}\n"
  let items = code_outline(source)
  assert_eq(items.length(), 3)
  assert_eq(items[0].label, "Widget · Debug")
  assert_eq(items[1].label, "Widget · ToJson")
  assert_eq(items[2].label, "Widget · Eq")
}

///|
test "code outline offset points at the first character of a line" {
  let source = "one\ntwo\n三行\n"
  assert_eq(code_offset_at_line(source, 0), 0)
  assert_eq(code_offset_at_line(source, 1), 0)
  assert_eq(code_offset_at_line(source, 2), 4)
  assert_eq(code_offset_at_line(source, 3), 8)
}
