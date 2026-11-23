///|
test "markdown extraction captures headings, metadata and links" {
  let source =
    #|---
    #|title: 设计记录
    #|tags: [architecture, 中文]
    #|aliases: [设计, design]
    #|---
    #|
    #|# 保存流程
    #|
    #|参见 [[notes/协议#重试|协议设计]] 和 [实现](../src/save.mbt#L10)。
    #|
    #|```md
    #|[[不应建链]]
    #|```
    #|
    #|行内 `[[也不建链]]` 示例。
  let record = @index.extract_markdown(
    "notes/设计.md",
    source,
    @domain.content_revision(source),
  )
  assert_eq(record.title, "设计记录")
  assert_eq(record.tags, ["architecture", "中文"])
  assert_eq(record.aliases, ["设计", "design"])
  assert_eq(record.headings.length(), 1)
  assert_eq(record.headings[0].slug, "保存流程")
  assert_eq(record.links.length(), 2)
  assert_eq(record.links[0].kind, @domain.Wiki)
  assert_eq(record.links[0].target, "notes/协议")
  assert_eq(record.links[0].fragment, "重试")
  assert_eq(record.links[1].kind, @domain.Markdown)
  assert_eq(record.links[1].target, "../src/save.mbt")
  assert_eq(record.links[1].fragment, "L10")
}

///|
test "index resolves backlinks and broken references" {
  let index = @index.SearchIndex::new()
  let a = "# 协议\n\n[[设计]] 描述了保存。"
  let b = "# 设计\n\n参见 [[协议#重试]]。"
  let c = "# 孤立\n\n[[不存在]] 与 [外链](https://example.com)。"
  index.upsert(
    @index.extract_markdown("notes/协议.md", a, @domain.content_revision(a)),
  )
  index.upsert(
    @index.extract_markdown("notes/设计.md", b, @domain.content_revision(b)),
  )
  index.upsert(
    @index.extract_markdown("notes/孤立.md", c, @domain.content_revision(c)),
  )
  let backlinks = index.backlinks("notes/协议.md")
  assert_eq(backlinks.length(), 1)
  assert_eq(backlinks[0].source, "notes/设计.md")
  assert_eq(backlinks[0].occurrences.length(), 1)
  let broken = index.broken_links("notes/孤立.md")
  assert_eq(broken.length(), 1)
  assert_eq(broken[0].status, @domain.Missing)
  let outgoing = index.outgoing("notes/设计.md")
  assert_eq(outgoing.length(), 1)
}

///|
test "draft overlay overrides the saved snapshot" {
  let index = @index.SearchIndex::new()
  let saved = "# 旧标题\n\n旧内容"
  index.upsert(
    @index.extract_markdown("a.md", saved, @domain.content_revision(saved)),
  )
  let draft = "# 新标题\n\n新内容 [[b]]"
  index.set_draft(
    @index.extract_markdown("a.md", draft, @domain.content_revision(draft)),
  )
  assert_eq(index.get("a.md").unwrap().title, "新标题")
  let hits = @index.search(index, "新内容", 10)
  assert_eq(hits.length(), 1)
  let old_hits = @index.search(index, "旧内容", 10)
  assert_eq(old_hits.length(), 0)
  assert_eq(index.documents().length(), 1)
}

///|
test "search supports chinese text, filters and line numbers" {
  let index = @index.SearchIndex::new()
  let a =
    #|---
    #|tags: [架构]
    #|---
    #|# 保存
    #|
    #|第一行
    #|这里讨论保存流程和冲突处理。
  let b = "# 其他\n\n保存无关。"
  let c_code = "fn save() { read() }"
  index.upsert(
    @index.extract_markdown("notes/设计.md", a, @domain.content_revision(a)),
  )
  index.upsert(
    @index.extract_markdown("notes/other.md", b, @domain.content_revision(b)),
  )
  index.upsert(
    @index.extract_markdown(
      "src/save.mbt",
      c_code,
      @domain.content_revision(c_code),
    ),
  )
  let hits = @index.search(index, "保存", 10)
  assert_eq(hits.length(), 2)
  let all_hits = @index.search(index, "保存", 10)
  assert_eq(all_hits[0].path, "notes/设计.md")
  let filtered = @index.search(index, "保存 path:other", 10)
  assert_eq(filtered.length(), 1)
  assert_eq(filtered[0].path, "notes/other.md")
  let tag_hits = @index.search(index, "tag:架构", 10)
  assert_eq(tag_hits.length(), 1)
  let code_hits = @index.search(index, "type:code save", 10)
  assert_eq(code_hits.length(), 1)
  assert_eq(code_hits[0].path, "src/save.mbt")
}

///|
test "quick open ranks by fuzzy path" {
  let index = @index.SearchIndex::new()
  for path in ["notes/architecture.md", "notes/api.md", "src/archive.mbt"] {
    let text = "# " + path
    index.upsert(
      @index.extract_markdown(path, text, @domain.content_revision(text)),
    )
  }
  let hits = @index.quick_open(index, "arch", [], 10)
  for hit in hits {
    println(hit.path + " = " + hit.score.to_string())
  }
  assert_true(hits.length() >= 1)
  assert_eq(hits[0].path, "notes/architecture.md")
  let none = @index.quick_open(index, "zzz", [], 10)
  assert_eq(none.length(), 0)
}

