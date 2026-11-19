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