///|
test "markdown extraction collects inline tags but ignores code and headings" {
  let source =
    #|---
    #|tags: [frontmatter]
    #|---
    #|# 标题不是标签
    #|
    #|正文 #知识管理 与 #设计/流程。
    #|
    #|行内 `#不是标签` 和链接 [锚点](https://example.com#fragment)。
    #|
    #|```md
    #|#代码块内也不是
    #|```
    #|
    #|C# 与 #2024 保持原样。
  let record = @index.extract_markdown(
    "notes/tags.md",
    source,
    @domain.content_revision(source),
  )
  assert_eq(record.tags, ["frontmatter", "知识管理", "设计/流程"])
}

///|
fn span_text(text : String, from : Int32, to : Int32) -> String {
  let chars = text.to_array()
  String::from_array(chars[from:to])
}

///|
fn index_of(text : String, needle : String) -> Int32 {
  let chars = text.to_array()
  let pat = needle.to_array()
  let mut i = 0
  while i + pat.length() <= chars.length() {
    let mut matched = true
    for j = 0; j < pat.length(); j = j + 1 {
      if chars[i + j] != pat[j] {
        matched = false
        break
      }
    }
    if matched {
      return i
    }
    i = i + 1
  }
  -1
}

///|
test "inline link spans are absolute offsets into the document" {
  let source =
    #|# 标题 [[h]]
    #|
    #|## 二级 [[h2]]
    #|
    #|段落 [[p]]
    #|
    #|- 列表 [[l]]
    #|
    #|> 引用 [[q]]
  let record = @index.extract_markdown(
    "notes/span.md",
    source,
    @domain.content_revision(source),
  )
  let expected = ["[[h]]", "[[h2]]", "[[p]]", "[[l]]", "[[q]]"]
  assert_eq(record.links.length(), expected.length())
  for i, link in record.links {
    let from = link.span_from
    let to = link.span_to
    assert_eq(span_text(source, from, to), expected[i])
    assert_eq(from, index_of(source, expected[i]))
  }
}

///|
test "backlink context is centered on the real link offset" {
  let readme =
    #|# MoSpace 演示工作区
    #|
    #|这是工作区的入口，说明目录结构与常用操作，并记录每日的写作约定与回顾流程。
    #|
    #|新增内容请先在收件箱里整理，再归档到对应的笔记。
    #|
    #|- 入口：[[产品设计]]
    #|- 记录：[[研究记录]]
  let design = "# 产品设计\n\n内容。"
  let notes = "# 研究记录\n\n内容。"
  let index = @index.SearchIndex::new()
  index.upsert(
    @index.extract_markdown(
      "README.md",
      readme,
      @domain.content_revision(readme),
    ),
  )
  index.upsert(
    @index.extract_markdown(
      "notes/产品设计.md",
      design,
      @domain.content_revision(design),
    ),
  )
  index.upsert(
    @index.extract_markdown(
      "notes/研究记录.md",
      notes,
      @domain.content_revision(notes),
    ),
  )
  let backlinks = index.backlinks("notes/产品设计.md")
  assert_eq(backlinks.length(), 1)
  let occurrence = backlinks[0].occurrences[0]
  assert_eq(occurrence.span_from, index_of(readme, "[[产品设计]]"))
  let context = backlinks[0].context(index)
  assert_true(context.has_prefix("…"))
  assert_true(context.contains("入口："))
}

///|
test "outgoing links exclude self references" {
  let index = @index.SearchIndex::new()
  let record = "# 记录\n\n参见 [[记录#细节]] 与 [[设计]]。"
  let design = "# 设计\n\n返回 [[记录]]。"
  index.upsert(
    @index.extract_markdown(
      "notes/记录.md",
      record,
      @domain.content_revision(record),
    ),
  )
  index.upsert(
    @index.extract_markdown(
      "notes/设计.md",
      design,
      @domain.content_revision(design),
    ),
  )
  let outgoing = index.outgoing("notes/记录.md")
  assert_eq(outgoing.length(), 1)
  assert_eq(outgoing[0].target, "设计")
}

///|
test "symbol search returns heading lines and offsets" {
  let index = @index.SearchIndex::new()
  let text = "# 设计\n\n正文\n\n## 保存流程\n\n内容"
  index.upsert(
    @index.extract_markdown(
      "notes/design.md",
      text,
      @domain.content_revision(text),
    ),
  )
  let hits = @index.quick_symbols(index, "保存", 10)
  assert_eq(hits.length(), 1)
  assert_eq(hits[0].title, "保存流程")
  assert_eq(hits[0].line, 5)
  assert_eq(hits[0].snippet, "##")
  // The offset is the heading block's start, so accepting the symbol lands on
  // the heading line with its `##` marker under the caret.
  assert_eq(hits[0].offset, 10)
}
